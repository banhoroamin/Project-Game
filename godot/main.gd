## La partie complète : fiche → arrivée et première quête → Conseil → vote → saison sur l'île
## → retour au palais (fin d'année) → bilan → Conseil suivant → … → fin.
## Options : --seed=N, --admin, --auto=dossier (3 années jouées seules, avec captures),
## --worst=dossier (30 ans avec le pire dirigeant, une capture à chaque nouveau palier).
extends Node3D

const DOOR_RADIUS := 4.0
const SITE_RADIUS := 7.0
const SAVE_EVERY := 5.0

var session := {}
var save_path := Save.PATH
var country: Dictionary
var island: Island
var leader: Leader
var crowd: Crowd
var office: Office
var parliament: Parliament
var season: Season
var hud: Hud
var admin: AdminPanel
var ui: CanvasLayer
var council: Council
var screen: Control
## Tableau de bord ouvert en promenade, et état de la souris à rendre en le fermant.
var board: Control
var _mouse_before := Input.MOUSE_MODE_VISIBLE
var _since_save := 0.0
var _action := {}
var _rng := RandomNumberGenerator.new()
var _admin_allowed := false
var _talks := 0

func _ready() -> void:
	Leader.setup_inputs()
	_rng.randomize()
	var args := Args.read()
	_admin_allowed = args.has("admin") or OS.is_debug_build()
	if args.has("auto") or args.has("worst"):
		save_path = "user://auto.json"
		Save.clear(save_path)
	office = Office.new()
	add_child(office)
	parliament = Parliament.new()
	add_child(parliament)
	parliament.finished.connect(_after_vote)
	ui = CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	ui.add_child(hud)
	hud.visible = false
	council = Council.new()
	ui.add_child(council)
	council.visible = false
	council.decided.connect(_decide)
	council.kept.connect(_keep)
	council.answered.connect(_answer)
	council.leave.connect(_enter_season)
	council.acted.connect(_act_in_drawer)
	council.stepped.connect(func(step): office.aside(step in ["event", "budget", "drawer"]))
	council.resign.connect(_leave_power)
	council.quest.connect(_answer_quest)
	council.voted.connect(_vote_budget)
	admin = AdminPanel.new()
	ui.add_child(admin)
	admin.visible = args.has("admin")
	admin.changed.connect(func(s): _replace_state(s))
	var saved := Save.read(save_path)
	var seed_value := int(args.get("seed", str(_rng.randi() % 1000000000)))
	if not saved.is_empty() and not args.has("seed"):
		seed_value = int(saved.state.country.seed)
	_open_country(seed_value)
	if args.has("auto"):
		_autoplay(args.auto)
	elif args.has("worst"):
		_autoworst(args.worst)

# --- Pays et île -----------------------------------------------------------

func _open_country(seed_value: int) -> void:
	_build(Generator.generate(seed_value))
	_show_sheet()

func _build(c: Dictionary) -> void:
	if not country.is_empty() and country.seed == c.seed:
		return
	country = c
	for n in [island, leader, crowd]:
		if n:
			n.queue_free()
	island = Island.new()
	add_child(island)
	island.build(country, Terrain.make(country))
	island.show_tier(Tiers.index(State.new_game(country)))
	leader = Leader.new()
	add_child(leader)
	leader.frozen = true
	crowd = Crowd.new()
	add_child(crowd)
	crowd.setup(island, leader, int(country.seed))
	crowd.process_mode = Node.PROCESS_MODE_DISABLED
	_overview()

## Vue de l'île depuis le ciel, derrière la fiche du pays.
func _overview() -> void:
	var cam := island.get_node_or_null("Overview") as Camera3D
	if cam == null:
		cam = Camera3D.new()
		cam.name = "Overview"
		cam.fov = 50
		island.add_child(cam)
	var c := island.point(island.terrain.places().capital)
	cam.transform = Transform3D(Basis.looking_at(Vector3(c.x * 0.3, 0, c.z * 0.3) - Vector3(c.x * 0.3, 170, c.z * 0.3 + 190)), Vector3(c.x * 0.3, 170, c.z * 0.3 + 190))
	cam.current = true

