extends "res://tests/economy_case.gd"

func test_more_spending_lifts_activity_for_a_while() -> void:
	var s := _plain()
	s.budget.spending.admin += 2.0
	_year(s)
	same(s.vars.gap, 0.96, "0,6 × 0,8 × 2")
	same(s.vars.unemployment, 6.616, "7 − 0,4 × 0,96")
	_year(s)
	same(s.vars.gap, 0.48, "l'effet s'efface de moitié")

func test_tax_rise_weighs_on_activity() -> void:
	var s := _plain()
	s.taxMultiplier = 2.0
	s.budget.taxes.income += 1.0
	_year(s)
	same(s.vars.gap, -0.6, "0,6 × 0,5 × 2 × 1")

func test_debt_identity() -> void:
	var s := _plain()
	var primary := Budget.spending_total(s) - Budget.receipts(s)
	var before: float = s.vars.debt * (1 + Budget.interest_rate(s))
	_year(s)
	same(s.vars.debt, before / (1 + s.growth / 100 + 0.01) + primary, "égalité comptable", 1e-6)

func test_catch_up_is_faster_when_far() -> void:
	var near := _plain()
	var far := _plain()
	far.fit += 0.2
	same(Economy.growth(far, false) - Economy.growth(near, false), 1.2, "2 % par an × 3 × 20 % d'écart")

func test_school_pays_late() -> void:
	var a := _plain()
	var b := _plain()
	b.budget.spending.school += 2.0
	for y in 20:
		if y == 2:
			check(absf(b.vars.gdp / a.vars.gdp - 1) < 0.02, "effet déjà visible à 2 ans")
		_year(a)
		_year(b)
	check(b.vars.gdp > a.vars.gdp * 1.05, "aucun effet à 20 ans")

func test_neglect_wears_the_country() -> void:
	var s := _plain()
	var t := _plain()
	s.idle = 5
	_year(s)
	_year(t)
	same(t.vars.trust - s.vars.trust, 0.8, "0,2 × 4 ans")
	same(s.vars.corruption - t.vars.corruption, 0.4, "0,1 × 4 ans")

func test_cuts_anger_more_than_taxes() -> void:
	var cut := _plain()
	cut.budget.spending.works -= 2.0
	var tax := _plain()
	tax.budget.taxes.income += 2.0
	var anger := func(s): 
		s.year += 1
		var sum := 0.0
		for c in Economy.year(s, false):
			sum += c.effects.get("anger", 0.0)
		return sum
	check(anger.call(cut) > anger.call(tax) + 1, "couper devrait fâcher plus que taxer")

func test_year_does_not_modify_state() -> void:
	var s := _plain()
	var copy := s.duplicate(true)
	Economy.year(s)
	same(s, copy, "état modifié")

func test_hundred_years_stay_finite() -> void:
	for i in 50:
		for extreme in [[0.0, 0.0], [30.0, 40.0], [0.0, 40.0], [30.0, 0.0]]:
			var s := State.new_game(Generator.generate(i))
			for p in Budget.POSTS: s.budget.spending[p] = extreme[0]
			for t in Budget.TAXES: s.budget.taxes[t] = extreme[1]
			for y in 100:
				_year(s, true)
			for k in s.vars:
				check(is_finite(s.vars[k]), "graine %d : %s = %s" % [i, k, s.vars[k]])
			check(s.vars.gdp >= 500 and s.vars.gdp < 1e7, "graine %d : richesse %s" % [i, s.vars.gdp])
			check(s.vars.debt >= -500 and s.vars.debt <= 1000, "graine %d : dette %s" % [i, s.vars.debt])

## Une mauvaise nouvelle pour l'activité fait baisser la croissance de l'année, pas l'inverse.
func test_activity_shock_goes_the_right_way() -> void:
	for seed in 20:
		var growths := []
		for shock in [-3.0, 0.0, 3.0]:
			var s := State.new_game(Generator.generate(seed))
			State.apply(s, {"gap": shock})
			s.year += 1
			growths.append(Economy.growth(s))
		check(growths[0] < growths[1] and growths[1] < growths[2], "choc à l'envers, graine %d : %s" % [seed, growths])

func test_activity_shock_is_counted_once() -> void:
	var s := State.new_game(Generator.generate(4))
	s.event = "froid"
	s = Turn.act(s, {"type": "answer", "choice": "b"}).state
	s = Turn.act(s, {"type": "end"}).state
	same(s.gapShock, 0.0, "choc gardé pour l'année suivante")
