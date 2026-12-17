## Promesses faites en arrivant au pouvoir, traduites de src/engine/game/ambitions.ts.
class_name Ambitions
extends RefCounted

const ALL := ["independant", "fortune", "nettoyage", "amis", "tranquille", "indeboulonnable"]

static func _r() -> Dictionary:
	return GameData.rules().ambitions

## Valeur suivie par chaque ambition.
static func value(s: Dictionary, id: String) -> float:
	match id:
		"independant": return State.gauges(s).autonomy
		"fortune": return s.vars.gdp
		"nettoyage": return s.vars.corruption
		"amis": return State.BLOCS.map(func(b): return s.vars[b]).min()
		"tranquille": return s.calmYears
		_: return s.taken.filter(func(t): return t.forced).size()

static func _target(id: String, start: float) -> float:
	var r := _r()
	match id:
		"independant": return minf(r.independant.max, start + r.independant.gain)
		"fortune": return Calc.js_round((start * r.fortune.factor) / 100) * 100
		"nettoyage": return maxf(r.nettoyage.min, start - r.nettoyage.drop)
		"amis": return r.amis.relation
		"tranquille": return r.tranquille.years
		_: return r.indeboulonnable.forced

static func _suits(s: Dictionary, id: String) -> bool:
	var r := _r()
	if id == "independant": return State.gauges(s).autonomy <= r.independant.max - r.independant.gain
	if id == "nettoyage": return s.vars.corruption >= r.nettoyage.min + r.nettoyage.drop
	if id == "tranquille": return State.is_democracy(s)   # en régime autoritaire, la colère est masquée
	return true

static func make_goal(s: Dictionary, id: String) -> Dictionary:
	var start := value(s, id)
	return {"id": id, "start": start, "target": _target(id, start)}

## Les ambitions proposées à ce pays, toujours les mêmes pour une graine.
static func propose(country: Dictionary) -> Array:
	var s := State.new_game(country)
	var rng := Rng.create(int(country.seed), "ambitions")
	var drawn := ALL.filter(func(id): return _suits(s, id)).map(func(id): return [id, rng.next()])
	return Calc.sort_desc(drawn, func(e): return -e[1]).slice(0, int(_r().choices)).map(func(e): return make_goal(s, e[0]))

## Nouvelle partie avec une promesse ; {} si cette promesse n'est pas proposée à ce pays.
static func start_game(country: Dictionary, ambition: String) -> Dictionary:
	if not propose(country).any(func(g): return g.id == ambition):
		return {}
	var s := State.new_game(country)
	s.goal = make_goal(s, ambition)
	return s

## Avancement de 0 à 1. `blocked` : l'objectif est atteint, mais une condition manque.
static func progress(s: Dictionary) -> Variant:
	if s.goal == null:
		return null
	var g: Dictionary = s.goal
	var now := value(s, g.id)
	var ratio := 1.0 if g.target == g.start else Calc.clamp_num((now - g.start) / (g.target - g.start), 0, 1)
	var blocked: bool = g.id == "nettoyage" and s.vars.stability < s.startGauges.stability - _r().nettoyage.stabilityMargin
	return {"value": now, "ratio": ratio, "blocked": blocked}

## Une promesse n'est tenue que si le mandat va à son terme.
static func result(s: Dictionary) -> Variant:
	var p: Variant = progress(s)
	if p == null:
		return null
	if s.over == "mandat" and p.ratio >= 1 and not p.blocked:
		return "tenue"
	return "moitie" if p.ratio >= 0.5 else "oubliee"
