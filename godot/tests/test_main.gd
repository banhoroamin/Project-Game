extends "res://tests/case.gd"

const PATH := "user://test_main.json"

## La scène principale, sans la lancer : juste ce qu'il faut pour une promenade.
func _walk(bought := []) -> Node:
	var main: Node = load("res://main.gd").new()
	main.save_path = PATH
	var s := State.start_game(Generator.generate(4))
	s.event = null
	s.purse.bought = bought
	main.session = {"state": s, "report": null, "phase": "season", "season_time": 0.0}
	main.leader = Leader.new()
	main.crowd = Crowd.new()
	main.hud = Hud.new()
	main.ui = CanvasLayer.new()
	main.office = Office.new()
	main.council = Council.new()
	main.admin = AdminPanel.new()
	main.ui.add_child(main.admin)
	for n in [main.leader, main.crowd, main.hud, main.ui, main.office, main.council]:
		main.add_child(n)
	return main

func _done(main: Node) -> void:
	main.free()
	Save.clear(PATH)

func _key(action: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e

## Devant la porte, on ouvre le tableau de bord, puis on appuie sur E : l'année ne doit pas finir.
func test_e_does_nothing_behind_the_board() -> void:
	var main := _walk()
	main._action = {"kind": "end", "text": ""}
	main._open_board()
	var year: int = main.session.state.year
	main._unhandled_input(_key("interact"))
	same([main.session.phase, main.session.state.year], ["season", year], "année terminée derrière le tableau")
	main._close_board()
	main._unhandled_input(_key("interact"))
	same(main.session.phase, "season", "ancienne action encore armée")
	check(not main.leader.frozen, "promenade bloquée après le tableau")
	_done(main)

func test_report_keeps_the_office_decorated() -> void:
	var main := _walk(["trone"])
	main.session.report = Turn.act(main.session.state, {"type": "end"}).report
	main._show_report()
	check(not main.office.describe().chair, "trône oublié pendant le bilan")
	_done(main)
