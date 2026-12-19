## État d'une partie, traduit de src/engine/game/state.ts. Les clés restent celles de TypeScript.
class_name State
extends RefCounted

const BLOCS := ["nord", "sud", "est", "ouest"]
const LAYERS := ["materials", "chips", "software"]
const VARS := ["population", "medianAge", "education", "gdp", "corruption", "budget", "capital", "revenue", "stability", "anger", "grudge", "energy", "materials", "chips", "software", "nord", "sud", "est", "ouest"]
const FREE := ["budget", "revenue"]

## Hasard d'une année et d'un système : indépendant de l'ordre des appels et des décisions.
static func year_rng(s: Dictionary, stream: String) -> Rng:
	return Rng.create(int(s.country.seed), "%s:%d" % [stream, int(s.year)])

static func modifier(s: Dictionary, key: String) -> float:
	var sum := 0.0
	for t in s.country.traits:
		var m: Variant = GameData.rules().traits.get(t.id)
		if m != null:
			sum += m.get(key, 0.0)
	return sum

static func is_democracy(s: Dictionary) -> bool:
	return s.country.institutions.regime != "autoritaire"

static func _average(list: Array) -> float:
	var sum := 0.0
	for v in list:
		sum += v
	return sum / list.size()

## Autonomie réelle de chaque couche : une couche fragile affaiblit les suivantes.
static func technology_levels(v: Dictionary) -> Dictionary:
	var chips: float = v.chips * (0.6 + (0.4 * v.materials) / 100)
	return {"materials": v.materials, "chips": chips, "software": v.software * (0.6 + (0.4 * chips) / 100)}

static func gauges(s: Dictionary) -> Dictionary:
	var v: Dictionary = s.vars
	var g: Dictionary = GameData.generator().gdp
	# Dépendre, c'est pencher vers un seul bloc : être proche des quatre n'enlève pas d'autonomie.
	var ties := BLOCS.map(func(b): return v[b])
	var balance := 100 - Calc.clamp_num((ties.max() - _average(ties)) * 2, 0, 70)
	return {
		"prosperity": Calc.clamp_num((log(v.gdp / g.min) / log(g.max / g.min)) * 100, 0, 100),
		"autonomy": 0.4 * v.energy + 0.35 * _average(technology_levels(v).values()) + 0.25 * balance,
		"stability": v.stability, "anger": v.anger,
	}

## Modifie `s`. Les valeurs restent dans leurs bornes.
static func apply(s: Dictionary, effects: Dictionary) -> void:
	var v: Dictionary = s.vars
	for k in effects:
		var delta: float = effects[k]
		match String(k):
			"gdp": v.gdp = maxf(500, v.gdp * (1 + delta / 100))
			"population": v.population = maxf(1000, v.population + delta)
			"capital": v.capital = Calc.clamp_num(v.capital + delta, 0, GameData.rules().maxCapital)
			"medianAge": v.medianAge = Calc.clamp_num(v.medianAge + delta, 15, 60)
			"budget", "revenue": v[k] += delta
			_: v[k] = Calc.clamp_num(v[k] + delta, 0, 100)

## Popularité du dirigeant dans la rue, de 5 à 95 : elle règle l'humeur de la foule.
static func popularity(s: Dictionary) -> int:
	return int(Calc.js_round(Calc.clamp_num(100 - 1.2 * s.vars.anger - 0.3 * (100 - s.vars.stability), 5, 95)))

static func new_game(country: Dictionary) -> Dictionary:
	var rules := GameData.rules()
	var r: Dictionary = country.resources
	var p: Dictionary = country.population
	var rng := Rng.create(int(country.seed), "game")
	var level := func(v: float) -> float: return Calc.clamp_num(v + rng.bell() * 6, 2, 95)
	var vars := {
		"population": p.total, "medianAge": p.medianAge, "education": p.education, "gdp": country.economy.gdpPerCapita,
		"corruption": country.institutions.corruption, "budget": rules.start.budget, "capital": rules.start.capital, "revenue": 0.0,
		"stability": country.institutions.stability, "anger": rules.start.anger, "grudge": 0.0,
		"energy": Calc.clamp_num(r.renewable * 0.45 + r.fossil * 0.6, 5, 100),
	}
	vars.materials = level.call(r.minerals * 0.7 + 12)
	vars.chips = level.call(p.education * 0.6)
	vars.software = level.call(p.education * 0.7 + 5)
	for b in BLOCS:
		vars[b] = level.call(50)
	var s := {
		"country": country.duplicate(true), "year": rules.startYear, "vars": vars, "growth": 0.0, "energyPrice": 100.0,
		"suppliers": rules.technology.suppliers.duplicate(), "taken": [], "pending": [], "followUps": [],
		"nextElection": null if country.institutions.regime == "autoritaire" else rules.startYear + rules.elections.every,
		"event": null, "pastEvents": [], "goal": null, "offer": null, "lastQuest": null, "questsDone": 0, "calmYears": 0, "startGauges": {}, "over": null, "fall": null, "clings": 0, "test": false, "unlimited": false,
		"inaugurated": [],
	}
	s.startGauges = gauges(s)
	return s

## Nouvelle partie telle que le joueur la commence : avec une première quête proposée.
static func start_game(country: Dictionary) -> Dictionary:
	var s := new_game(country)
	Quests.offer_new(s)
	return s
