## Joueurs automatiques : ils jouent avec les vraies règles (Turn.act) pour vérifier l'équilibre.
## Aucun ne choisit « Partir ». Lancés par `npm run godot:bots`.
class_name Bots
extends RefCounted

const POLICIES := ["parfaite", "correcte", "reconduire", "couper", "depenser", "pire", "ordinaire", "corrompue"]
## Ce que vaut un point de chaque effet pour un bon dirigeant ; le pire dirigeant cherche l'inverse.
const WORTH := {"gdp": 0.09, "stability": 0.2, "energy": 0.08, "materials": 0.06, "chips": 0.07, "software": 0.07,
	"nord": 0.03, "sud": 0.03, "est": 0.03, "ouest": 0.03, "trust": 0.08, "corruption": -0.12, "debt": -0.05,
	"anger": -0.06, "capital": 0.3, "receipts": 2.0, "gap": 0.1, "snowball": 10.0, "works": 0.05, "education": 0.1, "debtFactor": -20.0, "spendingFactor": 5.0}

## `money` à faux ignore l’argent et le capital : le pire dirigeant croule sous les impôts et passe tout en force.
## Une valeur déjà au bout de son échelle ne compte plus.
static func worth(s: Dictionary, effects: Dictionary, money := true) -> float:
	var sum := 0.0
	for k in effects:
		if not money and k in ["capital", "debt", "receipts", "spending", "debtFactor", "spendingFactor"]:
			continue
		if k == "spending":
			for post in effects[k]:
				sum -= effects[k][post] * WORTH.receipts
			continue
		var change: float = effects[k]
		if k in State.VARS and k != "gdp":
			change = Calc.clamp_num(s.vars[k] + change, State.bounds(k)[0], State.bounds(k)[1]) - s.vars[k]
		sum += change * WORTH.get(k, 0.0)
	return sum

## Rapproche `from` de `to`, sans dépasser une ampleur totale `size`.
static func _toward(from: Dictionary, to: Dictionary, size: float) -> Dictionary:
	var total := Budget.change_size(from, to)
	var share := 1.0 if total <= size else size / total
	var out := {"taxes": {}, "spending": {}}
	for part in out:
		for k in from[part]:
			out[part][k] = lerpf(from[part][k], to[part][k], share)
	return out

static func _budget(s: Dictionary, factors: Dictionary, deficit: Variant, taxes := 0.0) -> Dictionary:
	var out := {"taxes": {}, "spending": {}}
	var total := 0.0
	var n := Budget.needs(s)
	for p in Budget.POSTS:
		out.spending[p] = minf(n[p] * factors.get(p, factors.all), 30)
		total += out.spending[p]
	if deficit != null:
		taxes = clampf((total + Budget.interest(s) - deficit - Budget.other_receipts(s)) / Budget.collected(s), 10, 55)
	for t in Budget.TAXES:
		out.taxes[t] = taxes * GameData.rules().budget.shares[t]
	return out

## Budget voulu cette année, ou null pour reconduire le précédent.
static func _wanted(s: Dictionary, policy: String, year: int) -> Variant:
	match policy:
		"parfaite":
			var room: bool = s.vars.debt < Budget.debt_ceiling(s) - 45
			var base := 1.22 if room and year > 2 else 1.0
			return _budget(s, {"all": base, "school": base + 0.25, "admin": base + 0.25, "works": base + 0.25}, 2.0 if room else -1.0)
		"correcte", "ordinaire", "corrompue": return _budget(s, {"all": 1.0}, 1.0)
		"couper": return _budget(s, {"all": 0.6}, null, 20) if year < 2 else null
		"depenser": return _budget(s, {"all": 1.4}, 1.0) if year < 2 else null
		"pire": return _budget(s, {"all": 0.35, "social": 0.1}, null, 60)   # des impôts énormes, et rien en échange
	return null

static func _vote(s: Dictionary, policy: String, year: int) -> Dictionary:
	var to: Variant = _wanted(s, policy, year)
	if to == null:
		return s
	var free: float = GameData.rules().budgetVote.free
	var mode := "force"
	if policy in ["parfaite", "correcte", "ordinaire", "corrompue"]:
		mode = "negotiate"
		var cost := Budget.vote_cost(s, to)
		# Un grand changement si le capital le permet, sinon un petit, sans vote.
		if cost.free or cost.capital > s.vars.capital - (2 if policy == "parfaite" else 0):
			to = _toward(s.budget, to, free - 0.01)
	if Budget.vote_cost(s, to).free:
		mode = "free"
	var r := Turn.act(s, {"type": "budget", "budget": to, "mode": mode})
	return s if r.has("error") else r.state

## Prend les mesures utiles (ou nuisibles, pour la pire partie), une par une.
static func _measures(s: Dictionary, policy: String, year: int) -> Dictionary:
	var sign := -1.0 if policy == "pire" else 1.0
	var limit: int = {"parfaite": 3, "pire": 3, "correcte": 1 if year % 3 == 0 else 0, "corrompue": 1 if year % 3 == 0 else 0, "ordinaire": 1 + year % 2}.get(policy, 0)
	for k in limit:
		var best: Variant = null
		var top := 0.0
		for d in GameData.rules().decisions:
			if d.get("election", false):
				continue
			var value: float = sign * (worth(s, Turn.effects_of(s, d), policy != "pire") + worth(s, {"debt": d.cost, "capital": d.capital}, policy != "pire"))
			if value <= top:
				continue
			var o := Turn.options(s, d.id)
			if o.negotiate or (policy == "pire" and o.force):
				best = {"type": "decide", "id": d.id, "mode": "force" if policy == "pire" and o.force else "negotiate"}
				top = value
		if best == null:
			break
		s = Turn.act(s, best).state
	return s

