## Petites briques 3D. Chaque pièce garde sa couleur, pour pouvoir repeindre les chantiers.
class_name Shapes
extends RefCounted

const IVORY := Color("fbf6e9")
const INK := Color("1b2c3d")
const SITE := Color("ab1560")   # couleur des chantiers en cours, comme dans la version navigateur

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

static func cylinder(top: float, bottom: float, height: float, sides := 18) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = sides
	return c

static func sphere(radius: float, segments := 16) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2
	s.radial_segments = segments
	s.rings = maxi(4, segments / 2)
	return s

static func capsule(radius: float, height: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	return c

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
	l.outline_modulate = INK
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return l

## Fond les pièces de `parent` en un seul maillage par couleur : bien moins d'objets à dessiner.
## Les murs invisibles restent en place ; la branche `keep` n'est pas touchée.
static func merge(parent: Node3D, keep: Node3D = null) -> void:
	var tools := {}
	_collect(parent, parent, Transform3D(), keep, tools)
	for color in tools:
		part(parent, tools[color].commit(), Vector3.ZERO, color)

static func _collect(root: Node3D, node: Node, at: Transform3D, keep: Node3D, tools: Dictionary) -> void:
	for child in node.get_children():
		if child == keep or not child is Node3D:
			continue
		var t: Transform3D = at * child.transform
		if child is CollisionObject3D:
			node.remove_child(child)
			root.add_child(child)
			child.transform = t
			continue
		_collect(root, child, t, keep, tools)
		if child is MeshInstance3D and child.has_meta("color"):
			var color: Color = child.get_meta("color")
			if not tools.has(color):
				tools[color] = SurfaceTool.new()
				tools[color].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[color].append_from(child.mesh, 0, t)
			node.remove_child(child)
			child.free()

## Repeint en couleur de chantier, ou rend ses vraies couleurs.
static func paint(node: Node, site: bool) -> void:
	if node is MeshInstance3D and node.has_meta("color"):
		node.material_override = material(SITE if site else node.get_meta("color"))
	for child in node.get_children():
		paint(child, site)
