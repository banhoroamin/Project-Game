## Essai jetable : se promener sur l'île générée par le moteur TypeScript.
extends Node3D

const Shapes = preload("res://shapes.gd")
const PlayerScript = preload("res://player.gd")
const CitizenScript = preload("res://citizen.gd")
const MAGENTA := Color("ab1560")
const IVORY := Color("fbf6e9")
const INK := Color("1b2c3d")
const SECONDS_PER_YEAR := 10.0
const OFFICE_SPOT := Vector3(0, 400, 0)

var data := {}
var n := 0
var half := 0.0
var cell := 0.0
var heights := PackedFloat32Array()
var player: PlayerScript
var citizens: Array = []
var popularity := 60.0
var budget := 10
var capital_points := 3
var hidden := false
var door := Vector3.ZERO
var last_safe := Vector3.ZERO
var in_office := false
var sites := {}
var rotors: Array[Node3D] = []
var graffiti: Array[Node3D] = []
var hud: Label
var hint: Label
var toast: Label
var help: Label
var panel: PanelContainer
var choices: VBoxContainer
var toast_left := 0.0
var blocked_told := false
var args := {}
var frame := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_setup_inputs()
	_build_ui()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/pays.json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		hud.text = "Aucun pays trouvé. Dans le dossier du projet, lancez d'abord :\nnpx tsx godot-essai/export.ts 2034"
		return
	data = parsed
	n = int(data.grid.n)
	half = float(data.grid.half)
	cell = 2.0 * half / (n - 1)
	heights = PackedFloat32Array(data.heights)
	hidden = bool(data.hidden)
	popularity = float(data.popularity)
	budget = int(data.budget)
	capital_points = int(data.capitalPoints)
	_build_environment()
	_build_terrain()
	_build_trees()
	_build_town()
	_build_sites()
	_build_office()
	_spawn_citizens()
	_spawn_player()
	_apply_args()

## ZQSD et WASD (touches physiques), flèches et manette.
func _setup_inputs() -> void:
	var keys := {
		"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"run": [KEY_SHIFT], "jump": [KEY_SPACE], "interact": [KEY_E], "popularity": [KEY_P],
		"look_left": [KEY_J], "look_right": [KEY_L], "look_up": [KEY_I], "look_down": [KEY_K],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for k in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
	var sticks := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "forward": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0], "look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0]}
	for action in sticks:
		var m := InputEventJoypadMotion.new()
		m.axis = sticks[action][0]
		m.axis_value = sticks[action][1]
		InputMap.action_add_event(action, m)
	for pair in [["jump", JOY_BUTTON_A], ["interact", JOY_BUTTON_X], ["run", JOY_BUTTON_LEFT_SHOULDER]]:
		var b := InputEventJoypadButton.new()
		b.button_index = pair[1]
		InputMap.action_add_event(pair[0], b)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var theme := Theme.new()
	theme.default_font_size = 20
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme
	layer.add_child(root)
	hud = _text(root, Vector2(20, 14), 22)
	help = _text(root, Vector2(20, 0), 16)
	help.text = "ZQSD ou flèches : marcher   Maj : courir   Espace : sauter   Clic puis souris : regarder   E : agir   P : changer la popularité (essai)"
	hint = _text(root, Vector2.ZERO, 26)
	hint.size = Vector2(700, 40)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast = _text(root, Vector2.ZERO, 22)
	toast.size = Vector2(760, 60)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("edf3f1")
	style.border_color = INK
	style.set_border_width_all(3)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(600, 0)
	panel.visible = false
	root.add_child(panel)
	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 12)
	panel.add_child(choices)

## Place l'interface selon la taille de la fenêtre.
func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	help.position = Vector2(20, view.y - 40)
	hint.position = Vector2((view.x - hint.size.x) / 2, view.y - 120)
	toast.position = Vector2((view.x - toast.size.x) / 2, 120)
	panel.position = Vector2(view.x - panel.size.x - 40, maxf(20, (view.y - panel.size.y) / 2))

