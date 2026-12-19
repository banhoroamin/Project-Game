extends "res://tests/case.gd"

func test_act_does_not_modify_input() -> void:
	var s := State.new_game(Generator.generate(4))
	var copy := s.duplicate(true)
	Turn.act(s, {type = "decide", id = "debat", mode = "negotiate"})
	Turn.act(s, {type = "end"})
	same(s, copy, "état d'origine modifié")

func test_impossible_action_is_refused() -> void:
	var s := State.new_game(Generator.generate(4))
	s.vars.debt = Budget.debt_ceiling(s)
	var copy := s.duplicate(true)
	var expensive: Dictionary = GameData.rules().decisions.filter(func(d): return d.cost > 0)[0]
	var out := Turn.act(s, {type = "decide", id = expensive.id, mode = "negotiate"})
	check(out.has("error"), "décision sans budget acceptée")
	same(s, copy, "état modifié par une action refusée")
	check(Turn.act(s, {type = "decide", id = "inconnue", mode = "negotiate"}).has("error"), "décision inconnue acceptée")
	check(Turn.act(s, {type = "answer", choice = "a"}).has("error"), "réponse sans événement acceptée")
	s.over = "depart"
	check(Turn.act(s, {type = "end"}).has("error"), "action acceptée après la fin")
