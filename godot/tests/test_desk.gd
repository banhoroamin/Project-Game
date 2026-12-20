extends "res://tests/case.gd"

func _d(id: String) -> Dictionary:
	return Turn.find_decision(id)

func _year(s: Dictionary) -> Dictionary:
	if s.fall != null:
		s = Turn.act(s, {"type": "cling"}).state
	if s.event != null:
		s = Turn.act(s, {"type": "answer", "choice": "a" if Turn.can_answer(s, "a") else "b"}).state
	for id in s.desk.ids:
		if Turn.options(s, id).negotiate:
			s = Turn.act(s, {"type": "decide", "id": id, "mode": "negotiate"}).state
			break
	return Turn.act(s, {"type": "end"}).state

func _fair(s: Dictionary, what: String) -> void:
	var ids: Array = s.desk.ids
	check(ids.size() >= 1 and ids.size() <= 4, "%s : %d dossiers" % [what, ids.size()])
	for i in ids.size():
		check(ids.find(ids[i]) == i, what + " : dossier en double")
		check(Turn.closed(s, _d(ids[i])).reason == null, "%s : dossier fermé %s" % [what, ids[i]])
	check(ids.any(func(id): return Desk.gains(_d(id))), what + " : rien ne rapporte")
	check(ids.any(func(id): return Desk.affordable(s, _d(id))), what + " : rien à la portée du joueur")

func test_start_game_draws_four() -> void:
	same(State.start_game(Generator.generate(4)).desk.ids.size(), 4, "dossiers")
	same(State.new_game(Generator.generate(4)).desk, null, "partie de test limitée")

func test_draw_is_always_fair() -> void:
	for seed in 60:
		var s := State.start_game(Generator.generate(seed))
		for year in 25:
			_fair(s, "graine %d, année %d" % [seed, year])
			s = _year(s)

func test_draw_survives_misery() -> void:
	var s := State.start_game(Generator.generate(4))
	s.vars.debt = Budget.debt_ceiling(s) + 50
	s.vars.capital = 0.0
	for d in GameData.rules().decisions:
		if not d.get("fallback", false):
			s.taken.append({"id": d.id, "year": s.year, "forced": false})
	Desk.draw(s)
	check("commission" in s.desk.ids, "pas de dossier de secours")
	_fair(s, "misère")

func test_same_seed_same_desk() -> void:
	var a := State.start_game(Generator.generate(9))
	var b := State.start_game(Generator.generate(9))
	for year in 15:
		same(a.desk, b.desk, "dossiers différents")
		a = _year(a)
		b = _year(b)

func test_off_desk_is_refused() -> void:
	var s := State.start_game(Generator.generate(4))
	var off: Array = GameData.rules().decisions.filter(func(d): return d.id not in s.desk.ids and Turn.closed(s, d).reason == null)
	same(Turn.options(s, off[0].id).reason, "desk", "raison")
	check(Turn.act(s, {"type": "decide", "id": off[0].id, "mode": "force"}).has("error"), "mesure absente du bureau acceptée")
	s.desk = null
	check(Turn.options(s, "debat").negotiate, "sans bureau, tout est permis")

func test_keep_one() -> void:
	var s := State.start_game(Generator.generate(4))
	s.event = null
	var a: String = s.desk.ids[0]
	var b: String = s.desk.ids[1]
	var kept: Dictionary = Turn.act(s, {"type": "keep", "id": a}).state
	same(kept.desk.kept, a, "dossier gardé")
	var next: Dictionary = Turn.act(kept, {"type": "end"}).state
	check(a in next.desk.ids, "le dossier gardé a disparu")
	same(next.desk.kept, null, "gardé pour toujours")
	kept = Turn.act(kept, {"type": "keep", "id": b}).state
	same(kept.desk.kept, b, "un seul dossier gardé")
	same(Turn.act(kept, {"type": "keep", "id": b}).state.desk.kept, null, "dossier rendu")
	check(Turn.act(s, {"type": "keep", "id": "inconnue"}).has("error"), "dossier absent gardé")
	s.taken.append({"id": a, "year": s.year, "forced": false})
	check(Turn.act(s, {"type": "keep", "id": a}).has("error"), "dossier déjà signé gardé")

func test_taking_a_kept_measure_frees_the_slot() -> void:
	var s := State.start_game(Generator.generate(4))
	s.event = null
	var id: String = s.desk.ids.filter(func(x): return Turn.options(s, x).negotiate)[0]
	s = Turn.act(s, {"type": "keep", "id": id}).state
	s = Turn.act(s, {"type": "decide", "id": id, "mode": "negotiate"}).state
	same(s.desk.kept, null, "mesure prise et gardée")

func test_urgent_needs_come_up() -> void:
	var found := 0
	for seed in 200:
		var s := State.start_game(Generator.generate(seed))
		var seen := false
		for year in 5:
			s.vars.energy = 10.0
			Desk.draw(s)
			seen = seen or s.desk.ids.any(func(id): return _d(id).effects.get("energy", 0.0) > 0)
			s.year += 1
		found += int(seen)
	check(found >= 180, "énergie proposée dans %d pays sur 200" % found)

func test_extremes_have_a_place() -> void:
	for tier in [0, 6]:
		for seed in 20:
			var s := State.start_game(Generator.generate(seed))
			s.tier = tier
			Desk.draw(s)
			check(s.desk.ids.any(func(id): return _d(id).has("tierMin") or _d(id).has("tierMax")), "palier %d sans mesure rare" % tier)
