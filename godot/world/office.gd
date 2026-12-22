## Le bureau du palais, décor du Conseil des ministres. Construit loin au-dessus de l'île.
class_name Office
extends Node3D

const SPOT := Vector3(0, 400, 0)

const GOLD := Color("d9a441")

var camera: Camera3D
var _desk: Node3D
var _chair: Node3D
var _portrait: Node3D
var _extras: Node3D   # ce que la caisse noire a ajouté

func _init() -> void:
	position = SPOT
	var wall := Color("dfd3b4")
	var panel := Color("44604f")
	var trim := Color("f1e8d2")
	var parquet := Shapes.part(self, Shapes.box(Vector3(14, 0.4, 12)), Vector3(0, -0.2, 0), Color("6e4a34"))
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://world/wood.gdshader")
	parquet.material_override = wood
	Shapes.part(self, Shapes.box(Vector3(6.6, 0.02, 4.6)), Vector3(0, 0.01, -1), Color("c9a13f"))
	Shapes.part(self, Shapes.box(Vector3(6.2, 0.03, 4.2)), Vector3(0, 0.015, -1), Color("8c2f3a"))
	Shapes.part(self, Shapes.box(Vector3(5.6, 0.032, 3.6)), Vector3(0, 0.02, -1), Color("a23c46"))
	Shapes.part(self, Shapes.box(Vector3(14, 0.3, 12)), Vector3(0, 5.15, 0), trim)
	# Trois murs : soubassement vert, papier clair au-dessus, moulures entre les deux.
	for side in [[Vector3(0, 0, -6), 0.0, 14.0], [Vector3(-7, 0, 0), PI / 2, 12.0], [Vector3(7, 0, 0), -PI / 2, 12.0]]:
		var n := Node3D.new()
		n.position = side[0]
		n.rotation.y = side[1]
		add_child(n)
		var wide: float = side[2]
		Shapes.part(n, Shapes.box(Vector3(wide, 5, 0.4)), Vector3(0, 2.5, 0), wall)
		Shapes.part(n, Shapes.box(Vector3(wide, 1.3, 0.06)), Vector3(0, 0.65, 0.21), panel)
		Shapes.part(n, Shapes.box(Vector3(wide, 0.1, 0.12)), Vector3(0, 1.33, 0.22), trim)
		Shapes.part(n, Shapes.box(Vector3(wide, 0.2, 0.1)), Vector3(0, 0.1, 0.23), trim)
		Shapes.part(n, Shapes.box(Vector3(wide, 0.22, 0.2)), Vector3(0, 4.9, 0.25), trim)
		for k in int(wide / 1.5):
			Shapes.part(n, Shapes.box(Vector3(1.05, 0.75, 0.03)), Vector3((k - (int(wide / 1.5) - 1) / 2.0) * 1.5, 0.75, 0.245), panel.lightened(0.1))
	_view(Vector3(-2.5, 3.0, -5.76))
	_desk = _furniture("desk", Vector3(0, 0, -2.2), 3.6, 0.0)
	var top := Models.bounds(_desk).end.y
	for i in 4:
		Shapes.part(self, Shapes.box(Vector3(0.6, 0.06 + i * 0.03, 0.8)), Vector3(-1 + i * 0.45, top + 0.03 + i * 0.015, -2.2), Shapes.IVORY)
	_chair = _furniture("chair", Vector3(0, 0, -3.5), 0.0, 1.5)
	_furniture("bookcase", Vector3(-6.75, 0, 1.5), 3.0, 0.0).rotation.y = PI / 2
	_furniture("lamp", Vector3(-6.0, 0, -1.0), 0.0, 2.6)
	for m in _desk.find_children("*", "MeshInstance3D", true, false):
		for k in m.mesh.get_surface_count():
			var skin: BaseMaterial3D = m.mesh.surface_get_material(k).duplicate()
			skin.albedo_color = Color("7a4a2c") if skin.resource_name == "wood" else GOLD
			skin.roughness = 0.45
			m.set_surface_override_material(k, skin)
	_portrait = _frame(self, Vector3(3.4, 2.95, -5.72), "Vous,\nen plus grand")
	_extras = Node3D.new()
	add_child(_extras)
	Shapes.part(self, Shapes.cylinder(0.05, 0.05, 3.2, 8), Vector3(-5.8, 1.6, -5), Color("d9a441"))
	Shapes.part(self, Shapes.box(Vector3(1.4, 0.9, 0.04)), Vector3(-5.1, 2.7, -5), Color("ab1560"))
	_furniture("plant", Vector3(5.8, 0, 4.5), 0.0, 2.0)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.6, 4.2, 1.6)
	lamp.omni_range = 16
	lamp.light_energy = 2.2
	lamp.omni_attenuation = 0.7
	lamp.light_color = Color("ffe6c0")
	lamp.shadow_enabled = true
	add_child(lamp)
	var day := OmniLight3D.new()   # la clarté qui entre par la fenêtre
	day.position = Vector3(-2.5, 2.9, -4.9)
	day.omni_range = 7
	day.light_energy = 0.7
	day.light_color = Color("d6ecff")
	add_child(day)
	camera = Camera3D.new()
	camera.fov = 55
	add_child(camera)
	camera.position = Vector3(-3.2, 2.6, 4.5)
	aside(false)

