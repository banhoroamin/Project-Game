## Tomate ou œuf lancé vers le dirigeant. Purement visuel : ne touche jamais à la partie.
class_name Projectile
extends Node3D

const COLORS := {"tomato": Color("c8321f"), "egg": Color("f2e3a6")}
const FLIGHT := 0.9

var kind := "tomato"
var done := false
var _from := Vector3.ZERO
var _target: Leader
var _aim := Vector3.ZERO
var _t := 0.0

static func throw(parent: Node, what: String, from: Vector3, target: Leader) -> Projectile:
	var p := Projectile.new()
	p.kind = what
	p._from = from
	p._target = target
	p._aim = target.chest()
	Shapes.part(p, Shapes.sphere(0.13 if what == "tomato" else 0.1, 10), Vector3.ZERO, COLORS[what])
	if what == "egg":
		p.get_child(0).scale = Vector3(1, 1.3, 1)
	parent.add_child(p)
	p.position = from
	return p

func _process(delta: float) -> void:
	step(delta)

## Avance le vol ; à l'arrivée, tache le costume si le dirigeant est encore là, sinon s'écrase au sol.
func step(delta: float) -> void:
	if done:
		return
	_t += delta / FLIGHT
	var flat := _from.lerp(_aim, minf(_t, 1.0))
	position = flat + Vector3(0, sin(minf(_t, 1.0) * PI) * 2.2, 0)
	rotation.x += delta * 9
	if _t < 1.0:
		return
	done = true
	var hit := is_instance_valid(_target) and _target.chest().distance_to(_aim) < 1.0
	if hit:
		_target.add_stain(kind)
	_splash(position)
	queue_free()

func _splash(at: Vector3) -> void:
	if not is_inside_tree():
		return
	var parts := CPUParticles3D.new()
	parts.one_shot = true
	parts.amount = 14
	parts.lifetime = 0.6
	parts.explosiveness = 1.0
	parts.direction = Vector3.UP
	parts.spread = 80
	parts.initial_velocity_min = 1.5
	parts.initial_velocity_max = 3.0
	parts.gravity = Vector3(0, -9, 0)
	parts.mesh = Shapes.sphere(0.04, 6)
	parts.material_override = Shapes.material(COLORS[kind])
	parts.position = at
	parts.emitting = true
	get_parent().add_child(parts)
	parts.finished.connect(parts.queue_free)
