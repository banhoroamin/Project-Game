extends "res://tests/case.gd"

func test_every_model_loads() -> void:
	for path in Models.all():
		var n := Models.spawn(path)
		check(n != null, "modèle introuvable : " + path)
		if n:
			check(Models.height(n) > 0.0, "modèle vide : " + path)
			n.free()

func test_spawn_scales_to_height() -> void:
	var n := Models.spawn(Models.HOUSES[0], 6.0)
	same(Models.height(n), 6.0, "maison pas à la bonne hauteur", 0.01)
	n.free()

func test_characters_have_needed_moves() -> void:
	for path in Models.CHARACTERS:
		var n := Models.spawn(path, 1.8)
		var player: AnimationPlayer = Models.player(n)
		check(player != null, "personnage sans animations : " + path)
		for move in ["idle", "walk", "sprint", "jump", "emote-yes", "emote-no", "interact-right", "crouch"]:
			check(player.has_animation(move), "%s : animation %s absente" % [path, move])
		n.free()

func test_tree_mesh_for_multimesh() -> void:
	for path in Models.TREES:
		var m: Mesh = Models.mesh(path)
		check(m != null and m.get_surface_count() > 0, "arbre sans maillage : " + path)
