extends "res://tests/case.gd"

func _country(regime: String) -> Dictionary:
	for seed in 400:
		var c := Generator.generate(seed)
		if c.institutions.regime == regime:
			return c
	return {}

func _texts(node: Node) -> String:
	var out := ""
	for n in node.find_children("*", "", true, false):
		if n is Label or n is Button or n is RichTextLabel:
			out += n.text + "\n"
	return out

func _played(c: Dictionary) -> Dictionary:
	var s := State.start_game(c)
	var report: Variant = null
	for i in 12:
		if s.fall != null:
			s = Turn.act(s, {"type": "cling"}).state
		if s.event != null:
			s = Turn.act(s, {"type": "answer", "choice": "a" if Turn.can_answer(s, "a") else "b"}).state
		var r := Turn.act(s, {"type": "decide", "id": "impots", "mode": "force"})
		if not r.has("error"):
			s = r.state
		var end := Turn.act(s, {"type": "end"})
		s = end.state
		report = end.report
	return {"state": Turn.act(s, {"type": "leave"}).state, "report": report}

func test_every_screen_builds() -> void:
	for regime in ["parlementaire", "autoritaire"]:
		var c := _country(regime)
		var game := _played(c)
		var s: Dictionary = game.state
		var nodes: Array[Node] = [Sheet.new(c, {}), Sheet.new(c, {"state": s}), Arrival.new(c), YearReport.new(s, game.report), Ending.new(s), Hud.new(), AdminPanel.new()]
		nodes[5].show_state(s)
		nodes[6].show_state(s)
		check(_texts(nodes[4]).contains(GameData.game_texts().endings[s.over]), "fin sans son texte")
		check(_texts(nodes[2]).contains("Refuser poliment"), "arrivée sans quête")
		for n in nodes:
			n.free()

func test_hud_hides_anger_in_dictatorship() -> void:
	var hud := Hud.new()
	var s := State.new_game(_country("autoritaire"))
	hud.show_state(s)
	var text := _texts(hud)
	check(text.contains("Colère  Non disponible"), "colère affichée en dictature : " + text)
	hud.show_state(State.new_game(_country("parlementaire")))
	check(not _texts(hud).contains("Non disponible"), "colère cachée en démocratie")
	hud.free()

func test_fall_screen_offers_both_choices() -> void:
	for regime in ["parlementaire", "autoritaire"]:
		var s := State.new_game(_country(regime))
		Power.fall(s, "revolte")
		var ending := Ending.new(s)
		var text := _texts(ending)
		check(text.contains("Partir") and text.contains("S’accrocher au fauteuil"), "choix absent")
		check(text.contains("Richesse"), "le coût n'est pas écrit")
		if regime == "autoritaire":
			check(not text.contains("Colère"), "colère montrée en dictature")
		var got := []
		ending.cling.connect(func(): got.append("cling"))
		ending.depart.connect(func(): got.append("depart"))
		for b in ending.find_children("*", "Button", true, false):
			b.pressed.emit()
		got.sort()
		same(got, ["cling", "depart"], "choix transmis")
		ending.free()

func test_outdated_save_is_explained() -> void:
	var sheet := Sheet.new(Generator.generate(4), {}, true)
	check(_texts(sheet).contains("ancienne Constitution"), "le joueur n'est pas prévenu")
	sheet.free()

func test_budget_view_hides_anger_in_dictatorship() -> void:
	var s := State.new_game(_country("autoritaire"))
	var view := BudgetView.new(s)
	for i in 12:
		view.plus.school.pressed.emit()
	check(not _texts(view).contains("Colère"), "colère montrée : " + _texts(view))
	check(_texts(view).contains("Décret"), "décret absent")
	view.free()

func test_huge_debt_stays_readable() -> void:
	var s := State.new_game(_country("parlementaire"))
	s.vars.debt = 987.0
	var hud := Hud.new()
	hud.show_state(s)
	check(_texts(hud).contains("Dette 987 %"), _texts(hud))
	hud.free()

func test_report_button_never_scrolls_away() -> void:
	var game := _played(_country("parlementaire"))
	var view := YearReport.new(game.state, game.report)
	var scroll := view.find_children("*", "ScrollContainer", true, false)
	same(scroll.size(), 1, "le bilan ne défile pas")
	if scroll.size() == 1:
		check(scroll[0].find_children("*", "Button", true, false).is_empty(), "le bouton défile avec le texte")
	check(not view.find_children("*", "Button", true, false).is_empty(), "bouton absent")
	view.free()

func test_negative_debt_is_called_reserves() -> void:
	var hud := Hud.new()
	var s := State.new_game(Generator.generate(4))
	s.vars.debt = -82.0
	hud.show_state(s)
	check(_texts(hud).contains("Réserves 82 %"), "dette négative mal écrite")
	hud.free()

## Sur un grand écran, les textes grandissent avec la fenêtre au lieu de rester à la taille d'un 1280 × 720.
func test_text_grows_with_the_window() -> void:
	same(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items", "textes minuscules sur un grand écran")
	same(ProjectSettings.get_setting("display/window/stretch/aspect"), "expand", "bandes noires")
