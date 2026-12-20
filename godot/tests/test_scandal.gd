extends "res://tests/case.gd"

func _country(democracy: bool) -> Dictionary:
	for seed in 400:
		var c := Generator.generate(seed)
		if (c.institutions.regime != "autoritaire") == democracy:
			return c
	return {}

## Un scandale en cours.
func _scandal(democracy := true, anger := 20.0, seed := -1) -> Dictionary:
	var s := State.start_game(_country(democracy) if seed < 0 else Generator.generate(seed))
	s.event = "scandale"
	s.purse.cases = 7
	s.purse.bought = ["statue"]
	s.purse.suspicion = 80.0
	s.purse.warned = s.year - 1
	s.purse.schemes = [{"id": "pont", "year": s.year - 1}]
	s.vars.anger = anger
	return s

func _answer(s: Dictionary, choice: String) -> Dictionary:
	return Turn.act(s, {"type": "answer", "choice": choice})

func _choice(s: Dictionary, id: String) -> Dictionary:
	return Purse.choices(s).filter(func(c): return c.id == id)[0]

func test_never_before_warning() -> void:
	for seed in 60:
		var s := State.start_game(Generator.generate(seed))
		s.event = null
		s.purse.suspicion = 100.0
		var r := Turn.act(s, {"type": "end"})
		check("suspicion" in r.report.signals and r.state.event != "scandale", "scandale sans avertissement, graine %d" % seed)

func test_bankruptcy_comes_first() -> void:
	var met := 0
	for seed in 200:
		var s := State.start_game(Generator.generate(seed))
		s.event = null
		s.purse.suspicion = 100.0
		s.purse.warned = s.year - 1
		s.purse.schemes = [{"id": "pont", "year": s.year}]
		s.vars.debt = Budget.debt_ceiling(s) + 200
		var next: Dictionary = Turn.act(s, {"type": "end"}).state
		if next.fall == null:
			same(next.event, "faillite", "graine %d" % seed)
			met += int(Purse.breaks_out(next))
	check(met > 5, "aucune graine où les deux tombent ensemble")

func test_deny() -> void:
	var seen := {}
	for seed in 40:
		var s := _scandal(true, 20.0, seed)
		if not State.is_democracy(s):
			continue
		var after: Dictionary = _answer(s, "deny").state
		same(after.event, null, "scandale toujours en cours")
		if after.vars.trust == s.vars.trust:
			seen.ok = true
			same(after.vars, s.vars, "nier avec succès change le pays")
		else:
			seen.fail = true
			same(after.vars.anger, s.vars.anger + 14, "colère après un échec")
	same(seen.size(), 2, "nier donne toujours le même résultat")

func test_deny_can_topple() -> void:
	var fell := 0
	for seed in 40:
		var s := _scandal(true, 60.0, seed)
		if not State.is_democracy(s):
			continue
		check(_choice(s, "deny").falls, "risque non annoncé")
		var after: Dictionary = _answer(s, "deny").state
		same(after.fall, "scandale" if after.vars.trust != s.vars.trust else null, "chute")
		fell += int(after.fall != null)
		var calm := _scandal(true, 40.0, seed)
		check(not _choice(calm, "deny").falls, "risque annoncé à tort")
		same(_answer(calm, "deny").state.fall, null, "chute malgré une colère basse")
	check(fell > 3, "nier ne fait jamais tomber")

func test_never_falls_in_dictatorship() -> void:
	var s := _scandal(false, 95.0)
	same(Purse.choices(s).map(func(c): return c.id), ["prize"], "choix en dictature")
	check(_answer(s, "deny").has("error"), "nier en dictature")
	var after: Dictionary = _answer(s, "prize").state
	same(after.fall, null, "chute en dictature")
	check(after.vars.gdp < s.vars.gdp and after.vars.trust < s.vars.trust, "le pays n'a rien perdu")

func test_nephew_needs_a_nephew() -> void:
	var s := _scandal()
	check(not _choice(s, "nephew").possible, "neveu sacrifié sans neveu")
	check(_answer(s, "nephew").has("error"), "réponse impossible acceptée")
	s.purse.nephew = true
	s.purse.schemes.append({"id": "neveu", "year": s.year - 1})
	var after: Dictionary = _answer(s, "nephew").state
	check(not after.purse.nephew, "neveu toujours ministre")
	Purse.offer(after)
	check("neveu" not in after.purse.offers, "neveu renommé")

func test_after_scandal() -> void:
	var s := _scandal()
	var after: Dictionary = _answer(s, "intern").state
	same([after.purse.suspicion, after.purse.warned, after.purse.scandals, after.purse.cases, after.purse.bought], [10, 0, 1, 7, ["statue"]], "caisse après le scandale")
	same(after.vars.trust, s.vars.trust - 6, "confiance")
	check(_answer(s, "a").has("error"), "réponse d'événement ordinaire acceptée")

func test_clinging_after_scandal() -> void:
	var s := _scandal()
	s.event = null
	Power.fall(s, "scandale")
	var once: Dictionary = Turn.act(s, {"type": "cling"}).state
	check(State.is_democracy(once), "régime changé dès la première fois")
	Power.fall(once, "scandale")
	check(not State.is_democracy(Turn.act(once, {"type": "cling"}).state), "deuxième fois sans conséquence")
	for part in ["endings", "cling"]:
		check(GameData.game_texts()[part].has("scandale"), "texte absent : " + part)

## Seulement les règles des soupçons : une magouille de 12 points toutes les `every` années, pendant 20 ans.
func _share(every: int) -> Dictionary:
	var hits := 0
	var first := 99
	for seed in 400:
		var s := State.start_game(Generator.generate(seed))
		for year in range(1, 21):
			if year % every == 0:
				s.purse.suspicion = minf(100, s.purse.suspicion + 12)
				s.purse.schemes.append({"id": "cousin", "year": s.year})
			s.year += 1
			Purse.year_end(s, int(s.year) - 1)
			if Purse.breaks_out(s):
				hits += 1
				first = mini(first, year)
				break
	return {"share": hits / 400.0, "first": first}

func test_scandals_are_rare() -> void:
	same(_share(3).share, 0.0, "une magouille tous les trois ans")
	check(_share(2).share <= 0.05, "une magouille tous les deux ans")
	var always := _share(1)
	check(always.share > 0.65 and always.share < 0.9, "une magouille par an : %s" % always.share)
	check(always.first >= 5, "scandale dès l'année %d" % always.first)

func test_admin_can_trigger_scandal() -> void:
	same(Admin.trigger_event(State.start_game(Generator.generate(4)), "scandale").get("event"), "scandale", "mode admin")

func test_save_during_scandal() -> void:
	var session := {"state": _scandal(), "report": null, "phase": "council", "season_time": 0.0}
	Save.write(session, "user://test_scandale.json")
	same(Save.read("user://test_scandale.json"), session, "scandale perdu")
	session.state.event = null
	Power.fall(session.state, "scandale")
	Save.write(session, "user://test_scandale.json")
	same(Save.read("user://test_scandale.json"), session, "chute perdue")
	Save.clear("user://test_scandale.json")
