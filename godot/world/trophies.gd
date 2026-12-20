## Ce que la caisse noire a payé dehors : la fontaine et les statues. Les places dépendent de la graine
## seule, et le décor des paliers les laisse libres. On passe au travers : rien ne ralentit la promenade.
class_name Trophies
extends Node3D

const RADIUS := {"fontaine": 2.6, "statue": 1.4, "statue2": 2.0, "statue3": 2.0}
const BRONZE := Color("8a6f3c")
const GOLD := Color("d9a441")
const STONE := Color("cfc6b2")

var _island: Island
var _spots := {}
var _shown := []

func setup(island: Island) -> void:
	_island = island
	var rng := Rng.create(int(island.country.seed), "trophies")
	var c: Dictionary = island.terrain.places().capital
	var center := Vector2(c.x, c.z)
	var found: Array[Vector2] = []
	for i in 900:
		# Devant le palais d'abord ; tout autour et plus loin si la place manque.
		var angle := rng.next() * PI if i < 500 else rng.next() * TAU
		var far := 24.0 if i < 500 else 60.0
		var p := center + Vector2.from_angle(angle) * (13.0 + far * rng.next())
		if island.decor.free_spot(p, 2.6):
			found.append(p)
	var anchor := center + Vector2(0, 16)
	for id in RADIUS:
		# La première statue au plus près de la porte, les suivantes à côté d'elle.
		found.sort_custom(func(a, b): return a.distance_to(anchor) < b.distance_to(anchor))
		for p in found:
			if _spots.keys().all(func(o): return p.distance_to(_spots[o]) > RADIUS[id] + RADIUS[o] + 1.0):
				_spots[id] = p
				break
		if id == "statue" and _spots.has(id):
			anchor = _spots.statue

func spots() -> Dictionary:
	return _spots

## Ce que le décor doit laisser libre : { id: Vector3(x, z, rayon) }.
func reserved() -> Dictionary:
	var out := {}
	for id in _spots:
		out[id] = Vector3(_spots[id].x, _spots[id].y, maxf(RADIUS[id], 2.1))
	return out

func show_goods(bought: Array) -> void:
	var wanted := bought.filter(func(id): return _spots.has(id))
	if wanted == _shown:
		return
	_shown = wanted
	for n in get_children():
		remove_child(n)
		n.free()
	for id in wanted:
		var n := Node3D.new()
		var p: Vector2 = _spots[id]
		n.position = Vector3(p.x, maxf(0, _island.ground(p.x, p.y)), p.y)
		add_child(n)
		match id:
			"fontaine": _fountain(n)
			"statue": _statue(n, 1.0, BRONZE, "À moi-même, la patrie reconnaissante")
			"statue2": _statue(n, 1.7, GOLD, "La même, en mieux")
			"statue3":
				_statue(n, 1.5, GOLD, "L'artiste a demandé à rester anonyme")
				if _spots.has("statue2"):
					var to: Vector2 = _spots.statue2 - p
					n.get_node("Figure").rotation.y = atan2(to.x, to.y)

## Un dirigeant en costume, une main levée vers l'avenir, sur un socle.
static func _statue(n: Node3D, size: float, color: Color, plaque: String) -> void:
	Shapes.part(n, Shapes.box(Vector3(1.8, 0.4, 1.8) * size), Vector3(0, 0.2, 0) * size, STONE)
	Shapes.part(n, Shapes.box(Vector3(1.3, 1.3, 1.3) * size), Vector3(0, 1.0, 0) * size, STONE)
	var f := Node3D.new()
	f.name = "Figure"
	f.position.y = 1.65 * size
	f.scale = Vector3.ONE * size
	n.add_child(f)
	for side in [-1, 1]:
		Shapes.part(f, Shapes.cylinder(0.15, 0.17, 0.9, 10), Vector3(side * 0.18, 0.45, 0), color)
	Shapes.part(f, Shapes.cylinder(0.42, 0.34, 1.0, 14), Vector3(0, 1.35, 0), color)
	Shapes.part(f, Shapes.sphere(0.34, 16), Vector3(0, 2.15, 0), color)
	Shapes.part(f, Shapes.box(Vector3(0.12, 0.5, 0.06)), Vector3(0, 1.5, 0.39), color.darkened(0.35))   # la cravate
	var down := Shapes.part(f, Shapes.cylinder(0.11, 0.11, 0.9, 8), Vector3(-0.52, 1.35, 0), color)
	down.rotation.z = -0.2
	var up := Shapes.part(f, Shapes.cylinder(0.11, 0.11, 1.0, 8), Vector3(0.72, 2.0, 0.1), color)
	up.rotation.z = -0.7
	n.add_child(Shapes.label(plaque, Vector3(0, 4.7, 0) * size, 34))

static func _fountain(n: Node3D) -> void:
	var water := Color("6fb6cf")
	Shapes.part(n, Shapes.cylinder(2.5, 2.6, 0.7, 28), Vector3(0, 0.35, 0), STONE)
	Shapes.part(n, Shapes.cylinder(2.2, 2.2, 0.1, 28), Vector3(0, 0.7, 0), water)
	Shapes.part(n, Shapes.cylinder(0.3, 0.45, 1.9, 14), Vector3(0, 1.4, 0), STONE)
	Shapes.part(n, Shapes.cylinder(1.1, 0.5, 0.35, 22), Vector3(0, 2.3, 0), STONE)
	Shapes.part(n, Shapes.cylinder(0.95, 0.95, 0.06, 22), Vector3(0, 2.5, 0), water)
	Shapes.part(n, Shapes.sphere(0.3, 14), Vector3(0, 3.5, 0), Color("dff2f7"))
	Shapes.part(n, Shapes.cylinder(0.08, 0.16, 1.0, 8), Vector3(0, 3.0, 0), Color("dff2f7"))
	for i in 8:
		var jet := Shapes.part(n, Shapes.cylinder(0.05, 0.07, 1.8, 6), Vector3.ZERO, Color("dff2f7"))
		var a := i * TAU / 8
		jet.position = Vector3(cos(a) * 1.3, 1.6, sin(a) * 1.3)
		jet.rotation = Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35)
