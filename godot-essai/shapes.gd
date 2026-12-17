## Petites briques 3D partagées. Chaque pièce garde sa couleur, pour repeindre les chantiers.
extends RefCounted

static var _materials := {}

static func material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.88
		_materials[key] = m
	return _materials[key]

static func part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.material_override = material(color)
	m.set_meta("color", color)
	parent.add_child(m)
	return m

## Une pièce qu'on ne traverse pas.
static func solid(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := part(parent, box(size), pos, color)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	m.add_child(body)
	return m

static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

static func capsule(radius: float, height: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	return c

static func cylinder(top: float, bottom: float, height: float, sides := 18) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = sides
	return c

static func sphere(radius: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2
	return s

static func prism(size: Vector3) -> PrismMesh:
	var p := PrismMesh.new()
	p.size = size
	return p

static func label(text: String, pos: Vector3, size := 56) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = size
	l.pixel_size = 0.01
	l.outline_size = 14
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	return l

## Repeint en magenta (chantier) ou rend ses vraies couleurs.
static func paint(node: Node, site: bool, mark: Color) -> void:
	if node is MeshInstance3D and node.has_meta("color"):
		node.material_override = material(mark if site else node.get_meta("color"))
	for child in node.get_children():
		paint(child, site, mark)
