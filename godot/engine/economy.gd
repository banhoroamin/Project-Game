## Évolution du pays pendant une année. Long terme : le pays se rapproche du niveau de richesse que
## ses politiques permettent. Court terme : l'activité s'en écarte, puis y revient.
## Formules et valeurs : docs/superpowers/specs/essais/modele-economie.py.
class_name Economy
extends RefCounted

static func _r() -> Dictionary:
	return GameData.rules().economy

static func setup(s: Dictionary) -> void:
	var r: Dictionary = _r().start
	var w := Budget.wealth(s.vars.gdp)
	s.vars.merge({"debt": r.debt[0] + r.debt[1] * w, "works": r.works[0] + r.works[1] * w, "trust": 50.0,
		"receipts": 0.0, "snowball": 0.0, "gap": 0.0, "unemployment": _r().unemployment}, true)
	# Les économistes ne sont pas d'accord sur l'effet des impôts : la vraie valeur dépend de la graine.
	var low := GameData.play("taxMultiplierLow")
	s.taxMultiplier = low + (GameData.play("taxMultiplierHigh") - low) * Rng.create(int(s.country.seed), "economy:truth").next()
	Budget.setup(s)
	s.fit = log(s.vars.gdp) + r.room[0] + r.room[1] * (1 - w) - base_level(s)

## Logarithme du niveau de richesse que les politiques permettent, à une constante du pays près (`fit`).
static func base_level(s: Dictionary) -> float:
	var r := _r()
	var years: float = r.schoolYears[0] + r.schoolYears[1] * s.vars.education
	var kept := 1 - Calc.clamp_num(Budget.taxes_total(s) / 100, 0, 0.8)
	return GameData.study("school") * (years - r.schoolNorm) + GameData.study("works") * log(maxf(s.vars.works, 2) / r.worksNorm) \
		- GameData.play("corruption") * (s.vars.corruption - r.corruptionNorm) + GameData.study("taxElasticity") * log(kept / r.keptNorm)

static func _change_of(s: Dictionary, part: String) -> float:
	var sum := 0.0
	for k in s.budget[part]:
		sum += s.budget[part][k] - s.lastBudget[part][k]
	return sum

static func _gap(s: Dictionary, noise: bool) -> float:
	var r := _r()
	var luck: float = State.year_rng(s, "economy").bell() * (r.noise + State.modifier(s, "noise") * r.noiseTrait) if noise else 0.0
	var push: float = GameData.study("spendingMultiplier") * _change_of(s, "spending") - 0.5 * s.taxMultiplier * _change_of(s, "taxes")
	return Calc.clamp_num(0.5 * s.vars.gap + GameData.play("openness") * push + luck + s.gapShock, State.bounds("gap")[0], State.bounds("gap")[1])

static func _trend(s: Dictionary) -> float:
	var pace := GameData.play("pace")
	var world: float = GameData.play("world") * pace * GameData.play("worldShare") * (s.year - GameData.rules().startYear)
	var level: float = s.fit + base_level(s) + s.vars.snowball + world
	return Calc.clamp_num(GameData.study("convergence") * pace * (level - log(s.vars.gdp)) * 100 + State.modifier(s, "growth"), GameData.play("maxFall"), GameData.play("maxRise"))

## Croissance de l'année, en %.
static func growth(s: Dictionary, noise := true) -> float:
	return _trend(s) + _gap(s, noise) - s.vars.gap

## Changements { source, effects } de l'année, sans modifier `s`.
static func year(s: Dictionary, noise := true) -> Array:
	var r := _r()
	var a: Dictionary = r.anger
	var v: Dictionary = s.vars
	var gap := _gap(s, noise)
	var trend := _trend(s)
	var grown: float = trend + gap - v.gap
	var low: float = State.bounds("unemployment")[0]
	var jobless := Calc.clamp_num(r.unemployment - GameData.study("okun") * gap + r.stagnation * maxf(0, 1 - trend), low, State.bounds("unemployment")[1])
	var changes := []
	var add := func(source: String, effects: Dictionary) -> void: changes.append({"source": source, "effects": effects})
	add.call("growth" if grown >= 0 else "recession", {"gdp": (exp(trend / 100) - 1) * 100, "cycle": gap - v.gap, "unemployment": jobless - v.unemployment})
	# Ce que produisent les postes du budget.
	var school: float = Budget.over(s, "school")
	add.call("school", {"education": r.schooling * school, "materials": r.research * school, "chips": r.research * school, "software": r.research * school})
	add.call("works", {"works": v.works * ((1 - GameData.play("worksWear")) / (1 + trend / 100) - 1) + s.budget.spending.works})
	add.call("state", {"corruption": -r.cleanAdmin * Budget.over(s, "admin") - r.cleanSecurity * Budget.over(s, "security") - r.cleanTrust * (v.trust - 50)})
	var t: Dictionary = r.trust
	var trust: float = t.growth * (grown - t.growthFrom) + t.corruption * (t.corruptionFrom - v.corruption) - t["return"] * (v.trust - 50) \
		+ t.health * Budget.over(s, "health") + t.social * Budget.over(s, "social")
	var effects := {"trust": trust, "snowball": GameData.play("pace") * GameData.play("snowball") * (v.trust - 50) / 50}
	for b in State.BLOCS:
		effects[b] = r.friends * (v.trust - 50)
	add.call("trust", effects)
	var wear := Calc.clamp_num(s.idle - GameData.play("wearFrom"), 0, GameData.play("wearMax"))
	if wear > 0:
		add.call("wear", {"education": -GameData.play("wearEducation") * wear, "corruption": GameData.play("wearCorruption") * wear, "trust": -GameData.play("wearTrust") * wear})
	# Ce qui fâche.
	var fears := {
		"unemployment": a.unemployment * maxf(0, jobless - a.unemploymentFrom),
		"cuts": a.cuts * maxf(0, -_change_of(s, "spending")),
		"taxes": a.taxes * maxf(0, _change_of(s, "taxes")),
		"needs": a.health * maxf(0, -Budget.over(s, "health")) + a.social * maxf(0, -Budget.over(s, "social")),
		"hoard": a.hoard * maxf(0, -v.debt - a.hoardFrom),
	}
	for source in fears:
		if fears[source] > 0:
			add.call(source, {"anger": fears[source]})
	# Dette : égalité comptable (intérêts, croissance, hausse des prix, puis déficit avant intérêts).
	var primary := Budget.spending_total(s) - Budget.receipts(s)
	add.call("deficit", {"debt": v.debt * (1 + Budget.interest_rate(s)) / (1 + grown / 100 + r.inflation) + primary - v.debt})
	return changes
