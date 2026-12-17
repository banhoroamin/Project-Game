## Le vote d'une mesure, en 5 secondes : hémicycle qui applaudit, 49.3 sous les huées,
## ou signature d'un décret. Échap passe la scène. Purement visuel.
class_name Parliament
extends Node3D

signal finished

const SPOT := Vector3(0, 400, 200)
const LENGTH := 5.0

var mood := ""
var kind := ""
var camera: Camera3D
var _left := 0.0
var _playing := false
var _deputies: Array[Node3D] = []
var _banner: Label3D
var _subtitle: Label3D
var _desk: Node3D
var _pen: Node3D
var _hall: Node3D
var _time := 0.0
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	position = SPOT
	_rng.seed = 7
	_hall = Node3D.new()
	add_child(_hall)
	Shapes.part(_hall, Shapes.cylinder(22, 22, 0.4, 48), Vector3(0, -0.2, 0), Color("6e4a34"))
	Shapes.part(_hall, Shapes.box(Vector3(46, 14, 0.5)), Vector3(0, 7, -8), Color("e8e0cc"))
	Shapes.part(_hall, Shapes.box(Vector3(4, 1.6, 1.6)), Vector3(0, 0.8, -4), Color("8a5a3c"))
	Shapes.part(_hall, Shapes.box(Vector3(40, 6.4, 0.1)), Vector3(0, 9.6, -7.7), Color("27384d"))
	var colors := [Color("b9654c"), Color("4b7f63"), Color("34506b"), Color("d9a441"), Color("8c4a45"), Color("7fb5cb")]
	for row in 5:
		var radius := 7.0 + row * 2.4
		Shapes.part(_hall, Shapes.cylinder(radius + 1, radius + 1, 0.5 + row * 0.6, 40), Vector3(0, 0.25 + row * 0.3, 4), Color("7a4a34"))
		var seats := 9 + row * 3
		for k in seats:
			var a := PI * (0.12 + 0.76 * k / float(seats - 1))
			var deputy := Node3D.new()
			deputy.position = Vector3(cos(a) * radius, 0.5 + row * 0.6, 2 + sin(a) * radius * 0.9)
			deputy.transform = Transform3D(Basis.looking_at(Vector3(0, deputy.position.y, -4) - deputy.position, Vector3.UP, true), deputy.position)
			_hall.add_child(deputy)
			Shapes.part(deputy, Shapes.capsule(0.27, 1.0), Vector3(0, 0.6, 0), colors[(k + row) % colors.size()])
			Shapes.part(deputy, Shapes.sphere(0.16, 10), Vector3(0, 1.3, 0), Color("dcae88"))
			_deputies.append(deputy)
	_banner = Shapes.label("", Vector3(0, 10.5, -7.4), 160)
	_banner.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(_banner)
	_subtitle = Shapes.label("", Vector3(0, 8.3, -7.4), 52)
	_subtitle.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_subtitle.width = 3600
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_subtitle)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 12, 6)
	light.omni_range = 40
	light.light_energy = 1.4
	add_child(light)
	# Pour un décret : un bureau, un document et un stylo, vus de près.
	_desk = Node3D.new()
	_desk.position = Vector3(0, 0, 40)
	add_child(_desk)
	Shapes.part(_desk, Shapes.box(Vector3(4, 0.2, 2.2)), Vector3(0, 1, 0), Color("8a5a3c"))
	Shapes.part(_desk, Shapes.box(Vector3(0.9, 0.01, 1.2)), Vector3(0, 1.11, 0), Shapes.IVORY)
	Shapes.part(_desk, Shapes.box(Vector3(0.5, 0.01, 0.04)), Vector3(0.1, 1.12, 0.35), Shapes.INK)
	_pen = Node3D.new()
	_desk.add_child(_pen)
	Shapes.part(_pen, Shapes.cylinder(0.02, 0.025, 0.5, 8), Vector3(0, 0.25, 0), Color("c9a13f"))
	_pen.rotation_degrees = Vector3(0, 0, 30)
	var desk_light := OmniLight3D.new()
	desk_light.position = Vector3(0, 3, 1)
	desk_light.omni_range = 8
	_desk.add_child(desk_light)
	camera = Camera3D.new()
	camera.fov = 60
	add_child(camera)

## `kind` : vote (mesure négociée), force (49.3) ou decree (dictature).
func play(what: String, title: String, text: String) -> void:
	kind = what
	_left = LENGTH
	_playing = true
	_time = 0.0
	mood = "boo" if what == "force" else ("cheer" if what == "vote" else "")
	_hall.visible = what != "decree"
	_banner.text = title
	_subtitle.text = text
	if what == "decree":
		_banner.position = _desk.position + Vector3(0, 3.0, -1.5)
		_subtitle.position = _desk.position + Vector3(0, 2.55, -1.5)
		_banner.font_size = 56
		_subtitle.font_size = 20
		_subtitle.width = 900
		_aim(_desk.position + Vector3(0, 2.9, 3.4), _desk.position + Vector3(0, 1.8, -0.6))
	else:
		_banner.position = Vector3(0, 10.5, -7.4)
		_subtitle.position = Vector3(0, 8.6, -7.4)
		_banner.font_size = 160
		_subtitle.font_size = 80
		_subtitle.width = 3600
		_aim(Vector3(0, 9, 22), Vector3(0, 4, -4))
	_banner.modulate = Style.FORCE if what == "force" else Color.WHITE

## Place la caméra en `from`, tournée vers `to` (coordonnées de la salle).
func _aim(from: Vector3, to: Vector3) -> void:
	camera.transform = Transform3D(Basis.looking_at(to - from), from)

func skip() -> void:
	if _playing:
		_left = 0
		advance(0)

func advance(delta: float) -> void:
	if not _playing:
		return
	_time += delta
	_left -= delta
	for i in _deputies.size():
		var d := _deputies[i]
		var body: Node3D = d.get_child(0)
		if mood == "cheer":
			body.position.y = 0.6 + absf(sin(_time * 8 + i)) * 0.25
		elif mood == "boo":
			body.position.y = 0.6
			d.rotation.z = sin(_time * 14 + i) * 0.12
	if kind == "decree":
		_pen.position = Vector3(-0.2 + fmod(_time, 1.2) * 0.4, 1.12, 0.3 + sin(_time * 12) * 0.04)
	if _left <= 0:
		_playing = false
		finished.emit()

func _process(delta: float) -> void:
	advance(delta)

func _unhandled_input(event: InputEvent) -> void:
	if _playing and event.is_action_pressed("ui_cancel"):
		skip()
		get_viewport().set_input_as_handled()
