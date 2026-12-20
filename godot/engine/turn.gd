## Tour de jeu, traduit de src/engine/game/turn.ts. Seule porte d'entrée : act(), qui ne modifie jamais l'état reçu.
## Une action impossible renvoie { error } au lieu de lever une exception.
class_name Turn
extends RefCounted

static func find_decision(id: String) -> Variant:
	for d in GameData.rules().decisions:
		if d.id == id:
			return d
	return null

static func find_event(id: Variant) -> Variant:
	for e in GameData.rules().events:
		if e.id == id:
			return e
	return null

static func current_event(s: Dictionary) -> Variant:
	return find_event(s.event)

## Certaines mesures et certains événements n'existent qu'aux paliers extrêmes.
static func fits_tier(s: Dictionary, item: Dictionary) -> bool:
	return s.tier >= item.get("tierMin", 0) and s.tier <= item.get("tierMax", 6)

static func available(s: Dictionary, d: Dictionary) -> bool:
	return fits_tier(s, d) and _fits_vars(s, d) and _can_reform(s, d)

## Une réforme durable a une limite : on ne retire pas sans fin ce que le pays attend.
static func _can_reform(s: Dictionary, d: Dictionary) -> bool:
	var r: Dictionary = GameData.rules().budget.reform
	var change: Dictionary = d.effects.get("spending", {})
	for post in change:
		if change[post] < 0 and (s.needs.get(post, 0.0) + change[post] < -r.max or minf(Budget.needs(s)[post], s.budget.spending[post]) + change[post] < r.min):
			return false
	return true

## Conditions « seulement si » d'une mesure ou d'un événement.
static func _fits_vars(s: Dictionary, item: Dictionary) -> bool:
	for k in item.get("ifBelow", {}):
		if not s.vars[k] < item.ifBelow[k]:
			return false
	for k in item.get("ifAbove", {}):
		if not s.vars[k] > item.ifAbove[k]:
			return false
	return true

## Effets d'une mesure dans ce pays. Un trait peut la rendre plus impopulaire (clé du nom de la mesure).
static func effects_of(s: Dictionary, d: Dictionary) -> Dictionary:
	var effects: Dictionary = d.effects.duplicate(true)
	var extra := State.modifier(s, d.id)
	if extra != 0:
		effects.anger = effects.get("anger", 0.0) + extra
	return effects

static func capital_cost(s: Dictionary, d: Dictionary) -> float:
	if d.capital < 0 and d.domain == "geopolitique":
		return minf(0, d.capital - State.modifier(s, "diplomacy"))
	return d.capital

static func delay_of(s: Dictionary, d: Dictionary) -> float:
	return d.delay + State.modifier(s, "delay")

## On paie en empruntant, tant que les prêteurs suivent.
static func can_pay(s: Dictionary, e: Dictionary) -> bool:
	var debt: float = e.get("debt", 0.0)
	var capital: float = e.get("capital", 0.0)
	return s.unlimited or ((debt <= 0 or s.vars.debt + debt <= Budget.debt_ceiling(s)) and (capital >= 0 or s.vars.capital + capital >= 0))

## Colère que provoquerait un passage en force maintenant.
static func force_anger(s: Dictionary) -> float:
	var f: Dictionary = GameData.rules().force
	var temper: String = s.country.population.temper
	var uses: int = s.taken.filter(func(t): return t.forced and (temper == "rancuniere" or t.year > s.year - f.memory)).size()
	return ceil((f.base + f.step * uses) * GameData.rules().tempers[temper].force * (1.0 if State.is_democracy(s) else f.decree))

static func pay_force(s: Dictionary) -> void:
	var anger := force_anger(s)
	State.apply(s, {"anger": anger, "grudge": anger * GameData.rules().tempers[s.country.population.temper].grudge})

