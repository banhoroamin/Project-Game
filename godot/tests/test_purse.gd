extends "res://tests/case.gd"

func _country(democracy: bool) -> Dictionary:
	for seed in 400:
		var c := Generator.generate(seed)
		if (c.institutions.regime != "autoritaire") == democracy:
			return c
	return {}

## Partie sans événement, avec une caisse et des offres choisies.
func _game(cases := 0, democracy := true, offers := ["pont", "neveu", "iles"]) -> Dictionary:
	var s := State.start_game(_country(democracy))
	s.event = null
	s.purse.cases = cases
	s.purse.offers = offers
	return s

func _do(s: Dictionary, type: String, id := "") -> Dictionary:
	return Turn.act(s, {"type": type, "id": id})

func _end(s: Dictionary) -> Dictionary:
	s.event = null
	s.fall = null
	var next: Dictionary = Turn.act(s, {"type": "end"}).state
	next.event = null
	next.fall = null
	return next

func test_scheme_fills_the_purse() -> void:
	var s := _game()
	var after: Dictionary = _do(s, "scheme", "pont").state
	same(after.purse.cases, 3, "valises")
	same(after.purse.suspicion, 14, "soupçons")
	same(after.vars.debt, s.vars.debt + 2, "dette du pays")
	same(after.vars.capital, s.vars.capital, "capital dépensé")
	same(s.purse.cases, 0, "état d'origine modifié")

func test_one_scheme_a_year() -> void:
	var s: Dictionary = _do(_game(), "scheme", "pont").state
	check(_do(s, "scheme", "iles").has("error"), "deux magouilles la même année")
	s = _end(s)
	check(not _do(s, "scheme", s.purse.offers[0]).has("error"), "plus rien l'année suivante")

func test_only_offered_schemes() -> void:
	check(_do(_game(), "scheme", "cousin").has("error"), "magouille non proposée")
	check(_do(_game(), "scheme", "inconnue").has("error"), "magouille inconnue")
	for seed in 30:
		var s := State.start_game(Generator.generate(seed))
		same(s.purse.offers.map(func(id): return Purse.find_scheme(id).domain), ["economique", "politique", "geopolitique"], "une par domaine")
		same(s.purse.offers, State.start_game(Generator.generate(seed)).purse.offers, "même graine, mêmes offres")

func test_nephew_once() -> void:
	var s: Dictionary = _do(_game(), "scheme", "neveu").state
	check(s.purse.nephew, "le neveu n'est pas ministre")
	for year in 12:
		s = _end(s)
		check("neveu" not in s.purse.offers, "neveu nommé deux fois")

func test_buy() -> void:
	check(_do(_game(2), "buy", "bureau").has("error"), "achat sans assez de valises")
	var s: Dictionary = _do(_game(9), "buy", "bureau").state
	same([s.purse.cases, s.purse.bought], [6, ["bureau"]], "achat")
	check(_do(s, "buy", "bureau").has("error"), "même achat deux fois")
	check(_do(s, "buy", "portrait2").has("error"), "achat sans le précédent")
	check(_do(s, "buy", "yacht").has("error"), "achat inconnu")
	for democracy in [true, false]:
		var g := _game(9, democracy)
		same(_do(g, "buy", "statue").state.vars.anger, g.vars.anger + (2 if democracy else 0), "colère de la statue")

func test_buying_never_helps_the_country() -> void:
	for g in GameData.purse().goods:
		var s := _game(20)
		if g.has("needs"):
			s.purse.bought = [g.needs]
		var after: Dictionary = _do(s, "buy", g.id).state
		for k in s.vars:
			check(after.vars[k] == s.vars[k] or (k == "anger" and after.vars[k] > s.vars[k]), "%s change %s" % [g.id, k])

func test_dinner_once_a_year() -> void:
	var s := _game(5)
	s.purse.suspicion = 50.0
	s = _do(s, "dinner").state
	same([s.purse.cases, s.purse.suspicion], [3, 35.0], "dîner")
	check(_do(s, "dinner").has("error"), "deux dîners la même année")
	s = _end(s)
	s.purse.suspicion = 4.0
	same(_do(s, "dinner").state.purse.suspicion, 0.0, "soupçons négatifs")
	check(_do(_game(1), "dinner").has("error"), "dîner à crédit")

func test_suspicion_falls_without_scheme() -> void:
	var s := _game()
	s.purse.suspicion = 30.0
	same(_end(s).purse.suspicion, 22.0, "année honnête")
	s = _do(s, "scheme", "pont").state
	same(_end(s).purse.suspicion, 44.0, "année de magouille")

func test_chance() -> void:
	var s := _game()
	for pair in [[0, 0], [40, 0], [70, 5], [100, 10]]:
		s.purse.suspicion = pair[0]
		same(Purse.chance(s), pair[1], "risque à %d" % pair[0])

func test_warning_once() -> void:
	var s := _game()
	s.purse.suspicion = 60.0
	var r := Turn.act(s, {"type": "end"})
	check("suspicion" in r.report.signals, "pas d'avertissement")
	s = r.state
	s.event = null
	r = Turn.act(s, {"type": "end"})
	check("suspicion" not in r.report.signals, "averti deux fois")
	s.purse.suspicion = 30.0
	s = _end(s)
	check(not s.purse.warned, "toujours averti après le calme")
	s.purse.suspicion = 60.0
	check("suspicion" in Turn.act(s, {"type": "end"}).report.signals, "pas de nouvel avertissement")

func test_purse_never_touches_an_honest_game() -> void:
	var s := State.start_game(_country(true))
	for year in 20:
		s.event = null
		s.fall = null
		var r := Turn.act(s, {"type": "end"})
		s = r.state
		check("suspicion" not in r.report.signals, "un honnête dirigeant soupçonné")
	same([s.purse.cases, s.purse.suspicion, s.purse.bought, s.purse.schemes], [0, 0.0, [], []], "caisse d'un honnête dirigeant")

func test_actions_blocked() -> void:
	var s := _game(9)
	s.event = "formulaire"
	for type in [["scheme", "pont"], ["buy", "bureau"], ["dinner", ""]]:
		check(_do(s, type[0], type[1]).has("error"), "pendant un événement : " + type[0])
	s.event = null
	Power.fall(s, "revolte")
	check(_do(s, "scheme", "pont").has("error"), "pendant une chute")

func test_every_scheme_costs_the_country() -> void:
	for x in GameData.purse().schemes:
		check(Labels.effect_parts(x.effects, false).any(func(p): return not p.good), "magouille gratuite : " + x.id)
		check(not Labels.effect_parts(x.effects, false).any(func(p): return p.good), "magouille utile au pays : " + x.id)
		var w: Dictionary = GameData.game_texts().purse.schemes[x.id]
		check(w.name != "" and w.pitch != "", "textes de " + x.id)
	for g in GameData.purse().goods:
		var w: Dictionary = GameData.game_texts().purse.goods[g.id]
		check(w.name != "" and w.pitch != "", "textes de " + g.id)
