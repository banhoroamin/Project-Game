## Ce que l'île montre du palier du pays : tours et drapeaux en haut, chèvre et fissures en bas.
## Purement visuel. Les emplacements dépendent seulement de la graine ; la porte, les chantiers
## et le point de départ restent toujours dégagés.
class_name Decor
extends Node3D

## Clarté des façades pour chaque palier, de la ruine à la superpuissance.
const TINT := [0.5, 0.65, 0.8, 1.0, 1.0, 1.0, 1.0]
const CLEAR := 4.5
const GUEST_COLORS := ["b9654c", "34506b", "4b7f63", "d9a441", "7a4a8c"]

var _island: Island
var _tier := -1
var _keep_clear: Array[Vector2] = []
var _star_spots := []
var _reserved: Array[Vector3] = []   # places des monuments, jamais prises par le décor
var _taken: Array[Vector3] = []   # x, z et rayon des objets déjà posés

func setup(island: Island) -> void:
	_island = island
	_dark.clear()   # les façades assombries d'un pays précédent ne servent plus
	_keep_clear = [_flat(island.door()), _flat(island.season_start())]
	for id in island.sites:
		_keep_clear.append(_flat(island.stand_of(id)))
		_keep_clear.append(_flat(island.sites[id].spot))

## Place libre pour un monument, sans gêner les invités, la file d'attente ou la chèvre.
func free_spot(p: Vector2, radius: float) -> bool:
	return _free(p, radius) and not _stars().any(func(q): return p.distance_to(q) < radius + 1.5)

func _stars() -> Array:
	if _star_spots.is_empty():
		_star_spots = _row(1) + _row(-1) + _goat_spot()
	return _star_spots

## Places que le décor ne prendra jamais : { id: Vector3(x, z, rayon) }.
func reserve(spots: Dictionary) -> void:
	_reserved.assign(spots.values())

func show_tier(i: int) -> void:
	if i == _tier:
		return
	_tier = i
	for c in get_children():
		remove_child(c)
		c.free()
	_taken = _reserved.duplicate()
	_tint(TINT[i])
	_island.crown.rotation.z = deg_to_rad(12) if i == 0 else 0.0
	match i:
		6:
			_guests("guest", 1)
			_towers(5, 0)
			_flags()
			_boats(4)
		5:
			_towers(2, 1)
			_boats(2)
		1:
			_guests("queue", -1)
		0:
			_cracks()
			_statue()
			_goat()
	if i >= 4:
		_planters()
		_lamps(func(_k): return "lamp")
	elif i == 2:
		_lamps(func(k): return "lamp" if k % 4 < 2 else "lamp.dark")
	elif i < 2:
		_lamps(func(_k): return "lamp.dark")
		_shops()
		_scatter("bin", 8 if i == 1 else 12, _bin)
	if i <= 2:
		_scatter("pothole", [14, 10, 6][i], _pothole)

## Ce qui est affiché : nombre d'objets de chaque sorte, et clarté des façades.
func describe() -> Dictionary:
	var out := {"tint": TINT[_tier]}
	for c in get_children():
		var kind: String = c.get_meta("kind")
		out[kind] = out.get(kind, 0) + 1
	return out

## Les objets posés au sol.
func standing() -> Array:
	return get_children().filter(func(c): return c.get_meta("ground"))

# --- Placement -------------------------------------------------------------

static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func _free(p: Vector2, radius: float) -> bool:
	if _island.ground(p.x, p.y) < 0.4:
		return false
	if _keep_clear.any(func(q): return p.distance_to(q) < CLEAR + radius):
		return false
	if _taken.any(func(t): return p.distance_to(Vector2(t.x, t.y)) < t.z + radius):
		return false
	return not _island.terrain.houses().any(func(h): return p.distance_to(Vector2(h[0], h[1])) < h[3] + radius)

func _put(kind: String, p: Vector2, radius := 0.6) -> Node3D:
	var n := _add(kind, Vector3(p.x, maxf(0, _island.ground(p.x, p.y)), p.y), true)
	_taken.append(Vector3(p.x, p.y, radius))
	return n

func _add(kind: String, at: Vector3, on_ground: bool) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.set_meta("kind", kind)
	n.set_meta("ground", on_ground)
	add_child(n)
	return n

