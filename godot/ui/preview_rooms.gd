## Aperçu des salles : godot --path godot res://ui/preview_rooms.tscn -- --view=council|event|report|vote|force|decree [--sign=N] [--tier=0..6] [--step=dashboard|budget|desk|drawer] [--page=spend --cases=9 --bought=statue,trone] [--years=N] [--open=0..3] [--details=1] [--event=prix] [--measure=coco] --seed=4 --shot=f.png
extends Node3D

func _ready() -> void:
	var args := Args.read()
	var view: String = args.get("view", "council")
	var s: Dictionary = State.start_game(Generator.generate(int(args.get("seed", "4"))))
	if args.has("tier"):
		s.tier = int(args.tier)
		Desk.draw(s)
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
		var hud := Hud.new()
		layer.add_child(hud)
		hud.show_state(s)
		var council := Council.new()
		layer.add_child(council)
		var step: String = args.get("step", "desk")
		for k in int(args.get("years", "0")):
			s = Bots.decide(s, "correcte", k)
			s = Turn.act(s, {"type": "end"}).state
			s.event = null
			s.fall = null
		if args.has("cases"):
			s.purse.cases = int(args.cases)
			s.purse.suspicion = 70.0
			s.purse.schemes = [{"id": "pont", "year": s.year - 1}]
			s.purse.bought = Array(args.get("bought", "").split(",", false))
		hud.show_state(s)
		if step != "budget":
			s.budgetYear = s.year
		council.stepped.connect(func(x): office.aside(x in ["event", "budget", "drawer"]))
		office.show_goods(s.purse.bought)
		council.open(s, step)
		council.visible = not args.has("bare")
		if args.has("details"):
			council.budget_choice.details.pressed.emit()
		if args.has("page"):
			council._page = args.page
			council.open(s, step)
		if args.has("open"):
			council.desk_view.show_folder(s.desk.ids[int(args.open)])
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
