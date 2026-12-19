extends "res://tests/case.gd"

func test_every_study_value_is_sourced_and_in_range() -> void:
	check(GameData.rules().study.size() >= 7, "valeurs tirées des études absentes")
	for key in GameData.rules().study:
		var e: Dictionary = GameData.rules().study[key]
		check(GameData.sources().has(e.source), "%s : source inconnue" % key)
		var source: Dictionary = GameData.sources().get(e.source, {})
		check(e.value >= source.get("low", INF) and e.value <= source.get("high", -INF), "%s : hors de la fourchette" % key)
		same(GameData.study(key), e.value, key)

func test_every_source_is_complete() -> void:
	check(GameData.sources().size() >= 14, "catalogue incomplet")
	for id in GameData.sources():
		for field in ["reference", "url", "claim", "limits", "trust", "checked"]:
			check(String(GameData.sources()[id].get(field, "")) != "", "%s : %s manque" % [id, field])

func test_game_settings_are_marked_invented() -> void:
	same(GameData.rules().play.source, "invented", "réglages de jeu")
	same(GameData.play("pace"), 3.0, "rythme")
