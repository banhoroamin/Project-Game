extends "res://tests/case.gd"

## Partie démocratique avec budget illimité, pour lancer des chantiers sans compter.
func _game(seed := 4) -> Dictionary:
	return Admin.set_unlimited(State.new_game(Generator.generate(seed)), true)

## Fait passer les années, en répondant b à chaque événement.
func _years(s: Dictionary, count: int) -> Dictionary:
	for i in count:
		if s.event != null:
			s = Turn.act(s, {type = "answer", choice = "b"}).state
		s = Turn.act(s, {type = "end"}).state
	if s.event != null:
		s = Turn.act(s, {type = "answer", choice = "b"}).state
	return s

## Fait passer les années jusqu'à la fin du chantier (sa durée dépend des traits du pays).
func _until_built(s: Dictionary, id: String) -> Dictionary:
	for i in 10:
		if not s.pending.any(func(p): return p.source == id):
			break
		s = _years(s, 1)
	return s

func test_new_game_has_nothing_inaugurated() -> void:
	same(State.new_game(Generator.generate(4)).inaugurated, [], "inaugurations au départ")

func test_inaugurate_once() -> void:
	var s: Dictionary = Turn.act(_game(), {type = "decide", id = "regions", mode = "negotiate"}).state
	s = _until_built(s, "regions")
	s.vars.capital = 3.0
	check(Field.can_inaugurate(s, "regions"), "chantier terminé non inaugurable")
	var out := Turn.act(s, {type = "inaugurate", id = "regions"})
	check(not out.has("error"), "inauguration refusée : %s" % out.get("error", ""))
	if out.has("error"):
		return
	same(out.state.vars.capital, 3.0 + GameData.field().inauguration.capital, "capital après inauguration")
	check(not Field.can_inaugurate(out.state, "regions"), "inaugurable deux fois")
	check(Turn.act(out.state, {type = "inaugurate", id = "regions"}).has("error"), "seconde inauguration acceptée")

func test_cannot_inaugurate_site() -> void:
	var s: Dictionary = Turn.act(_game(), {type = "decide", id = "centrale", mode = "negotiate"}).state
	s = _years(s, 1)
	check(not Field.can_inaugurate(s, "centrale"), "chantier en travaux inaugurable")
	check(Turn.act(s, {type = "inaugurate", id = "centrale"}).has("error"), "chantier en travaux inauguré")
	check(not Field.can_inaugurate(s, "usines"), "mesure jamais prise inaugurable")
	check(not Field.can_inaugurate(s, "elections"), "les élections ne sont pas un chantier")

func test_cannot_inaugurate_during_event() -> void:
	var s: Dictionary = Turn.act(_game(), {type = "decide", id = "regions", mode = "negotiate"}).state
	s = _until_built(s, "regions")
	s = Admin.trigger_event(s, GameData.rules().events[0].id)
	check(Turn.act(s, {type = "inaugurate", id = "regions"}).has("error"), "inauguration pendant un événement")

func test_popularity_bounds() -> void:
	var s := State.new_game(Generator.generate(4))
	s.vars.anger = 0.0
	s.vars.stability = 100.0
	same(State.popularity(s), 95, "population ravie")
	s.vars.anger = 100.0
	s.vars.stability = 0.0
	same(State.popularity(s), 5, "population furieuse")
	s.vars.anger = 20.0
	s.vars.stability = 60.0
	same(State.popularity(s), 64, "100 − 1,2 × 20 − 0,3 × 40")

func test_hint_never_shows_anger_number_in_dictatorship() -> void:
	var digits := RegEx.create_from_string("\\d")
	var seen := {}
	for seed in 400:
		var country := Generator.generate(seed)
		if country.institutions.regime != "autoritaire":
			continue
		for anger in [0.0, 40.0, 90.0]:
			var s := State.new_game(country)
			s.vars.anger = anger
			var hint: Dictionary = Field.hint(s)
			seen[hint.key] = true
			check(digits.search(hint.text) == null, "chiffre dans l'indice : %s" % hint.text)
			check(hint.key != "crisis", "en dictature, la colère se lit sans être dite (graine %d)" % seed)
	check(seen.has("crisisHidden"), "la colère cachée n'apparaît jamais dans les indices")

func test_hint_warns_before_crisis() -> void:
	var s := State.new_game(Generator.generate(4))
	s.vars.anger = 95.0
	same(Field.hint(s).key, "crisis", "colère très forte en démocratie")
	s.vars.anger = 0.0
	s.vars.grudge = 0.0
	check(Field.hint(s).key != "crisis", "crise annoncée sans colère")

func test_hint_is_deterministic() -> void:
	for seed in 30:
		var s := State.new_game(Generator.generate(seed))
		same(Field.hint(s), Field.hint(s.duplicate(true)), "graine %d" % seed)
