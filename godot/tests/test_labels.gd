extends "res://tests/case.gd"

func test_numbers_are_french() -> void:
	same(Labels.number(12345.67), "12%s345,7" % Labels.THIN_SPACE, "milliers et dixièmes")
	same(Labels.number(-0.3), "-0,3", "négatif")
	same(Labels.signed(-1.25), "−1,3", "signe moins")
	same(Labels.whole(1999.6), "2%s000" % Labels.THIN_SPACE, "entier")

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
