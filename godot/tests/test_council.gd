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

func test_council_lists_every_decision() -> void:
	var council := Council.new()
	council.open(State.new_game(Generator.generate(4)))
	same(council.cards.size(), GameData.rules().decisions.filter(func(d): return not d.has("tierMin") and not d.has("tierMax")).size(), "une carte par mesure")
	check(council.event_panel == null, "événement affiché sans événement")
	council.free()

func test_event_comes_first() -> void:
	var s := Admin.trigger_event(State.new_game(Generator.generate(4)), "formulaire")
	var council := Council.new()
	council.open(s)
	check(council.event_panel != null, "l'événement n'est pas affiché")
	same(council.cards.size(), 0, "mesures proposées avant de répondre à l'événement")
	check(_texts(council).contains(Labels.event_words("formulaire").a), "réponse a absente")
	council.free()

func test_force_button_hides_anger_in_dictatorship() -> void:
	var council := Council.new()
	council.open(State.new_game(_country("autoritaire")))
	var text := _texts(council)
	check(text.contains("Décret"), "pas de bouton Décret en dictature")
	check(not text.contains("Colère"), "la colère est montrée en dictature")
	check(not text.contains("49.3"), "49.3 proposé en dictature")
	council.free()

func test_no_buttons_when_lenders_refuse() -> void:
	var s := State.new_game(Generator.generate(4))
	s.vars.debt = Budget.debt_ceiling(s)
	var council := Council.new()
	council.open(s)
	var expensive: Dictionary = GameData.rules().decisions.filter(func(d): return d.cost > 0)[0]
	var card: Control = council.cards[expensive.id]
	check(_texts(card).contains("Vos prêteurs refusent."), "raison absente")
	same(card.find_children("*", "Button", true, false).size(), 0, "bouton proposé sans budget")
	council.free()

func test_decision_emits_choice() -> void:
	var council := Council.new()
	council.open(State.new_game(Generator.generate(4)))
	var got := []
	council.decided.connect(func(id, mode): got.append([id, mode]))
	var button: Button = council.cards["debat"].find_children("*", "Button", true, false)[0]
	button.pressed.emit()
	same(got, [["debat", "negotiate"]], "choix transmis")
	council.free()

func test_answer_can_reopen_council() -> void:
	var s := Admin.trigger_event(State.new_game(Generator.generate(4)), "formulaire")
	var council := Council.new()
	council.open(s)
	council.answered.connect(func(choice): council.open((Turn.act(s, {type = "answer", choice = choice}).state)))
	var button: Button = council.event_panel.find_children("*", "Button", true, false)[0]
	button.pressed.emit()
	same(council.cards.size(), GameData.rules().decisions.filter(func(d): return not d.has("tierMin") and not d.has("tierMax")).size(), "le Conseil ne s'ouvre pas après la réponse")
	council.free()

func test_resigning_needs_two_clicks() -> void:
	var council := Council.new()
	council.open(State.new_game(Generator.generate(4)))
	var got := []
	council.resign.connect(func(): got.append(1))
	var button: Button = council.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Quitter le pouvoir"))[0]
	button.pressed.emit()
	same(got.size(), 0, "départ au premier clic")
	button.pressed.emit()
	same(got.size(), 1, "départ au deuxième clic")
	council.free()

func test_quest_offer_never_blocks_the_council() -> void:
	var s := State.start_game(Generator.generate(4))
	var council := Council.new()
	council.open(s)
	check(_texts(council).contains(Labels.quest_text(s, s.offer).name), "quête non proposée")
	same(council.cards.size(), GameData.rules().decisions.filter(func(d): return not d.has("tierMin") and not d.has("tierMax")).size(), "mesures cachées par la quête")
	var got := []
	council.quest.connect(func(action): got.append(action))
	for b in council.find_children("*", "Button", true, false):
		if b.text.begins_with("Accepter") or b.text.begins_with("Refuser"):
			b.pressed.emit()
	same(got, ["accept", "refuse"], "réponse transmise")
	council.open(Turn.act(s, {"type": "accept"}).state)
	check(_texts(council).contains("Abandonner"), "abandon impossible")
	council.free()

func test_council_opens_on_budget_with_one_click_renewal() -> void:
	var s := State.start_game(Generator.generate(4))
	var council := Council.new()
	council.open(s)
	check(council.budget_view != null and council.tabs.current_tab == 0, "le Conseil ne s'ouvre pas sur le budget")
	var got := []
	council.voted.connect(func(b, mode): got.append([b, mode]))
	council.budget_view.renew.pressed.emit()
	same(got, [[s.budget, "free"]], "budget reconduit tel quel")
	council.open(Turn.act(s, {"type": "budget", "budget": s.budget, "mode": "free"}).state)
	check(council.tabs.current_tab != 0, "le budget voté reste devant")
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

func test_council_always_offers_something() -> void:
	var s := State.start_game(Generator.generate(4))
	s.vars.debt = Budget.debt_ceiling(s)
	s.vars.capital = 0.0
	var council := Council.new()
	council.open(s)
	var active := council.find_children("*", "Button", true, false).filter(func(b): return not b.disabled and not b.text.begins_with("Sortir") and not b.text.begins_with("Quitter"))
	check(active.size() > 0, "plus rien à faire au Conseil")
	council.free()

func test_extreme_measures_come_first() -> void:
	for tier in [0, 6]:
		var s := State.new_game(Generator.generate(4))
		s.tier = tier
		var council := Council.new()
		council.open(s)
		for id in (["coco", "billets", "drapeau"] if tier == 0 else ["accueil", "rachat", "espace"]):
			check(council.cards[id].get_index() < 2, "mesure rare enterrée en bas de liste : " + id)
		council.free()
