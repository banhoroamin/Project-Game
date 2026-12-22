## L'île affichée : sol, mer, ciel, arbres, maisons, palais et un bâtiment par mesure.
## Lit le moteur (Terrain, Field) sans jamais le modifier.
class_name Island
extends Node3D

const PALETTES := {
	"froid": {"land": ["86a077", "95aa84", "a9b59a", "c6cfc6", "e4eae8", "f7fafa"], "tree": "355f4c", "roof": "8c4a45"},
	"oceanique": {"land": ["76a552", "82ae58", "95b364", "a89e68", "9c8259", "e6e1d4"], "tree": "41752f", "roof": "56697a"},
	"mediterraneen": {"land": ["9dac5c", "abb063", "bfb169", "bd9a5f", "a67c50", "e6e1d4"], "tree": "5a7a35", "roof": "c0623f"},
	"subtropical": {"land": ["76ad4e", "88b557", "a3b85f", "b5a162", "9c7c50", "e6e1d4"], "tree": "3f7d3a", "roof": "c0623f"},
	"aride": {"land": ["d3b271", "cfa765", "c69656", "b7824b", "a36f42", "8f5a3a"], "tree": "75884a", "roof": "cfae7a"},
	"tropical": {"land": ["5da646", "6db04c", "86b455", "9da75a", "917d4e", "7a6645"], "tree": "2f8038", "roof": "c96a3b"},
}
const GRAFFITI := ["Liberté", "Ils mentent", "Le portrait est de travers", "Où est passé le budget ?", "Même le pigeon a voté contre"]

var country: Dictionary
var terrain: Terrain
## Bâtiment de chaque mesure : { node, spot (position), stand (où se tenir pour l'inaugurer, accessible à pied), label }.
var sites := {}
var graffiti: Array[Label3D] = []
## Pièces que le décor repeint ou penche selon le palier.
var house_models: Array[Node3D] = []
var palace: Node3D
var crown: Node3D
var decor: Decor
var trophies: Trophies
var ways: Ways
var meadow: Meadow
var _palette: Dictionary

func build(c: Dictionary, t: Terrain) -> void:
	country = c
	terrain = t
	_palette = PALETTES[c.climate]
	ways = Ways.new(t)
	add_child(Daylight.environment())
	add_child(Daylight.sun())
	add_child(Clouds.new())
	_sea()
	_ground()
	_trees()
	_houses()
	_palace()
	_port()
	_sites()
	decor = Decor.new()
	add_child(decor)
	decor.setup(self)
	trophies = Trophies.new()
	add_child(trophies)
	trophies.setup(self)
	decor.reserve(trophies.reserved())
	meadow = Meadow.new()
	add_child(meadow)
	meadow.setup(self, ways)

func palette() -> Dictionary:
	return _palette

## Décor du palier, de 0 (ruine) à 6 (superpuissance).
func show_tier(i: int) -> void:
	decor.show_tier(i)

## Fontaine et statues payées par la caisse noire.
func show_goods(bought: Array) -> void:
	trophies.show_goods(bought)

## Hauteur du sol en mètres (négative : mer).
func ground(x: float, z: float) -> float:
	return terrain.height(x, z)

func point(p: Dictionary) -> Vector3:
	return Vector3(p.x, maxf(0, ground(p.x, p.z)), p.z)

## Devant la porte du palais, sur l'esplanade.
func door() -> Vector3:
	return point(terrain.places().capital) + Vector3(0, 0, 7)

## Où le dirigeant commence sa saison, sur la terre ferme près de la porte.
func season_start() -> Vector3:
	var p := terrain.season_start()
	return Vector3(p.x, maxf(0, ground(p.x, p.y)), p.y)

