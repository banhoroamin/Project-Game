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
		if n is Label or n is Button:
			out += n.text + "\n"
	return out

## Une partie au Conseil, budget voté, sans événement.
func _ready_desk(c: Dictionary, ids := []) -> Dictionary:
	var s := State.start_game(c)
	s.budgetYear = s.year
	if not ids.is_empty():
		s.desk.ids = ids
	return s

func _buttons(node: Node, start: String) -> Array:
	return node.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with(start))

func test_steps_follow_each_other() -> void:
	var s := Admin.trigger_event(State.start_game(Generator.generate(4)), "formulaire")
	var council := Council.new()
	council.open(s)
	same(council.step, "event", "l'événement d'abord")
	s = Turn.act(s, {"type": "answer", "choice": "a"}).state
	council.open(s)
	same(council.step, "dashboard", "puis le tableau de bord")
	council.open(s)
	same(council.step, "budget", "puis le budget")
	s = Turn.act(s, {"type": "budget", "budget": s.budget, "mode": "free"}).state
	council.open(s)
	same(council.step, "desk", "puis les dossiers")
	council.free()

func test_dossiers_wait_for_the_budget() -> void:
	var council := Council.new()
	council.open(State.start_game(Generator.generate(4)), "desk")
	check(council.step != "desk", "dossiers ouverts avant le budget")
	council.free()

func test_event_comes_first() -> void:
	var s := Admin.trigger_event(State.start_game(Generator.generate(4)), "formulaire")
	var council := Council.new()
	council.open(s, "desk")
	check(council.event_view != null and council.desk_view == null, "dossiers proposés avant de répondre à l'événement")
	check(_texts(council).contains(Labels.event_words("formulaire").a), "réponse a absente")
	var got := []
	council.answered.connect(func(choice): got.append(choice))
	_buttons(council, Labels.event_words("formulaire").a)[0].pressed.emit()
	same(got, ["a"], "réponse transmise")
	council.free()

func test_desk_shows_closed_folders() -> void:
	var view := DeskView.new(_ready_desk(Generator.generate(4), ["justice", "impots", "puces", "centrale"]))
	same(view.folders.size(), 4, "chemises")
	var text := _texts(view.folders.justice.get_parent())
	check(text.contains("Parquet anticorruption") and text.contains("Capital −4"), "nom et prix : " + text)
	check(not text.contains("Trois de vos ministres") and not text.contains("Corruption"), "la chemise fermée en dit trop")
	check(_texts(view.folders.puces.get_parent()).contains("Sans débat"), "mesure gratuite")
	view.free()

func test_folder_opens() -> void:
	var s := _ready_desk(Generator.generate(4), ["justice", "impots", "puces", "centrale"])
	var view := DeskView.new(s)
	view.folders.justice.pressed.emit()
	var text := _texts(view.opened)
	for part in ["Trois de vos ministres", "Dans 2 ans", "Négocier", "49.3", "Garder pour l’an prochain", "Retour aux dossiers"]:
		check(text.contains(part), "absent du dossier ouvert : " + part)
	view.show_folder("impots")
	check(not _texts(view.opened).contains("Trois de vos ministres"), "deux dossiers ouverts")
	var got := []
	view.decided.connect(func(id, mode): got.append([id, mode]))
	view.kept.connect(func(id): got.append(id))
	_buttons(view.opened, "Décider")[0].pressed.emit()
	_buttons(view.opened, "Garder")[0].pressed.emit()
	same(got, [["impots", "negotiate"], "impots"], "choix transmis")
	view.free()

func test_taken_folder_stays_signed() -> void:
	var s := _ready_desk(Generator.generate(4), ["impots", "puces", "centrale", "justice"])
	s = Turn.act(s, {"type": "decide", "id": "impots", "mode": "negotiate"}).state
	s = Turn.act(s, {"type": "keep", "id": "justice"}).state
	var view := DeskView.new(s)
	check(_texts(view.folders.impots.get_parent()).contains("Signé"), "dossier signé non marqué")
	check(_texts(view.folders.justice.get_parent()).contains("Gardé"), "dossier gardé non marqué")
	view.show_folder("impots")
	same(_buttons(view.opened, "Décider").size() + _buttons(view.opened, "Garder").size(), 0, "on signe deux fois")
	view.free()

func test_budget_three_choices() -> void:
	var s := State.start_game(Generator.generate(4))
	var view := BudgetChoice.new(s)
	var got := []
	view.voted.connect(func(b, mode): got.append([b, mode]))
	view.renew.pressed.emit()
	view.tighten.pressed.emit()
	view.spend.pressed.emit()
	same(got, [[s.budget, "free"], [Budget.preset(s, -1), "free"], [Budget.preset(s, 1), "free"]], "budgets transmis")
	check(view.detail == null, "détail ouvert d'office")
	view.details.pressed.emit()
	check(view.detail != null and view.detail.plus.size() == 9, "détail incomplet")
	view.detail.renew.pressed.emit()
	same(got.size(), 4, "vote depuis le détail")
	_buttons(view, "Retour")[0].pressed.emit()
	check(view.detail == null and view.renew != null, "retour impossible")
	view.free()