static func _answer(s: Dictionary, policy: String) -> Dictionary:
	if s.event == "scandale":
		return Turn.act(s, {"type": "answer", "choice": "intern" if State.is_democracy(s) else "prize"}).state
	var e: Dictionary = Turn.current_event(s)
	var order := ["a", "b"]
	var money := policy != "pire"
	if (worth(s, e.a, money) < worth(s, e.b, money)) != (policy == "pire"):
		order = ["b", "a"]
	for choice in order:
		var r := Turn.act(s, {"type": "answer", "choice": choice})
		if not r.has("error"):
			return r.state
	return s

## La magouille de l'année qui remplit le plus de valises.
static func _scheme(s: Dictionary) -> Dictionary:
	var best: String = s.purse.offers[0]
	for id in s.purse.offers:
		if Purse.find_scheme(id).cases > Purse.find_scheme(best).cases:
			best = id
	var r := Turn.act(s, {"type": "scheme", "id": best})
	return s if r.has("error") else r.state

## Tout ce que fait un robot avant de terminer l'année `year` (0 pour la première).
static func decide(s: Dictionary, policy: String, year: int) -> Dictionary:
	if s.fall != null:
		s = Turn.act(s, {"type": "cling"}).state
	if s.event != null:
		s = _answer(s, policy)
	if policy == "corrompue":
		s = _scheme(s)
	return _measures(_vote(s, policy, year), policy, year)

## Joue `years` années. Renvoie { state, tiers (palier de chaque année), stuck, broken, falls, free, scandals }.
static func play(seed: int, policy: String, years := 40) -> Dictionary:
	var s := State.start_game(Generator.generate(seed))
	var out := {"tiers": [], "stuck": 0, "broken": 0, "falls": 0, "free": 0, "scandals": 0}
	for year in years:
		# Deux dossiers à la portée du joueur : le dossier garanti, et un vrai choix en plus.
		if year > 0 and s.desk.ids.filter(func(id): return Desk.affordable(s, Turn.find_decision(id))).size() >= 2:
			out.free += 1
		if s.fall != null:
			out.falls += 1
		s = decide(s, policy, year)
		var r := Turn.act(s, {"type": "end"})
		if r.has("error"):
			out.stuck += 1
			break
		s = r.state
		out.tiers.append(int(s.tier))
		if not State.VARS.all(func(k): return is_finite(s.vars[k])):
			out.broken += 1
	out.scandals = s.purse.scandals
	out.state = s
	return out

static func median(list: Array) -> float:
	var sorted := list.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0

## Résultats de chaque politique sur `count` pays : part qui atteint les extrêmes, médianes, accidents.
static func table(count: int, years := 40) -> Dictionary:
	GameData.rules(); GameData.tiers(); GameData.sources(); GameData.game_texts()   # chargés avant de partager le travail
	State.new_game(Generator.generate(0))
	var games := {}
	for p in POLICIES:
		var list := []
		list.resize(count)
		var task := WorkerThreadPool.add_group_task(func(i): list[i] = play(i, p, years), count)
		WorkerThreadPool.wait_for_group_task_completion(task)
		games[p] = list
	var out := {}
	for p in POLICIES:
		var g: Array = games[p]
		var share := func(test: Callable) -> float: return g.filter(test).size() / float(count)
		out[p] = {
			"top": share.call(func(x): return 6 in x.tiers), "bottom": share.call(func(x): return 0 in x.tiers),
			"topYear": median(g.filter(func(x): return 6 in x.tiers).map(func(x): return x.tiers.find(6) + 1)),
			"bottomYear": median(g.filter(func(x): return 0 in x.tiers).map(func(x): return x.tiers.find(0) + 1)),
			"score": median(g.map(func(x): return Tiers.score(x.state))), "debt": median(g.map(func(x): return x.state.vars.debt)),
			"trust": median(g.map(func(x): return x.state.vars.trust)), "wealth": median(g.map(func(x): return x.state.vars.gdp / x.state.country.economy.gdpPerCapita)),
			"defaults": median(g.map(func(x): return x.state.defaults)), "falls": median(g.map(func(x): return x.falls)),
			"scandals": median(g.map(func(x): return x.scandals)),
			"choice": g.map(func(x): return x.free).reduce(func(a, b): return a + b) / float(count * (years - 1)),
			"stuck": g.map(func(x): return x.stuck).reduce(func(a, b): return a + b), "broken": g.map(func(x): return x.broken).reduce(func(a, b): return a + b),
		}
	var ahead := 0
	for i in count:
		if Tiers.score(games.correcte[i].state) > Tiers.score(games.reconduire[i].state):
			ahead += 1
	out.correcte.better = ahead / float(count)
	return out