func _show(node: Control) -> void:
	hud.quiet()
	if screen:
		screen.queue_free()
	screen = node
	if node:
		ui.add_child(node)
		ui.move_child(admin, -1)

func _show_sheet() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	council.visible = false
	_overview()
	var saved := Save.read(save_path)
	var sheet := Sheet.new(country, saved, Save.outdated(save_path))
	sheet.take_power.connect(_show_arrival)
	sheet.other_country.connect(func(): _open_country(_rng.randi() % 1000000000))
	sheet.open_seed.connect(_open_country)
	sheet.resume.connect(func(): _resume(saved))
	_show(sheet)

func _show_arrival() -> void:
	var arrival := Arrival.new(country)
	arrival.chosen.connect(_start)
	_show(arrival)

func _start(accept: bool) -> void:
	var s: Dictionary = State.start_game(country)
	if s.offer != null:
		s = Turn.act(s, {"type": "accept" if accept else "refuse"}).state
	session = {"state": s, "report": null, "phase": "council", "season_time": 0.0}
	island.show_goods([])   # la même île peut avoir servi à la partie précédente
	_enter_council()

func _resume(saved: Dictionary) -> void:
	session = saved
	_build(Generator.generate(int(saved.state.country.seed)))   # le régime a pu changer depuis
	match session.phase:
		"season": _enter_season()
		"report": _show_report()
		_: _enter_council()

func _state() -> Dictionary:
	return session.state

func _save() -> void:
	if not session.is_empty():
		Save.write(session, save_path)
	_since_save = 0.0

func _replace_state(s: Dictionary) -> void:
	session.state = s
	_save()
	hud.show_state(s)
	if session.phase == "council":
		office.show_goods(s.purse.bought)
		council.open(s, council.step)
	elif session.phase == "season":
		_refresh_field()

# --- Conseil et vote -------------------------------------------------------

func _enter_council(step := "") -> void:
	session.phase = "council"
	_save()
	_show(null)
	hud.quiet()
	leader.frozen = true
	crowd.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	office.camera.current = true
	hud.visible = true
	hud.prompt("")
	hud.show_state(_state())
	admin.show_state(_state())
	office.show_goods(_state().purse.bought)
	council.open(_state(), step)
	council.visible = true
	hud.walking(false)
	hud.beside_council(true)

func _decide(id: String, mode: String) -> void:
	var before := _state()
	var r := Turn.act(before, {"type": "decide", "id": id, "mode": mode})
	if r.has("error"):
		hud.say(r.error)
		return
	session.state = r.state
	_save()
	var w: Dictionary = Labels.words(id)
	_ceremony(mode, w.name, w.pitch)

func _keep(id: String) -> void:
	var r := Turn.act(_state(), {"type": "keep", "id": id})
	if r.has("error"):
		hud.say(r.error)
		return
	_replace_state(r.state)

func _vote_budget(budget: Dictionary, mode: String) -> void:
	var r := Turn.act(_state(), {"type": "budget", "budget": budget, "mode": mode})
	if r.has("error"):
		hud.say(r.error)
		return
	session.state = r.state
	_save()
	var t: Dictionary = GameData.game_texts().budget
	if mode == "free":
		_enter_council()
		hud.say(t.free, 4.0)
	else:
		_ceremony(mode, "Budget %d" % int(_state().year), t.pitch)

## Scène de vote : hémicycle, 49.3 ou décret à signer.
func _ceremony(mode: String, title: String, pitch: String) -> void:
	var s := _state()
	var forced: int = s.taken.filter(func(x): return x.forced).size()
	council.visible = false
	parliament.camera.current = true
	hud.quiet()   # un message resté affiché cacherait le titre de la scène
	if not State.is_democracy(s):
		parliament.play("decree", "Décret", "%s : %s" % [title, Labels.force_text(s, forced - 1)])
	elif mode == "force":
		parliament.play("force", "49.3", "%s : %s" % [title, Labels.force_text(s, forced - 1)])
	else:
		parliament.play("vote", "Adopté", "%s : %s" % [title, pitch])

func _after_vote() -> void:
	if session.get("phase") == "council":
		_enter_council()

