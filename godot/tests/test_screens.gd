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
	var s := Ambitions.start_game(c, Ambitions.propose(c)[0].id)
	var report: Variant = null
	while s.over == null:
		if s.event != null:
			s = Turn.act(s, {"type": "answer", "choice": "a" if Turn.can_answer(s, "a") else "b"}).state
		var r := Turn.act(s, {"type": "decide", "id": "impots", "mode": "force"})
		if not r.has("error"):
			s = r.state
		var end := Turn.act(s, {"type": "end"})
		s = end.state
		report = end.report
	return {"state": s, "report": report}

func test_every_screen_builds() -> void:
	for regime in ["parlementaire", "autoritaire"]:
		var c := _country(regime)
		var game := _played(c)
		var s: Dictionary = game.state
		var nodes: Array[Node] = [Sheet.new(c, {}), Sheet.new(c, {"state": s}), Arrival.new(c), YearReport.new(s, game.report), Ending.new(s), Hud.new(), AdminPanel.new()]
		nodes[5].show_state(s)
		nodes[6].show_state(s)
		check(_texts(nodes[4]).contains(GameData.game_texts().endings[s.over]), "fin sans son texte")
		check(_texts(nodes[2]).contains("Que promettez-vous au pays ?"), "arrivée sans promesse")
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
