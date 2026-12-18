extends "res://tests/case.gd"

## Ce que le joueur voit après une fin d'année : doit être identique à la version TypeScript.
func _look(s: Dictionary, report: Variant) -> Dictionary:
	var state := s.duplicate(true)
	state.erase("country")
	state.erase("inaugurated")   # ajouté en 0.4 : absent des parties de référence
	var options = null
	if s.over == null:
		options = {}
		for d in GameData.rules().decisions:
			options[d.id] = Turn.options(s, d.id)
	return {
		state = state, report = report, gauges = State.gauges(s), forceAnger = Turn.force_anger(s), profile = Turn.profile(s),
		progress = Ambitions.progress(s), result = Ambitions.result(s), options = options, pieces = Field.pieces(s), labels = _labels(s, report),
		causes = Causes.main(report, s.country.institutions.angerHidden) if report != null else null,
	}

func _labels(s: Dictionary, report: Variant) -> Dictionary:
	return {
		goal = Labels.goal_text(s), point = Labels.point_value(s), grudge = Labels.grudge_text(s), arrival = Labels.arrival_text(s),
		forceName = Labels.force_name(s), forceCost = Labels.force_cost(s), force = range(7).map(func(n): return Labels.force_text(s, n)),
		signals = report.signals.map(func(x): return Labels.signal_text(x, s)) if report != null else [],
		entries = report.entries.map(func(e): return {source = Labels.source_label(e.source), story = Labels.story(e.source, s), parts = Labels.impact_parts(e)}) if report != null else [],
	}

func _start(game: Dictionary) -> Dictionary:
	var country := Generator.generate(int(game.seed))
	var s := Ambitions.start_game(country, game.ambition) if game.ambition != null else State.new_game(country)
	return Admin.set_unlimited(s, true) if game.unlimited else s

func test_reference_games() -> void:
	for game in fixture("games"):
		var label := "graine %d %s" % [game.seed, game.ambition if game.ambition else ("illimité" if game.unlimited else "")]
		var s := _start(game)
		var checks: Array = game.checks
		var first: Dictionary = checks[0].duplicate()
		same(_look(s, null), first, label + " départ")
		var next_check := 1
		for i in game.actions.size():
			var out := Turn.act(s, game.actions[i])
			if out.has("error"):
				check(false, "%s action %d refusée : %s" % [label, i, out.error])
				break
			s = out.state
			if next_check < checks.size() and int(checks[next_check].at) == i:
				var want: Dictionary = checks[next_check].duplicate()
				want.erase("at")
				var before := failures.size()
				same(_look(s, out.report), want, "%s année %d" % [label, s.year])
				next_check += 1
				if failures.size() > before:
					break

func test_ambitions_proposed() -> void:
	var expected: Array = fixture("ambitions")
	for seed in expected.size():
		same(Ambitions.propose(Generator.generate(seed)), expected[seed], "graine %d" % seed)

func test_act_does_not_modify_input() -> void:
	var s := State.new_game(Generator.generate(4))
	var copy := s.duplicate(true)
	Turn.act(s, {type = "decide", id = "debat", mode = "negotiate"})
	Turn.act(s, {type = "end"})
	same(s, copy, "état d'origine modifié")

func test_impossible_action_is_refused() -> void:
	var s := State.new_game(Generator.generate(4))
	s.vars.budget = 0
	var copy := s.duplicate(true)
	var expensive: Dictionary = GameData.rules().decisions.filter(func(d): return d.budget < 0)[0]
	var out := Turn.act(s, {type = "decide", id = expensive.id, mode = "negotiate"})
	check(out.has("error"), "décision sans budget acceptée")
	same(s, copy, "état modifié par une action refusée")
	check(Turn.act(s, {type = "decide", id = "inconnue", mode = "negotiate"}).has("error"), "décision inconnue acceptée")
	check(Turn.act(s, {type = "answer", choice = "a"}).has("error"), "réponse sans événement acceptée")
	s.over = "mandat"
	check(Turn.act(s, {type = "end"}).has("error"), "action acceptée après la fin")
