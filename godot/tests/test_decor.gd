extends "res://tests/case.gd"

func _island(seed: int) -> Island:
	var c := Generator.generate(seed)
	var island := Island.new()
	island.build(c, Terrain.make(c))
	return island

func test_each_tier_has_its_own_decor() -> void:
	var island := _island(2034)
	var seen := {}
	for i in 7:
		island.show_tier(i)
		seen[JSON.stringify(island.decor.describe(), "", true)] = i
	same(seen.size(), 7, "deux paliers se ressemblent")
	island.show_tier(6)
	same(island.decor.describe().get("tower"), 5, "tours de la superpuissance")
	same(island.decor.describe().get("guest"), 5, "dirigeants étrangers")
	island.show_tier(0)
	same(island.decor.describe().get("goat"), 1, "chèvre")
	check(island.decor.describe().get("tower") == null, "tours dans un pays en ruine")
	island.free()

func test_decor_never_blocks_door_or_sites() -> void:
	for seed in (20 if OS.get_environment("FULL") == "1" else 8):
		var island := _island(seed)
		for i in 7:
			island.show_tier(i)
			for n in island.decor.standing():
				var p := Vector2(n.position.x, n.position.z)
				var avoid := [island.door(), island.season_start()]
				for id in island.sites:
					avoid.append(island.stand_of(id))
				for q in avoid:
					check(p.distance_to(Vector2(q.x, q.z)) >= 4.0, "graine %d palier %d : %s trop près" % [seed, i, n.get_meta("kind")])
				check(island.ground(p.x, p.y) > 0.0, "graine %d palier %d : %s dans l'eau" % [seed, i, n.get_meta("kind")])
		island.free()

func test_tiers_can_change_both_ways() -> void:
	var island := _island(5)
	var sketch := func() -> Array: return island.decor.standing().map(func(n): return [n.get_meta("kind"), n.position.snapped(Vector3.ONE * 0.01)])
	island.show_tier(0)
	var first: Array = sketch.call()
	var tint: Dictionary = island.decor.describe()
	island.show_tier(6)
	island.show_tier(0)
	same(sketch.call().size(), first.size(), "objets en plus ou en moins")
	check(sketch.call() == first, "décor différent après un aller-retour")
	same(island.decor.describe(), tint, "couleurs différentes")
	island.free()

func test_complaints_change_with_tier() -> void:
	var t: Dictionary = GameData.game_texts().complaints
	var all := {}
	for id in GameData.tiers().ids:
		check(t[id].size() >= 3, "moins de 3 plaintes : " + id)
		for line in t[id]:
			all[line] = true
	check(all.size() >= 21, "plaintes répétées")
	for seed in 200:
		var s := State.new_game(Generator.generate(seed))
		s.tier = 0
		var said := Field.complaint(s, 1)
		if State.is_democracy(s):
			check(said in t.ruine, "plainte d'un autre palier")
		else:
			check(said in t.hidden, "plainte imprudente en dictature : " + said)

func test_goat_leaves_room_for_the_camera() -> void:
	for seed in 12:
		var island := _island(seed)
		island.show_tier(0)
		for n in island.decor.standing():
			if n.get_meta("kind") == "goat":
				check(n.position.distance_to(island.season_start()) >= 9.0, "graine %d : chèvre devant la caméra" % seed)
		island.free()
