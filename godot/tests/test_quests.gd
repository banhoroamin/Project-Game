extends "res://tests/case.gd"

func _accepted(seed := 4) -> Dictionary:
	return Turn.act(State.start_game(Generator.generate(seed)), {"type": "accept"}).state

func test_refusing_costs_nothing_and_offers_again() -> void:
	var s := State.start_game(Generator.generate(4))
	var refused: Dictionary = Turn.act(s, {"type": "refuse"}).state
	same(refused.vars, s.vars, "refuser est gratuit")
	same(refused.offer, null, "offre retirée")
	var next: Dictionary = Turn.act(refused, {"type": "end"}).state
	check(next.offer != null, "pas de nouvelle offre l'année suivante")
	check(next.offer == null or next.offer.id != s.offer.id, "même quête deux fois de suite")

func test_ignored_offer_is_replaced() -> void:
	var s := State.start_game(Generator.generate(4))
	var next: Dictionary = Turn.act(s, {"type": "end"}).state
	check(next.offer != null and next.offer.id != s.offer.id, "offre ignorée non remplacée")

func test_failed_quest_never_ends_the_game() -> void:
	var s := _accepted()
	s.goal.target = 1e12
	s.goal.deadline = s.year + 1
	var r := Turn.act(s, {"type": "end"})
	check("quest.failed" in r.report.signals, "échec non signalé")
	same(r.state.over, null, "la partie continue")
	same(r.state.goal, null, "quête retirée")
	same(r.state.questsDone, 0, "comptée comme réussie")

func test_reached_quest_pays() -> void:
	var s := _accepted()
	s.goal.target = s.goal.start
	s.goal.id = "fortune"
	s.goal.start = s.vars.gdp * 0.5
	s.goal.target = s.vars.gdp * 0.6
	var r := Turn.act(s, {"type": "end"})
	check("quest.done" in r.report.signals, "réussite non signalée")
	same(r.state.questsDone, 1, "quêtes réussies")
	var paid: Array = r.report.entries.filter(func(e): return e.source == "quest.done")
	same(paid[0].impact.capital if not paid.is_empty() else 0, 3.0, "capital gagné")

func test_quest_lasts_ten_years() -> void:
	var s := _accepted()
	same(s.goal.deadline, s.year + 10, "année limite")

func test_abandon_frees_the_slot() -> void:
	var s := _accepted()
	var after: Dictionary = Turn.act(s, {"type": "abandon"}).state
	same(after.goal, null, "quête gardée")
	same(after.vars.anger, s.vars.anger + 4, "colère")
	check(Turn.act(after, {"type": "abandon"}).has("error"), "abandon sans quête")
	check(Turn.act(after, {"type": "accept"}).has("error"), "acceptation sans offre")

func test_offers_fit_the_country() -> void:
	for i in 100:
		var s := State.start_game(Generator.generate(i))
		check(s.offer != null, "graine %d : aucune quête" % i)
		if s.offer != null:
			check(Quests.progress({"goal": s.offer}.merged(s)).ratio < 1.0, "graine %d : quête déjà atteinte" % i)

func test_counters_start_at_the_offer() -> void:
	var s := State.new_game(Generator.generate(4))
	s.calmYears = 12
	s.goal = Quests.make(s, "tranquille")
	same(Quests.progress(s).value, 0.0, "les années d'avant comptent")
	s.calmYears = 14
	same(Quests.progress(s).value, 2.0, "années calmes depuis l'offre")

func test_calm_quest_stops_with_democracy() -> void:
	for seed in 60:
		var s := State.new_game(Generator.generate(seed))
		if not State.is_democracy(s):
			continue
		s.goal = Quests.make(s, "tranquille")
		Power.fall(s, "defaite")
		same(Turn.act(s, {"type": "cling"}).state.goal, null, "la quête révélerait la colère en dictature")
		return

func test_debt_quest() -> void:
	var s := State.new_game(Generator.generate(4))
	s.vars.debt = 100.0
	s.goal = Quests.make(s, "dette")
	s.vars.debt = 80.0
	same(Quests.progress(s).ratio, 0.5, "à mi-chemin de 60")

## Accepter cette quête en dictature montrerait la colère masquée.
func test_calm_quest_offer_dies_with_democracy() -> void:
	var s := State.new_game(Generator.generate(4))
	s.offer = {"id": "tranquille", "target": 5, "deadline": s.year + 10}
	s.fall = "defaite"
	s = Turn.act(s, {"type": "cling"}).state
	check(not State.is_democracy(s), "régime")
	same(s.offer, null, "offre encore là")