func _capital() -> Vector2:
	var c: Dictionary = _island.terrain.places().capital
	return Vector2(c.x, c.z)

## Jusqu'à `count` places libres autour du palais, toujours les mêmes pour une graine.
func _spots(kind: String, count: int, near: float, far: float, radius: float) -> Array[Vector2]:
	var rng := Rng.create(int(_island.country.seed), "decor:" + kind)
	var out: Array[Vector2] = []
	for i in 400:
		if out.size() >= count:
			break
		var p := _capital() + Vector2.from_angle(rng.next() * TAU) * (near + (far - near) * rng.next())
		if _free(p, radius) and not out.any(func(q): return q.distance_to(p) < radius * 2):
			out.append(p)
	return out

func _scatter(kind: String, count: int, draw: Callable) -> void:
	for p in _spots(kind, count, 12, 70, 1.0):
		draw.call(_put(kind, p))

# --- Objets ----------------------------------------------------------------

func _tint(light: float) -> void:
	for h in _island.house_models:
		for m in h.find_children("*", "MeshInstance3D", true, false):
			for k in m.mesh.get_surface_count():
				var paint: Material = h.get_meta("paint")
				m.set_surface_override_material(k, _darker(paint, light) if light < 1 else paint)
	for m in _island.palace.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("color"):
			m.material_override = Shapes.material(m.get_meta("color").darkened(1 - light))

static var _dark := {}
static func _darker(base: Material, light: float) -> Material:
	if not base is BaseMaterial3D:
		return base
	var key := [base, light]
	if not _dark.has(key):
		var m: BaseMaterial3D = base.duplicate()
		m.albedo_color = base.albedo_color * Color(light, light, light)
		_dark[key] = m
	return _dark[key]

func _towers(done: int, building: int) -> void:
	var spots := _spots("tower", done + building, 28, 120, 8.0)
	for i in spots.size():
		var site := i >= done
		var n := _put("tower.site" if site else "tower", spots[i], 8.0)
		var model := Models.spawn(Models.TOWERS[i % Models.TOWERS.size()], 14.0 if site else 26.0 + i * 4)
		n.add_child(model)
		_island._wall(n, Models.bounds(model))
		if site:
			var crane := Node3D.new()
			crane.position = Vector3(6.5, 0, 0)
			n.add_child(crane)
			Shapes.part(crane, Shapes.box(Vector3(0.7, 24, 0.7)), Vector3(0, 12, 0), Color("d9a441"))
			Shapes.part(crane, Shapes.box(Vector3(16, 0.7, 0.7)), Vector3(-4, 23, 0), Color("d9a441"))
			Shapes.part(crane, Shapes.box(Vector3(0.1, 7, 0.1)), Vector3(-9, 19, 0), Shapes.INK)

func _flags() -> void:
	var palace := _island.palace.position
	for at in [Vector3(-6.6, 8, 2.6), Vector3(6.6, 8, 2.6), Vector3(-6.6, 8, -4.6), Vector3(6.6, 8, -4.6)]:
		_flag(_add("flag", palace + at, false), Color("d9a441"))
	var p: Dictionary = _island.terrain.places().port
	for k in 3:
		_flag(_add("flag", Vector3(p.x + p.dx * (4 + k * 7), 0.5, p.z + p.dz * (4 + k * 7)), false), Color(GUEST_COLORS[k]))

static func _flag(n: Node3D, color: Color) -> void:
	Shapes.part(n, Shapes.cylinder(0.06, 0.06, 5, 8), Vector3(0, 2.5, 0), Shapes.IVORY)
	Shapes.part(n, Shapes.box(Vector3(1.9, 1.1, 0.06)), Vector3(0.95, 4.4, 0), color)

func _boats(count: int) -> void:
	var port: Dictionary = _island.terrain.places().port
	for k in count:
		var n := _add("boat", Vector3.ZERO, false)
		_island._boat(n, port, 27 + (k / 2) * 14, 13 if k % 2 else -13, Color("b9654c"), 1.2)

