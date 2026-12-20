## Les dossiers de l'année : quatre mesures tirées par la graine, selon les problèmes du pays.
## Il y en a toujours une qui rapporte et une à la portée du joueur. On peut en garder une pour l'an prochain.
## `s.desk` vaut null quand rien n'est limité (parties de test), sinon { ids, kept }.
class_name Desk
extends RefCounted

static func _r() -> Dictionary:
	return GameData.rules().desk

## Cette mesure rapporte-t-elle de l'argent, de la richesse ou du capital ?
static func gains(d: Dictionary) -> bool:
	return d.capital > 0 or d.cost < 0 or d.effects.get("gdp", 0.0) > 0 or d.effects.get("receipts", 0.0) > 0

## Le joueur peut-il la faire passer sans 49.3 ?
static func affordable(s: Dictionary, d: Dictionary) -> bool:
	return Turn.can_pay(s, {"debt": d.cost}) and Turn.can_pay(s, {"capital": Turn.capital_cost(s, d)})

static func _rare(d: Dictionary) -> bool:
	return d.has("tierMin") or d.has("tierMax")

## Nombre de problèmes du pays que cette mesure améliore.
static func _helps(s: Dictionary, d: Dictionary) -> int:
	var count := 0
	for k in _r().needs:
		var need: Dictionary = _r().needs[k]
		var change: float = d.effects.get(k, 0.0)
		if k == "capital":
			change = d.capital
		elif k == "debt":
			change += minf(0, d.cost)
		if (need.has("below") and s.vars[k] < need.below and change > 0) or (need.has("above") and s.vars[k] > need.above and change < 0):
			count += 1
	return count

static func _weight(s: Dictionary, d: Dictionary) -> float:
	var w := pow(_r().boost, _helps(s, d))
	var seen: float = s.deskSeen.get(d.id, -99)
	if seen >= s.year - 1:
		return w * _r().seenLastYear
	return w * _r().seenRecently if seen >= s.year - 2 else w

static func draw(s: Dictionary) -> void:
	var rng := State.year_rng(s, "desk")
	var pool := []
	var spare := []
	for d in GameData.rules().decisions:
		if d.get("fallback", false):
			spare.append(d)
		elif Turn.closed(s, d).reason == null:
			pool.append(d)
	var picked := []
	var take := func(list: Array) -> void:
		var d: Dictionary = rng.weighted(list.map(func(x): return [x, _weight(s, x)]))
		picked.append(d)
		pool.erase(d)
	var can := func(d): return affordable(s, d)
	var kept: Variant = s.desk.kept if s.desk != null else null
	for d in pool.filter(func(x): return x.id == kept):
		picked.append(d)
		pool.erase(d)
	var rare := pool.filter(_rare)
	if not rare.is_empty() and not picked.any(_rare):
		take.call(rare)
	for rule in [gains, can]:
		if picked.any(rule):
			continue
		var good := pool.filter(rule).filter(can)
		if good.is_empty():
			picked.append_array(spare)
			spare = []
		else:
			take.call(good)
	while picked.size() < _r().size and not pool.is_empty():
		take.call(pool)
	s.desk = {"ids": picked.map(func(d): return d.id), "kept": null}
	for d in picked:
		s.deskSeen[d.id] = s.year

## Garde un dossier pour l'an prochain, ou le rend si c'est déjà lui. Appelée par Turn.act sur une copie.
static func keep(s: Dictionary, id: String) -> String:
	if s.event != null:
		return "Il faut d'abord répondre à l'événement"
	if s.desk == null or id not in s.desk.ids:
		return "Ce dossier n'est pas sur le bureau"
	if Turn.closed(s, Turn.find_decision(id)).reason != null:
		return "Ce dossier ne peut pas attendre"
	s.desk.kept = null if s.desk.kept == id else id
	return ""
