## Le vote d'une mesure, en 5 secondes : hémicycle qui applaudit, 49.3 sous les huées.
## Un décret attend la signature du joueur, à la souris ou en maintenant Entrée.
## Échap passe la scène. Purement visuel.
class_name Parliament
extends Node3D

signal finished

const SPOT := Vector3(0, 400, 200)
const LENGTH := 5.0
## Longueur de trait, en mètres de feuille, pour qu'une signature compte.
const INK_NEEDED := 0.8
## Temps pour admirer la signature avant de quitter la scène.
const ADMIRE := 1.0
## La feuille, en mètres : x de gauche à droite, y de haut en bas.
const SHEET := Rect2(-0.45, -0.6, 0.9, 1.2)
const SHEET_TOP := 1.115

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
var ink := 0.0
var _last = null
var _scribble_time := 0.0
var _ink_node: Node3D
var _hint: Label3D
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	position = SPOT
	_rng.seed = 7
	_hall = Node3D.new()
	add_child(_hall)
	Shapes.part(_hall, Shapes.cylinder(22, 22, 0.4, 48), Vector3(0, -0.2, 0), Color("6e4a34"))
	Shapes.part(_hall, Shapes.box(Vector3(90, 34, 0.5)), Vector3(0, 17, -8), Color("dfd3b4"))
	Shapes.part(_hall, Shapes.box(Vector3(90, 0.4, 60)), Vector3(0, -0.45, 20), Color("5c3d2b"))
	# Boiseries, pilastres et corniche autour du tableau d'affichage.
	Shapes.part(_hall, Shapes.box(Vector3(90, 3.6, 0.3)), Vector3(0, 1.8, -7.7), Color("6b4129"))
	Shapes.part(_hall, Shapes.box(Vector3(90, 0.25, 0.5)), Vector3(0, 3.7, -7.6), Color("c9a13f"))
	Shapes.part(_hall, Shapes.box(Vector3(90, 0.7, 0.8)), Vector3(0, 14.2, -7.5), Color("f1e8d2"))
	for k in 14:
		Shapes.part(_hall, Shapes.box(Vector3(2.2, 2.4, 0.1)), Vector3(-19.5 + k * 3, 1.9, -7.52), Color("7d4f33"))
	for side in [-1, 1]:
		for x in [21.5, 27.5, 33.5]:
			Shapes.part(_hall, Shapes.cylinder(0.7, 0.8, 10.2, 18), Vector3(side * x, 8.9, -7.4), Color("f1e8d2"))
	Shapes.part(_hall, Shapes.box(Vector3(41, 7.2, 0.1)), Vector3(0, 9.6, -7.74), Color("c9a13f"))
	Shapes.part(_hall, Shapes.box(Vector3(4, 1.6, 1.6)), Vector3(0, 0.8, -4), Color("8a5a3c"))
	Shapes.part(_hall, Shapes.box(Vector3(40, 6.4, 0.1)), Vector3(0, 9.6, -7.7), Color("27384d"))
	for row in 5:
		var radius := 7.0 + row * 2.4
		var seats := 9 + row * 3
		for k in seats:
			var a := PI * (0.12 + 0.76 * k / float(seats - 1))
			var deputy := Node3D.new()
			deputy.position = Vector3(cos(a) * radius, 0.5 + row * 0.6, 2 + sin(a) * radius * 0.9)
			deputy.transform = Transform3D(Basis.looking_at(Vector3(0, deputy.position.y, -4) - deputy.position, Vector3.UP, true), deputy.position)
			_hall.add_child(deputy)
			# Une marche sous chaque siège : les rangées montent vers le fond sans cacher celles de devant.
			Shapes.part(_hall, Shapes.box(Vector3(1.6, deputy.position.y, 1.6)), Vector3(deputy.position.x, deputy.position.y / 2, deputy.position.z), Color("7a4a34"))
			var look: String = Models.CHARACTERS[(k * 5 + row * 3) % Models.CHARACTERS.size()]
			deputy.add_child(Models.spawn(look, 1.5))
			_deputies.append(deputy)
	_banner = Shapes.label("", Vector3(0, 10.5, -7.4), 160)
	_banner.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(_banner)
	_subtitle = Shapes.label("", Vector3(0, 8.3, -7.4), 52)
	_subtitle.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_subtitle.width = 3600
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_TOP   # une phrase longue descend, sans toucher le titre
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
	Shapes.part(_desk, Shapes.box(Vector3(14, 8, 0.2)), Vector3(0, 2, -2.6), Color("44604f"))
	var top := Shapes.part(_desk, Shapes.box(Vector3(4, 0.2, 2.2)), Vector3(0, 1, 0), Color("8a5a3c"))
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://world/wood.gdshader")
	wood.set_shader_parameter("tint", Color("7a4a2c"))
	wood.set_shader_parameter("plank", Vector2(0.9, 9.0))
	top.material_override = wood
	Shapes.part(_desk, Shapes.box(Vector3(1.5, 0.006, 1.5)), Vector3(0, 1.102, 0), Color("2f5a48"))   # le sous-main
	Shapes.part(_desk, Shapes.box(Vector3(0.9, 0.01, 1.2)), Vector3(0, 1.11, 0), Shapes.IVORY)
	Shapes.part(_desk, Shapes.box(Vector3(0.6, 0.005, 0.01)), Vector3(0, 1.113, 0.5), Shapes.INK)
	_ink_node = Node3D.new()
	_desk.add_child(_ink_node)
	_hint = Shapes.label("Signez avec la souris (ou maintenez Entrée)", Vector3(0, 1.2, 0.72), 90)
	_hint.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_hint.rotation_degrees.x = -30
	_hint.pixel_size = 0.001
	_hint.outline_size = 24
	_desk.add_child(_hint)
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
	ink = 0.0
	_last = null
	for stroke in _ink_node.get_children():
		_ink_node.remove_child(stroke)
		stroke.queue_free()
	_hint.visible = what == "decree"
	_hint.text = "Signez avec la souris (ou maintenez Entrée)"
	_playing = true
	_time = 0.0
	mood = "boo" if what == "force" else ("cheer" if what == "vote" else "")
	_hall.visible = what != "decree"
	_banner.text = title
	_subtitle.text = text
	if what == "decree":
		_banner.position = _desk.position + Vector3(0, 1.65, -0.85)
		_subtitle.position = _desk.position + Vector3(0, 1.56, -0.85)
		_sharp(_banner, 0.001, 170, 36)
		_sharp(_subtitle, 0.001, 85, 24)
		_subtitle.width = 3000
		_aim(_desk.position + Vector3(0, 2.45, 1.25), _desk.position + Vector3(0, 1.2, -0.1))
	else:
		_banner.position = Vector3(0, 10.5, -7.4)
		_subtitle.position = Vector3(0, 9.2, -7.4)
		_sharp(_banner, 0.01, 160, 14)
		_sharp(_subtitle, 0.01, 80, 14)
		_subtitle.width = 3600
		_aim(Vector3(0, 9, 22), Vector3(0, 4, -4))
	_banner.modulate = Style.FORCE if what == "force" else Color.WHITE

