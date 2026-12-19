## Aperçu des salles : godot --path godot res://ui/preview_rooms.tscn -- --view=council|event|report|vote|force|decree [--sign=N] [--tier=0..6] [--tab=N] [--event=prix] [--measure=coco] --seed=4 --shot=f.png
extends Node3D

func _ready() -> void:
	var args := Args.read()
	var view: String = args.get("view", "council")
	var s: Dictionary = State.new_game(Generator.generate(int(args.get("seed", "4"))))
	if args.has("tier"):
		s.tier = int(args.tier)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("37565f")
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.5
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(env)
	if view == "report":
		var done: Dictionary = Turn.act(s, {"type": "end"})
		var page := CanvasLayer.new()
		add_child(page)
		done.state.tier = s.tier
		page.add_child(YearReport.new(done.state, done.report))
	elif view in ["council", "event"]:
		var office := Office.new()
		add_child(office)
		office.camera.current = true
		if view == "event":
			s = Admin.trigger_event(s, args.get("event", "formulaire"))
		var layer := CanvasLayer.new()
		add_child(layer)
		var council := Council.new()
		layer.add_child(council)
		council.open(s)
		council.position = Vector2(get_viewport().get_visible_rect().size.x - 600, 20)
		for k in int(args.get("clicks", "0")):
			council.budget_view.plus.school.pressed.emit()
			council.budget_view.plus.income.pressed.emit()
		if args.has("tab"):
			council.tabs.current_tab = int(args.tab)
		council.size = Vector2(580, get_viewport().get_visible_rect().size.y - 40)
		if args.has("scroll"):
			await get_tree().process_frame
			council.get_child(0).scroll_vertical = int(args.scroll)
	else:
		var room := Parliament.new()
		add_child(room)
		room.camera.current = true
		var w: Dictionary = Labels.words(args.get("measure", "impots"))
		room.play(view, "Adopté" if view == "vote" else Labels.force_name(s) if view == "force" else "Décret", w.name + " : " + (Labels.force_text(s, 0) if view != "vote" else w.pitch))
		if args.has("sign"):
			for k in int(args.sign):
				room.scribble(0.05)
	if args.has("shot"):
		Args.shot_later(self, args.shot, 30)
