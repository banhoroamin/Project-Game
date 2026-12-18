extends "res://tests/case.gd"

func test_numbers_match() -> void:
	var want: Dictionary = fixture("labels")
	same([0, 0.04, 0.05, -0.05, 1.25, -3.25, 12345.6, 1234, 999.95, -0.3].map(func(v): return Labels.number(v)), want.numbers, "nombres en français")

func test_effect_parts_match() -> void:
	var want: Dictionary = fixture("labels")
	for d in GameData.rules().decisions:
		same([Labels.effect_parts(d.effects, false), Labels.effect_parts(d.effects, true)], want.decisions[d.id], "mesure " + d.id)
	for e in GameData.rules().events:
		same([Labels.effect_parts(e.a, false), Labels.effect_parts(e.a, true), Labels.effect_parts(e.b, false), Labels.effect_parts(e.b, true)], want.events[e.id], "événement " + e.id)

func test_no_anger_text_in_dictatorship() -> void:
	for d in GameData.rules().decisions:
		for p in Labels.effect_parts(d.effects, true):
			check(p.key != "anger" and not p.text.begins_with("Colère"), "colère montrée pour " + d.id)
	for e in GameData.rules().events:
		for choice in ["a", "b"]:
			for p in Labels.effect_parts(e[choice], true):
				check(p.key != "anger", "colère montrée pour l'événement " + e.id)

func test_hidden_force_cost_comes_from_list() -> void:
	var c: Dictionary = {}
	for seed in 400:
		c = Generator.generate(seed)
		if c.institutions.angerHidden:
			break
	var text := Labels.force_cost(State.new_game(c))
	check(GameData.game_texts().forceHidden.has(text), "texte du décret hors de la liste : " + text)
	check(not text.contains("Colère"), "la colère est montrée en dictature")