func _sharp(l: Label3D, pixel: float, font: int, outline: int) -> void:
	l.pixel_size = pixel
	l.font_size = font
	l.outline_size = outline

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
	if kind != "decree" or signed():
		_left -= delta
	for i in _deputies.size():
		var d := _deputies[i]
		var body: Node3D = d.get_child(0)
		if mood == "cheer":
			Models.play(body, "emote-yes")
			body.position.y = absf(sin(_time * 8 + i)) * 0.2
		elif mood == "boo":
			Models.play(body, "emote-no")
			body.position.y = 0.0
			d.rotation.z = sin(_time * 14 + i) * 0.12
	if _left <= 0:
		_playing = false
		finished.emit()

func signed() -> bool:
	return ink >= INK_NEEDED

## Nombre de traits d'encre posés sur la feuille.
func strokes() -> int:
	return _ink_node.get_child_count()

## La plume se pose en `p` (coordonnées de feuille, en mètres).
func pen_down(p: Vector2) -> void:
	if _playing and kind == "decree" and not signed():
		_last = _on_sheet(p)
		_put_pen(_last)

func pen_move(p: Vector2) -> void:
	if _last == null or not _playing or signed():
		return
	var to := _on_sheet(p)
	var from: Vector2 = _last
	if from.distance_to(to) < 0.005:
		return
	_draw(from, to)
	ink += from.distance_to(to)
	_last = to
	_put_pen(to)
	if signed():
		_last = null
		_left = ADMIRE
		_hint.text = "Signé. Le pays n'a plus qu'à suivre."

func pen_up() -> void:
	_last = null

## Signature automatique, tant qu'on maintient Entrée ou le bouton de la manette.
func scribble(delta: float) -> void:
	if not _playing or kind != "decree" or signed():
		return
	if _last == null:
		_scribble_time = 0.0
		pen_down(_scribble_at(0.0))
	_scribble_time += delta
	pen_move(_scribble_at(_scribble_time))

func _scribble_at(t: float) -> Vector2:
	return Vector2(-0.3 + 0.2 * t, 0.42 + 0.06 * sin(t * 14.0))

func _on_sheet(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, SHEET.position.x, SHEET.end.x), clampf(p.y, SHEET.position.y, SHEET.end.y))

func _draw(from: Vector2, to: Vector2) -> void:
	var length := from.distance_to(to)
	var middle := (from + to) / 2
	var stroke := Shapes.part(_ink_node, Shapes.box(Vector3(length + 0.012, 0.002, 0.012)), Vector3(middle.x, SHEET_TOP, middle.y), Shapes.INK)
	stroke.rotation.y = -atan2(to.y - from.y, to.x - from.x)

func _put_pen(p: Vector2) -> void:
	_pen.position = Vector3(p.x, SHEET_TOP, p.y)

## Point de la feuille sous la souris, ou null si la souris n'est pas sur la feuille.
func _sheet_point(screen: Vector2):
	var origin := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	var top := _desk.global_position.y + SHEET_TOP
	if absf(dir.y) < 0.0001:
		return null
	var hit := origin + dir * ((top - origin.y) / dir.y)
	var local := hit - _desk.global_position
	var p := Vector2(local.x, local.z)
	return p if SHEET.grow(0.05).has_point(p) else null

func _process(delta: float) -> void:
	if _playing and kind == "decree" and Input.is_action_pressed("ui_accept"):
		scribble(delta)
	advance(delta)

func _unhandled_input(event: InputEvent) -> void:
	if not _playing:
		return
	if event.is_action_pressed("ui_cancel"):
		skip()
		get_viewport().set_input_as_handled()
	elif kind == "decree" and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var p = _sheet_point(event.position)
		if event.pressed and p != null:
			pen_down(p)
		elif not event.pressed:
			pen_up()
		get_viewport().set_input_as_handled()
	elif kind == "decree" and event is InputEventMouseMotion and _last != null:
		var p = _sheet_point(event.position)
		if p != null:
			pen_move(p)
		get_viewport().set_input_as_handled()