func _sea() -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(4000, 4000)
	plane.subdivide_width = 240
	plane.subdivide_depth = 240
	water.mesh = plane
	var n := terrain.n
	var relief := Image.create_empty(n, n, false, Image.FORMAT_RH)
	for j in n:
		for i in n:
			relief.set_pixel(i, j, Color(terrain.heights[j * n + i], 0, 0))
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://world/water.gdshader")
	wm.set_shader_parameter("relief", ImageTexture.create_from_image(relief))
	wm.set_shader_parameter("grain", Grain.texture())
	wm.set_shader_parameter("half_size", terrain.half)
	wm.set_shader_parameter("sky", Daylight.HORIZON)
	water.material_override = wm
	water.position.y = 0.05
	add_child(water)

## Le sol en un seul maillage lissé ; le shader ajoute sable, roche, chemins et pavés.
func _ground() -> void:
	var n := terrain.n
	var cell := 2.0 * terrain.half / (n - 1)
	var heights := terrain.heights
	var levels := terrain.levels
	var land: Array = _palette.land
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for j in n:
		for i in n:
			var k := j * n + i
			vertices.append(Vector3(-terrain.half + i * cell, heights[k], -terrain.half + j * cell))
			var dx := heights[j * n + mini(i + 1, n - 1)] - heights[j * n + maxi(i - 1, 0)]
			var dz := heights[mini(j + 1, n - 1) * n + i] - heights[maxi(j - 1, 0) * n + i]
			normals.append(Vector3(-dx, 2 * cell, -dz).normalized())
			colors.append(Color(land[maxi(levels[k], 0)]).srgb_to_linear())
			if i < n - 1 and j < n - 1:
				indices.append_array([k, k + 1, k + n + 1, k, k + n + 1, k + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/ground.gdshader")
	mat.set_shader_parameter("ways", ImageTexture.create_from_image(ways.image))
	mat.set_shader_parameter("grain", Grain.texture())
	mat.set_shader_parameter("half_size", terrain.half)
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	add_child(inst)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)

func _trees() -> void:
	var kinds: Array = Models.PALMS if country.climate in ["tropical", "subtropical"] else Models.LEAFY
	var groups := {}
	var k := 0
	for t in terrain.trees():
		if ways.worn(t[0], t[1]) > 0.3:   # pas d'arbre au milieu d'un chemin
			continue
		var s: float = t[2]
		var path: String = kinds[k % kinds.size()]
		k += 1
		var m := Models.mesh(path)
		var grow := 5.5 * s / maxf(m.get_aabb().size.y, 0.01)
		var turn := Basis(Vector3.UP, fposmod(t[0] * 1.7 + t[1], TAU)).scaled(Vector3.ONE * grow)
		if not groups.has(path):
			groups[path] = [] as Array[Transform3D]
		groups[path].append(Transform3D(turn, Vector3(t[0], ground(t[0], t[1]) - 0.1, t[1])))
	for path in groups:
		many(_tree_mesh(path), null, groups[path])

## L'arbre `path` aux couleurs du climat : feuillage qui bouge au vent, écorce brune.
func _tree_mesh(path: String) -> Mesh:
	var mesh: Mesh = Models.mesh(path).duplicate()
	for k in mesh.get_surface_count():
		if mesh.surface_get_material(k).resource_name == "leafsGreen":
			mesh.surface_set_material(k, Meadow.foliage(Color(_palette.tree), 0.03, mesh.get_aabb().end.y))
		else:
			mesh.surface_set_material(k, Shapes.material(Color("80603f")))
	return mesh

## Des centaines d'exemplaires d'un même maillage ; `mat` null garde les matières du maillage.
func many(mesh: Mesh, mat: Material, transforms: Array[Transform3D]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for k in transforms.size():
		mm.set_instance_transform(k, transforms[k])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	add_child(inst)
	return inst

func _houses() -> void:
	var paints: Array[Material] = []
	var k := 0
	for h in terrain.houses():
		var s: float = h[3]
		var house := Node3D.new()
		house.position = Vector3(h[0], ground(h[0], h[1]) - 0.15, h[1])
		house.rotation.y = h[2]
		add_child(house)
		var model := Models.spawn(Models.HOUSES[k % Models.HOUSES.size()])
		var size := Models.bounds(model).size
		model.scale = Vector3.ONE * (s * 1.3 / maxf(size.x, size.z))
		house.add_child(model)
		house_models.append(model)
		var pieces := model.find_children("*", "MeshInstance3D", true, false)
		if paints.is_empty():
			paints = Facades.materials(pieces[0].mesh.surface_get_material(0), Color(_palette.roof), Color(_palette.tree))
		model.set_meta("paint", paints[(k * 7 + k / 3) % paints.size()])
		for m in pieces:
			m.set_surface_override_material(0, model.get_meta("paint"))
		var box := Models.bounds(model)
		var tall := box.size.y
		_wall(house, box)
		if k % 4 == 0:
			var tag := Label3D.new()
			tag.text = GRAFFITI[(k / 4) % GRAFFITI.size()]
			tag.font_size = 44
			tag.pixel_size = 0.008
			tag.modulate = Color("a8321c")
			tag.outline_size = 0
			tag.position = Vector3(0, tall * 0.35, box.end.z + 0.05)
			tag.visible = false
			house.add_child(tag)
			graffiti.append(tag)
		k += 1

## Un mur invisible autour d'un modèle : on ne traverse pas les maisons.
func _wall(parent: Node3D, box: AABB) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = box.size * Vector3(0.9, 1, 0.9)
	shape.shape = b
	shape.position = box.get_center()
	body.add_child(shape)
	parent.add_child(body)

## En dictature, la colère cachée s'écrit sur les murs : `share` de 0 à 1.
func show_graffiti(share: float) -> void:
	for i in graffiti.size():
		graffiti[i].visible = i < roundi(share * graffiti.size())

func _palace() -> void:
	var c := point(terrain.places().capital)
	palace = Node3D.new()
	palace.position = c - Vector3(0, 0.1, 0)
	add_child(palace)
	Shapes.solid(palace, Vector3(17, 1.2, 13), Vector3(0, 0.6, 0), Color("e6dcc4"))
	Shapes.solid(palace, Vector3(14, 6, 8), Vector3(0, 4.2, -1), Shapes.IVORY)
	Shapes.part(palace, Shapes.box(Vector3(14.6, 0.8, 8.6)), Vector3(0, 7.6, -1), Color("e6dcc4"))
	Shapes.part(palace, Shapes.cylinder(3.0, 3.3, 2.4, 28), Vector3(0, 9.2, -1), Shapes.IVORY)
	crown = Node3D.new()   # dôme et drapeau, qui penchent ensemble dans un pays en ruine
	crown.position = Vector3(0, 9.6, -1)
	palace.add_child(crown)
	var gold: bool = country.institutions.angerHidden
	var dome := Shapes.part(crown, Shapes.sphere(3.0, 24), Vector3(0, 0.8, 0), Color("c9a13f") if gold else Color("5f8f94"))
	dome.scale = Vector3(1, 0.85, 1)
	var trim := Color("d8c8a4")
	# Six colonnes rondes, trois de chaque côté : la porte reste dégagée.
	for x in [-6.4, -4.3, -2.2, 2.2, 4.3, 6.4]:
		_column(palace, Vector3(x, 1.2, 4.6), 5.3, 0.3)
	Shapes.part(palace, Shapes.box(Vector3(14.6, 0.8, 2.6)), Vector3(0, 6.9, 4.0), trim)
	Shapes.part(palace, Shapes.prism(Vector3(8.6, 1.9, 2.2)), Vector3(0, 8.25, 4.0), Shapes.IVORY)
	Shapes.part(palace, Shapes.cylinder(0.55, 0.55, 0.12, 20), Vector3(0, 8.0, 5.12), Color("d9a441")).rotation.x = PI / 2
	Shapes.part(palace, Shapes.box(Vector3(2.7, 4.0, 0.12)), Vector3(0, 3.2, 3.04), trim)
	for side in [-1, 1]:
		Shapes.part(palace, Shapes.box(Vector3(1.05, 3.5, 0.12)), Vector3(side * 0.55, 2.95, 3.1), Color("7a4427"))
		for y in [2.1, 3.7]:
			Shapes.part(palace, Shapes.box(Vector3(0.7, 1.2, 0.06)), Vector3(side * 0.55, y, 3.17), Color("8f5534"))
		Shapes.part(palace, Shapes.sphere(0.08, 8), Vector3(side * 0.14, 2.8, 3.22), Color("d9a441"))
		for x in [3.25, 5.35]:
			_window(palace, Vector3(side * x, 3.9, 3.02), 0.0)
		for z in [-3.4, -1.0, 1.4]:
			_window(palace, Vector3(side * 7.02, 3.9, z), side * PI / 2)
	for x in [-5.0, -2.5, 0.0, 2.5, 5.0]:
		_window(palace, Vector3(x, 3.9, -5.02), PI)
	for i in 12:   # petites colonnes autour du tambour, sous le dôme
		var a := i * TAU / 12
		Shapes.part(palace, Shapes.cylinder(0.16, 0.16, 2.0, 8), Vector3(cos(a) * 3.2, 9.1, -1 + sin(a) * 3.2), trim)
	Shapes.part(palace, Shapes.cylinder(3.45, 3.45, 0.25, 28), Vector3(0, 10.2, -1), trim)
	Shapes.part(crown, Shapes.cylinder(0.06, 0.06, 4.5, 8), Vector3(0, 4.9, 0), Shapes.IVORY)
	Shapes.part(crown, Shapes.box(Vector3(2.2, 1.3, 0.06)), Vector3(1.1, 6.3, 0), Color("d9a441"))
	for side in [-1, 1]:
		Shapes.part(palace, Shapes.box(Vector3(5, 0.4, 3)), Vector3(side * 4.5, 0.9, 8.2), Color("d3c29c"))
	Shapes.merge(palace, crown)
	add_child(Shapes.label(String(country.capital), c + Vector3(0, 19, -1), 72))

## Une colonne ronde avec sa base et son chapiteau ; `foot` est le bas du fût.
func _column(parent: Node3D, foot: Vector3, tall: float, radius: float) -> void:
	Shapes.part(parent, Shapes.cylinder(radius * 0.86, radius, tall, 16), foot + Vector3(0, tall / 2, 0), Shapes.IVORY)
	for y in [0.12, tall - 0.12]:
		Shapes.part(parent, Shapes.box(Vector3(radius * 2.7, 0.24, radius * 2.7)), foot + Vector3(0, y, 0), Color("d8c8a4"))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var round_shape := CylinderShape3D.new()
	round_shape.radius = radius
	round_shape.height = tall
	shape.shape = round_shape
	shape.position = foot + Vector3(0, tall / 2, 0)
	body.add_child(shape)
	parent.add_child(body)

func _window(parent: Node3D, at: Vector3, turn: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = turn
	parent.add_child(n)
	Shapes.part(n, Shapes.box(Vector3(1.3, 2.5, 0.1)), Vector3.ZERO, Color("d8c8a4"))
	Shapes.part(n, Shapes.box(Vector3(1.0, 2.2, 0.1)), Vector3(0, 0, 0.03), Color("41667c"))
	Shapes.part(n, Shapes.box(Vector3(0.08, 2.2, 0.1)), Vector3(0, 0, 0.06), Shapes.IVORY)
	Shapes.part(n, Shapes.box(Vector3(1.0, 0.08, 0.1)), Vector3(0, 0.35, 0.06), Shapes.IVORY)
	Shapes.part(n, Shapes.box(Vector3(1.6, 0.16, 0.3)), Vector3(0, -1.3, 0.08), Shapes.IVORY)

func _port() -> void:
	var p: Dictionary = terrain.places().port
	var pier := Node3D.new()
	pier.position = Vector3(p.x, 0.35, p.z)
	pier.rotation.y = atan2(p.dx, p.dz)
	add_child(pier)
	Shapes.solid(pier, Vector3(3.2, 0.5, 26), Vector3(0, 0, 9), Color("c9b48c"))
	for i in 6:
		Shapes.part(pier, Shapes.cylinder(0.2, 0.2, 3.0, 8), Vector3(1.7 * (1 if i % 2 else -1), -1.2, 1 + i * 4), Color("7a5a3c"))

## Un bateau amarré au large de `p` (port ou base), décalé de `along` et `across` mètres.
func _boat(parent: Node3D, p: Dictionary, along: float, across: float, hull: Color, size := 1.0) -> Node3D:
	var boat := Node3D.new()
	boat.position = Vector3(p.x + p.dx * along - p.dz * across, 0.1, p.z + p.dz * along + p.dx * across)
	boat.rotation.y = atan2(p.dx, p.dz)
	parent.add_child(boat)
	# Coque grise : bateau de la base navale ; sinon un bateau de pêche ou de croisière.
	var navy := hull.s < 0.25
	var path: String = Models.BOATS[3] if navy else Models.BOATS[int(absf(along * 7 + across)) % 3]
	var model := Models.spawn(path)
	var b := Models.bounds(model)
	model.scale = Vector3.ONE * (9.0 * size / maxf(b.size.z, 0.01))
	model.position.y = -0.4
	boat.add_child(model)
	return boat

func _site(id: String, spot: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = spot
	add_child(node)
	var tag := Shapes.label("", spot + Vector3(0, 16, 0), 56)
	tag.modulate = Color.WHITE
	tag.outline_modulate = Shapes.SITE
	tag.visible = false
	add_child(tag)
	node.visible = false
	sites[id] = {"node": node, "spot": spot, "label": tag}
	return node

func _sites() -> void:
	var places := terrain.places()
	var c := point(places.capital)
	var at := func(offset: Vector3) -> Vector3: return Vector3(c.x + offset.x, maxf(0, ground(c.x + offset.x, c.z + offset.z)), c.z + offset.z)
	var n := _site("justice", at.call(Vector3(-26, 0, 6)))
	Shapes.solid(n, Vector3(10, 5, 8), Vector3(0, 2.5, 0), Color("e6dcc4"))
	Shapes.part(n, Shapes.prism(Vector3(11, 2.4, 9)), Vector3(0, 6.2, 0), Color("c9b48c"))
	for i in 4:
		Shapes.part(n, Shapes.cylinder(0.3, 0.3, 4.6, 10), Vector3(-3 + i * 2, 2.3, 4.3), Shapes.IVORY)
	n = _site("debat", at.call(Vector3(26, 0, 16)))
	Shapes.part(n, Shapes.cylinder(0, 6, 5, 12), Vector3(0, 2.5, 0), Color("d9a441"))
	Shapes.part(n, Shapes.cylinder(0.12, 0.12, 7, 8), Vector3(0, 3.5, 0), Shapes.IVORY)
	n = _site("impots", at.call(Vector3(28, 0, -6)))
	Shapes.solid(n, Vector3(8, 7, 7), Vector3(0, 3.5, 0), Color("dfe6e1"))
	Shapes.part(n, Shapes.box(Vector3(4, 1, 0.1)), Vector3(0, 5.5, 3.6), Color("27384d"))
	n = _site("elections", at.call(Vector3(-9, 0, 26)))
	for i in 3:
		Shapes.part(n, Shapes.box(Vector3(2.4, 3.2, 0.15)), Vector3(-3 + i * 3, 2.2, 0), [Color("b9654c"), Color("4b7f63"), Color("34506b")][i])
	n = _site("regions", point(places.town))
	Shapes.solid(n, Vector3(9, 4.2, 6), Vector3(0, 2.1, 0), Shapes.IVORY)
	Shapes.part(n, Shapes.cylinder(1.3, 1.3, 4, 12), Vector3(0, 6, 0), Shapes.IVORY)
	Shapes.part(n, Shapes.box(Vector3(1.8, 1.1, 0.05)), Vector3(0.9, 9.5, 0), Color("d9a441"))
	n = _site("usines", point(places.works))
	Shapes.solid(n, Vector3(18, 5, 11), Vector3(0, 2.5, 0), Color("d8c9a3"))
	for i in 4:
		Shapes.part(n, Shapes.prism(Vector3(4.4, 2.2, 11)), Vector3(-6.6 + i * 4.4, 6.1, 0), Color("9fb0b8"))
	Shapes.part(n, Shapes.cylinder(0.7, 0.9, 13, 12), Vector3(7, 6.5, -4), Color("c9573f"))
	n = _site("centrale", point(places.plant))
	Shapes.solid(n, Vector3(13, 5, 9), Vector3(1, 2.5, 5), Shapes.IVORY)
	for side in [-5, 5]:
		Shapes.part(n, Shapes.cylinder(3.2, 4.8, 13, 24), Vector3(side, 6.5, -4), Color("d9d4c7"))
	var navy: Dictionary = places.navy
	n = _site("eoliennes", point(navy))
	for t in places.turbines:
		var tower := Node3D.new()
		tower.position = Vector3(t.x, 0, t.z) - n.position
		n.add_child(tower)
		Shapes.part(tower, Shapes.cylinder(2.0, 2.4, 1.4, 16), Vector3(0, 0.3, 0), Color("d9a441"))
		Shapes.part(tower, Shapes.cylinder(0.35, 0.65, 24, 14), Vector3(0, 12, 0), Shapes.IVORY)
		var rotor := Node3D.new()
		rotor.name = "Rotor"
		rotor.position = Vector3(0, 24.3, 1.5)
		tower.add_child(rotor)
		for b in 3:
			var blade := Node3D.new()
			blade.rotation.z = b * TAU / 3
			rotor.add_child(blade)
			Shapes.part(blade, Shapes.box(Vector3(0.6, 10, 0.2)), Vector3(0, 5, 0), Shapes.IVORY)
	n = _site("base", Vector3.ZERO)
	n.position = Vector3.ZERO
	sites.base.spot = point(navy)
	_boat(n, navy, 14, 4, Color("71848e"), 1.3)
	_boat(n, navy, 16, -6, Color("71848e"), 1.3)
	var port: Dictionary = places.port
	sites.base.label.position = point(navy) + Vector3(0, 16, 0)
	for pair in [["puces", 18, 6, Color("34506b")], ["achats", 22, -7, Color("b9654c")], ["tournee", 34, 2, Shapes.IVORY]]:
		n = _site(pair[0], Vector3.ZERO)
		sites[pair[0]].spot = point(port)
		sites[pair[0]].label.position = point(port) + Vector3(0, 14, 0)
		_boat(n, port, pair[1], pair[2], pair[3], 0.8 if pair[0] == "tournee" else 1.0)

## Où se tenir pour inaugurer `id` : le point accessible à pied le plus proche du bâtiment.
func stand_of(id: String) -> Vector3:
	var spot: Vector3 = sites[id].spot
	var r := terrain.reachable_spot(spot.x, spot.z)
	return Vector3(r.x, maxf(0, ground(r.x, r.y)), r.y)

## Montre chaque bâtiment selon l'état de la partie : rien, chantier (repeint), ou terminé.
func show_progress(state: Dictionary, names: Dictionary) -> void:
	var pieces := Field.pieces(state)
	for id in sites:
		var piece: Dictionary = pieces.get(id, {"stage": "hidden"})
		var site: Dictionary = sites[id]
		var node: Node3D = site.node
		node.visible = piece.stage != "hidden"
		var building: bool = piece.stage == "site" and id != "elections"
		Shapes.paint(node, building)
		node.scale = Vector3(1, 0.35 + 0.65 * piece.progress, 1) if building else Vector3.ONE
		var label: Label3D = site.label
		label.visible = building or Field.can_inaugurate(state, id)
		label.text = ("%s : à inaugurer" % names.get(id, id)) if Field.can_inaugurate(state, id) else ("%s : travaux %d %%" % [names.get(id, id), roundi(piece.progress * 100)])

func _process(delta: float) -> void:
	if sites.has("eoliennes") and sites.eoliennes.node.visible:
		for tower in sites.eoliennes.node.get_children():
			tower.get_node("Rotor").rotation.z += delta * 1.4