## Tourne la caméra quand un panneau couvre la droite de l'écran, pour garder le bureau en vue.
func aside(on: bool) -> void:
	camera.rotation_degrees = Vector3(-12, -44 if on else -22, 0)

## La fenêtre : la mer et les collines derrière des carreaux et des rideaux.
func _view(at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var trim := Color("f1e8d2")
	for band in [[Vector3(5, 1.9, 0.02), Vector3(0, 0.45, 0), "a9d6ee"], [Vector3(5, 0.5, 0.02), Vector3(0, -0.4, 0.006), "d3ebf2"],
			[Vector3(5, 0.75, 0.02), Vector3(0, -0.98, 0.03), "3f9fb8"]]:
		_glowing(n, Shapes.box(band[0]), band[1], Color(band[2]))
	for hill in [[-1.6, 1.0, "5f9a5a"], [-0.5, 0.62, "77ad63"], [1.9, 0.75, "6aa35e"]]:
		var mound := _glowing(n, Shapes.cylinder(hill[1], hill[1], 0.012, 28), Vector3(hill[0], -0.62, 0.02), Color(hill[2]))
		mound.rotation.x = PI / 2
		mound.scale = Vector3(1.25, 1, 0.8)
	for puff in [[-0.9, 0.75, 0.3], [-0.5, 0.85, 0.38], [-0.1, 0.75, 0.28], [1.5, 0.45, 0.22], [1.8, 0.5, 0.27]]:
		var cloud := _glowing(n, Shapes.cylinder(puff[2], puff[2], 0.012, 20), Vector3(puff[0], puff[1], 0.02), Color.WHITE)
		cloud.rotation.x = PI / 2
		cloud.scale = Vector3(1.4, 1, 0.8)
	for x in [-2.5, -0.83, 0.83, 2.5]:
		Shapes.part(n, Shapes.box(Vector3(0.12, 2.8, 0.14)), Vector3(x, 0, 0.08), trim)
	for y in [-1.4, 0.35, 1.4]:
		Shapes.part(n, Shapes.box(Vector3(5.12, 0.12, 0.14)), Vector3(0, y, 0.08), trim)
	Shapes.part(n, Shapes.box(Vector3(5.6, 0.1, 0.4)), Vector3(0, -1.5, 0.16), trim)
	var rod := Shapes.part(n, Shapes.cylinder(0.05, 0.05, 7.0, 10), Vector3(0, 1.66, 0.34), GOLD)
	rod.rotation.z = PI / 2
	for side in [-1, 1]:
		for k in 5:   # les plis du rideau
			Shapes.part(n, Shapes.cylinder(0.12, 0.15, 3.6, 10), Vector3(side * (2.5 + k * 0.18), -0.15, 0.32), Color("9a3a48") if k % 2 else Color("87303e"))

## Une pièce visible telle quelle, sans ombre : ce qu'on voit par la fenêtre.
static func _glowing(parent: Node3D, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	parent.add_child(m)
	return m

## Un portrait encadré, à plat sur le mur du fond.
static func _frame(parent: Node3D, at: Vector3, text: String) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	Shapes.part(n, Shapes.box(Vector3(2.4, 3, 0.1)), Vector3(0, 0, -0.03), Color("c9a13f"))
	Shapes.part(n, Shapes.box(Vector3(2, 2.6, 0.12)), Vector3.ZERO, Color("27384d"))
	var l := Label3D.new()
	l.text = text
	l.font_size = 36
	l.pixel_size = 0.008
	l.position = Vector3(0, 0, 0.08)
	n.add_child(l)
	return n

## Décore le bureau avec les achats de la caisse noire ; une liste vide rend le bureau d'origine.
func show_goods(bought: Array) -> void:
	for n in _extras.get_children():
		_extras.remove_child(n)
		n.free()
	for m in _desk.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _gold() if "bureau" in bought else null
	_portrait.scale = Vector3.ONE * (1.5 if "portrait" in bought else 1.0)
	_chair.visible = "trone" not in bought
	if "portrait2" in bought:
		var copy := _frame(_extras, Vector3(6.05, 2.7, -5.72), "")
		copy.scale = Vector3(0.6, 0.7, 1)
		_frame(copy, Vector3(0, 0, 0.1), "Vous,\nencore").scale = Vector3(0.62, 0.62, 1)
	if "trone" in bought:
		_throne(Vector3(0, 0, -3.7))
	if "lustre" in bought:
		_chandelier(Vector3(0.4, 0, -1.6))

## Ce qui décore le bureau, pour les tests.
func describe() -> Dictionary:
	return {"extras": _extras.get_child_count(), "portrait": _portrait.scale.x, "chair": _chair.visible,
		"gold": _desk.find_children("*", "MeshInstance3D", true, false).all(func(m): return m.material_override != null)}

static func _gold() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("e8b53c")
	m.metallic = 0.5
	m.roughness = 0.3
	return m

func _throne(at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	_extras.add_child(n)
	var red := Color("a3273c")
	Shapes.part(n, Shapes.box(Vector3(1.5, 0.3, 1.2)), Vector3(0, 0.75, 0), GOLD)
	Shapes.part(n, Shapes.box(Vector3(1.2, 0.16, 1.0)), Vector3(0, 0.98, 0.05), red)
	Shapes.part(n, Shapes.box(Vector3(1.6, 2.4, 0.2)), Vector3(0, 2.0, -0.55), GOLD)
	Shapes.part(n, Shapes.box(Vector3(1.2, 1.9, 0.1)), Vector3(0, 1.95, -0.42), red)
	for side in [-1, 1]:
		Shapes.part(n, Shapes.sphere(0.2, 12), Vector3(side * 0.7, 3.35, -0.55), GOLD)
		Shapes.part(n, Shapes.box(Vector3(0.2, 0.6, 1.1)), Vector3(side * 0.75, 1.15, 0), GOLD)
		for depth in [-0.45, 0.45]:
			var wheel := Shapes.part(n, Shapes.cylinder(0.18, 0.18, 0.12, 14), Vector3(side * 0.6, 0.18, depth), Color("2b2622"))
			wheel.rotation.z = PI / 2
	Shapes.part(n, Shapes.box(Vector3(0.12, 0.5, 0.12)), Vector3(0, 0.4, 0), GOLD)

## Un lustre bien trop bas, pendu juste au-dessus du bureau.
func _chandelier(at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	_extras.add_child(n)
	Shapes.part(n, Shapes.cylinder(0.04, 0.04, 3.0, 6), Vector3(0, 4.2, 0), GOLD)
	for ring in [[1.0, 2.75, 10], [0.6, 3.15, 6]]:
		Shapes.part(n, Shapes.cylinder(ring[0], ring[0] * 0.9, 0.1, 24), Vector3(0, ring[1], 0), GOLD)
		for i in ring[2]:
			var a: float = i * TAU / ring[2]
			var candle := Shapes.part(n, Shapes.cylinder(0.045, 0.045, 0.24, 8), Vector3(cos(a) * ring[0] * 0.92, ring[1] + 0.16, sin(a) * ring[0] * 0.92), Shapes.IVORY)
			candle.material_override = _flame()
	for i in 8:
		var a := i * TAU / 8
		Shapes.part(n, Shapes.sphere(0.07, 8), Vector3(cos(a) * 0.8, 2.6, sin(a) * 0.8), Color("cfe8f0"))
	Shapes.part(n, Shapes.sphere(0.22, 12), Vector3(0, 2.55, 0), GOLD)

static func _flame() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("fff1c9")
	m.emission_enabled = true
	m.emission = Color("ffdf9a")
	return m

## Un meuble Kenney centré en `at`, large de `wide` mètres ou haut de `tall` mètres.
func _furniture(id: String, at: Vector3, wide: float, tall: float) -> Node3D:
	var n := Models.spawn(Models.FURNITURE[id], tall)
	if wide > 0.0:
		n.scale = Vector3.ONE * (wide / Models.bounds(n).size.x)
	var b := Models.bounds(n)
	n.position = at - Vector3(b.get_center().x, 0, b.get_center().z)
	add_child(n)
	return n
