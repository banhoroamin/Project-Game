## Les six systèmes qui font vivre le pays chaque année, un par domaine (l'économie est dans economy.gd).
## Chacun lit l'état et renvoie des changements { source, effects } sans rien modifier.
class_name Systems
extends RefCounted

static func all(s: Dictionary) -> Array:
	var changes := []
	for system in [demography, Economy.year, energy, technology, politics, diplomacy]:
		changes.append_array(system.call(s))
	return changes

static func _change(source: String, effects: Dictionary) -> Dictionary:
	return {"source": source, "effects": effects}

static func demography(s: Dictionary) -> Array:
	var r: Dictionary = GameData.rules().demography
	var v: Dictionary = s.vars
	var years: float = s.year - GameData.rules().startYear
	var growth: float = s.country.population.growth - years * 0.03   # la croissance ralentit avec le temps
	return [_change("demography", {"population": (v.population * growth) / 100, "medianAge": r.ageing - growth * 0.08})]

static func energy_price(s: Dictionary) -> float:
	return Calc.js_round(maxf(45, 100 + State.year_rng(s, "energy").bell() * GameData.rules().energy.priceSwing * (1 + State.modifier(s, "price") * 0.3)))

static func energy(s: Dictionary) -> Array:
	var r: Dictionary = GameData.rules().energy
	var imported: float = 1 - s.vars.energy / 100
	var changes := [_change("energy.ageing", {"energy": -r.erosion})]
	var bill: float = imported * s.energyPrice / 100 * r.bill
	if bill > 0:
		changes.append(_change("energy.import", {"debt": bill}))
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
	var target: float = r.stabilityBase - v.anger * r.stabilityAnger - v.corruption * r.stabilityCorruption \
		+ (v.trust - 50) * r.stabilityTrust + Budget.over(s, "security") * r.stabilitySecurity
	changes.append(_change("climate", {"stability": (target - v.stability) * r.stabilitySpeed}))
	if temper.strikeAt != null and v.anger >= temper.strikeAt:
		changes.append(_change("strike", {"gap": -r.strikeGap}))
	return changes

static func diplomacy(s: Dictionary) -> Array:
	var r: Dictionary = GameData.rules().diplomacy
	var rng := State.year_rng(s, "diplomacy")
	var effects := {}
	for bloc in State.BLOCS:
		var jealous: float = r.rivalCost if s.vars[r.rivals[bloc]] > r.rivalFrom else 0.0
		effects[bloc] = (50 - s.vars[bloc]) * r["return"] + rng.bell() * r.noise - jealous + State.modifier(s, "relations")
	return [_change("blocs", effects)]