func _text(parent: Control, pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("5e98c2")
	mat.sky_horizon_color = Color("d6e6ea")
	mat.ground_horizon_color = Color("d6e6ea")
	mat.ground_bottom_color = Color("37565f")
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color("d6e6ea")
	env.fog_density = 0.0005
	env.fog_sky_affect = 0.3
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -32, 0)
	sun.light_color = Color("fff1d6")
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 260
	add_child(sun)
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(4000, 4000)
	water.mesh = plane
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.18, 0.43, 0.53, 0.82)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.12
	wm.metallic = 0.15
	water.material_override = wm
	water.position.y = 0.05
	add_child(water)

func height_at(x: float, z: float) -> float:
	var fx := clampf((x + half) / cell, 0.0, n - 1.001)
	var fz := clampf((z + half) / cell, 0.0, n - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var top := lerpf(heights[j * n + i], heights[j * n + i + 1], u)
	var bottom := lerpf(heights[(j + 1) * n + i], heights[(j + 1) * n + i + 1], u)
	return lerpf(top, bottom, v)

func _ground(p: Dictionary) -> Vector3:
	return Vector3(float(p.x), height_at(float(p.x), float(p.z)), float(p.z))

func _build_terrain() -> void:
	var land: Array = data.palette.land
	var levels: Array = data.levels
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n - 1:
		for i in n - 1:
			var a := _vertex(i, j)
			var b := _vertex(i + 1, j)
			var c := _vertex(i + 1, j + 1)
			var d := _vertex(i, j + 1)
			var level := maxi(maxi(int(levels[j * n + i]), int(levels[j * n + i + 1])), maxi(int(levels[(j + 1) * n + i]), int(levels[(j + 1) * n + i + 1])))
			var low := minf(minf(a.y, b.y), minf(c.y, d.y))
			var color: Color
			if level < 0 or low < 0.2:
				color = Color("e3d4a6").lerp(Color("3f7383"), clampf(-low / 10.0, 0, 1))
			elif level == 0 and low < 0.7:
				color = Color("e8d9a8")
			else:
				color = Color(land[level])
			var grain := fposmod(sin(i * 12.9898 + j * 78.233) * 43758.5453, 1.0)
			color = color.darkened(grain * 0.05)
			_triangle(st, a, b, c, color)
			_triangle(st, a, c, d, color)
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	ground.material_override = mat
	add_child(ground)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)

func _vertex(i: int, j: int) -> Vector3:
	return Vector3(-half + i * cell, heights[j * n + i], -half + j * cell)

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (b - a).cross(c - a).normalized()
	if normal.y < 0:
		normal = -normal
	for v in [a, b, c]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(v)

func _build_trees() -> void:
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var round_trees := bool(data.round)
	for t in data.trees:
		var x := float(t[0])
		var z := float(t[1])
		var s := float(t[2])
		var y := height_at(x, z) - 0.1
		var turn := Basis(Vector3.UP, fposmod(x * 1.7 + z, TAU)).scaled(Vector3(s, s, s))
		trunks.append(Transform3D(turn, Vector3(x, y + 1.1 * s, z)))
		crowns.append(Transform3D(turn, Vector3(x, y + (3.0 if round_trees else 3.4) * s, z)))
	_many(Shapes.cylinder(0.16, 0.24, 2.2, 7), Color("7a5a3c"), trunks)
	var crown: Mesh = Shapes.sphere(1.7) if round_trees else Shapes.cylinder(0.0, 1.5, 4.4, 8)
	if crown is SphereMesh:
		crown.radial_segments = 10
		crown.rings = 6
	_many(crown, Color(data.palette.tree), crowns)