## Une mesure qu'on ne peut pas proposer cette année, et pourquoi : palier, régime ou pause.
static func closed(s: Dictionary, d: Dictionary) -> Dictionary:
	if not available(s, d): return {"reason": "tier", "until": null}
	if d.get("democracy", false) and not State.is_democracy(s): return {"reason": "regime", "until": null}
	var last: Variant = null
	for t in s.taken:
		if t.id == d.id:
			last = t
	if last != null and d.pause == null: return {"reason": "pause", "until": null}
	if last != null and s.year < last.year + d.pause: return {"reason": "pause", "until": last.year + d.pause}
	return {"reason": null, "until": null}

static func options(s: Dictionary, id: String) -> Dictionary:
	var d: Dictionary = find_decision(id)
	var no := func(reason: String, until: Variant = null) -> Dictionary:
		return {"negotiate": false, "force": false, "reason": reason, "until": until}
	if s.over != null or s.fall != null: return no.call("over")
	if s.event != null: return no.call("event")
	if s.desk != null and id not in s.desk.ids: return no.call("desk")
	var shut := closed(s, d)
	if shut.reason != null: return no.call(shut.reason, shut.until)
	if not can_pay(s, {"debt": d.cost}): return no.call("budget")
	var negotiate := can_pay(s, {"capital": capital_cost(s, d)})
	return {"negotiate": negotiate, "force": capital_cost(s, d) < 0 and not d.get("noForce", false), "reason": null if negotiate else "capital", "until": null}

static func _decide(s: Dictionary, id: String, mode: String) -> String:
	var d: Variant = find_decision(id)
	if d == null:
		return "Décision inconnue : " + id
	if mode not in ["negotiate", "force"]:
		return "Mode inconnu : " + mode
	var o := options(s, id)
	if not o[mode]:
		return "Décision impossible : %s (%s)" % [id, o.reason if o.reason != null else mode]
	if not s.unlimited:
		State.apply(s, {"debt": d.cost})
	if mode == "force":
		pay_force(s)
	elif not s.unlimited or d.capital > 0:
		State.apply(s, {"capital": capital_cost(s, d)})
	s.taken.append({"id": id, "year": s.year, "forced": mode == "force"})
	if s.desk != null and s.desk.kept == id:
		s.desk.kept = null
	if d.get("election", false):
		s.nextElection = s.year + 1
	else:
		s.pending.append({"year": s.year + delay_of(s, d), "source": id, "effects": effects_of(s, d)})
	if d.has("supplier"):
		s.suppliers[d.supplier.layer] = d.supplier.bloc
	if d.has("followUp"):
		s.followUps.append({"year": s.year + d.followUp.after, "event": d.followUp.event, "since": s.year, "unless": d.followUp.unless})
	return ""

static func can_answer(s: Dictionary, choice: String) -> bool:
	if s.event == "scandale":
		return Purse.can_answer(s, choice)
	var e: Variant = current_event(s)
	return s.over == null and s.fall == null and e != null and choice in ["a", "b"] and can_pay(s, e[choice])

static func _answer(s: Dictionary, choice: String) -> String:
	if s.event == "scandale":
		return Purse.answer(s, choice)
	if not can_answer(s, choice):
		return "Réponse impossible"
	var effects: Dictionary = current_event(s)[choice].duplicate()
	if s.unlimited:
		effects.debt = minf(0, effects.get("debt", 0.0))
		effects.capital = maxf(0, effects.get("capital", 0.0))
	State.apply(s, effects)
	if s.event == "faillite":
		s.defaults += 1
	s.event = null
	return ""

static func _readings(s: Dictionary) -> Dictionary:
	var out := State.gauges(s)
	for k in ["debt", "trust", "capital"]:
		out[k] = s.vars[k]
	return out

## Applique un changement et mesure son effet : c'est la base des « causes » montrées au joueur.
static func _measured(s: Dictionary, change: Dictionary) -> Dictionary:
	var before := _readings(s)
	State.apply(s, change.effects)
	var after := _readings(s)
	var impact := {}
	for k in after:
		impact[k] = after[k] - before[k]
	return {"source": change.source, "impact": impact}