## Cinq places libres en rang devant le palais, de préférence du côté `side`. Vide si rien ne convient.
func _row(side: int) -> Array:
	var door := _flat(_island.door())
	for dir in [side, -side]:
		for depth in [5.0, 8.0, 11.0, 14.0, 18.0]:
			var row := range(5).map(func(k): return door + Vector2(dir * (3.5 + k * 1.7), depth))
			if row.all(func(p): return _free(p, 0.6)):
				return row
	return []

## Cinq personnes en rang devant le palais : dirigeants étrangers en visite, ou habitants devant un guichet.
func _guests(kind: String, side: int) -> void:
	var row := _row(side)
	if row.is_empty():
		return
	var dir := signf(row[0].x - _island.door().x)
	for k in 5:
		var n := _put(kind, row[k], 0.4)
		n.rotation.y = -PI / 2 * dir if kind == "queue" else PI
		var who := Models.spawn(Models.CHARACTERS[(k * 3 + 1) % Models.CHARACTERS.size()], 1.8)
		n.add_child(who)
		Models.play(who, "idle")
		if kind == "guest":
			var flag := Node3D.new()
			flag.position = Vector3(0.5, 0, 0)
			flag.scale = Vector3.ONE * 0.5
			n.add_child(flag)
			_flag(flag, Color(GUEST_COLORS[k]))
	var sign_node := _add("sign", Vector3(row[0].x, _island.ground(row[0].x, row[0].y) + 3.4, row[0].y), false)
	sign_node.add_child(Shapes.label("Audiences : prenez un ticket" if kind == "guest" else "Guichet unique (fermé)", Vector3.ZERO, 40))

func _lamps(kind_of: Callable) -> void:
	var c := _capital()
	var k := 0
	for z in [14, 22, 30, 38, 46]:
		for x in [-7, 7]:
			var p := c + Vector2(x, z)
			if _free(p, 0.0):
				var kind: String = kind_of.call(k)
				var lit := kind == "lamp"
				var n := _put(kind, p, 0.4)
				if _tier == 0 and k % 3 == 0:
					n.rotation.z = deg_to_rad(14)
				Shapes.part(n, Shapes.cylinder(0.07, 0.1, 4.2, 8), Vector3(0, 2.1, 0), Shapes.INK)
				var bulb := Shapes.part(n, Shapes.sphere(0.32, 12), Vector3(0, 4.3, 0), Color("ffe9a8") if lit else Color("3b4248"))
				if lit:
					bulb.material_override = _glow()
			k += 1

static var _glow_material: StandardMaterial3D
static func _glow() -> StandardMaterial3D:
	if _glow_material == null:
		_glow_material = StandardMaterial3D.new()
		_glow_material.albedo_color = Color("ffe9a8")
		_glow_material.emission_enabled = true
		_glow_material.emission = Color("ffd97a")
		_glow_material.emission_energy_multiplier = 1.6
	return _glow_material

func _planters() -> void:
	var c := _capital()
	for z in [18, 26, 34]:
		for x in [-7, 7]:
			var p := c + Vector2(x, z)
			if _free(p, 0.6):
				var n := _put("planter", p, 0.8)
				Shapes.part(n, Shapes.box(Vector3(1.6, 0.6, 0.8)), Vector3(0, 0.3, 0), Color("b9654c"))
				for k in 3:
					Shapes.part(n, Shapes.sphere(0.32, 10), Vector3(-0.5 + k * 0.5, 0.8, 0), Color(["d9577a", "f2c14e", "e8e0f0"][k]))

## Des planches sur la façade d'une maison sur trois : le magasin a fermé.
func _shops() -> void:
	for i in range(1, _island.house_models.size(), 3):
		var model: Node3D = _island.house_models[i]
		var house := model.get_parent() as Node3D
		var b := Models.bounds(model)
		var n := _add("shop", house.position, false)
		n.rotation.y = house.rotation.y
		for k in 3:
			var plank := Shapes.part(n, Shapes.box(Vector3(b.size.x * 0.6, 0.3, 0.12)), Vector3(0, 0.9 + k * 0.6, b.end.z + 0.08), Color("8a6a48"))
			plank.rotation.z = [0.12, -0.16, 0.07][k]