func _many(mesh: Mesh, color: Color, transforms: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for k in transforms.size():
		mm.set_instance_transform(k, transforms[k])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = Shapes.material(color)
	add_child(inst)

func _build_town() -> void:
	var roof := Color(data.palette.roof)
	var walls := [IVORY, Color("f1e4c8"), Color("e8d2b0"), Color("dfe6e1")]
	var tags := ["Liberté", "Ils mentent", "Le portrait est de travers", "Où est passé le budget ?"]
	var k := 0
	for h in data.houses:
		var x := float(h[0])
		var z := float(h[1])
		var s := float(h[3])
		var house := Node3D.new()
		house.position = Vector3(x, height_at(x, z) - 0.15, z)
		house.rotation.y = float(h[2])
		add_child(house)
		var tall := s * (0.75 + fposmod(x * 0.37, 0.5))
		Shapes.solid(house, Vector3(s, tall, s * 1.2), Vector3(0, tall / 2, 0), walls[k % walls.size()])
		Shapes.part(house, Shapes.prism(Vector3(s * 1.15, s * 0.6, s * 1.32)), Vector3(0, tall + s * 0.3, 0), roof)
		Shapes.part(house, Shapes.box(Vector3(0.9, 1.9, 0.06)), Vector3(0, 0.95, s * 0.6), Color("5b4636"))
		if k % 5 == 0:
			var tag := Label3D.new()
			tag.text = tags[(k / 5) % tags.size()]
			tag.font_size = 44
			tag.pixel_size = 0.008
			tag.modulate = Color("a8321c")
			tag.outline_size = 0
			tag.position = Vector3(0, tall * 0.55, s * 0.6 + 0.04)
			tag.visible = false
			house.add_child(tag)
			graffiti.append(tag)
		k += 1

	var c := _ground(data.places.capital)
	var palace := Node3D.new()
	palace.position = c - Vector3(0, 0.1, 0)
	add_child(palace)
	Shapes.solid(palace, Vector3(17, 1.2, 13), Vector3(0, 0.6, 0), Color("e6dcc4"))
	Shapes.solid(palace, Vector3(14, 6, 8), Vector3(0, 4.2, -1), IVORY)
	Shapes.part(palace, Shapes.box(Vector3(14.6, 0.8, 8.6)), Vector3(0, 7.6, -1), Color("e6dcc4"))
	Shapes.part(palace, Shapes.cylinder(3.0, 3.3, 2.4, 28), Vector3(0, 9.2, -1), IVORY)
	var dome := Shapes.part(palace, Shapes.sphere(3.0), Vector3(0, 10.4, -1), Color("c9a13f") if hidden else Color("5f8f94"))
	dome.scale = Vector3(1, 0.85, 1)
	for i in 7:
		Shapes.solid(palace, Vector3(0.5, 5.4, 0.5), Vector3(-6 + i * 2, 3.9, 3.6), IVORY)
	Shapes.part(palace, Shapes.box(Vector3(2.0, 3.4, 0.1)), Vector3(0, 2.9, 3.05), Color("4a3426"))
	Shapes.part(palace, Shapes.cylinder(0.06, 0.06, 4.5, 8), Vector3(0, 14.5, -1), IVORY)
	Shapes.part(palace, Shapes.box(Vector3(2.2, 1.3, 0.06)), Vector3(1.1, 15.9, -1), Color("d9a441"))
	for side in [-1, 1]:
		Shapes.part(palace, Shapes.box(Vector3(5, 0.4, 3)), Vector3(side * 4.5, 0.9, 8.2), Color("d3c29c"))
	door = c + Vector3(0, 0, 5)
	var name_tag := Shapes.label(String(data.capital), c + Vector3(0, 18.5, -1), 72)
	add_child(name_tag)

	var p: Dictionary = data.places.port
	var dir := Vector3(float(p.dx), 0, float(p.dz))
	var pier := Node3D.new()
	pier.position = Vector3(float(p.x), 0.35, float(p.z))
	pier.rotation.y = atan2(dir.x, dir.z)
	add_child(pier)
	Shapes.solid(pier, Vector3(3.2, 0.5, 26), Vector3(0, 0, 9), Color("c9b48c"))
	for i in 6:
		Shapes.part(pier, Shapes.cylinder(0.2, 0.2, 3.0, 8), Vector3(1.7 * (1 if i % 2 else -1), -1.2, 1 + i * 4), Color("7a5a3c"))
	var boat := Node3D.new()
	boat.position = Vector3(5, 0, 16)
	pier.add_child(boat)
	Shapes.part(boat, Shapes.box(Vector3(3, 1.2, 9)), Vector3(0, 0.3, 0), Color("34506b"))
	Shapes.part(boat, Shapes.box(Vector3(2.4, 1.6, 2.4)), Vector3(0, 1.7, -2.5), IVORY)

func _build_sites() -> void:
	for d in data.decisions:
		var id := String(d.id)
		var node := Node3D.new()
		add_child(node)
		var spot := Vector3.ZERO
		var stand := Vector3.ZERO
		if id == "usines":
			spot = _ground(data.places.works)
			stand = spot
			node.position = spot - Vector3(0, 0.2, 0)
			Shapes.part(node, Shapes.box(Vector3(18, 5, 11)), Vector3(0, 2.5, 0), Color("d8c9a3"))
			for i in 4:
				Shapes.part(node, Shapes.prism(Vector3(4.4, 2.2, 11)), Vector3(-6.6 + i * 4.4, 6.1, 0), Color("9fb0b8"))
			Shapes.part(node, Shapes.cylinder(0.7, 0.9, 13, 12), Vector3(7, 6.5, -4), Color("c9573f"))
			Shapes.part(node, Shapes.cylinder(0.6, 0.8, 10, 12), Vector3(4.6, 5, -4), Color("c9573f"))
		elif id == "centrale":
			spot = _ground(data.places.plant)
			stand = spot
			node.position = spot - Vector3(0, 0.2, 0)
			Shapes.part(node, Shapes.box(Vector3(13, 5, 9)), Vector3(1, 2.5, 5), IVORY)
			for side in [-5, 5]:
				Shapes.part(node, Shapes.cylinder(3.2, 4.8, 13, 24), Vector3(side, 6.5, -4), Color("d9d4c7"))
			Shapes.part(node, Shapes.cylinder(0.7, 0.8, 16, 12), Vector3(9, 8, 6), Color("c9573f"))
		else:
			stand = _ground(data.places.navy)
			for t in data.places.turbines:
				var tower := Node3D.new()
				tower.position = Vector3(float(t.x), 0, float(t.z))
				node.add_child(tower)
				Shapes.part(tower, Shapes.cylinder(2.0, 2.4, 1.4, 16), Vector3(0, 0.3, 0), Color("d9a441"))
				Shapes.part(tower, Shapes.cylinder(0.35, 0.65, 24, 14), Vector3(0, 12, 0), IVORY)
				Shapes.part(tower, Shapes.box(Vector3(1.1, 1.1, 2.6)), Vector3(0, 24.3, 0), IVORY)
				var rotor := Node3D.new()
				rotor.position = Vector3(0, 24.3, 1.5)
				tower.add_child(rotor)
				for b in 3:
					var blade := Node3D.new()
					blade.rotation.z = b * TAU / 3
					rotor.add_child(blade)
					Shapes.part(blade, Shapes.box(Vector3(0.6, 10, 0.2)), Vector3(0, 5, 0), IVORY)
				rotors.append(rotor)
			spot = Vector3(float(data.places.turbines[0].x), 0, float(data.places.turbines[0].z))
		var tag := Shapes.label("", (spot if id != "eoliennes" else stand) + Vector3(0, 30 if id == "eoliennes" else 20, 0), 60)
		tag.modulate = Color.WHITE
		tag.outline_modulate = MAGENTA
		add_child(tag)
		node.visible = false
		tag.visible = false
		sites[id] = {"node": node, "tag": tag, "stand": stand, "progress": 0.0, "state": "none", "info": d}

func _build_office() -> void:
	var o := Node3D.new()
	o.position = OFFICE_SPOT
	add_child(o)
	var wood := Color("8a5a3c")
	Shapes.solid(o, Vector3(14, 0.4, 12), Vector3(0, -0.2, 0), Color("6e4a34"))
	Shapes.part(o, Shapes.box(Vector3(6, 0.02, 4)), Vector3(0, 0.01, -1), Color("8c2f3a"))
	Shapes.solid(o, Vector3(14, 5, 0.4), Vector3(0, 2.5, -6), Color("e8e0cc"))
	Shapes.solid(o, Vector3(0.4, 5, 12), Vector3(-7, 2.5, 0), Color("e8e0cc"))
	Shapes.solid(o, Vector3(0.4, 5, 12), Vector3(7, 2.5, 0), Color("e8e0cc"))
	Shapes.solid(o, Vector3(14, 1.2, 0.4), Vector3(0, 0.6, 6), Color("e8e0cc"))
	var glass := MeshInstance3D.new()
	glass.mesh = Shapes.box(Vector3(5, 2.6, 0.05))
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("bfe0ee")
	gm.emission_enabled = true
	gm.emission = Color("bfe0ee")
	gm.emission_energy_multiplier = 0.8
	glass.material_override = gm
	glass.position = Vector3(-2.5, 2.8, -5.77)
	o.add_child(glass)
	Shapes.solid(o, Vector3(3.6, 0.15, 1.6), Vector3(0, 0.95, -2.2), wood)
	for x in [-1.6, 1.6]:
		Shapes.part(o, Shapes.box(Vector3(0.3, 0.9, 1.4)), Vector3(x, 0.45, -2.2), wood)
	for i in 4:
		Shapes.part(o, Shapes.box(Vector3(0.6, 0.06 + i * 0.03, 0.8)), Vector3(-1 + i * 0.45, 1.06 + i * 0.03, -2.2), IVORY)
	Shapes.solid(o, Vector3(0.9, 1.4, 0.9), Vector3(0, 0.7, -3.6), Color("3b2a20"))
	Shapes.part(o, Shapes.box(Vector3(2.4, 3, 0.1)), Vector3(3.4, 2.7, -5.75), Color("c9a13f"))
	Shapes.part(o, Shapes.box(Vector3(2, 2.6, 0.12)), Vector3(3.4, 2.7, -5.72), Color("27384d"))
	var portrait := Label3D.new()
	portrait.text = "Vous,\nen plus grand"
	portrait.font_size = 36
	portrait.pixel_size = 0.008
	portrait.position = Vector3(3.4, 2.7, -5.64)
	o.add_child(portrait)
	Shapes.part(o, Shapes.cylinder(0.05, 0.05, 3.2, 8), Vector3(-5.8, 1.6, -5), Color("d9a441"))
	Shapes.part(o, Shapes.box(Vector3(1.4, 0.9, 0.04)), Vector3(-5.1, 2.7, -5), Color("ab1560"))
	Shapes.part(o, Shapes.cylinder(0.4, 0.3, 0.8, 12), Vector3(5.8, 0.4, 4.5), Color("b9654c"))
	Shapes.part(o, Shapes.sphere(0.8), Vector3(5.8, 1.5, 4.5), Color("4c7a50"))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 4, 1)
	lamp.omni_range = 14
	lamp.light_energy = 1.1
	lamp.light_color = Color("ffe9c4")
	o.add_child(lamp)

