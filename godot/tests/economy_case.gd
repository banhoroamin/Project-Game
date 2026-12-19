## Aides communes aux tests du budget et de l'économie.
extends "res://tests/case.gd"

## Un pays neutre : 15 000 $ par habitant, postes au niveau attendu, 20 % de marge de croissance.
func _plain() -> Dictionary:
	var s := State.new_game(Generator.generate(4))
	s.country.traits = []
	s.country.resources.fossil = 0.0
	s.vars.merge({"gdp": 15000.0, "corruption": 40.0, "trust": 50.0, "debt": 60.0, "medianAge": 30.0, "gap": 0.0, "receipts": 0.0}, true)
	s.budget.spending = Budget.needs(s)
	s.lastBudget = s.budget.duplicate(true)
	s.fit = log(15000.0) + 0.2 - Economy.base_level(s)
	return s

func _year(s: Dictionary, noise := false) -> void:
	s.year += 1
	var changes := Economy.year(s, noise)
	s.growth = Economy.growth(s, noise)
	for c in changes:
		State.apply(s, c.effects)
	s.lastBudget = s.budget.duplicate(true)