func _answer(choice: String) -> void:
	var r := Turn.act(_state(), {"type": "answer", "choice": choice})
	if r.has("error"):
		hud.say(r.error)
		return
	session.state = r.state
	if r.state.fall != null:   # un scandale nié en vain peut coûter le pouvoir en plein Conseil
		session.phase = "report"
		session.report = null
		_show_ending()
		return
	_enter_council()

## Magouille, achat ou dîner : le tiroir reste ouvert.
func _act_in_drawer(action: Dictionary) -> void:
	var r := Turn.act(_state(), action)
	if r.has("error"):
		hud.say(r.error)
		return
	_replace_state(r.state)
	if action.type == "buy":
		hud.say(GameData.game_texts().purse.goods[action.id].pitch, 5.0)

func _answer_quest(action: String) -> void:
	var r := Turn.act(_state(), {"type": action})
	if r.has("error"):
		hud.say(r.error)
		return
	session.state = r.state
	_enter_council("dashboard")

# --- Saison sur l'île ------------------------------------------------------

func _enter_season() -> void:
	if session.phase != "season":
		session.phase = "season"
		session.season_time = 0.0
	_save()
	_show(null)
	council.visible = false
	hud.visible = true
	hud.show_state(_state())
	season = Season.new(session)
	season.reminder.connect(func(): hud.say(Labels.pick(GameData.game_texts().reminder, _state()), 8.0))
	leader.position = island.season_start() + Vector3(0, 1, 0)
	leader.velocity = Vector3.ZERO
	leader.yaw = PI
	leader.remember_safe(leader.position)
	leader.frozen = false
	leader.camera.current = true
	crowd.process_mode = Node.PROCESS_MODE_INHERIT
	_refresh_field()
	hud.walking(true)
	hud.beside_council(false)
	hud.say("Saison %d. Rentrez au palais quand vous voulez terminer l’année." % int(_state().year), 5.0)

func _refresh_field() -> void:
	var s := _state()
	crowd.popularity = State.popularity(s)
	crowd.hidden = s.country.institutions.angerHidden
	var mood := Crowd.mood_for(crowd.popularity, crowd.hidden)
	var tier := Tiers.index(s)
	island.show_tier(tier)
	island.show_goods(s.purse.bought)
	island.show_graffiti(0.6 if mood == "afraid" or tier <= 1 else (0.3 if mood == "hostile" else 0.0))
	var names := {}
	for id in island.sites:
		var w: Variant = Labels.words(id)
		names[id] = w.name if w != null else id
	island.show_progress(s, names)

## Ce que la touche E ferait ici : rentrer, inaugurer ou parler.
func _nearby() -> Dictionary:
	var p := leader.global_position
	var s := _state()
	if p.distance_to(island.door()) < DOOR_RADIUS:
		return {"kind": "end", "text": "E : rentrer au palais et terminer l’année %d" % int(s.year)}
	for id in island.sites:
		if Field.can_inaugurate(s, id) and p.distance_to(island.stand_of(id)) < SITE_RADIUS:
			return {"kind": "inaugurate", "id": id, "text": "E : inaugurer %s" % Labels.words(id).name}
	var c := crowd.nearest(p, Crowd.TALK_RADIUS)
	if c:
		return {"kind": "talk", "citizen": c, "text": "E : parler à l’habitant"}
	return {}

func _process(delta: float) -> void:
	if session.get("phase") != "season" or season == null or leader.frozen:
		return
	season.advance(delta)
	_since_save += delta
	if _since_save > SAVE_EVERY:
		_save()
	_action = _nearby()
	hud.prompt(_action.get("text", ""))

## Tab ouvre et ferme le tableau de bord pendant la promenade, et seulement là. Le pays attend derrière.
func _input(event: InputEvent) -> void:
	if board and (event.is_action_pressed("dashboard") or event.is_action_pressed("ui_cancel")):
		_close_board()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("dashboard") and Dashboard.allowed(session.get("phase", ""), screen != null or leader.frozen):
		_open_board()
		get_viewport().set_input_as_handled()

