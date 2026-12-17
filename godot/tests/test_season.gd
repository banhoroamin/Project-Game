extends "res://tests/case.gd"

func test_reminder_once_never_ends_year() -> void:
	var s := State.new_game(Generator.generate(4))
	var session := {"state": s, "report": null, "phase": "season", "season_time": 0.0}
	var season := Season.new(session)
	var calls := []
	season.reminder.connect(func(): calls.append(true))
	var at: float = GameData.field().reminderSeconds
	same(at, 300.0, "rappel à 300 s")
	season.advance(at - 1)
	same(calls.size(), 0, "rappel trop tôt")
	season.advance(2.0)
	same(calls.size(), 1, "pas de rappel à 300 s")
	for i in 100:
		season.advance(30.0)
	same(calls.size(), 1, "rappel répété")
	same(session.phase, "season", "la saison s'est arrêtée seule")
	same(session.state.year, s.year, "l'année s'est terminée seule")
	same(session.state, State.new_game(Generator.generate(4)), "l'état a changé pendant la saison")

func test_resumed_season_does_not_remind_again() -> void:
	var session := {"state": State.new_game(Generator.generate(4)), "report": null, "phase": "season", "season_time": 400.0}
	var season := Season.new(session)
	var calls := []
	season.reminder.connect(func(): calls.append(true))
	season.advance(100.0)
	same(calls.size(), 0, "rappel répété après une reprise")
