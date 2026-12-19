## Deux conseillers économiques qui ne croient pas au même effet des impôts sur l'activité.
## Leurs valeurs sont les deux bouts du désaccord entre études ; la vraie dépend de la graine.
class_name Advisors
extends RefCounted

static func beliefs() -> Dictionary:
	return {"offre": GameData.play("taxMultiplierHigh"), "demande": GameData.play("taxMultiplierLow")}

## Croissance et dette prévues par chacun si ce budget est voté, hors imprévus.
static func forecast(s: Dictionary, budget: Dictionary) -> Dictionary:
	var next := s.duplicate(true)
	next.budget = budget
	next.year += 1
	var out := {}
	for who in beliefs():
		next.taxMultiplier = beliefs()[who]
		var debt: float = s.vars.debt
		for c in Economy.year(next, false):
			debt += c.effects.get("debt", 0.0)
		out[who] = {"growth": Economy.growth(next, false), "debt": debt}
	return out

static func closest(s: Dictionary) -> String:
	var b := beliefs()
	return "offre" if absf(b.offre - s.taxMultiplier) < absf(b.demande - s.taxMultiplier) else "demande"

## Le bilan ne départage les conseillers que si les impôts ont vraiment bougé.
static func verdict(s: Dictionary) -> String:
	var moved := 0.0
	for k in s.budget.taxes:
		moved += s.budget.taxes[k] - s.lastBudget.taxes[k]
	return "advisor." + closest(s) if absf(moved) >= GameData.rules().budgetVote.verdictFrom else ""
