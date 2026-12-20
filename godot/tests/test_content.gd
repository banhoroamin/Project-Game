extends "res://tests/case.gd"

const HIDDEN_WORDS := ["colère", "révolte", "manifestation", "Colère"]

func _at(tier: int, seed := 4) -> Dictionary:
	var s := State.new_game(Generator.generate(seed))
	s.tier = tier
	return s

func _ids(s: Dictionary) -> Array:
	return GameData.rules().decisions.filter(func(d): return Turn.available(s, d)).map(func(d): return d.id)

func test_extreme_content_only_at_extremes() -> void:
	var common := _ids(_at(3))
	same(_ids(_at(6)).size(), common.size() + 3, "mesures de superpuissance")
	same(_ids(_at(0)).size(), common.size() + 3, "mesures de ruine")
	check(Turn.act(_at(3), {"type": "decide", "id": "espace", "mode": "force"}).has("error"), "programme spatial dans un pays moyen")
	for e in GameData.rules().events:
		if e.has("tierMin"):
			check(not Turn.possible(_at(3), e) and Turn.possible(_at(6), e), e.id)
		if e.has("tierMax"):
			check(not Turn.possible(_at(3), e) and Turn.possible(_at(0), e), e.id)

func test_ruined_country_always_has_a_free_measure() -> void:
	var s := _at(0)
	s.vars.debt = 500.0
	s.vars.capital = 0.0
	check(_ids(s).any(func(id): return Turn.options(s, id).negotiate), "plus rien à faire dans la ruine")

func test_every_measure_and_event_is_complete() -> void:
	for d in GameData.rules().decisions:
		var w: Variant = Labels.words(d.id)
		check(w != null and w.name != "" and w.pitch != "" and (w.done != "" or d.get("election", false)), "textes de " + d.id)
		_known_effects(d.id, d.effects)
	for e in GameData.rules().events:
		var w := Labels.event_words(e.id)
		check(w.text != "" and w.a != "" and w.b != "", "textes de " + e.id)
		_known_effects(e.id, e.a)
		_known_effects(e.id, e.b)

func _known_effects(id: String, effects: Dictionary) -> void:
	for k in effects:
		check(k in State.VARS or k in ["debtFactor", "spendingFactor", "spending"], "%s : effet inconnu %s" % [id, k])

func _report(s: Dictionary, source := "unemployment") -> Dictionary:
	var impact := {"prosperity": 0.0, "autonomy": 0.0, "stability": 0.0, "anger": 5.0, "debt": 0.0, "trust": 0.0, "capital": 0.0}
	return {"year": s.year, "entries": [{"source": source, "impact": impact}], "signals": []}

func test_feed_has_three_different_messages() -> void:
	for tier in 7:
		for seed in 30:
			var s := _at(tier, seed)
			var feed := Field.feed(s, _report(s))
			same(feed.size(), 3, "nombre de messages")
			check(feed[0] != feed[1] and feed[1] != feed[2] and feed[0] != feed[2], "message répété : %s" % [feed])

func test_feed_talks_about_the_year() -> void:
	for seed in 60:
		var s := _at(3, seed)
		if State.is_democracy(s):
			var all: Array = GameData.game_texts().feed.causes.unemployment
			check(all.any(func(t): return Field.feed(s, _report(s))[0].ends_with(t)), "le chômage n'est pas mentionné")

func test_feed_hides_anger_in_dictatorship() -> void:
	var found := false
	for seed in 400:
		for tier in 7:
			var s := _at(tier, seed)
			if State.is_democracy(s):
				continue
			found = true
			for line in Field.feed(s, _report(s)):
				check(HIDDEN_WORDS.all(func(w): return not line.contains(w)), line)
	check(found, "aucune dictature trouvée")

func test_feed_is_deterministic() -> void:
	var s := _at(2)
	same(Field.feed(s, _report(s)), Field.feed(s.duplicate(true), _report(s)), "messages différents")

