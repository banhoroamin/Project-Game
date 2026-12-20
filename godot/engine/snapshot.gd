## Photo des valeurs du pays, prise à l'ouverture de chaque année : `s.opening` pour l'année en cours,
## `s.last` pour la précédente (null la première année). Sert à dire ce qui va mieux ou moins bien.
class_name Snapshot
extends RefCounted

## Ce qui peut faire la phrase de l'année. La colère et la corruption comptent à l'envers.
const HEADLINES := ["prosperity", "autonomy", "stability", "anger", "trust", "corruption", "education"]
const REVERSED := ["anger", "corruption"]

static func take(s: Dictionary) -> Dictionary:
	var out: Dictionary = s.vars.duplicate()
	out.extraReceipts = s.vars.receipts
	var g := State.gauges(s)
	out.merge({
		"prosperity": g.prosperity, "autonomy": g.autonomy, "growth": s.growth, "rank": Tiers.rank(s),
		"receipts": Budget.receipts(s), "spending": Budget.spending_total(s) + Budget.interest(s), "deficit": Budget.deficit(s), "ceiling": Budget.debt_ceiling(s),
	}, true)
	return out

## Appelée en fin d'année.
static func turn_page(s: Dictionary) -> void:
	s.last = s.opening
	s.opening = take(s)

## Écart entre maintenant et l'ouverture de l'année précédente ; vide la première année.
static func changes(s: Dictionary) -> Dictionary:
	var out := {}
	if s.last == null:
		return out
	var now := take(s)
	for k in now:
		out[k] = now[k] - s.last[k]
	return out

## Plus forte amélioration et plus forte dégradation, à partir d'un point.
static func headline(s: Dictionary) -> Dictionary:
	var change := changes(s)
	var out := {"best": null, "worst": null}
	var top := 1.0
	var low := -1.0
	for k in HEADLINES:
		if change.is_empty() or (k == "anger" and s.country.institutions.angerHidden):
			continue
		var v: float = change[k] * (-1 if k in REVERSED else 1)
		if v >= top:
			top = v
			out.best = k
		if v <= low:
			low = v
			out.worst = k
	return out