func _spawn_citizens() -> void:
	var clothes := [Color("b9654c"), Color("4b7f63"), Color("d9a441"), Color("34506b"), Color("8c4a45"), Color("7fb5cb"), Color("e8e0cc")]
	var skins := [Color("f1c9a5"), Color("dcae88"), Color("b07a52"), Color("7a4f33"), Color("5a3a26")]
	var k := 0
	for h in data.houses:
		for extra in 2:
			var at := Vector3(float(h[0]) + 4 + extra * 2, 0, float(h[1]) + 3 - extra * 5)
			at.y = height_at(at.x, at.z)
			if at.y < 0.5:
				continue
			var c := Node3D.new()
			c.set_script(CitizenScript)
			add_child(c)
			c.setup(int(data.seed) * 100 + k, at, clothes[k % clothes.size()], skins[(k * 3) % skins.size()], height_at)
			citizens.append(c)
			k += 1

func _spawn_player() -> void:
	player = PlayerScript.new()
	add_child(player)
	var start := door + Vector3(0, 0, 9)
	if height_at(start.x, start.z) < 0.5:
		start = door + Vector3(0, 0, 4)
	player.global_position = Vector3(start.x, height_at(start.x, start.z) + 1.0, start.z)
	last_safe = player.global_position

func _apply_args() -> void:
	if args.has("pop"):
		popularity = float(args.pop)
	if args.has("yaw"):
		player.yaw = deg_to_rad(float(args.yaw))
	if args.has("pitch"):
		player.pitch = deg_to_rad(float(args.pitch))
	if args.has("far"):
		player.arm.spring_length = float(args.far)
	if args.has("walk"):
		player.auto_walk = Vector2(0, -1)
	var view := String(args.get("view", ""))
	if view == "office":
		_enter_office()
	elif view == "sites":
		for id in sites:
			_start_site(id)
		sites.usines.progress = 1.0
		sites.centrale.progress = 0.45
		var w: Vector3 = sites.usines.stand
		player.global_position = Vector3(w.x, height_at(w.x, w.z + 22) + 1, w.z + 22)