func test_report_shows_the_feed() -> void:
	var s := _at(3)
	var view := YearReport.new(s, _report(s))
	var text := ""
	for l in view.find_children("*", "Label", true, false):
		text += l.text + "\n"
	check(text.contains(Field.feed(s, _report(s))[0]), "fil absent du bilan")
	view.free()

func test_feed_mentions_bankruptcy() -> void:
	var s := _at(1)
	s.event = "faillite"
	var all: Array = GameData.game_texts().feed.causes.get("faillite", [])
	check(all.any(func(t): return Field.feed(s, _report(s))[0].ends_with(t)), "la faillite n'est pas mentionnée")

func test_feed_does_not_mourn_a_shrinking_debt() -> void:
	for seed in 60:
		var s := _at(3, seed)
		var r := _report(s, "deficit")
		r.entries[0].impact.debt = -25.0
		for line in Field.feed(s, r):
			for t in GameData.game_texts().feed.causes.deficit:
				check(not line.ends_with(t), "on parle de déficit alors que la dette baisse")

func _common(list: Array) -> Array:
	return list.filter(func(x): return not x.has("tierMin") and not x.has("tierMax") and not x.get("special", false))

func test_content_is_complete() -> void:
	same(_common(GameData.rules().decisions).size(), 25, "mesures communes")
	same(_common(GameData.rules().events).size(), 36, "événements communs")

func test_every_measure_has_a_catch() -> void:
	for d in GameData.rules().decisions:
		var parts := Labels.effect_parts(d.effects, false)
		check(d.cost > 0 or d.capital < 0 or d.get("election", false) or parts.any(func(p): return not p.good), "mesure sans piège : " + d.id)

## Un effet durable change la dépense et ce que le pays attend, sans compter comme une coupe votée.
func test_spending_effect_is_durable() -> void:
	var s := _at(3)
	var before := Budget.needs(s).social as float
	var spent: float = s.budget.spending.social
	var change := Budget.change_size(s.lastBudget, s.budget)
	State.apply(s, {"spending": {"social": -1.5}})
	same(s.budget.spending.social, spent - 1.5, "dépense sociale")
	same(Budget.needs(s).social, before - 1.5, "besoins sociaux")
	same(Budget.change_size(s.lastBudget, s.budget), change, "compté comme une coupe")
	for i in 60:
		State.apply(s, {"spending": {"social": -1.5}})
	check(s.budget.spending.social >= 0 and Budget.needs(s).social >= 0, "dépense négative")
	for i in 60:
		State.apply(s, {"spending": {"social": 1.5}})
	check(Budget.valid(s.budget), "budget devenu impossible à reconduire")

func test_spending_effect_is_shown() -> void:
	var parts := Labels.effect_parts({"spending": {"social": 1.0}}, false)
	same(parts.size(), 1, "effet non affiché")
	check(parts[0].text.ends_with("+1 %") and not parts[0].good, str(parts))

func test_occupied_country_hates_foreign_bases() -> void:
	var d: Dictionary = Turn.find_decision("base")
	var s := _at(3)
	s.country.traits = []
	var plain: float = Turn.effects_of(s, d).anger
	s.country.traits = [{"id": "occupation"}]
	same(Turn.effects_of(s, d).anger, plain + 10, "base étrangère après une occupation")
	same(d.effects.anger, plain, "règle modifiée")
	s.event = null
	s = Turn.act(s, {"type": "decide", "id": "base", "mode": "force"}).state
	same(s.pending[-1].effects.anger, plain + 10, "effet appliqué")

func test_renegotiation_needs_a_debt() -> void:
	var s := _at(3)
	s.vars.debt = 80.0
	check("dette" in _ids(s), "dette impossible à renégocier")
	s.vars.debt = -10.0
	check("dette" not in _ids(s), "renégocier des réserves")

