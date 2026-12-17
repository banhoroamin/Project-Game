## Les six systèmes qui font vivre le pays chaque année, traduits de src/engine/game/systems/.
## Chacun lit l'état et renvoie des changements { source, effects } sans rien modifier.
class_name Systems
extends RefCounted

static func all(s: Dictionary) -> Array:
	var changes := []
	for system in [demography, economy, energy, technology, politics, diplomacy]:
		changes.append_array(system.call(s))
	return changes

static func _change(source: String, effects: Dictionary) -> Dictionary:
	return {"source": source, "effects": effects}

static func demography(s: Dictionary) -> Array:
	var r: Dictionary = GameData.rules().demography
	var v: Dictionary = s.vars
	var years: float = s.year - GameData.rules().startYear
	var growth: float = s.country.population.growth - years * 0.03   # la croissance ralentit avec le temps
	var changes := [_change("demography", {
		"population": (v.population * growth) / 100, "medianAge": r.ageing - growth * 0.08,
		"education": r.education if v.budget >= 0 else -r.education,
	})]
	if v.medianAge > r.pensionAge:
		changes.append(_change("pensions", {"budget": -1.0}))
	return changes

static func economy(s: Dictionary) -> Array:
	var r: Dictionary = GameData.rules().economy
	var v: Dictionary = s.vars
	var relations := 0.0
	for b in State.BLOCS:
		relations += v[b]
	relations /= State.BLOCS.size()
	var growth: float = r.base + r.catchUp * (1 - State.gauges(s).prosperity / 100) + (r.education * (v.education - 50)) / 100 \
		- (r.corruption * (v.corruption - 40)) / 100 + (r.relations * (relations - 50)) / 50 + State.modifier(s, "growth") \
		+ State.year_rng(s, "economy").bell() * (r.noise + State.modifier(s, "noise") * 0.4)
	var fossil: float = s.country.resources.fossil
	var oil: float = (((fossil - r.oilFrom) / (100 - r.oilFrom)) * r.oil * s.energyPrice) / 100 if fossil > r.oilFrom else 0.0
	var revenue := Calc.js_round(r.revenueBase + v.stability / r.revenueStability - v.corruption / r.revenueCorruption + oil + v.revenue + State.modifier(s, "revenue"))
	return [_change("recession" if growth < 0 else "growth", {"gdp": growth}), _change("revenue", {"budget": revenue})]

static func energy_price(s: Dictionary) -> float:
	return Calc.js_round(maxf(45, 100 + State.year_rng(s, "energy").bell() * GameData.rules().energy.priceSwing * (1 + State.modifier(s, "price") * 0.3)))

static func energy(s: Dictionary) -> Array:
	var r: Dictionary = GameData.rules().energy
	var imported: float = 1 - s.vars.energy / 100
	var changes := [_change("energy.ageing", {"energy": -r.erosion})]
	var bill := Calc.js_round((imported * s.energyPrice) / r.importDivisor)
	if bill > 0:
		changes.append(_change("energy.import", {"budget": -bill}))
	if s.energyPrice >= r.shockPrice and imported > 0.45:
		changes.append(_change("energy.shock", {"anger": r.shockAnger}))
	return changes

## Risque = dépendance × tension avec le fournisseur × difficulté à le remplacer.
static func layer_risk(s: Dictionary, layer: String) -> float:
	return (1 - State.technology_levels(s.vars)[layer] / 100) * (1 - s.vars[s.suppliers[layer]] / 100) * GameData.rules().technology.difficulty[layer]

static func technology(s: Dictionary) -> Array:
	var r: Dictionary = GameData.rules().technology
	var rng := State.year_rng(s, "technology")
	var slip: float = -r.erosion + (0.6 if s.vars.education > 60 else 0.0) + State.modifier(s, "technology")
	var changes := [_change("tech.ageing", {"materials": slip / 2, "chips": slip, "software": slip})]
	var rolls := State.LAYERS.map(func(_l): return rng.next())   # toujours 3 tirages, pour rester reproductible
	var broken := -1
	for i in State.LAYERS.size():
		if rolls[i] < layer_risk(s, State.LAYERS[i]) * r.chance:
			broken = i
			break
	if broken >= 0:
		# La rupture se propage : chaque couche suivante est touchée, de moins en moins fort.
		var damage := 0.0
		var levels := State.technology_levels(s.vars)
		for i in State.LAYERS.size() - broken:
			damage += r.damage * pow(r.spread, i) * (1 - levels[State.LAYERS[broken + i]] / 100)
		changes.append(_change("rupture." + State.LAYERS[broken], {"gdp": -damage, "stability": -2.0}))
	return changes

static func politics(s: Dictionary) -> Array:
	var r: Dictionary = GameData.rules().politics
	var v: Dictionary = s.vars
	var temper: Dictionary = GameData.rules().tempers[s.country.population.temper]
	var changes := [_change("calm", {
		"anger": -r.calm + State.modifier(s, "anger"), "capital": r.capital + (1.0 if v.stability >= r.capitalBonusAt else 0.0),
		"corruption": State.modifier(s, "corruption"),
	})]
	if s.growth < 0:
		changes.append(_change("recession", {"anger": r.recession}))
	if v.corruption > r.corruptionFrom:
		changes.append(_change("corruption", {"anger": (v.corruption - r.corruptionFrom) / r.corruptionAnger}))
	var target: float = r.stabilityBase - v.anger * r.stabilityAnger - v.corruption * r.stabilityCorruption
	changes.append(_change("climate", {"stability": (target - v.stability) * r.stabilitySpeed}))
	if temper.strikeAt != null and v.anger >= temper.strikeAt:
		changes.append(_change("strike", {"budget": -r.strikeCost}))
	if v.budget < 0:
		changes.append(_change("debt", {"stability": -r.debtStability}))
	return changes

static func diplomacy(s: Dictionary) -> Array:
	var r: Dictionary = GameData.rules().diplomacy
	var rng := State.year_rng(s, "diplomacy")
	var effects := {}
	for bloc in State.BLOCS:
		var jealous: float = r.rivalCost if s.vars[r.rivals[bloc]] > r.rivalFrom else 0.0
		effects[bloc] = (50 - s.vars[bloc]) * r["return"] + rng.bell() * r.noise - jealous + State.modifier(s, "relations")
	return [_change("blocs", effects)]