func _process(delta: float) -> void:
	frame += 1
	_layout()
	if args.has("shot") and frame == int(args.get("frames", "200")):
		print("position joueur : ", player.global_position if player else Vector3.ZERO)
		get_viewport().get_texture().get_image().save_png(String(args.shot))
		get_tree().quit()
	if data.is_empty():
		return
	if Input.is_action_just_pressed("popularity"):
		popularity = 25.0 if popularity >= 50 else 80.0
		_say("Popularité %d (réglage d'essai)." % popularity)

	var leader := player.global_position
	var blockers := 0
	for c in citizens:
		c.think(delta, leader, popularity, hidden)
		if c.mood == "protest" and Vector2(c.position.x - leader.x, c.position.z - leader.z).length() < 2.4:
			blockers += 1
	player.speed_factor = maxf(0.2, 1.0 - blockers * 0.16)
	if blockers >= 3 and not blocked_told:
		blocked_told = true
		_say("La foule vous bloque le passage. Le service d'ordre négocie, à son rythme.")
	if blockers == 0:
		blocked_told = false
	for g in graffiti:
		g.visible = hidden and popularity < 50

	if player.is_on_floor() and leader.y > 0.6 and not in_office:
		last_safe = leader
	if leader.y < -1.2:
		player.global_position = last_safe + Vector3(0, 1, 0)
		player.velocity = Vector3.ZERO
		_say("Vous n'avez pas pied. La Marine nationale vous repêche, photographe compris.")

	for id in sites:
		var s: Dictionary = sites[id]
		if s.state == "site":
			s.progress = minf(1.0, s.progress + delta / (float(s.info.delay) * SECONDS_PER_YEAR))
			s.node.scale.y = lerpf(0.2, 1.0, s.progress)
			s.tag.text = "%s : travaux %d %%" % [s.info.name, int(s.progress * 100)]
			if s.progress >= 1.0:
				s.state = "ready"
				Shapes.paint(s.node, false, MAGENTA)
				s.tag.text = "%s : à inaugurer" % s.info.name
				_say("%s : les travaux sont finis. Il ne manque plus que vous et des ciseaux." % s.info.name)
	if sites.has("eoliennes") and sites.eoliennes.state in ["ready", "open"]:
		for r in rotors:
			r.rotation.z -= delta * 0.9

	var action := ""
	if not in_office:
		if _flat_distance(leader, door) < 5.0:
			action = "door"
		for id in sites:
			if sites[id].state == "ready" and _flat_distance(leader, sites[id].stand) < 22.0:
				action = id
	hint.text = "E : entrer dans le palais" if action == "door" else ("E : inaugurer %s" % sites[action].info.name if action != "" else "")
	if Input.is_action_just_pressed("interact") and action != "":
		if action == "door":
			_enter_office()
		else:
			_inaugurate(action)

	var shown_pop := "donnée non disponible (100 %, selon le ministère)" if hidden else "%d sur 100" % popularity
	hud.text = "%s, %d\nPopularité : %s\nBudget %d   Capital politique %d" % [data.name, int(data.year), shown_pop, budget, capital_points]
	toast_left -= delta
	toast.visible = toast_left > 0

