extends "res://tests/economy_case.gd"

func _draft(s: Dictionary, part: String, key: String, delta: float) -> Dictionary:
	var b: Dictionary = s.budget.duplicate(true)
	b[part][key] += delta
	return b

func _vote(s: Dictionary, b: Variant, mode: String) -> Dictionary:
	return Turn.act(s, {"type": "budget", "budget": b, "mode": mode})

func test_small_change_is_free_and_big_change_costs() -> void:
	var s := _plain()
	check(Budget.vote_cost(s, _draft(s, "spending", "school", 2.0)).free, "2 points devraient être gratuits")
	same(Budget.vote_cost(s, _draft(s, "spending", "school", 5.0)), {"free": false, "capital": 3.0}, "5 points : 3 tranches entamées")
	same(Budget.vote_cost(s, _draft(s, "spending", "school", 20.0)).capital, 5.0, "5 au plus")

func test_big_change_needs_parliament() -> void:
	var s := _plain()
	var big := _draft(s, "spending", "school", 5.0)
	check(_vote(s, big, "free").has("error"), "gros changement sans vote")
	s.vars.capital = 2.0
	check(_vote(s, big, "negotiate").has("error"), "négocié sans capital")
	var forced := _vote(s, big, "force")
	same(forced.state.vars.anger, s.vars.anger + Turn.force_anger(s), "colère du passage en force")
	same(Turn.force_anger(forced.state) > Turn.force_anger(s), true, "le passage en force suivant coûte plus cher")
	s.vars.capital = 5.0
	var talked := _vote(s, big, "negotiate")
	same(talked.state.vars.capital, 2.0, "capital payé")
	same(talked.state.budget, big, "budget appliqué")

func test_vote_once_a_year() -> void:
	var s := _plain()
	var b := _draft(s, "spending", "works", 1.0)
	var voted: Dictionary = _vote(s, b, "free").state
	check(_vote(voted, b, "free").has("error"), "deuxième vote accepté")
	voted.event = null
	var next: Dictionary = Turn.act(voted, {"type": "end"}).state
	next.event = null
	check(not _vote(next, next.budget, "free").has("error"), "vote refusé l'année suivante")

func test_impossible_budgets_are_refused() -> void:
	var s := _plain()
	for wrong in [-1.0, 31.0, NAN, INF, "beaucoup", null]:
		var b: Dictionary = s.budget.duplicate(true)
		b.spending.school = wrong
		check(_vote(s, b, "force").has("error"), "accepté : %s" % wrong)
	for part in [null, {}, {"taxes": {}, "spending": {}}]:
		check(_vote(s, part, "force").has("error"), "budget incomplet accepté")
	var none: Dictionary = s.budget.duplicate(true)
	none.taxes = {"income": 0.0, "sales": 0.0, "business": 1.0}
	check(_vote(s, none, "force").has("error"), "impôts presque nuls acceptés")

func test_renewing_counts_as_doing_nothing() -> void:
	var s := _plain()
	var kept: Dictionary = Turn.act(_vote(s, s.budget, "free").state, {"type": "end"}).state
	same(kept.idle, 1, "budget reconduit")
	s.vars.capital = 10.0
	var changed: Dictionary = Turn.act(_vote(s, _draft(s, "spending", "school", 3.0), "negotiate").state, {"type": "end"}).state
	same(changed.idle, 0, "budget réformé")

func test_advisors_disagree_on_taxes_only() -> void:
	var s := _plain()
	var f := Advisors.forecast(s, _draft(s, "taxes", "income", 4.0))
	check(f.offre.growth < f.demande.growth, "l'Offre devrait craindre la hausse d'impôts")
	var calm := Advisors.forecast(s, s.budget)
	same(calm.offre, calm.demande, "même avis sans changement")
	check(not f.offre.has("anger"), "les conseillers ne parlent pas de colère")

func test_forecast_matches_reality_without_luck() -> void:
	var s := _plain()
	s.taxMultiplier = 3.0
	var b := _draft(s, "taxes", "income", 4.0)
	var f := Advisors.forecast(s, b)
	s.budget = b
	_year(s)
	same(f.offre.growth, s.growth, "croissance prévue")
	same(f.offre.debt, s.vars.debt, "dette prévue")

func test_report_says_who_was_right() -> void:
	var s := _plain()
	s.taxMultiplier = 0.6
	s.budget.taxes.income += 2.0
	var signals: Array = Turn.act(s, {"type": "end"}).report.signals
	check("advisor.demande" in signals, "conseiller le plus proche non nommé")
	s.taxMultiplier = 2.9
	check("advisor.offre" in Turn.act(s, {"type": "end"}).report.signals, "Offre attendue")

func test_presets_pass_without_debate() -> void:
	for seed in 100:
		var s := State.start_game(Generator.generate(seed))
		for direction in [-1, 1]:
			var b := Budget.preset(s, direction)
			check(Budget.valid(b) and Budget.vote_cost(s, b).free, "budget %d refusé, graine %d" % [direction, seed])
			same(b.taxes, s.budget.taxes, "impôts changés")
			var change := 0.0
			for p in Budget.POSTS:
				check(b.spending[p] >= 0, "dépense négative")
				change += b.spending[p] - s.budget.spending[p]
			check(signf(change) == direction and absf(change) >= 1.9, "changement de %s, graine %d" % [change, seed])

func test_preset_repeats_until_zero() -> void:
	for direction in [-1, 1]:
		var s := State.start_game(Generator.generate(4))
		for i in 80:
			s.budget = Budget.preset(s, direction)
			check(Budget.valid(s.budget), "budget impossible après %d fois" % i)
