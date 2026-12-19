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
	var free := name in State.FREE
	var max_value: float = INF if name in ["population", "gdp"] else (GameData.rules().maxCapital if name == "capital" else 100.0)
	var min_value := 500.0 if name == "gdp" else (1000.0 if name == "population" else 0.0)
	if is_nan(value) or is_inf(value) or (not free and (value < min_value or value > max_value)):
		return {"error": "Valeur hors limites : " + name}
	var s := _edit(state)
	s.vars[name] = value
	return s

static func trigger_event(state: Dictionary, id: String) -> Dictionary:
	if not GameData.rules().events.any(func(e): return e.id == id):
		return {"error": "Événement inconnu : " + id}
	if state.over != null or state.fall != null:
		return {"error": "Pas d'événement pendant une chute ou après la fin"}
	var s := _edit(state)
	s.event = id
	return s