## Réunit les changements de même cause, par exemple deux effets d'une récession.
static func _merge(entries: Array) -> Array:
	var by_source := {}
	for e in entries:
		if not by_source.has(e.source):
			by_source[e.source] = {"source": e.source, "impact": e.impact.duplicate()}
		else:
			for k in e.impact:
				by_source[e.source].impact[k] += e.impact[k]
	return by_source.values()

static func election_score(s: Dictionary) -> float:
	var r: Dictionary = GameData.rules().elections
	var v: Dictionary = s.vars
	return r.base + (v.stability - 50) * r.stability + s.growth * r.growth - (v.anger - 25) * r.anger - v.grudge * r.grudge \
		+ (r.hybridBonus if s.country.institutions.regime == "hybride" else 0.0)

static func _end_year(s: Dictionary) -> Dictionary:
	var rules := GameData.rules()
	var report := {"year": s.year, "entries": [], "signals": []}
	var temper: Dictionary = rules.tempers[s.country.population.temper]
	# Une année sans réforme use le pays : mesure prise, ou budget nettement changé.
	var reformed: bool = s.taken.any(func(d): return d.year == s.year) or Budget.change_size(s.lastBudget, s.budget) > rules.budgetVote.free
	s.idle = 0 if reformed else s.idle + 1
	s.year += 1
	s.energyPrice = Systems.energy_price(s)
	for p in s.pending.filter(func(x): return x.year == s.year):
		report.entries.append(_measured(s, p))
		if p.effects.has("gdp"):
			s.fit += log(1 + p.effects.gdp / 100.0)   # une mesure change durablement ce que le pays peut atteindre
	s.pending = s.pending.filter(func(x): return x.year > s.year)
	s.growth = Economy.growth(s)
	var changes := Systems.all(s.duplicate(true))
	s.gapShock = 0.0   # compté une fois ; une grève de cette année pèsera sur la suivante
	for change in changes:
		report.entries.append(_measured(s, change))
	report.entries = _merge(report.entries)
	var verdict := Advisors.verdict(s)
	if verdict != "":
		report.signals.append(verdict)
	s.lastBudget = s.budget.duplicate(true)
	if s.unlimited:
		s.vars.debt = minf(s.vars.debt, GameData.play("rateFrom"))
	if s.vars.anger <= rules.quests.tranquille.anger:
		s.calmYears += 1
	var quest := Quests.year_end(s)
	if quest != "":
		report.entries.append(_measured(s, {"source": quest, "effects": rules.quests.done if quest == "quest.done" else rules.quests.failed}))
		report.signals.append(quest)
	var tension: float = s.vars.anger + s.vars.grudge
	if tension >= temper.crisisAt:
		if State.year_rng(s, "crisis").next() < temper.crisisChance:
			Power.fall(s, "censure" if State.is_democracy(s) and s.country.population.temper == "frondeuse" else "revolte")
		else:
			report.signals.append("crisis")
	elif tension >= temper.warnAt:
		report.signals.append("warn")
	if s.fall == null and s.nextElection != null and s.nextElection == s.year:
		if election_score(s) + State.year_rng(s, "election").bell() * rules.elections.luck >= 50:
			report.entries.append(_measured(s, {"source": "elections.win", "effects": {"capital": rules.elections.capital, "grudge": -s.vars.grudge / 2}}))
			report.signals.append("elections.win")
			s.nextElection = s.year + rules.elections.every
		else:
			Power.fall(s, "defaite")
	if int(s.year - rules.startYear) % 10 == 0:
		report.signals.append("decade")
	report.signals = Tiers.year_end(s) + report.signals
	Quests.offer_new(s)
	report.signals.append_array(Purse.year_end(s, int(s.year) - 1))
	_draw_event(s)
	Purse.offer(s)
	if s.desk != null:
		Desk.draw(s)
	Snapshot.turn_page(s)
	return report