func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _say(text: String) -> void:
	toast.text = text
	toast_left = 5.0

func _enter_office() -> void:
	in_office = true
	player.global_position = OFFICE_SPOT + Vector3(0, 0.3, 2.5)
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.pitch = -0.45
	player.arm.spring_length = 5.0
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fill_panel()
	panel.visible = true

func _leave_office() -> void:
	in_office = false
	panel.visible = false
	player.frozen = false
	player.arm.spring_length = 8.5
	player.pitch = -0.3
	player.global_position = door + Vector3(0, 1.0, 3)

func _fill_panel() -> void:
	for child in choices.get_children():
		child.queue_free()
	var title := Label.new()
	title.text = "Conseil des ministres, %d" % int(data.year)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", INK)
	choices.add_child(title)
	var intro := Label.new()
	intro.text = "Trois dossiers sur le bureau. Le quatrième sert à caler la table.\nBudget %d   Capital politique %d" % [budget, capital_points]
	intro.add_theme_color_override("font_color", Color("4a5c6b"))
	choices.add_child(intro)
	for id in sites:
		var s: Dictionary = sites[id]
		var d: Dictionary = s.info
		var b := Button.new()
		var cost := int(d.budget)
		var status := ""
		if s.state != "none":
			status = "\nDéjà décidé."
		elif budget + cost < 0:
			status = "\nBudget insuffisant."
		b.text = "%s   Budget %s\nDans %d ans : %s\n%s%s" % [d.name, str(cost).replace("-", "−"), int(d.delay), d.effects, d.pitch, status]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_button(b)
		b.disabled = status != ""
		b.custom_minimum_size = Vector2(556, 0)
		b.pressed.connect(_decide.bind(id))
		choices.add_child(b)
	var out := Button.new()
	out.text = "Retourner dehors"
	_style_button(out)
	out.pressed.connect(_leave_office)
	choices.add_child(out)

