## Le dirigeant : marche, court, saute. Caméra à la troisième personne.
extends CharacterBody3D

const Shapes = preload("res://shapes.gd")
const WALK := 5.0
const RUN := 10.0
const JUMP := 5.8
const GRAVITY := 16.0

var speed_factor := 1.0
var frozen := false
var auto_walk := Vector2.ZERO
var yaw := 0.0
var pitch := -0.38
var pivot: Node3D
var arm: SpringArm3D
var camera: Camera3D
var body: Node3D
var stride := 0.0
var legs: Array[MeshInstance3D] = []

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	floor_max_angle = deg_to_rad(55)
	floor_snap_length = 0.7

	body = Node3D.new()
	add_child(body)
	for side in [-0.13, 0.13]:
		legs.append(Shapes.part(body, Shapes.capsule(0.12, 0.95), Vector3(side, 0.47, 0), Color("1d2733")))
	Shapes.part(body, Shapes.box(Vector3(0.62, 0.72, 0.34)), Vector3(0, 1.24, 0), Color("27384d"))
	Shapes.part(body, Shapes.box(Vector3(0.24, 0.3, 0.02)), Vector3(0, 1.42, 0.172), Color("f4f1ea"))
	Shapes.part(body, Shapes.box(Vector3(0.09, 0.42, 0.02)), Vector3(0, 1.3, 0.185), Color("b3262e"))
	for side in [-0.38, 0.38]:
		Shapes.part(body, Shapes.capsule(0.09, 0.7), Vector3(side, 1.2, 0), Color("27384d"))
	Shapes.part(body, Shapes.sphere(0.18), Vector3(0, 1.76, 0), Color("dcae88"))
	Shapes.part(body, Shapes.box(Vector3(0.38, 0.1, 0.38)), Vector3(0, 1.9, -0.02), Color("3b2a20"))

	pivot = Node3D.new()
	pivot.top_level = true
	add_child(pivot)
	arm = SpringArm3D.new()
	arm.spring_length = 8.5
	arm.margin = 0.3
	pivot.add_child(arm)
	arm.add_excluded_object(get_rid())
	camera = Camera3D.new()
	camera.fov = 62
	camera.far = 2000
	arm.add_child(camera)
	camera.current = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not frozen:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.004
		pitch = clampf(pitch - event.relative.y * 0.004, -1.25, 0.25)

func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO if frozen else Input.get_vector("left", "right", "forward", "back") + auto_walk
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	yaw -= look.x * 2.2 * delta
	pitch = clampf(pitch - look.y * 1.6 * delta, -1.25, 0.25)
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw)
	var speed := (RUN if Input.is_action_pressed("run") else WALK) * speed_factor
	if dir.length() > 0.05:
		dir = dir.limit_length(1.0)
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		body.rotation.y = lerp_angle(body.rotation.y, atan2(dir.x, dir.z), 10.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, 30 * delta)
		velocity.z = move_toward(velocity.z, 0, 30 * delta)
	if is_on_floor():
		if Input.is_action_just_pressed("jump") and not frozen:
			velocity.y = JUMP
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	var moving := Vector2(velocity.x, velocity.z).length()
	stride += moving * delta * 2.2
	for k in legs.size():
		legs[k].rotation.x = sin(stride + k * PI) * clampf(moving / 6.0, 0, 0.7)

func _process(_delta: float) -> void:
	pivot.global_position = global_position + Vector3(0, 1.6, 0)
	pivot.rotation = Vector3(pitch, yaw, 0)