static func _bin(n: Node3D) -> void:
	Shapes.part(n, Shapes.cylinder(0.45, 0.38, 1.1, 12), Vector3(0, 0.55, 0), Color("4b6357"))
	for k in 4:
		Shapes.part(n, Shapes.sphere(0.3, 8), [Vector3(0, 1.25, 0), Vector3(0.25, 1.15, 0.1), Vector3(0.7, 0.25, 0.2), Vector3(-0.6, 0.25, 0.4)][k], Color("2f3438"))

static func _pothole(n: Node3D) -> void:
	var hole := Shapes.part(n, Shapes.cylinder(0.9, 0.7, 0.08, 9), Vector3(0, 0.05, 0), Color("3a3430"))
	hole.scale = Vector3(1.2, 1, 0.8)

## Fissures en zigzag sur la façade du palais.
func _cracks() -> void:
	var palace := _island.palace.position
	for c in [Vector3(-4.6, 6.6, 3.06), Vector3(2.6, 6.2, 3.06), Vector3(5.4, 4.6, 3.06)]:
		var n := _add("crack", palace + c, false)
		for k in 4:
			var bit := Shapes.part(n, Shapes.box(Vector3(0.14, 1.0, 0.05)), Vector3(0.18 * (k % 2), -k * 0.85, 0), Color("2b2622"))
			bit.rotation.z = 0.5 if k % 2 else -0.5

func _statue() -> void:
	for p in _spots("statue", 1, 12, 34, 2.5):
		var n := _put("statue", p, 2.5)
		Shapes.part(n, Shapes.box(Vector3(2, 1.4, 2)), Vector3(0, 0.7, 0), Color("a9a391"))
		var fallen := Node3D.new()
		fallen.position = Vector3(2.4, 0.5, 0)
		fallen.rotation.z = deg_to_rad(-82)
		n.add_child(fallen)
		Shapes.part(fallen, Shapes.capsule(0.5, 2.4), Vector3(0, 0, 0), Color("8f9a7c"))
		Shapes.part(fallen, Shapes.sphere(0.45, 12), Vector3(0, 1.7, 0), Color("8f9a7c"))
		n.add_child(Shapes.label("Statue provisoirement couchée", Vector3(0, 3, 0), 36))

func _goat_spot() -> Array:
	var door := _flat(_island.door())
	for offset in [Vector2(5.5, 1.5), Vector2(-5.5, 1.5), Vector2(6, 6), Vector2(-6, 6), Vector2(6, 11), Vector2(-6, 11), Vector2(12, 8), Vector2(-12, 8), Vector2(12, 0), Vector2(-12, 0), Vector2(14, -6), Vector2(-14, -6), Vector2(0, -14)]:
		if _free(door + offset, 0.5) and (door + offset).distance_to(_flat(_island.season_start())) >= 9.0:
			return [door + offset]
	return []

## La chèvre, en poste près de la porte.
func _goat() -> void:
	for p in _goat_spot():
		var n := _put("goat", p, 1.0)
		n.rotation.y = 0.7 * signf(_island.door().x - p.x)
		n.scale = Vector3.ONE * 1.4
		var fur := Color("efe9dc")
		Shapes.part(n, Shapes.box(Vector3(0.6, 0.65, 1.2)), Vector3(0, 0.95, 0), fur)
		Shapes.part(n, Shapes.box(Vector3(0.36, 0.42, 0.6)), Vector3(0, 1.5, 0.75), fur)
		Shapes.part(n, Shapes.box(Vector3(0.12, 0.3, 0.1)), Vector3(0, 1.2, 0.95), Color("cfc6b2"))
		Shapes.part(n, Shapes.box(Vector3(0.64, 0.2, 0.5)), Vector3(0, 1.1, 0.2), Style.FORCE)   # écharpe ministérielle
		for k in 4:
			Shapes.part(n, Shapes.box(Vector3(0.14, 0.65, 0.14)), Vector3(0.2 if k % 2 else -0.2, 0.32, 0.45 if k < 2 else -0.45), fur)
		for side in [-1, 1]:
			var horn := Shapes.part(n, Shapes.cylinder(0.02, 0.06, 0.4, 6), Vector3(side * 0.12, 1.85, 0.6), Color("6b5d4a"))
			horn.rotation.x = -0.5
		n.add_child(Shapes.label("Ministre par intérim", Vector3(0, 2.7, 0), 36))