func test_good_news_is_earned() -> void:
	var s := _at(3)
	s.vars.trust = 70.0
	check(Turn.possible(s, Turn.find_event("retour")), "retour des diplômés")
	s.vars.trust = 30.0
	check(not Turn.possible(s, Turn.find_event("retour")), "retour malgré la défiance")
	check(Turn.possible(s, Turn.find_event("diplomes")), "départ des diplômés")
	s.budget.taxes.income += 20.0
	check(Turn.possible(s, Turn.find_event("excedent")), "excédent")
	s.vars.debt = -5.0
	check(not Turn.possible(s, Turn.find_event("excedent")), "rembourser une dette qui n'existe pas")
	s.vars.debt = 40.0
	s.budget.taxes.income = 0.0
	check(not Turn.possible(s, Turn.find_event("excedent")), "excédent annoncé avec un déficit")
	check(not Turn.possible(s, Turn.find_event("copie")), "réforme copiée sans réforme")
	for id in ["budget", "debat", "elections"]:
		s.taken.append({"id": id, "year": s.year, "forced": false})
		check(not Turn.possible(s, Turn.find_event("copie")), "pas une réforme : " + id)
	s.taken.append({"id": "justice", "year": s.year, "forced": false})
	check(Turn.possible(s, Turn.find_event("copie")), "réforme copiée")

func _history(seed: int) -> Array:
	var s := State.start_game(Generator.generate(seed))
	for year in 40:
		s = Turn.act(Bots.decide(s, "correcte", year), {"type": "end"}).state
	return s.pastEvents.filter(func(p): return not Turn.find_event(p.id).get("special", false))

func test_events_are_varied_and_balanced() -> void:
	var kinds := []
	var good := 0
	var total := 0
	for seed in 20:
		var last := {}
		for p in _history(seed):
			check(not last.has(p.id) or p.year >= last[p.id] + GameData.rules().eventPause, "%s revient trop tôt" % p.id)
			last[p.id] = p.year
			total += 1
			good += 1 if Turn.find_event(p.id).get("good", false) else 0
		kinds.append(last.size())
	check(Bots.median(kinds) >= 12, "événements différents : %s" % Bots.median(kinds))
	var share := good / float(total)
	check(share >= 0.4 and share <= 0.6, "part de bonnes nouvelles : %.2f" % share)

func test_new_events_come_before_repeats() -> void:
	var seen := _history(3).map(func(p): return p.id)
	var first := seen.slice(0, 12)
	for id in first:
		same(first.count(id), 1, "déjà vu trop tôt : " + id)

func test_good_news_is_announced_as_such() -> void:
	for pair in [["prix", "bonne nouvelle"], ["tempete", "affaire urgente"]]:
		var s := _at(3)
		s.event = pair[0]
		var view := Council.new()
		view.open(s)
		var text := ""
		for l in view.find_children("*", "Label", true, false):
			text += l.text + "\n"
		check(text.contains(pair[1]), "titre de " + pair[0])
		view.free()

## Sans argent ni capital, il doit toujours rester une réponse possible.
func test_every_event_has_a_free_answer() -> void:
	for e in GameData.rules().events:
		check(["a", "b"].any(func(c): return e[c].get("debt", 0.0) <= 0 and e[c].get("capital", 0.0) >= 0), "deux réponses payantes : " + e.id)

## On ne peut pas reculer la retraite jusqu'à ne plus rien verser.
func test_pension_reform_has_a_limit() -> void:
	for seed in 20:
		var s := _at(3, seed)
		var d: Dictionary = Turn.find_decision("retraites")
		var start: float = Budget.needs(s).social
		var times := 0
		while Turn.available(s, d) and times < 30:
			State.apply(s, d.effects)
			times += 1
		check(times <= 3, "réforme répétée %d fois" % times)
		check(Budget.needs(s).social >= minf(start, 1.0) and s.budget.spending.social >= minf(start, 1.0), "plus de retraites du tout")