func _open_board() -> void:
	_mouse_before = Input.mouse_mode
	_action = {}   # sinon E terminerait l'année derrière le tableau
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	leader.frozen = true
	crowd.process_mode = Node.PROCESS_MODE_DISABLED
	hud.prompt("")
	hud.quiet()
	var card := Card.new(1180)
	var view := Dashboard.new(_state(), false)
	view.next.connect(_close_board)
	card.body.add_child(view)
	board = card
	ui.add_child(board)

func _close_board() -> void:
	board.queue_free()
	board = null
	leader.frozen = false
	crowd.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = _mouse_before

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("admin") and _admin_allowed and not session.is_empty():
		admin.visible = not admin.visible
		admin.show_state(_state())
		if admin.visible:
			hud.say(GameData.game_texts().adminOn, 4.0)
	elif event.is_action_pressed("ui_cancel") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("interact") and session.get("phase") == "season" and board == null and not _action.is_empty():
		_interact(_action)

func _interact(a: Dictionary) -> void:
	match a.kind:
		"end": _end_year()
		"inaugurate":
			var r := Turn.act(_state(), {"type": "inaugurate", "id": a.id})
			if r.has("error"):
				hud.say(r.error)
				return
			session.state = r.state
			_save()
			Crowd.confetti(self, island.stand_of(a.id) + Vector3(0, 2, 0))
			hud.say("%s inauguré. Capital +%d." % [Labels.words(a.id).name, int(GameData.field().inauguration.capital)], 4.0)
			hud.show_state(_state())
			_refresh_field()
		"talk":
			# Une fois sur deux un indice sur l'année, sinon une plainte du moment.
			var hint: String = Field.hint(_state()).text if _talks % 2 == 0 else Field.complaint(_state(), _talks / 2)
			_talks += 1
			a.citizen.say(hint, 6.0)
			hud.say("Un habitant : %s" % hint, 7.0)

func _end_year() -> void:
	var r := Turn.act(_state(), {"type": "end"})
	if r.has("error"):
		hud.say(r.error)
		return
	leader.frozen = true
	leader.new_year()
	crowd.process_mode = Node.PROCESS_MODE_DISABLED
	session.state = r.state
	session.report = r.report
	session.phase = "report"
	session.season_time = 0.0
	_save()
	_show_report()

# --- Bilan et fin ----------------------------------------------------------

func _show_report() -> void:
	office.show_goods(_state().purse.bought)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	office.camera.current = true
	council.visible = false
	hud.visible = true
	hud.prompt("")
	hud.walking(false)
	hud.show_state(_state())
	if session.report == null:
		_close_report()
		return
	var report := YearReport.new(_state(), session.report)
	report.close.connect(_close_report)
	_show(report)

func _close_report() -> void:
	session.report = null
	if _state().over != null or _state().fall != null:
		_show_ending()
	else:
		_enter_council()

func _leave_power() -> void:
	session.state = Turn.act(_state(), {"type": "leave"}).state
	_show_ending()

func _cling() -> void:
	session.state = Turn.act(_state(), {"type": "cling"}).state
	_enter_council()

func _show_ending() -> void:
	var s := _state()
	council.visible = false
	var ending := Ending.new(s)
	ending.cling.connect(_cling)
	ending.depart.connect(_leave_power)
	if s.over != null:
		session = {}
		Save.clear(save_path)
	else:
		_save()
	ending.new_country.connect(func(): _open_country(_rng.randi() % 1000000000))
	ending.replay.connect(func():
		_build(Generator.generate(int(s.country.seed)))
		_show_arrival())
	_show(ending)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save()

# --- Partie automatique (vérification de bout en bout) ---------------------

func _shot(dir: String, name: String, frames := 20) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("capture ", name)

func _press(b: Button) -> void:
	b.pressed.emit()

