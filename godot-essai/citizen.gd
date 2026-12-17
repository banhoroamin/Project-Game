## Un habitant. Son attitude dépend de la popularité du dirigeant.
extends Node3D

const Shapes = preload("res://shapes.gd")
const LINES := {
	"fan": ["Bravo !", "Un selfie ?", "On vous aime !", "Merci pour les ronds-points !"],
	"protest": ["Démission !", "Rendez l'argent !", "Encore un 49.3 ?", "On ne vous a pas élu pour ça !"],
	"afraid": ["…", "Je n'ai rien dit.", "Belle journée, Excellence.", "Tout va très bien."],
}
const SIGNS := ["Démission !", "Rendez le budget", "Non au 49.3", "Moins de ronds-points"]

var home := Vector3.ZERO
var target := Vector3.ZERO
var wait := 0.0
var mood := ""
var ground: Callable
var angle := 0.0
var rng := RandomNumberGenerator.new()
var torso: MeshInstance3D
var sign_node: Node3D
var bubble: Label3D
var bubble_left := 0.0
var time := 0.0

func setup(seed_value: int, at: Vector3, clothes: Color, skin: Color, height: Callable) -> void:
	rng.seed = seed_value
	home = at
	position = at
	target = at
	ground = height
	angle = rng.randf() * TAU
	time = rng.randf() * 10
	torso = Shapes.part(self, Shapes.capsule(0.27, 1.2), Vector3(0, 0.78, 0), clothes)
	Shapes.part(self, Shapes.sphere(0.16), Vector3(0, 1.55, 0), skin)
	sign_node = Node3D.new()
	add_child(sign_node)
	Shapes.part(sign_node, Shapes.cylinder(0.03, 0.03, 1.7), Vector3(0.32, 1.35, 0), Color("8a6a45"))
	Shapes.part(sign_node, Shapes.box(Vector3(1.1, 0.6, 0.05)), Vector3(0.32, 2.2, 0), Color("fbf6e9"))
	var words := Label3D.new()
	words.text = SIGNS[rng.randi() % SIGNS.size()]
	words.position = Vector3(0.32, 2.2, 0.03)
	words.font_size = 30
	words.pixel_size = 0.0045
	words.modulate = Color("a8321c")
	words.outline_size = 0
	sign_node.add_child(words)
	sign_node.visible = false
	bubble = Shapes.label("", Vector3(0, 2.7, 0), 40)
	bubble.pixel_size = 0.006
	bubble.visible = false
	add_child(bubble)

func think(delta: float, leader: Vector3, popularity: float, hidden: bool) -> void:
	time += delta
	var to_leader := leader - position
	to_leader.y = 0
	var distance := to_leader.length()
	mood = ""
	if distance < 22.0:
		mood = "fan" if popularity >= 50 else ("afraid" if hidden else "protest")
	var speed := 1.4
	if mood == "fan":
		target = leader + Vector3(sin(angle), 0, cos(angle)) * (3.0 + fmod(angle, 1.5))
		speed = 3.0
	elif mood == "protest":
		target = leader + Vector3(sin(angle), 0, cos(angle)) * 1.4
		speed = 4.2
	elif mood == "afraid":
		target = position - to_leader.normalized() * 6.0
		speed = 2.6
	else:
		wait -= delta
		if wait <= 0 and Vector2(target.x - position.x, target.z - position.z).length() < 0.4:
			wait = rng.randf_range(1.0, 5.0)
			var next := home + Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-14, 14))
			target = next if ground.call(next.x, next.z) > 0.4 else home
	var step := target - position
	step.y = 0
	if mood == "afraid" and ground.call(target.x, target.z) < 0.4:
		step = Vector3.ZERO
	if step.length() > 0.3:
		position += step.normalized() * minf(speed * delta, step.length())
		rotation.y = atan2(step.x, step.z)
	elif mood != "":
		rotation.y = atan2(to_leader.x, to_leader.z)
	position.y = ground.call(position.x, position.z)
	torso.position.y = 0.78 + (absf(sin(time * 7.0)) * 0.18 if mood == "fan" else 0.0)
	sign_node.visible = mood == "protest"
	sign_node.position.y = sin(time * 4.0) * 0.12 if mood == "protest" else 0.0

	bubble_left -= delta
	if bubble_left <= 0:
		bubble.visible = false
		if mood != "" and rng.randf() < delta * 0.25:
			var lines: Array = LINES[mood]
			bubble.text = lines[rng.randi() % lines.size()]
			bubble.visible = true
			bubble_left = 2.8
