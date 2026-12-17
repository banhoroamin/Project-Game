## Le dirigeant : marche, court, saute. Caméra à la troisième personne.
## La foule ne le ralentit jamais : les habitants n'ont aucun corps physique.
class_name Leader
extends CharacterBody3D

const WALK := 5.0
const RUN := 10.0
const JUMP := 5.8
const GRAVITY := 16.0
const WORLD_LAYER := 1
const SUIT := Color("27384d")

## Taches sur le costume (tomates, œufs) : remises à zéro chaque année.
var stains := 0
var frozen := false
var yaw := 0.0
var pitch := -0.38
var camera: Camera3D
var body: Node3D
var _torso: MeshInstance3D
var _pivot: Node3D
var _legs: Array[MeshInstance3D] = []
var _stride := 0.0
var _safe := Vector3.ZERO

## ZQSD et WASD (touches physiques), flèches et manette.
static func setup_inputs() -> void:
	var keys := {
		"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"run": [KEY_SHIFT], "jump": [KEY_SPACE], "interact": [KEY_E], "admin": [KEY_F12],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for k in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
	var sticks := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "forward": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0]}
	for action in sticks:
		var m := InputEventJoypadMotion.new()
		m.axis = sticks[action][0]
		m.axis_value = sticks[action][1]
		InputMap.action_add_event(action, m)
	for pair in [["jump", JOY_BUTTON_A], ["interact", JOY_BUTTON_X], ["run", JOY_BUTTON_LEFT_SHOULDER]]:
		var b := InputEventJoypadButton.new()
		b.button_index = pair[1]
		InputMap.action_add_event(pair[0], b)

func _init() -> void:
	setup_inputs()
	collision_layer = 2
	collision_mask = WORLD_LAYER
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	floor_max_angle = deg_to_rad(Terrain.MAX_SLOPE_DEGREES + 5)
	floor_snap_length = 0.7
	body = Node3D.new()
	add_child(body)
	for side in [-0.13, 0.13]:
		_legs.append(Shapes.part(body, Shapes.capsule(0.12, 0.95), Vector3(side, 0.47, 0), Color("1d2733")))
	_torso = Shapes.part(body, Shapes.box(Vector3(0.62, 0.72, 0.34)), Vector3(0, 1.24, 0), SUIT)
	Shapes.part(body, Shapes.box(Vector3(0.24, 0.3, 0.02)), Vector3(0, 1.42, 0.172), Color("f4f1ea"))
	Shapes.part(body, Shapes.box(Vector3(0.09, 0.42, 0.02)), Vector3(0, 1.3, 0.185), Color("b3262e"))
	for side in [-0.38, 0.38]:
		Shapes.part(body, Shapes.capsule(0.09, 0.7), Vector3(side, 1.2, 0), SUIT)
	Shapes.part(body, Shapes.sphere(0.18), Vector3(0, 1.76, 0), Color("dcae88"))
	Shapes.part(body, Shapes.box(Vector3(0.38, 0.1, 0.38)), Vector3(0, 1.9, -0.02), Color("3b2a20"))
	_pivot = Node3D.new()
	_pivot.top_level = true
	add_child(_pivot)
	var arm := SpringArm3D.new()
	arm.spring_length = 8.5
	arm.margin = 0.3
	arm.collision_mask = WORLD_LAYER
	_pivot.add_child(arm)
	camera = Camera3D.new()
	camera.fov = 62
	camera.far = 2500
	arm.add_child(camera)

## Toujours la même vitesse : ni la foule ni la popularité ne la changent.
func speed(running: bool) -> float:
	return RUN if running else WALK

func chest() -> Vector3:
	return (global_position if is_inside_tree() else position) + Vector3(0, 1.25, 0)

func remember_safe(p: Vector3) -> void:
	_safe = p

## Tombé à l'eau (plus de 1,2 m sous la surface) : retour au dernier point sûr.
func rescue_if_needed() -> bool:
	if position.y >= -1.2:
		return false
	position = _safe + Vector3(0, 0.5, 0)
	velocity = Vector3.ZERO
	return true

## Une tomate ou un œuf a touché : une tache de plus sur le costume.
func add_stain(kind: String) -> void:
	stains += 1
	var splash := Shapes.part(body, Shapes.sphere(0.09 + randf() * 0.05, 8), Vector3(randf_range(-0.25, 0.25), randf_range(1.0, 1.5), 0.17), Projectile.COLORS[kind])
	splash.scale = Vector3(1, 1, 0.25)
	splash.add_to_group("stains")

func new_year() -> void:
	stains = 0
	for s in body.get_children():
		if s.is_in_group("stains"):
			s.queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not frozen:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.004
		pitch = clampf(pitch - event.relative.y * 0.004, -1.25, 0.25)

func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO if frozen else Input.get_vector("left", "right", "forward", "back")
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw)
	var v := speed(Input.is_action_pressed("run"))
	if dir.length() > 0.05:
		dir = dir.limit_length(1.0)
		velocity.x = dir.x * v
		velocity.z = dir.z * v
		body.rotation.y = lerp_angle(body.rotation.y, atan2(dir.x, dir.z), 10.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, 30 * delta)
		velocity.z = move_toward(velocity.z, 0, 30 * delta)
	if is_on_floor():
		if Input.is_action_just_pressed("jump") and not frozen:
			velocity.y = JUMP
		if position.y > 0.5:
			remember_safe(position)
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	rescue_if_needed()
	var moving := Vector2(velocity.x, velocity.z).length()
	_stride += moving * delta * 2.2
	for k in _legs.size():
		_legs[k].rotation.x = sin(_stride + k * PI) * clampf(moving / 6.0, 0, 0.7)

func _process(_delta: float) -> void:
	_pivot.global_position = global_position + Vector3(0, 1.6, 0)
	_pivot.rotation = Vector3(pitch, yaw, 0)
