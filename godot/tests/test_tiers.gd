extends "res://tests/case.gd"

func test_tier_thresholds() -> void:
	same([2.0, 21.9, 22.0, 43.0, 54.0, 87.9, 88.0].map(func(v): return Tiers.tier_for(v, -1)), [0, 0, 1, 3, 4, 5, 6], "paliers")
	same(Tiers.id_of(0), "ruine", "premier")
	same(Tiers.id_of(6), "superpuissance", "dernier")

func test_tier_does_not_flicker() -> void:
	same(Tiers.tier_for(42.0, 3), 3, "un peu sous le seuil : on reste")
	same(Tiers.tier_for(40.9, 3), 2, "2 points sous le seuil : on descend")
	same(Tiers.tier_for(43.0, 2), 3, "on monte dès le seuil")
	same(Tiers.tier_for(10.0, 6), 0, "chute brutale")

func test_rank_bounds() -> void:
	same(Tiers.rank_for(95.0), 1, "meilleur du monde")
	same(Tiers.rank_for(2.0), 195, "dernier du monde")
	check(Tiers.rank_for(50.0) < Tiers.rank_for(40.0), "un meilleur score doit mieux classer")

func test_score_mixes_wealth_stability_autonomy_influence() -> void:
	var s := State.new_game(Generator.generate(4))
	var g := State.gauges(s)
	s.vars.merge({"nord": 60.0, "sud": 60.0, "est": 60.0, "ouest": 60.0, "materials": 40.0, "chips": 40.0, "software": 40.0}, true)
	g = State.gauges(s)
	same(Tiers.score(s), 0.35 * g.prosperity + 0.2 * g.stability + 0.2 * g.autonomy + 0.25 * 50, "pondération")

func test_starting_countries_spread() -> void:
	var seen := {}
	for i in 200:
		var t: int = State.new_game(Generator.generate(i)).tier
		seen[t] = true
		check(t > 0 and t < 6, "graine %d : départ au palier %d" % [i, t])
	check(seen.size() >= 4, "départs trop semblables : %s" % [seen.keys()])

func _rich() -> Dictionary:
	var s := State.new_game(Generator.generate(4))
	s.nextElection = null
	s.vars.merge({"gdp": 70000.0, "stability": 100.0, "anger": 0.0, "energy": 100.0, "corruption": 0.0, "trust": 90.0, "education": 90.0}, true)
	for k in State.BLOCS + State.LAYERS:
		s.vars[k] = 100.0
	s.fit = log(70000.0) - Economy.base_level(s)
	return s

func test_title_given_once() -> void:
	var r := Turn.act(_rich(), {"type": "end"})
	check("tier.up" in r.report.signals, "changement de palier non signalé")
	check("title.first" in r.report.signals, "titre non donné")
	same(r.state.tier, 6, "superpuissance")
	same(r.state.bestRank, 1, "meilleur rang")
	var s: Dictionary = r.state
	s.event = null
	check("title.first" not in Turn.act(s, {"type": "end"}).report.signals, "titre donné deux fois")

func test_ruin_is_signalled() -> void:
	var s := State.new_game(Generator.generate(4))
	s.nextElection = null
	for k in State.BLOCS + State.LAYERS + ["stability", "energy", "trust", "education"]:
		s.vars[k] = 0.0
	s.vars.merge({"gdp": 800.0, "anger": 100.0, "corruption": 100.0, "capital": 0.0}, true)
	s.fit = -20.0
	var r := Turn.act(s, {"type": "end"})
	check("tier.down" in r.report.signals and "title.last" in r.report.signals, str(r.report.signals))
	same(r.state.tier, 0, "ruine")

func test_every_tier_has_texts() -> void:
	var t: Dictionary = GameData.game_texts().tiers
	for id in GameData.tiers().ids:
		check(t[id].name != "" and t[id].up.size() >= 1 and t[id].down.size() >= 1, "textes du palier " + id)
