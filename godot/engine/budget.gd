## Budget de l'État, en % de la richesse produite. Fonctions sans effet : elles lisent l'état.
## Formules et valeurs : docs/superpowers/specs/essais/modele-economie.py.
class_name Budget
extends RefCounted

const POSTS := ["school", "health", "social", "works", "security", "admin"]
const TAXES := ["income", "sales", "business"]

static func _r() -> Dictionary:
	return GameData.rules().budget

static func wealth(gdp: float) -> float:
	var g: Dictionary = GameData.generator().gdp
	return Calc.clamp_num(log(gdp / g.min) / log(g.max / g.min), 0, 1)

## Ce que les habitants attendent de chaque poste : plus le pays est riche (ou âgé), plus ils attendent.
static func needs(s: Dictionary) -> Dictionary:
	var w := wealth(s.vars.gdp)
	var out := {}
	for p in POSTS:
		out[p] = _r().needs[p][0] + _r().needs[p][1] * w
	out.social += _r().ageing * maxf(0, s.vars.medianAge - _r().ageingFrom)
	for p in s.needs:   # réformes passées
		out[p] = maxf(0, out[p] + s.needs[p])
	return out

## Écart entre ce qu'on dépense et ce qui est attendu.
static func over(s: Dictionary, post: String) -> float:
	return s.budget.spending[post] - needs(s)[post]

static func _sum(values: Dictionary) -> float:
	var sum := 0.0
	for k in values:
		sum += values[k]
	return sum

static func spending_total(s: Dictionary) -> float: return _sum(s.budget.spending)
static func taxes_total(s: Dictionary) -> float: return _sum(s.budget.taxes)

## Part de l'impôt voté réellement encaissée.
static func collected(s: Dictionary) -> float:
	var r: Dictionary = _r().collected
	return Calc.clamp_num(r.base + r.wealth * log(s.vars.gdp / GameData.generator().gdp.min) - r.corruption * s.vars.corruption + r.admin * over(s, "admin"), r.min, r.max)

## Recettes hors impôts : pétrole, atouts du pays, mesures passées.
static func other_receipts(s: Dictionary) -> float:
	var r := _r()
	var fossil: float = s.country.resources.fossil
	var oil: float = (fossil - r.oilFrom) / (100 - r.oilFrom) * r.oil * s.energyPrice / 100 if fossil > r.oilFrom else 0.0
	return s.vars.receipts + State.modifier(s, "receipts") + oil

static func receipts(s: Dictionary) -> float:
	return taxes_total(s) * collected(s) + other_receipts(s)

static func interest_rate(s: Dictionary) -> float:
	return GameData.play("baseRate") + maxf(0, s.vars.debt - GameData.play("rateFrom")) * GameData.study("debtRate") \
		+ maxf(0, 50 - s.vars.trust) * GameData.play("mistrustRate")

static func interest(s: Dictionary) -> float:
	return s.vars.debt * interest_rate(s)

## Dette au-delà de laquelle plus personne ne prête.
static func debt_ceiling(s: Dictionary) -> float:
	var r: Dictionary = _r().ceiling
	return r.base + r.wealth * wealth(s.vars.gdp) * 100 + r.trust * (s.vars.trust - 50)

## Déficit de l'année, intérêts compris ; négatif si l'État met de l'argent de côté.
static func deficit(s: Dictionary) -> float:
	return spending_total(s) + interest(s) - receipts(s)

## Somme des écarts entre deux budgets, impôts et dépenses.
static func change_size(from: Dictionary, to: Dictionary) -> float:
	var size := 0.0
	for part in ["taxes", "spending"]:
		for k in from[part]:
			size += absf(to[part][k] - from[part][k])
	return size

## Budget de départ : les besoins couverts, et un petit déficit.
static func setup(s: Dictionary) -> void:
	var r := _r()
	s.budget = {"taxes": {}, "spending": needs(s)}
	var total: float = Calc.clamp_num((spending_total(s) + interest(s) - r.startDeficit - other_receipts(s)) / collected(s), r.startTaxes[0], r.startTaxes[1])
	for t in TAXES:
		s.budget.taxes[t] = total * r.shares[t]
	s.lastBudget = s.budget.duplicate(true)

## Prix politique d'un nouveau budget : gratuit s'il change peu, sinon du capital par tranche.
static func vote_cost(s: Dictionary, to: Dictionary) -> Dictionary:
	var r: Dictionary = GameData.rules().budgetVote
	var size := change_size(s.budget, to) - 1e-6
	if size <= r.free:
		return {"free": true, "capital": 0.0}
	return {"free": false, "capital": minf(r.maxCapital, ceilf(size / r.step))}

## Budget tout prêt : dépenser moins (-1) ou plus (+1), autant que possible sans débat, réparti entre les postes.
static func preset(s: Dictionary, direction: int) -> Dictionary:
	var r: Dictionary = GameData.rules().budgetVote
	var out: Dictionary = s.budget.duplicate(true)
	var total := spending_total(s)
	for p in POSTS:
		var share: float = out.spending[p] / total if total > 0.01 else 1.0 / POSTS.size()
		out.spending[p] = Calc.clamp_num(out.spending[p] + direction * (r.free - 0.01) * share, 0, r.maxSpending)
	return out

static func _amounts(values: Variant, keys: Array, highest: float) -> bool:
	return values is Dictionary and values.size() == keys.size() and keys.all(func(k):
		var v: Variant = values.get(k)
		return (v is float or v is int) and is_finite(v) and v >= 0 and v <= highest)

static func valid(b: Variant) -> bool:
	var r: Dictionary = GameData.rules().budgetVote
	if not (b is Dictionary and _amounts(b.get("taxes"), TAXES, r.maxTax) and _amounts(b.get("spending"), POSTS, r.maxSpending)):
		return false
	var total := _sum(b.taxes)
	return total >= r.totalTaxes[0] and total <= r.totalTaxes[1]

## Appelée par Turn.act sur une copie de l'état. Renvoie une erreur, ou "".
static func vote(s: Dictionary, to: Variant, mode: Variant) -> String:
	if s.event != null:
		return "Il faut d'abord répondre à l'événement"
	if s.budgetYear == s.year:
		return "Le budget de l'année est déjà voté"
	if not valid(to):
		return "Budget impossible"
	var cost := vote_cost(s, to)
	if cost.free:
		if mode != "free":
			return "Ce budget passe sans vote"
	elif mode == "negotiate":
		if not s.unlimited:
			if s.vars.capital < cost.capital:
				return "Capital insuffisant"
			State.apply(s, {"capital": -cost.capital})
	elif mode == "force":
		Turn.pay_force(s)
	else:
		return "Ce budget doit passer devant l'Assemblée"
	if not cost.free:
		s.taken.append({"id": "budget", "year": s.year, "forced": mode == "force"})
	s.budget = to.duplicate(true)
	s.budgetYear = s.year
	return ""
