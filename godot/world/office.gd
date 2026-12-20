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
	var wall := Color("e8e0cc")
	Shapes.part(self, Shapes.box(Vector3(14, 0.4, 12)), Vector3(0, -0.2, 0), Color("6e4a34"))
	Shapes.part(self, Shapes.box(Vector3(6, 0.02, 4)), Vector3(0, 0.01, -1), Color("8c2f3a"))
	Shapes.part(self, Shapes.box(Vector3(14, 5, 0.4)), Vector3(0, 2.5, -6), wall)
	Shapes.part(self, Shapes.box(Vector3(0.4, 5, 12)), Vector3(-7, 2.5, 0), wall)
	Shapes.part(self, Shapes.box(Vector3(0.4, 5, 12)), Vector3(7, 2.5, 0), wall)
	var glass := MeshInstance3D.new()
	glass.mesh = Shapes.box(Vector3(5, 2.6, 0.05))
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("bfe0ee")
	gm.emission_enabled = true
	gm.emission = Color("bfe0ee")
	gm.emission_energy_multiplier = 0.8
	glass.material_override = gm
	glass.position = Vector3(-2.5, 2.8, -5.77)
	add_child(glass)
	_desk = _furniture("desk", Vector3(0, 0, -2.2), 3.6, 0.0)
	var top := Models.bounds(_desk).end.y
	for i in 4:
		Shapes.part(self, Shapes.box(Vector3(0.6, 0.06 + i * 0.03, 0.8)), Vector3(-1 + i * 0.45, top + 0.03 + i * 0.015, -2.2), Shapes.IVORY)
	_chair = _furniture("chair", Vector3(0, 0, -3.5), 0.0, 1.5)
	_furniture("bookcase", Vector3(-6.75, 0, 1.5), 3.0, 0.0).rotation.y = PI / 2
	_furniture("lamp", Vector3(-6.0, 0, -1.0), 0.0, 2.6)
	_portrait = _frame(self, Vector3(3.4, 2.7, -5.72), "Vous,\nen plus grand")
	_extras = Node3D.new()
	add_child(_extras)
	Shapes.part(self, Shapes.cylinder(0.05, 0.05, 3.2, 8), Vector3(-5.8, 1.6, -5), Color("d9a441"))
	Shapes.part(self, Shapes.box(Vector3(1.4, 0.9, 0.04)), Vector3(-5.1, 2.7, -5), Color("ab1560"))
	_furniture("plant", Vector3(5.8, 0, 4.5), 0.0, 2.0)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 4, 1)
	lamp.omni_range = 14
	lamp.light_energy = 1.1
	lamp.light_color = Color("ffe9c4")
	add_child(lamp)
	camera = Camera3D.new()
	camera.fov = 55
	add_child(camera)
	camera.position = Vector3(-3.2, 2.6, 4.5)
	aside(false)

## Tourne la caméra quand un panneau couvre la droite de l'écran, pour garder le bureau en vue.
func aside(on: bool) -> void:
	camera.rotation_degrees = Vector3(-12, -44 if on else -22, 0)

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