func _style_button(b: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = {"normal": Color.WHITE, "hover": Color("dbe7e6"), "pressed": Color("c5d6d5"), "disabled": Color("e3e8e7"), "focus": Color.WHITE}[state]
		box.border_color = INK if state != "disabled" else Color("bccdd0")
		box.set_border_width_all(2 if state != "focus" else 3)
		box.set_content_margin_all(12)
		if state == "focus":
			box.draw_center = false
			box.border_color = MAGENTA
		b.add_theme_stylebox_override(state, box)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, INK)
	b.add_theme_color_override("font_disabled_color", Color("7d8b93"))

func _decide(id: String) -> void:
	budget += int(sites[id].info.budget)
	_start_site(id)
	_say("C'est décidé : %s. Le chantier commence, en magenta sur l'île." % sites[id].info.name)
	_fill_panel()

func _start_site(id: String) -> void:
	var s: Dictionary = sites[id]
	s.state = "site"
	s.progress = 0.0
	s.node.visible = true
	s.tag.visible = true
	Shapes.paint(s.node, true, MAGENTA)

func _inaugurate(id: String) -> void:
	var s: Dictionary = sites[id]
	s.state = "open"
	s.tag.visible = false
	capital_points += 1
	popularity = minf(95.0, popularity + 6.0)
	_say("Vous coupez le ruban. %s\nCapital politique +1, popularité +6." % s.info.done)
