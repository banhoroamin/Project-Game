## Le bureau du palais, décor du Conseil des ministres. Construit loin au-dessus de l'île.
class_name Office
extends Node3D

const SPOT := Vector3(0, 400, 0)

var camera: Camera3D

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
	var desk := _furniture("desk", Vector3(0, 0, -2.2), 3.6, 0.0)
	var top := Models.bounds(desk).end.y
	for i in 4:
		Shapes.part(self, Shapes.box(Vector3(0.6, 0.06 + i * 0.03, 0.8)), Vector3(-1 + i * 0.45, top + 0.03 + i * 0.015, -2.2), Shapes.IVORY)
	_furniture("chair", Vector3(0, 0, -3.5), 0.0, 1.5)
	_furniture("bookcase", Vector3(-6.75, 0, 1.5), 3.0, 0.0).rotation.y = PI / 2
	_furniture("lamp", Vector3(-6.0, 0, -1.0), 0.0, 2.6)
	Shapes.part(self, Shapes.box(Vector3(2.4, 3, 0.1)), Vector3(3.4, 2.7, -5.75), Color("c9a13f"))
	Shapes.part(self, Shapes.box(Vector3(2, 2.6, 0.12)), Vector3(3.4, 2.7, -5.72), Color("27384d"))
	var portrait := Label3D.new()
	portrait.text = "Vous,\nen plus grand"
	portrait.font_size = 36
	portrait.pixel_size = 0.008
	portrait.position = Vector3(3.4, 2.7, -5.64)
	add_child(portrait)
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
	camera.rotation_degrees = Vector3(-12, -22, 0)

## Un meuble Kenney centré en `at`, large de `wide` mètres ou haut de `tall` mètres.
func _furniture(id: String, at: Vector3, wide: float, tall: float) -> Node3D:
	var n := Models.spawn(Models.FURNITURE[id], tall)
	if wide > 0.0:
		n.scale = Vector3.ONE * (wide / Models.bounds(n).size.x)
	var b := Models.bounds(n)
	n.position = at - Vector3(b.get_center().x, 0, b.get_center().z)
	add_child(n)
	return n
