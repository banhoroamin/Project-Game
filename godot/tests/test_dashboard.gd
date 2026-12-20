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

func _buttons(node: Node, start: String) -> Array:
	return node.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with(start))

## Une partie d'un an, sans événement en cours.
func _second_year(c: Dictionary) -> Dictionary:
	var s := State.start_game(c)
	s.event = null
	s = Turn.act(s, {"type": "end"}).state
	s.event = null
	s.fall = null
	return s

func test_changes_compare_with_last_year() -> void:
	var s := State.start_game(Generator.generate(4))
	same(Snapshot.changes(s), {}, "évolution dès la première année")
	var trust: float = s.vars.trust
	s = _second_year(Generator.generate(4))
	s.vars.trust += 7.0
	same(Snapshot.changes(s).trust, s.vars.trust - trust, "évolution de la confiance")
	s.event = null
	s = Turn.act(s, {"type": "end"}).state
	check(s.last.trust != trust, "toujours comparé à la première année")

func test_take_reads_the_whole_country() -> void:
	var s := State.start_game(Generator.generate(4))
	var p := Snapshot.take(s)
	same(p.deficit, Budget.deficit(s), "déficit")
	same(p.receipts, Budget.receipts(s), "recettes totales")
	same(p.extraReceipts, s.vars.receipts, "recettes des mesures")
	same(p.rank, Tiers.rank(s), "rang")
	same(p.energy, s.vars.energy, "énergie")

func _flat(s: Dictionary) -> Dictionary:
	s.last = Snapshot.take(s)
	return s

func test_headline() -> void:
	var s := _flat(_second_year(_country("parlementaire")))
	same(Snapshot.headline(s), {"best": null, "worst": null}, "rien n'a bougé")
	s.last.stability -= 12.0
	s.last.trust += 9.0
	same(Snapshot.headline(s), {"best": "stability", "worst": "trust"}, "hausse et baisse")
	s.last.anger -= 20.0
	same(Snapshot.headline(s).worst, "anger", "la colère compte à l'envers")

func test_headline_never_tells_anger_in_dictatorship() -> void:
	var s := _flat(_second_year(_country("autoritaire")))
	s.last.anger -= 30.0
	same(Snapshot.headline(s), {"best": null, "worst": null}, "la colère masquée se devine")

func test_dashboard_shows_everything() -> void:
	var board := Dashboard.new(_second_year(_country("parlementaire")), true)
	var text := _texts(board)
	for part in ["Richesse", "Argent", "Pouvoir", "Savoir et ressources", "Monde", "En cours", "Par habitant", "Croissance", "Chômage", "Rang mondial", "Limite des prêteurs",
			"Recettes", "Dépenses", "Capital", "Stabilité", "Colère", "Confiance", "Corruption", "Prochaine élection", "Éducation", "Équipements", "Énergie locale", "Matériaux", "Puces", "Logiciels",
			"Bloc Nord", "Bloc Sud", "Bloc Est", "Bloc Ouest"]:
		check(text.contains(part), "absent du tableau de bord : " + part)
	board.free()

func test_dashboard_hides_anger() -> void:
	var s := _flat(_second_year(_country("autoritaire")))
	s.last.anger -= 33.0
	var board := Dashboard.new(s, true)
	check(_texts(board).contains("Non disponible"), "colère affichée")
	check(not board.marks.has("anger"), "l'évolution de la colère est montrée")
	board.free()

func test_change_colors() -> void:
	var s := _flat(_second_year(_country("parlementaire")))
	s.last.debt -= 10.0
	s.last.education -= 4.0
	s.last.rank += 6
	var board := Dashboard.new(s, true)
	same(board.marks.debt.good, false, "dette en hausse")
	same(board.marks.education.good, true, "école en hausse")
	same(board.marks.rank.good, true, "rang gagné")
	check(not board.marks.has("trust"), "flèche sans changement")
	board.free()
	board = Dashboard.new(State.start_game(Generator.generate(4)), true)
	same(board.marks, {}, "flèches la première année")
	board.free()

func test_quest_and_resign_live_here() -> void:
	var s := State.start_game(Generator.generate(4))
	var board := Dashboard.new(s, true)
	var got := []
	board.quest.connect(func(a): got.append(a))
	board.resign.connect(func(): got.append("resign"))
	_buttons(board, "Accepter")[0].pressed.emit()
	_buttons(board, "Refuser")[0].pressed.emit()
	var quit: Button = _buttons(board, "Quitter le pouvoir")[0]
	quit.pressed.emit()
	same(got, ["accept", "refuse"], "départ au premier clic")
	quit.pressed.emit()
	same(got, ["accept", "refuse", "resign"], "choix transmis")
	board.free()
	s = Turn.act(s, {"type": "accept"}).state
	board = Dashboard.new(s, true)
	same(_buttons(board, "Abandonner").size(), 1, "abandon impossible")
	board.free()
	board = Dashboard.new(s, false)
	same(_buttons(board, "Abandonner").size() + _buttons(board, "Quitter").size(), 0, "décisions prises en promenade")
	board.free()

func test_council_starts_on_dashboard() -> void:
	var s := State.start_game(Generator.generate(4))
	var council := Council.new()
	council.open(s)
	same(council.step, "dashboard", "première étape")
	check(_texts(council).contains("Passer au budget"), "pas de suite proposée")
	_buttons(council, "Passer au budget")[0].pressed.emit()
	same(council.step, "budget", "deuxième étape")
	_buttons(council, "Tableau de bord")[0].pressed.emit()
	same(council.step, "dashboard", "retour au tableau de bord")
	s.budgetYear = s.year
	council.open(s)
	same(council.step, "desk", "le tableau de bord revient sans cesse")
	s = s.duplicate(true)
	s.year += 1
	council.open(s)
	same(council.step, "dashboard", "nouvelle année")
	council.free()

func test_only_allowed_while_walking() -> void:
	check(Dashboard.allowed("season", false), "interdit en promenade")
	for x in [["season", true], ["council", false], ["report", false], ["", false]]:
		check(not Dashboard.allowed(x[0], x[1]), "permis pendant : %s" % str(x))

func test_hud_is_light() -> void:
	var hud := Hud.new()
	var s := State.start_game(_country("parlementaire"))
	hud.show_state(Turn.act(s, {"type": "accept"}).state)
	var text := _texts(hud)
	for part in [str(int(s.year)), Labels.tier_name(s), "Capital", "Dette", "Colère", "Stabilité"]:
		check(text.contains(part), "absent du bandeau : " + part)
	for part in ["Prospérité", "Autonomie", Labels.quest_text(s, s.offer).name, "sur 195"]:
		check(not text.contains(part), "en trop dans le bandeau : " + part)
	hud.free()