func _autoplay(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await _shot(dir, "01-fiche", 40)
	_show_arrival()
	await _shot(dir, "02-arrivee")
	_start(false)   # première quête refusée, la suivante sera acceptée
	for year in 3:
		var n := "y%d" % (year + 1)
		if _state().offer != null:
			await _shot(dir, n + "-a-quete")
			_answer_quest("accept")
		await _shot(dir, n + "-a-conseil")
		if year == 2:   # pour voir l'écran du scandale
			var s := _state().duplicate(true)
			s.event = "scandale"
			session.state = s
			council.open(s)
			await _shot(dir, n + "-b-scandale")
			_answer(Purse.choices(_state())[-1 if _state().purse.nephew or not State.is_democracy(_state()) else 1].id)
		elif _state().event != null:
			_answer("a" if Turn.can_answer(_state(), "a") else "b")
			await _shot(dir, n + "-b-apres-evenement")
		council.open(_state(), "budget")
		await _shot(dir, n + "-b-budget")
		council.budget_choice.details.pressed.emit()
		for k in 5:
			council.budget_choice.detail.plus.school.pressed.emit()
		await _shot(dir, n + "-b-detail")
		var draft: Dictionary = council.budget_choice.detail.draft
		var cost := Budget.vote_cost(_state(), draft)
		_vote_budget(draft, "free" if cost.free else ("negotiate" if _state().vars.capital >= cost.capital else "force"))
		await _shot(dir, n + "-b-budget-vote", 60)
		parliament.skip()
		await _shot(dir, n + "-c-dossiers")
		for id in _state().desk.ids:
			var o := Turn.options(_state(), id)
			if o.negotiate or o.force:
				council.desk_view.show_folder(id)
				await _shot(dir, n + "-c-ouvert")
				_decide(id, "negotiate" if o.negotiate else "force")
				await _shot(dir, n + "-c-vote", 90)
				parliament.skip()
				break
		_keep(_state().desk.ids[-1])
		await _shot(dir, n + "-c-garde")
		council.open(_state(), "drawer")
		_act_in_drawer({"type": "scheme", "id": _state().purse.offers[0]})
		await _shot(dir, n + "-c-tiroir")
		session.state.purse.cases += 6   # de quoi voir les achats
		for id in [["bureau", "statue"], ["trone", "lustre"], ["portrait", "fontaine"]][year]:
			_act_in_drawer({"type": "buy", "id": id})
		await _shot(dir, n + "-c-achats")
		_enter_season()
		await _shot(dir, n + "-d-terrain", 60)
		for step in ["-d-tableau", "-d-promenade"]:   # la vraie touche, pour ouvrir puis fermer
			for pressed in [true, false]:
				var key := InputEventKey.new()
				key.physical_keycode = KEY_TAB
				key.keycode = KEY_TAB
				key.pressed = pressed
				Input.parse_input_event(key)
			await _shot(dir, n + step, 10)
		var c: Citizen = crowd.citizens[0] if not crowd.citizens.is_empty() else null
		if c:
			leader.position = c.global_position + Vector3(1.5, 1, 1.5)
			await _shot(dir, n + "-e-habitant", 10)
			_interact({"kind": "talk", "citizen": c})
			await _shot(dir, n + "-f-indice", 10)
		season.advance(300.0)
		await _shot(dir, n + "-g-rappel", 10)
		leader.position = island.door() + Vector3(0, 1, 2)
		await _shot(dir, n + "-h-porte", 10)
		_end_year()
		await _shot(dir, n + "-i-bilan")
		if year == 1 and _state().fall == null:
			_state().fall = "defaite"   # pour voir l'écran de choix et « s'accrocher »
		_close_report()
		if _state().fall != null:
			await _shot(dir, n + "-j-chute")
			_cling()
	print("partie automatique : année ", int(_state().year), ", chute : ", _state().fall)
	get_tree().quit()

func _autoworst(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	_start(false)
	var seen := [Tiers.index(_state())]
	for year in 30:
		session.state = Bots.decide(_state(), "pire", year)
		_end_year()
		var tier := Tiers.index(_state())
		if tier in seen:
			continue
		seen.append(tier)
		var n := "an%02d-%s" % [year + 1, Tiers.id_of(tier)]
		await _shot(dir, n + "-bilan")
		_enter_season()
		await _shot(dir, n + "-ile", 60)
	_show(null)
	council.visible = false
	_overview()
	hud.visible = false
	await _shot(dir, "fin-ciel")
	print("pire partie : année ", int(_state().year), ", palier ", Tiers.id_of(Tiers.index(_state())))
	get_tree().quit()
