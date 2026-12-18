## Un habitant. Sans corps physique : il ne bloque ni ne ralentit jamais le dirigeant.
class_name Citizen
extends Node3D

## Calque réservé aux habitants (aucun ne s'en sert pour se cogner : il documente l'absence de collision).
const LAYER := 4
const LINES := {
	"fans": ["Bravo !", "Un selfie ?", "On vous aime !", "Vous êtes plus grand qu'à la télé !"],
	"hostile": ["Démission !", "Rendez l'argent !", "Encore un 49.3 ?", "On ne vous a pas élu pour ça !"],
	"afraid": ["…", "Je n'ai rien dit.", "Belle journée, Excellence.", "Tout va très bien."],
	"calm": ["Bonjour.", "Tiens, c'est vous.", "Vous visitez ?"],
}
const SIGNS := ["Démission !", "Rendez le budget", "Non au 49.3", "Moins de ronds-points"]
const CLOTHES := ["b9654c", "4b7f63", "d9a441", "34506b", "8c4a45", "7fb5cb", "e8e0cc"]
const SKINS := ["f1c9a5", "dcae88", "b07a52", "7a4f33", "5a3a26"]

var mood := "calm"
var home := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var _ground: Callable
var _target := Vector3.ZERO
var _wait := 0.0
var _angle := 0.0
var _time := 0.0
var _torso: MeshInstance3D
var _sign: Node3D
var _phone: Node3D
var _bubble: Label3D
var _bubble_left := 0.0

## `ground(x, z)` donne la hauteur du sol. Aspect et gestes tirés d'un hasard d'affichage (pas celui de la partie).
func setup(seed_value: int, at: Vector3, ground: Callable) -> void:
	rng.seed = seed_value
	home = at
	position = at
	_target = at
	_ground = ground
	_angle = rng.randf() * TAU
	_time = rng.randf() * 10
	_torso = Shapes.part(self, Shapes.capsule(0.27, 1.2), Vector3(0, 0.78, 0), Color(CLOTHES[rng.randi() % CLOTHES.size()]))
	Shapes.part(self, Shapes.sphere(0.16, 10), Vector3(0, 1.55, 0), Color(SKINS[rng.randi() % SKINS.size()]))
	_sign = Node3D.new()
	add_child(_sign)
	Shapes.part(_sign, Shapes.cylinder(0.03, 0.03, 1.7, 6), Vector3(0.32, 1.35, 0), Color("8a6a45"))
	Shapes.part(_sign, Shapes.box(Vector3(1.1, 0.6, 0.05)), Vector3(0.32, 2.2, 0), Shapes.IVORY)
	var words := Label3D.new()
	words.text = SIGNS[rng.randi() % SIGNS.size()]
	words.position = Vector3(0.32, 2.2, 0.03)
	words.font_size = 30
	words.pixel_size = 0.0045
	words.modulate = Color("a8321c")
	words.outline_size = 0
	_sign.add_child(words)
	_sign.visible = false
	_phone = Node3D.new()
	add_child(_phone)
	Shapes.part(_phone, Shapes.box(Vector3(0.08, 0.15, 0.02)), Vector3(0.25, 1.75, 0.25), Color("1b2c3d"))
	_phone.visible = false
	_bubble = Shapes.label("", Vector3(0, 2.7, 0), 40)
	_bubble.pixel_size = 0.006
	_bubble.no_depth_test = true
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.width = 700
	_bubble.visible = false
	add_child(_bubble)

## Bouge selon l'humeur de la foule ; `near` : assez près du dirigeant pour réagir.
func think(delta: float, leader: Vector3, crowd_mood: String, near: bool) -> void:
	_time += delta
	mood = crowd_mood if near else "calm"
	var to_leader := leader - position
	to_leader.y = 0
	var speed := 1.4
	match mood:
		"fans":
			_target = leader + Vector3(sin(_angle), 0, cos(_angle)) * (2.5 + fmod(_angle, 1.5))
			speed = 3.0
		"hostile":
			_target = leader + Vector3(sin(_angle), 0, cos(_angle)) * (3.5 + fmod(_angle, 1.5))
			speed = 4.0
		"afraid":
			# S'écarte en silence, sans s'enfuir : reste à 4-5 m, à portée de parole.
			var away := -to_leader.normalized() if to_leader.length() > 0.01 else Vector3(sin(_angle), 0, cos(_angle))
			_target = leader + away * (4.0 + fmod(_angle, 1.0))
			speed = 2.6
		_:
			_wait -= delta
			if _wait <= 0 and Vector2(_target.x - position.x, _target.z - position.z).length() < 0.4:
				_wait = rng.randf_range(1.0, 5.0)
				var next := home + Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-14, 14))
				_target = next if _ground.call(next.x, next.z) > 0.4 else home
	var step := _target - position
	step.y = 0
	if _ground.call(_target.x, _target.z) < 0.4:
		step = Vector3.ZERO   # personne ne se jette à l'eau
	if step.length() > 0.3:
		position += step.normalized() * minf(speed * delta, step.length())
		rotation.y = atan2(step.x, step.z)
	elif mood != "calm":
		rotation.y = atan2(to_leader.x, to_leader.z)
	position.y = _ground.call(position.x, position.z)
	_torso.position.y = 0.78 + (absf(sin(_time * 7.0)) * 0.18 if mood == "fans" else 0.0)   # applaudit en sautillant
	_sign.visible = mood == "hostile"
	_sign.position.y = sin(_time * 4.0) * 0.12 if mood == "hostile" else 0.0
	_phone.visible = mood == "fans" and to_leader.length() < 5
	_bubble_left -= delta
	if _bubble_left <= 0:
		_bubble.visible = false
		if near and rng.randf() < delta * 0.25:
			say(LINES[mood][rng.randi() % LINES[mood].size()])

func say(text: String, seconds := 2.8) -> void:
	_bubble.text = text
	_bubble.visible = true
	_bubble_left = seconds

## Flash d'un selfie.
func flash() -> void:
	if not _phone.visible:
		return
	var light := OmniLight3D.new()
	light.position = Vector3(0.25, 1.8, 0.3)
	light.light_energy = 4
	light.omni_range = 3
	add_child(light)
	get_tree().create_timer(0.12).timeout.connect(light.queue_free)
