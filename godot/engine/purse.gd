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
	s.purse = {"cases": 0, "suspicion": 0.0, "warned": false, "nephew": false, "schemes": [], "offers": [], "bought": [], "dinner": 0, "scandals": 0}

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

## Fin de l'année `year` : les soupçons retombent si elle était honnête. Renvoie les annonces du bilan.
static func year_end(s: Dictionary, year: int) -> Array:
	var r: Dictionary = _r().suspicion
	if not s.purse.schemes.any(func(x): return x.year == year):
		s.purse.suspicion = maxf(0, s.purse.suspicion - r.fall)
	if s.purse.suspicion <= r.safe:
		s.purse.warned = false
	elif not s.purse.warned:
		s.purse.warned = true
		return ["suspicion"]
	return []