static func _draw_event(s: Dictionary) -> void:
	var rules := GameData.rules()
	# Plus personne ne prête : la faillite passe avant tout le reste, même avant une autre affaire prévue.
	if s.vars.debt > Budget.debt_ceiling(s) and not s.unlimited:
		s.event = "faillite"
		return
	if s.fall != null:
		return
	if Purse.breaks_out(s):
		s.event = "scandale"
		return
	var due: Variant = null
	for f in s.followUps:
		if f.year <= s.year and not s.taken.any(func(t): return t.id == f.unless and t.year >= f.since):
			due = f
			break
	var rng := State.year_rng(s, "event")
	var happens: bool = rng.next() < rules.eventChance + State.modifier(s, "events")
	if due != null:
		s.event = due.event
	elif happens:
		var pool: Array = rules.events.filter(func(e): return possible(s, e))
		# Aux extrêmes, une fois sur deux, on pioche dans leurs événements à eux.
		var own := pool.filter(func(e): return e.has("tierMin") or e.has("tierMax"))
		if not own.is_empty() and rng.next() < rules.extremeChance:
			pool = own
		# D'abord ce qu'on n'a jamais vu.
		var fresh := pool.filter(func(e): return not s.pastEvents.any(func(p): return p.id == e.id))
		if not fresh.is_empty():
			pool = fresh
		if not pool.is_empty():
			s.event = rng.pick(pool).id
	s.followUps = s.followUps.filter(func(f): return f.year > s.year)
	if s.event != null:
		s.pastEvents.append({"id": s.event, "year": s.year})

## Cet événement peut-il arriver cette année dans ce pays ?
static func possible(s: Dictionary, e: Dictionary) -> bool:
	if e.get("special", false):
		return false
	if not fits_tier(s, e):
		return false
	if e.has("trait") and not s.country.traits.any(func(t): return t.id == e.trait):
		return false
	if s.pastEvents.any(func(p): return p.id == e.id and s.year < p.year + GameData.rules().eventPause):
		return false
	if e.get("surplus", false) and Budget.deficit(s) >= 0:
		return false
	if e.has("reformed") and not s.taken.any(func(t): return t.id in e.reformed):
		return false
	return _fits_vars(s, e)

## Seule porte d'entrée du moteur : ne modifie jamais l'état reçu.
## Renvoie { state, report } (report vaut null sauf en fin d'année), ou { error }.
static func act(state: Dictionary, action: Dictionary) -> Dictionary:
	if state.over != null:
		return {"error": "La partie est terminée"}
	if state.fall != null and action.get("type") not in ["cling", "leave"]:
		return {"error": "Il faut d'abord choisir : partir ou s'accrocher"}
	var s := state.duplicate(true)
	var error := ""
	var report: Variant = null
	match action.get("type"):
		"decide": error = _decide(s, action.get("id", ""), action.get("mode", ""))
		"answer": error = _answer(s, action.get("choice", ""))
		"budget": error = Budget.vote(s, action.get("budget"), action.get("mode"))
		"keep": error = Desk.keep(s, action.get("id", ""))
		"scheme": error = Purse.scheme(s, action.get("id", ""))
		"buy": error = Purse.buy(s, action.get("id", ""))
		"dinner": error = Purse.dine(s)
		"inaugurate": error = Field.inaugurate(s, action.get("id", ""))
		"accept", "refuse", "abandon": error = Quests.answer(s, action.type)
		"cling": error = Power.cling(s)
		"leave": error = Power.leave(s)
		"end":
			if s.event != null:
				error = "Il faut d'abord répondre à l'événement"
			else:
				report = _end_year(s)
		_: error = "Action inconnue"
	if error != "":
		return {"error": error}
	return {"state": s, "report": report}

## Bilan : on juge le chemin parcouru, car tous les pays ne partent pas du même point.
static func profile(s: Dictionary) -> String:
	var end := State.gauges(s)
	var d := {"pros": end.prosperity - s.startGauges.prosperity, "auto": end.autonomy - s.startGauges.autonomy, "stab": end.stability - s.startGauges.stability}
	if d.values().all(func(v): return v >= 3): return "equilibre"
	if d.values().all(func(v): return v < 0): return "desastre"
	var best := "pros"
	for k in ["auto", "stab"]:
		if d[k] > d[best]:
			best = k
	return best
