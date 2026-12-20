extends "res://tests/case.gd"

func _country(democracy: bool) -> Dictionary:
	for seed in 400:
		var c := Generator.generate(seed)
		if (c.institutions.regime != "autoritaire") == democracy:
			return c
	return {}

func _texts(node: Node) -> String:
	var out := ""
	for n in node.find_children("*", "", true, false):
		if n is Label or n is Button or n is RichTextLabel:
			out += n.text + "\n"
	return out

func _game(cases := 0, democracy := true) -> Dictionary:
	var s := State.start_game(_country(democracy))
	s.event = null
	s.budgetYear = s.year
	s.purse.cases = cases
	s.purse.offers = ["pont", "neveu", "iles"]
	return s

func test_drawer_is_discreet() -> void:
	var council := Council.new()
	council.open(_game(4), "desk")
	var text := _texts(council)
	check(text.contains("Le tiroir du bas"), "pas de tiroir")
	check(not text.to_lower().contains("valise") and not text.contains("Soupçons"), "le tiroir se voit trop")
	council.open(_game(4), "dashboard")
	check(not _texts(council).to_lower().contains("valise"), "le tableau de bord parle de la caisse noire")
	council.free()

func test_drawer_opens_and_closes() -> void:
	var council := Council.new()
	council.open(_game(), "desk")
	council.find_children("*", "Button", true, false).filter(func(b): return b.text == "Le tiroir du bas")[0].pressed.emit()
	same(council.step, "drawer", "tiroir fermé")
	council.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Refermer"))[0].pressed.emit()
	same(council.step, "desk", "tiroir bloqué")
	council.free()

func test_drawer_shows_the_risk() -> void:
	var s := _game(4)
	s.purse.suspicion = 70.0
	var view := DrawerView.new(s)
	for part in ["4 valises", "Soupçons : 70 sur 100", "Risque de scandale : 5 % par an"]:
		check(_texts(view).contains(part), "absent du tiroir : " + part)
	view.free()
	s.purse.suspicion = 40.0
	view = DrawerView.new(s)
	check(_texts(view).contains("Risque de scandale : aucun"), _texts(view))
	view.free()

func test_scheme_emits() -> void:
	var s := _game()
	var view := DrawerView.new(s)
	var got := []
	view.acted.connect(func(a): got.append(a))
	view.schemes.pont.pressed.emit()
	same(got, [{"type": "scheme", "id": "pont"}], "magouille transmise")
	check(_texts(view).contains("Dette +2 %"), "coût pour le pays caché")
	view.free()
	view = DrawerView.new(Turn.act(s, {"type": "scheme", "id": "pont"}).state)
	check(view.schemes.values().all(func(b): return b.disabled), "deuxième magouille possible")
	view.free()

func test_goods_show_why_locked() -> void:
	var s := _game(1)
	var view := DrawerView.new(s, "spend")
	check(view.goods.bureau.disabled and view.goods.bureau.text.contains("Il manque 2 valises"), view.goods.bureau.text)
	check(view.goods.portrait2.text.contains("Il faut d’abord : Portrait géant"), view.goods.portrait2.text)
	check(view.goods.portrait.text.contains("Il manque 1 valise") and not view.goods.portrait.text.contains("valises"), view.goods.portrait.text)
	view.free()
	s.purse.cases = 6
	s.purse.bought = ["trone"]
	view = DrawerView.new(s, "spend")
	check(view.goods.trone.disabled and view.goods.trone.text.contains("À vous"), "achat possédé")
	check(view.goods.statue.text.contains("Colère +2"), "colère de la statue cachée")
	var got := []
	view.acted.connect(func(a): got.append(a))
	view.goods.bureau.pressed.emit()
	view.dinner.pressed.emit()
	same(got, [{"type": "buy", "id": "bureau"}, {"type": "dinner"}], "achats transmis")
	view.free()
	s = _game(6, false)
	view = DrawerView.new(s, "spend")
	check(not _texts(view).contains("Colère"), "colère montrée en dictature")
	view.free()

func _scandal(democracy: bool, anger: float) -> Dictionary:
	var s := _game(3, democracy)
	s.purse.schemes = [{"id": "pont", "year": s.year - 1}]
	s.purse.suspicion = 80.0
	s.event = "scandale"
	s.vars.anger = anger
	return s

func test_scandal_screen() -> void:
	var view := EventView.new(_scandal(true, 40.0))
	var text := _texts(view)
	for part in ["Le scandale du pont", "Nier", "Accuser le stagiaire", "Sacrifier le neveu", "50 %", "Confiance −14", "Confiance −6"]:
		check(text.contains(part), "absent du scandale : " + part)
	check(not text.contains("perdre le pouvoir"), "chute annoncée à tort")
	var buttons := view.find_children("*", "Button", true, false)
	same(buttons.map(func(b): return b.disabled), [false, false, true], "neveu sacrifié sans neveu")
	var got := []
	view.answered.connect(func(c): got.append(c))
	buttons[1].pressed.emit()
	same(got, ["intern"], "réponse transmise")
	view.free()
	view = EventView.new(_scandal(true, 60.0))
	check(_texts(view).contains("vous perdez le pouvoir"), "chute possible non annoncée")
	view.free()

func test_scandal_in_dictatorship() -> void:
	var view := EventView.new(_scandal(false, 90.0))
	same(view.find_children("*", "Button", true, false).size(), 1, "choix en dictature")
	check(not _texts(view).contains("Colère"), "colère montrée en dictature")
	check(_texts(view).contains("prix de la transparence"), "prix absent")
	view.free()

func test_ending_counts_cases() -> void:
	var s := _game(3)
	s = Turn.act(s, {"type": "leave"}).state
	var ending := Ending.new(s)
	check(_texts(ending).contains("3 valises"), "valises oubliées")
	ending.free()
	s.purse.cases = 0
	ending = Ending.new(s)
	check(not _texts(ending).contains("valise"), "valises inventées")
	ending.free()

func test_report_announces_suspicion() -> void:
	var s := _game()
	s.purse.suspicion = 70.0
	var r := Turn.act(s, {"type": "end"})
	var report := YearReport.new(r.state, r.report)
	check(GameData.game_texts().suspicion.any(func(t): return _texts(report).contains(t)), "avertissement absent du bilan")
	report.free()
