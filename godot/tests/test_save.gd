extends "res://tests/case.gd"

const PATH := "user://test_partie.json"

func _game(years: int) -> Dictionary:
	var country := Generator.generate(4)
	var s: Dictionary = Turn.act(State.start_game(country), {"type": "accept"}).state
	var report: Variant = null
	for i in years:
		for id in ["debat", "impots", "regions"]:
			var r := Turn.act(s, {"type": "decide", "id": id, "mode": "negotiate"})
			if not r.has("error"):
				s = r.state
		if s.event != null:
			var r := Turn.act(s, {"type": "answer", "choice": "a" if Turn.can_answer(s, "a") else "b"})
			if not r.has("error"):
				s = r.state
		var end := Turn.act(s, {"type": "end"})
		s = end.state
		report = end.report
	return {"state": s, "report": report, "phase": "season", "season_time": 120.5}

func _finish(s: Dictionary) -> Dictionary:
	for i in 25:
		if s.fall != null:
			s = Turn.act(s, {"type": "cling"}).state
		if s.event != null:
			s = Turn.act(s, {"type": "answer", "choice": "a" if Turn.can_answer(s, "a") else "b"}).state
		var r := Turn.act(s, {"type": "decide", "id": "justice", "mode": "negotiate"})
		if not r.has("error"):
			s = r.state
		s = Turn.act(s, {"type": "end"}).state
	return s

func test_save_roundtrip() -> void:
	var session := _game(3)
	Save.write(session, PATH)
	var back := Save.read(PATH)
	check(not back.is_empty(), "sauvegarde relue vide")
	same(back, session, "session relue")
	same(_finish(back.state), _finish(session.state), "la partie reprise ne finit pas comme l'originale")

func _raw(text: String) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _altered(change: Callable) -> Dictionary:
	Save.write(_game(1), PATH)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	change.call(data)
	_raw(JSON.stringify(data, "", false, true))
	return Save.read(PATH)

func test_bad_saves_ignored() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	same(Save.read(PATH), {}, "fichier absent")
	_raw("{ceci n'est pas une partie")
	same(Save.read(PATH), {}, "texte illisible")
	_raw("[1, 2, 3]")
	same(Save.read(PATH), {}, "liste au lieu d'une partie")
	same(_altered(func(d): d.version = 0), {}, "ancienne version")
	same(_altered(func(d): d.rules = "autre"), {}, "autres règles")
	same(_altered(func(d): d.state.country.name = "Ailleurs"), {}, "pays modifié")
	same(_altered(func(d): d.state.event = "inconnu"), {}, "événement inconnu")
	same(_altered(func(d): d.state.goal = {"id": "inconnue"}), {}, "quête inconnue")
	same(_altered(func(d): d.state.vars.gdp = "beaucoup"), {}, "chiffre illisible")
	same(_altered(func(d): d.state.desk.ids = ["inconnue"]), {}, "dossier inconnu")
	same(_altered(func(d): d.state.desk = "plein"), {}, "bureau illisible")
	same(_altered(func(d): d.state.last = {"trust": "haute"}), {}, "photo illisible")
	same(_altered(func(d): d.state.erase("opening")), {}, "photo absente")
	same(_altered(func(d): d.state.purse.cases = -3), {}, "valises négatives")
	same(_altered(func(d): d.state.purse.bought = ["yacht"]), {}, "achat inconnu")
	same(_altered(func(d): d.state.purse.offers = ["inconnue"]), {}, "magouille inconnue")
	same(_altered(func(d): d.phase = "vacances"), {}, "étape inconnue")
	same(_altered(func(d): d.erase("state")), {}, "partie sans état")
	check(not _altered(func(d): pass).is_empty(), "une bonne sauvegarde est refusée")

func test_resume_during_season() -> void:
	var session := _game(2)
	Save.write(session, PATH)
	var back := Save.read(PATH)
	same(back.phase, "season", "la reprise ne revient pas sur le terrain")
	same(back.state.year, session.state.year, "année différente")
	var season := Season.new(back)
	same(season.time(), 120.5, "temps écoulé perdu")
	season.advance(10.0)
	same(back.season_time, 130.5, "le temps ne repart pas d'où il était")
	same(back.state.year, session.state.year, "l'année a avancé en reprenant")

func test_old_save_is_reported_as_outdated() -> void:
	same(_altered(func(d): d.version = 2), {}, "ancienne partie reprise")
	check(Save.outdated(PATH), "le joueur n'est pas prévenu")
	Save.write(_game(1), PATH)
	check(not Save.outdated(PATH), "partie actuelle dite ancienne")
	Save.clear(PATH)
	check(not Save.outdated(PATH), "partie absente dite ancienne")

func test_save_during_fall_and_after_regime_change() -> void:
	var session := _game(1)
	Power.fall(session.state, "defaite")
	Save.write(session, PATH)
	same(Save.read(PATH), session, "chute perdue")
	session.state = Turn.act(session.state, {"type": "cling"}).state
	Save.write(session, PATH)
	same(Save.read(PATH), session, "changement de régime refusé")

func test_save_keeps_offer_and_refusal() -> void:
	var s := State.start_game(Generator.generate(4))
	var session := {"state": s, "report": null, "phase": "council", "season_time": 0.0}
	Save.write(session, PATH)
	same(Save.read(PATH), session, "offre perdue")
	session.state = Turn.act(s, {"type": "refuse"}).state
	Save.write(session, PATH)
	same(Save.read(PATH), session, "refus perdu")

func test_save_keeps_desk() -> void:
	var s := State.start_game(Generator.generate(4))
	s = Turn.act(s, {"type": "keep", "id": s.desk.ids[1]}).state
	var session := {"state": s, "report": null, "phase": "council", "season_time": 0.0}
	Save.write(session, PATH)
	same(Save.read(PATH), session, "dossiers perdus")

func test_save_keeps_the_purse() -> void:
	var s := State.start_game(Generator.generate(4))
	s.purse.cases = 9
	s.purse.suspicion = 42.5
	s = Turn.act(s, {"type": "scheme", "id": s.purse.offers[0]}).state
	s = Turn.act(s, {"type": "buy", "id": "statue"}).state
	var session := {"state": s, "report": null, "phase": "council", "season_time": 0.0}
	Save.write(session, PATH)
	same(Save.read(PATH), session, "caisse perdue")

func test_print_covers_the_purse() -> void:
	var before := Save.rules_print()
	GameData.purse().dinner.cases += 1
	check(Save.rules_print() != before, "une règle de la caisse change sans que la sauvegarde le sache")
	GameData.purse().dinner.cases -= 1
	same(Save.rules_print(), before, "empreinte instable")
