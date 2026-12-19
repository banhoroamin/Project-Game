extends "res://tests/economy_case.gd"

func test_collected_share() -> void:
	same(Budget.collected(_plain()), 0.7263102, "0,55 + 0,12 × ln(10) − 0,0025 × 40")

func test_interest_rises_with_debt() -> void:
	var s := _plain()
	same(Budget.interest_rate(s), 0.02, "dette à 60")
	s.vars.debt = 100.0
	same(Budget.interest_rate(s), 0.034, "dette à 100")
	s.vars.trust = 25.0
	same(Budget.interest_rate(s), 0.044, "confiance à 25")

func test_old_population_costs_more() -> void:
	var s := _plain()
	var young: float = Budget.needs(s).social
	s.vars.medianAge = 50.0
	same(Budget.needs(s).social, young + 1.5, "0,15 point par année au-dessus de 40 ans")

func test_start_budget_is_balanced() -> void:
	for i in 200:
		var s := State.new_game(Generator.generate(i))
		var d := Budget.deficit(s)
		check(d > -3 and d < 4, "graine %d : déficit %.1f" % [i, d])
		check(Budget.taxes_total(s) >= 10 and Budget.taxes_total(s) <= 60, "graine %d : impôts %.1f" % [i, Budget.taxes_total(s)])
		check(s.vars.debt < Budget.debt_ceiling(s), "graine %d : en faillite au départ" % i)

func test_change_size_adds_up() -> void:
	var s := _plain()
	var b: Dictionary = s.budget.duplicate(true)
	b.spending.school += 2.0
	b.taxes.income -= 1.5
	same(Budget.change_size(s.budget, b), 3.5, "écarts absolus")

func test_measure_cost_goes_to_debt() -> void:
	var s := _plain()
	s.vars.capital = 10.0
	var d: Dictionary = Turn.find_decision("centrale")
	var after: Dictionary = Turn.act(s, {"type": "decide", "id": "centrale", "mode": "negotiate"}).state
	same(after.vars.debt, 60.0 + d.cost, "coût ajouté à la dette")
	same(d.cost, 5.0, "10 points anciens = 5 % de la richesse")

func test_lenders_refuse_above_ceiling() -> void:
	var s := _plain()
	s.vars.debt = Budget.debt_ceiling(s) - 0.1
	same(Turn.options(s, "centrale").reason, "budget", "emprunt accepté au plafond")
	check(Turn.options(s, "puces").negotiate, "une mesure qui rapporte reste possible")
