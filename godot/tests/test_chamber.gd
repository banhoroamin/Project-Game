extends "res://tests/case.gd"

func test_vote_lasts_about_five_seconds() -> void:
	var p := Parliament.new()
	var ends := []
	p.finished.connect(func(): ends.append(true))
	p.play("vote", "Grand débat national", "Adopté.")
	p.advance(4.0)
	same(ends.size(), 0, "fini trop tôt")
	p.advance(1.5)
	same(ends.size(), 1, "pas fini après 5,5 s")
	p.advance(3.0)
	same(ends.size(), 1, "fini deux fois")
	p.free()

func test_scene_can_be_skipped() -> void:
	for kind in ["vote", "force", "decree"]:
		var p := Parliament.new()
		var ends := []
		p.finished.connect(func(): ends.append(true))
		p.play(kind, "Mesure", "Texte")
		p.skip()
		same(ends.size(), 1, "Échap ne passe pas la scène " + kind)
		p.free()

func test_force_makes_deputies_boo() -> void:
	var p := Parliament.new()
	p.play("force", "Mesure", "49.3 !")
	p.advance(1.0)
	same(p.mood, "boo", "les députés ne huent pas le 49.3")
	p.play("vote", "Mesure", "Adopté.")
	p.advance(1.0)
	same(p.mood, "cheer", "les députés n'applaudissent pas le vote")
	p.free()
