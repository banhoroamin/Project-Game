extends "res://tests/case.gd"

func _fallen(cause: String) -> Dictionary:
	var s := State.new_game(Generator.generate(4))
	Power.fall(s, cause)
	return s

func test_fall_blocks_everything_but_the_choice() -> void:
	check(Turn.act(_fallen("revolte"), {"type": "end"}).has("error"), "l'année passe malgré la chute")
	check(Turn.act(_fallen("revolte"), {"type": "decide", "id": "debat", "mode": "negotiate"}).has("error"), "décision prise malgré la chute")
	same(Turn.act(_fallen("revolte"), {"type": "leave"}).state.over, "revolte", "partir termine la partie")

func test_clinging_always_works_and_always_hurts() -> void:
	var before := _fallen("revolte")
	var after: Dictionary = Turn.act(before, {"type": "cling"}).state
	same(after.over, null, "la partie continue")
	same(after.fall, null, "la chute est passée")
	same(after.vars.gdp, before.vars.gdp * 0.96, "richesse")
	same(after.vars.stability, before.vars.stability - 12, "stabilité")
	same(after.vars.trust, before.vars.trust - 12, "confiance")
	same(after.vars.nord, maxf(0, before.vars.nord - 8), "Bloc Nord")
	check(not Turn.act(after, {"type": "end"}).has("error") or after.event != null, "la partie est bloquée")

func test_cancelled_election_ends_democracy() -> void:
	var after: Dictionary = Turn.act(_fallen("defaite"), {"type": "cling"}).state
	same(after.country.institutions.regime, "autoritaire", "régime")
	same(after.country.institutions.angerHidden, true, "colère masquée")
	same(after.nextElection, null, "plus d'élections")

func test_second_cling_ends_democracy() -> void:
	var s: Dictionary = Turn.act(_fallen("censure"), {"type": "cling"}).state
	same(State.is_democracy(s), State.is_democracy(_fallen("censure")), "pas dès la première fois")
	Power.fall(s, "revolte")
	check(not State.is_democracy(Turn.act(s, {"type": "cling"}).state), "régime autoritaire à la deuxième")

func test_missed_election_is_held_next_year() -> void:
	var s := _fallen("revolte")
	s.nextElection = s.year
	same(Turn.act(s, {"type": "cling"}).state.nextElection, s.year + 1, "élection oubliée pour toujours")

func test_cling_without_fall_is_refused() -> void:
	check(Turn.act(State.new_game(Generator.generate(4)), {"type": "cling"}).has("error"), "on s'accroche sans être tombé")

func test_leaving_is_always_possible() -> void:
	same(Turn.act(State.new_game(Generator.generate(4)), {"type": "leave"}).state.over, "depart", "départ volontaire")

func test_game_goes_past_twenty_years() -> void:
	var s := State.new_game(Generator.generate(4))
	s.year = 2060
	s.vars.stability = 1.0
	s.nextElection = null
	s.vars.anger = 0.0
	var after: Dictionary = Turn.act(s, {"type": "end"}).state
	same([after.over, after.fall], [null, null], "ni mandat ni effondrement")

func test_report_every_ten_years() -> void:
	var s := State.new_game(Generator.generate(4))
	s.nextElection = null
	s.vars.anger = 0.0
	s.year = GameData.rules().startYear + 9
	check("decade" in Turn.act(s, {"type": "end"}).report.signals, "pas de bilan après 10 ans")
	s.year -= 1
	check("decade" not in Turn.act(s, {"type": "end"}).report.signals, "bilan trop tôt")
