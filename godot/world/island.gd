## L'île affichée : sol, mer, ciel, arbres, maisons, palais et un bâtiment par mesure.
## Lit le moteur (Terrain, Field) sans jamais le modifier.
class_name Island
extends Node3D

const PALETTES := {
	"froid": {"land": ["a3b59c", "b9c5ae", "ccd3c4", "dfe4dd", "eef1ee", "fbfcfb"], "tree": "3f6656", "roof": "8c4a45"},
	"oceanique": {"land": ["96ba7d", "abc68a", "c3d09a", "cfc08a", "b89a6d", "f3efe4"], "tree": "4c7a50", "roof": "5d6f7d"},
	"mediterraneen": {"land": ["b9c18a", "cfca92", "dfcb8f", "d6b078", "bf9163", "f3efe4"], "tree": "5f8156", "roof": "b9654c"},
	"subtropical": {"land": ["98bf7c", "b1ca88", "cbd193", "d2bd80", "b89464", "f3efe4"], "tree": "4a8052", "roof": "b9654c"},
	"aride": {"land": ["e3cf9c", "dfc28a", "d6b078", "cb9c68", "b98458", "a8714c"], "tree": "7d9460", "roof": "d9c7a0"},
	"tropical": {"land": ["7fb578", "93c07a", "aac97f", "bcc07b", "a89463", "8f7a56"], "tree": "2f7a4c", "roof": "c4774a"},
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
var _palette: Dictionary

func build(c: Dictionary, t: Terrain) -> void:
	country = c
	terrain = t
	_palette = PALETTES[c.climate]
	_environment()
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

func _environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("4f8fbf")
	mat.sky_horizon_color = Color("d4e5ea")
	mat.ground_horizon_color = Color("d4e5ea")
	mat.ground_bottom_color = Color("2f5560")
	mat.sun_angle_max = 20
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.fog_enabled = true
	env.fog_light_color = Color("d4e5ea")
	env.fog_density = 0.00018
	env.fog_sky_affect = 0.3
	# Le rendu du navigateur (Compatibility) éclaire beaucoup plus fort : sans ce
	# réglage, l'île y paraît presque blanche.
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		env.glow_enabled = false
		env.ambient_light_energy = 0.3
		env.tonemap_exposure = 0.75
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("fff0d4")
	sun.light_energy = 0.75 if compat else 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 300
	add_child(sun)
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3000, 3000)
	plane.subdivide_width = 240
	plane.subdivide_depth = 240
	water.mesh = plane
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://world/water.gdshader")
	water.material_override = wm
	water.position.y = 0.05
	add_child(water)

func _ground() -> void:
	var n := terrain.n
	var cell := 2.0 * terrain.half / (n - 1)
	var heights := terrain.heights
	var levels := terrain.levels
	var land: Array = _palette.land
	var vertex := func(i: int, j: int) -> Vector3: return Vector3(-terrain.half + i * cell, heights[j * n + i], -terrain.half + j * cell)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n - 1:
		for i in n - 1:
			var a: Vector3 = vertex.call(i, j)
			var b: Vector3 = vertex.call(i + 1, j)
			var c: Vector3 = vertex.call(i + 1, j + 1)
			var d: Vector3 = vertex.call(i, j + 1)
			var level := maxi(maxi(levels[j * n + i], levels[j * n + i + 1]), maxi(levels[(j + 1) * n + i], levels[(j + 1) * n + i + 1]))
			var low := minf(minf(a.y, b.y), minf(c.y, d.y))
			var color: Color
			if level < 0 or low < 0.2:
				color = Color("e3d4a6").lerp(Color("3f7383"), clampf(-low / 10.0, 0, 1))
			elif level == 0 and low < 0.7:
				color = Color("e8d9a8")
			else:
				color = Color(land[level])
			color = color.darkened(fposmod(sin(i * 12.9898 + j * 78.233) * 43758.5453, 1.0) * 0.05)
			_triangle(st, a, b, c, color)
			_triangle(st, a, c, d, color)
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	add_child(inst)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.y < 0:
		normal = -normal
	for v in [a, b, c]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(v)

func _trees() -> void:
	var kinds: Array = Models.PALMS if country.climate in ["tropical", "subtropical"] else Models.LEAFY
	var groups := {}
	var k := 0
	for t in terrain.trees():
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
		_many(Models.mesh(path), null, groups[path])

## Des centaines d'exemplaires d'un même maillage ; `color` null garde les couleurs du modèle.
func _many(mesh: Mesh, color: Variant, transforms: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for k in transforms.size():
		mm.set_instance_transform(k, transforms[k])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	if color != null:
		inst.material_override = Shapes.material(color)
	add_child(inst)

func _houses() -> void:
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
	for i in 7:
		Shapes.solid(palace, Vector3(0.5, 5.4, 0.5), Vector3(-6 + i * 2, 3.9, 3.6), Shapes.IVORY)
	Shapes.part(palace, Shapes.box(Vector3(2.0, 3.4, 0.1)), Vector3(0, 2.9, 3.05), Color("4a3426"))
	Shapes.part(crown, Shapes.cylinder(0.06, 0.06, 4.5, 8), Vector3(0, 4.9, 0), Shapes.IVORY)
	Shapes.part(crown, Shapes.box(Vector3(2.2, 1.3, 0.06)), Vector3(1.1, 6.3, 0), Color("d9a441"))
	for side in [-1, 1]:
		Shapes.part(palace, Shapes.box(Vector3(5, 0.4, 3)), Vector3(side * 4.5, 0.9, 8.2), Color("d3c29c"))
	add_child(Shapes.label(String(country.capital), c + Vector3(0, 19, -1), 72))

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
