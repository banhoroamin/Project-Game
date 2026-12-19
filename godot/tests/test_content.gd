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