func test_hides_anger_in_dictatorship() -> void:
	var s := _ready_desk(_country("autoritaire"), ["debat", "justice", "base", "retraites"])
	var view := DeskView.new(s)
	var all := _texts(view)
	for id in s.desk.ids:
		view.show_folder(id)
		all += _texts(view)
		for r in view.find_children("*", "RichTextLabel", true, false):
			all += r.text
	check(all.contains("Décret"), "pas de bouton Décret en dictature")
	check(not all.contains("Colère") and not all.contains("49.3"), "la colère ou le 49.3 sont montrés en dictature")
	view.free()

## Le pays peut basculer en dictature avec des dossiers déjà tirés.
func test_regime_change_with_drawn_desk() -> void:
	var s := _ready_desk(Generator.generate(4), ["elections", "debat", "puces", "impots"])
	s.country.institutions.regime = "autoritaire"
	s.country.institutions.angerHidden = true
	var view := DeskView.new(s)
	check(_texts(view).contains("Impossible sous ce régime."), "élections encore proposées")
	view.show_folder("elections")
	same(_buttons(view.opened, "Négocier").size(), 0, "élections possibles")
	view.free()

func test_no_buttons_when_lenders_refuse() -> void:
	var s := _ready_desk(Generator.generate(4), ["centrale", "puces", "debat", "impots"])
	s.vars.debt = Budget.debt_ceiling(s)
	var view := DeskView.new(s)
	view.show_folder("centrale")
	check(_texts(view.opened).contains("Vos prêteurs refusent."), "raison absente")
	same(_buttons(view.opened, "Négocier").size() + _buttons(view.opened, "49.3").size(), 0, "bouton proposé sans budget")
	view.free()

func test_can_always_leave() -> void:
	var s := _ready_desk(Generator.generate(4), ["centrale", "achats", "regions", "justice"])
	s.vars.debt = Budget.debt_ceiling(s) + 30
	s.vars.capital = 0.0
	var council := Council.new()
	council.open(s, "desk")
	var got := []
	council.leave.connect(func(): got.append(1))
	var out: Button = _buttons(council, "Sortir sur le terrain")[0]
	check(not out.disabled, "sortie bloquée")
	out.pressed.emit()
	same(got.size(), 1, "sortie transmise")
	council.free()

## Une chemise fait environ 285 pixels de large : même le nom le plus long doit y tenir sur deux lignes.
func test_longest_names_fit() -> void:
	var font := ThemeDB.fallback_font
	for d in GameData.rules().decisions:
		var wide := font.get_string_size(Labels.words(d.id).name, HORIZONTAL_ALIGNMENT_LEFT, -1, DeskView.NAME_SIZE).x
		check(wide <= 2 * 240 * 0.9, "nom trop long : " + d.id)

func test_quest_offer_never_blocks_the_council() -> void:
	var s := _ready_desk(Generator.generate(4))
	check(s.offer != null, "pas de quête à ignorer")
	var council := Council.new()
	council.open(s, "desk")
	same(council.desk_view.folders.size(), 4, "dossiers cachés par la quête")
	council.free()

func test_budget_buttons_change_the_draft() -> void:
	var s := State.start_game(Generator.generate(4))
	var view := BudgetView.new(s)
	var got := []
	view.voted.connect(func(b, mode): got.append([b.spending.school, mode]))
	for i in 2:
		view.plus.school.pressed.emit()
	check(view.force.visible == false, "49.3 proposé pour un petit changement")
	view.adopt.pressed.emit()
	same(got, [[s.budget.spending.school + 1.0, "free"]], "brouillon transmis")
	for i in 6:
		view.plus.school.pressed.emit()
	check(view.force.visible, "passage en force absent pour un gros changement")
	same(view.adopt.disabled, s.vars.capital < Budget.vote_cost(s, view.draft).capital, "négocier selon le capital")
	for i in 100:
		view.minus.school.pressed.emit()
	check(view.draft.spending.school >= 0, "dépense négative")
	view.free()

## Une mesure peut se fermer en cours d'année : la dette baisse, il n'y a plus rien à renégocier.
func test_closed_by_the_situation_says_why() -> void:
	var s := _ready_desk(Generator.generate(4), ["dette", "impots", "puces", "centrale"])
	s.vars.debt = 10.0
	same(Turn.options(s, "dette").reason, "tier", "raison")
	check(DeskView.status(s, Turn.find_decision("dette"), Turn.options(s, "dette")) != "", "dossier fermé sans explication")

func test_tightening_announces_anger() -> void:
	for seed in [4, 0]:
		var view := BudgetChoice.new(State.start_game(Generator.generate(seed)))
		same(view.tighten.text.contains("Colère en hausse"), seed == 4, "colère annoncée, graine %d" % seed)
		check(not view.spend.text.contains("Colère en hausse"), "colère annoncée à tort")
		view.free()
