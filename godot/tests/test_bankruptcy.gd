extends "res://tests/economy_case.gd"

const PATH := "user://test_faillite.json"

func _broke() -> Dictionary:
	var s := _plain()
	s.nextElection = null
	s.vars.anger = 0.0
	s.vars.debt = Budget.debt_ceiling(s) + 20
	return s

func test_debt_over_ceiling_triggers_bankruptcy() -> void:
	same(Turn.act(_broke(), {"type": "end"}).state.event, "faillite", "pas de faillite")
	var fine := _plain()
	check(Turn.act(fine, {"type": "end"}).state.event != "faillite", "faillite sans raison")

func test_default_cuts_debt_and_trust() -> void:
	var s := _plain()
	s.event = "faillite"
	s.vars.debt = 200.0
	var after: Dictionary = Turn.act(s, {"type": "answer", "choice": "a"}).state
	same(after.vars.debt, 90.0, "dette")
	same(after.vars.trust, 20.0, "confiance")
	same(after.vars.snowball, -0.3, "boule de neige")
	same(after.vars.gdp, 14100.0, "richesse")
	same(after.budget.spending.school, s.budget.spending.school * 0.85, "dépenses")
	same(Budget.change_size(after.lastBudget, after.budget), 0.0, "coupe comptée deux fois")
	same(after.defaults, 1, "nombre de faillites")

func test_aid_plan_is_softer_on_trust() -> void:
	var s := _plain()
	s.event = "faillite"
	s.vars.debt = 200.0
	var after: Dictionary = Turn.act(s, {"type": "answer", "choice": "b"}).state
	same([after.vars.debt, after.vars.trust], [160.0, 42.0], "dette et confiance")

func test_both_answers_always_possible() -> void:
	var s := _plain()
	s.event = "faillite"
	s.vars.debt = 500.0
	s.vars.capital = 0.0
	check(Turn.can_answer(s, "a") and Turn.can_answer(s, "b"), "faillite sans issue")

func test_fall_comes_before_bankruptcy() -> void:
	for seed in 300:
		var s := _broke()
		s.country.seed = seed
		s.vars.anger = 100.0
		var after: Dictionary = Turn.act(s, {"type": "end"}).state
		if after.fall == null:
			continue
		check(Turn.act(after, {"type": "answer", "choice": "a"}).has("error"), "deux décisions à la fois")
		var stayed: Dictionary = Turn.act(after, {"type": "cling"}).state
		same(stayed.event, "faillite", "faillite oubliée")
		return
	check(false, "aucune chute trouvée")

func test_save_during_bankruptcy() -> void:
	var s := State.start_game(Generator.generate(4))
	s.event = "faillite"
	var session := {"state": s, "report": null, "phase": "council", "season_time": 0.0}
	Save.write(session, PATH)
	same(Save.read(PATH), session, "faillite perdue")
	Save.clear(PATH)

func test_text_changes_with_each_bankruptcy() -> void:
	var s := _plain()
	var seen := {}
	for i in 4:
		s.defaults = i
		seen[Labels.event_words("faillite", s).text] = true
	same(seen.size(), 3, "trois variantes")

func test_effects_are_written_in_plain_words() -> void:
	var texts := Labels.effect_parts(Turn.find_event("faillite").a, false).map(func(p): return p.text)
	check("Dette −55 %" in texts and "Dépenses −15 %" in texts, str(texts))
	check(texts.all(func(t): return not t.begins_with("snowball")), "nom de variable montré au joueur")

func test_bankruptcy_only_delays_announced_events() -> void:
	var s := _broke()
	s.followUps = [{"year": s.year + 1, "event": "chantage", "since": s.year, "unless": "achats"}]
	s = Turn.act(s, {"type": "end"}).state
	s = Turn.act(s, {"type": "answer", "choice": "a"}).state
	s.vars.debt = 0.0
	same(Turn.act(s, {"type": "end"}).state.event, "chantage", "événement annoncé oublié")
