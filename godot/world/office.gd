## Le bureau du palais, décor du Conseil des ministres. Construit loin au-dessus de l'île.
class_name Office
extends Node3D

const SPOT := Vector3(0, 400, 0)

var camera: Camera3D

func _init() -> void:
	position = SPOT
	var wall := Color("e8e0cc")
	var wood := Color("8a5a3c")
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
	Shapes.part(self, Shapes.box(Vector3(3.6, 0.15, 1.6)), Vector3(0, 0.95, -2.2), wood)
	for x in [-1.6, 1.6]:
		Shapes.part(self, Shapes.box(Vector3(0.3, 0.9, 1.4)), Vector3(x, 0.45, -2.2), wood)
	for i in 4:
		Shapes.part(self, Shapes.box(Vector3(0.6, 0.06 + i * 0.03, 0.8)), Vector3(-1 + i * 0.45, 1.06 + i * 0.03, -2.2), Shapes.IVORY)
	Shapes.part(self, Shapes.box(Vector3(0.9, 1.4, 0.9)), Vector3(0, 0.7, -3.6), Color("3b2a20"))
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
	Shapes.part(self, Shapes.cylinder(0.4, 0.3, 0.8, 12), Vector3(5.8, 0.4, 4.5), Color("b9654c"))
	Shapes.part(self, Shapes.sphere(0.8), Vector3(5.8, 1.5, 4.5), Color("4c7a50"))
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
