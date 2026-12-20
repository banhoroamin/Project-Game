## La caisse noire : magouilles, achats et soupçons. L'argent volé se compte en valises, à part de celui du pays.
## Une partie honnête n'est jamais touchée. Chiffres dans data/purse.json.
class_name Purse
extends RefCounted

static func _r() -> Dictionary:
	return GameData.purse()

static func _find(list: Array, id: Variant) -> Variant:
	for x in list:
		if x.id == id:
			return x
	return null

static func find_scheme(id: Variant) -> Variant:
	return _find(_r().schemes, id)

static func find_good(id: Variant) -> Variant:
	return _find(_r().goods, id)

static func setup(s: Dictionary) -> void:
	s.purse = {"cases": 0, "suspicion": 0.0, "warned": 0, "nephew": false, "schemes": [], "offers": [], "bought": [], "dinner": 0, "scandals": 0}

static func _done(s: Dictionary, id: String) -> bool:
	return s.purse.schemes.any(func(x): return x.id == id)

## Une magouille par domaine, tirée chaque année.
static func offer(s: Dictionary) -> void:
	var rng := State.year_rng(s, "purse")
	s.purse.offers = []
	for domain in ["economique", "politique", "geopolitique"]:
		s.purse.offers.append(rng.pick(_r().schemes.filter(func(x): return x.domain == domain and not (x.get("once", false) and _done(s, x.id)))).id)

static func _busy(s: Dictionary) -> bool:
	return s.over != null or s.fall != null or s.event != null

static func schemed(s: Dictionary) -> bool:
	return s.purse.schemes.any(func(x): return x.year == s.year)

static func can_scheme(s: Dictionary, id: String) -> bool:
	return not _busy(s) and id in s.purse.offers and not schemed(s)

static func scheme(s: Dictionary, id: String) -> String:
	if not can_scheme(s, id):
		return "Pas cette magouille, pas cette année"
	var x: Dictionary = find_scheme(id)
	State.apply(s, x.effects)
	s.purse.cases += x.cases
	s.purse.suspicion = minf(100, s.purse.suspicion + x.suspicion)
	s.purse.schemes.append({"id": id, "year": s.year})
	if id == "neveu":
		s.purse.nephew = true
	return ""

static func can_buy(s: Dictionary, id: String) -> bool:
	var g: Variant = find_good(id)
	return not _busy(s) and g != null and id not in s.purse.bought and s.purse.cases >= g.cases and (not g.has("needs") or g.needs in s.purse.bought)

static func buy(s: Dictionary, id: String) -> String:
	if not can_buy(s, id):
		return "Achat impossible"
	var g: Dictionary = find_good(id)
	s.purse.cases -= g.cases
	s.purse.bought.append(id)
	if g.has("anger") and State.is_democracy(s):
		State.apply(s, {"anger": g.anger})
	return ""

static func can_dine(s: Dictionary) -> bool:
	return not _busy(s) and s.purse.dinner != s.year and s.purse.cases >= _r().dinner.cases

static func dine(s: Dictionary) -> String:
	if not can_dine(s):
		return "La presse ne dîne pas ce soir"
	s.purse.cases -= _r().dinner.cases
	s.purse.suspicion = maxf(0, s.purse.suspicion + _r().dinner.suspicion)
	s.purse.dinner = s.year
	return ""

## Risque de scandale par an, en %.
static func chance(s: Dictionary) -> float:
	var r: Dictionary = _r().suspicion
	return Calc.clamp_num((s.purse.suspicion - r.safe) / r.divide, 0, r.max)

## Fin de l'année `year`, une fois le pays passé à l'année suivante : les soupçons retombent si elle était honnête. Renvoie les annonces du bilan.
static func year_end(s: Dictionary, year: int) -> Array:
	var r: Dictionary = _r().suspicion
	if not s.purse.schemes.any(func(x): return x.year == year):
		s.purse.suspicion = maxf(0, s.purse.suspicion - r.fall)
	if s.purse.suspicion <= r.safe:
		s.purse.warned = 0
	elif s.purse.warned == 0:
		s.purse.warned = s.year
		return ["suspicion"]
	return []

## L'affaire éclate-t-elle cette année ? Jamais l'année de l'avertissement.
static func breaks_out(s: Dictionary) -> bool:
	return s.purse.warned != 0 and s.purse.warned < s.year and State.year_rng(s, "scandal").next() * 100 < chance(s)

## Réponses possibles au scandale. `fail` : effets si nier échoue, avec `chance` % de réussir ;
## `falls` : cet échec fait aussi perdre le pouvoir. En dictature, l'affaire n'est jamais publiée.
static func choices(s: Dictionary) -> Array:
	var r: Dictionary = _r().scandal
	var choice := func(id: String, effects: Dictionary, possible := true) -> Dictionary:
		return {"id": id, "effects": effects, "fail": null, "chance": 100.0, "possible": possible, "falls": false}
	if not State.is_democracy(s):
		return [choice.call("prize", r.prize)]
	var deny: Dictionary = choice.call("deny", {})
	deny.merge({"fail": r.deny.fail, "chance": r.deny.chance, "falls": s.vars.anger > r.deny.fallsAbove}, true)
	return [deny, choice.call("intern", r.intern), choice.call("nephew", r.nephew, s.purse.nephew)]

static func can_answer(s: Dictionary, id: String) -> bool:
	return s.over == null and s.fall == null and choices(s).any(func(c): return c.id == id and c.possible)

## Appelée par Turn.act sur une copie de l'état. Renvoie une erreur, ou "".
static func answer(s: Dictionary, id: String) -> String:
	if not can_answer(s, id):
		return "Réponse impossible"
	var c: Dictionary = choices(s).filter(func(x): return x.id == id)[0]
	s.event = null
	s.purse.suspicion = _r().suspicion.after
	s.purse.warned = 0
	s.purse.scandals += 1
	if id == "nephew":
		s.purse.nephew = false
	if c.fail != null and State.year_rng(s, "deny").next() * 100 >= c.chance:
		State.apply(s, c.fail)
		if c.falls:
			Power.fall(s, "scandale")
	else:
		State.apply(s, c.effects)
	return ""
