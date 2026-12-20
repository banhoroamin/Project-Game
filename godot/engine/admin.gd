## Outils de développement, traduits de src/engine/game/admin.ts. Toute partie modifiée est marquée « test ».
## Une modification refusée renvoie { error }.
class_name Admin
extends RefCounted

static func _edit(state: Dictionary) -> Dictionary:
	var s := state.duplicate(true)
	s.test = true
	return s

static func set_unlimited(state: Dictionary, on: bool) -> Dictionary:
	var s := _edit(state)
	s.unlimited = on
	return s

static func set_var(state: Dictionary, name: String, value: float) -> Dictionary:
	if name not in State.VARS:
		return {"error": "Valeur inconnue : " + name}
	var limits := State.bounds(name)
	if not is_finite(value) or value < limits[0] or value > limits[1]:
		return {"error": "Valeur hors limites : " + name}
	var s := _edit(state)
	s.vars[name] = value
	return s

static func trigger_event(state: Dictionary, id: String) -> Dictionary:
	if id != "scandale" and not GameData.rules().events.any(func(e): return e.id == id):
		return {"error": "Événement inconnu : " + id}
	if state.over != null or state.fall != null:
		return {"error": "Pas d'événement pendant une chute ou après la fin"}
	var s := _edit(state)
	s.event = id
	return s
