extends "res://tests/case.gd"

func _island(seed: int) -> Island:
	var c := Generator.generate(seed)
	var island := Island.new()
	island.build(c, Terrain.make(c))
	return island

func _goods(place: String) -> Array:
	return GameData.purse().goods.filter(func(g): return g.place == place).map(func(g): return g.id)

func test_every_good_is_visible() -> void:
	var island := _island(4)
	for id in _goods("island"):
		island.show_goods([])
		same(island.trophies.get_child_count(), 0, "décoration restée")
		island.show_goods([id])
		same(island.trophies.get_child_count(), 1, "invisible : " + id)
	island.free()
	var office := Office.new()
	var bare := office.describe()
	for id in _goods("office"):
		office.show_goods([id])
		check(office.describe() != bare, "invisible au bureau : " + id)
		office.show_goods([])
		same(office.describe(), bare, "décoration restée au bureau : " + id)
	office.free()

func test_goods_survive_tier_change() -> void:
	var island := _island(4)
	island.show_goods(_goods("island"))
	island.show_tier(0)
	island.show_tier(6)
	same(island.trophies.get_child_count(), 4, "monuments perdus")
	island.free()

func test_spots_are_free() -> void:
	for seed in (40 if OS.get_environment("FULL") == "1" else 12):
		var island := _island(seed)
		var spots := island.trophies.spots()
		same(spots.keys(), _goods("island"), "places, graine %d" % seed)
		var avoid := [island.door(), island.season_start()]
		for id in island.sites:
			avoid.append(island.stand_of(id))
			avoid.append(island.sites[id].spot)
		for id in spots:
			var p: Vector2 = spots[id]
			check(island.ground(p.x, p.y) > 0.0, "graine %d : %s dans l'eau" % [seed, id])
			for q in avoid:
				check(p.distance_to(Vector2(q.x, q.z)) > Decor.CLEAR, "graine %d : %s gêne" % [seed, id])
			for h in island.terrain.houses():
				check(p.distance_to(Vector2(h[0], h[1])) > h[3], "graine %d : %s dans une maison" % [seed, id])
			for other in spots:
				check(other == id or p.distance_to(spots[other]) > 3.0, "graine %d : %s sur %s" % [seed, id, other])
		island.free()

func test_decor_avoids_trophies() -> void:
	for seed in 8:
		var island := _island(seed)
		for i in 7:
			island.show_tier(i)
			for n in island.decor.standing():
				for p in island.trophies.spots().values():
					check(Vector2(n.position.x, n.position.z).distance_to(p) > 2.0, "graine %d palier %d : %s sur un monument" % [seed, i, n.get_meta("kind")])
		island.free()

func test_nothing_blocks_the_walk() -> void:
	var island := _island(4)
	island.show_goods(_goods("island"))
	same(island.trophies.find_children("*", "CollisionObject3D", true, false).size(), 0, "obstacles")
	island.free()

func test_people_talk_about_statues() -> void:
	for seed in 40:
		var s := State.start_game(Generator.generate(seed))
		var list: Array = GameData.game_texts().purse["trophies" if State.is_democracy(s) else "trophiesHidden"]
		check(Field.complaint(s, 0) not in list, "statue imaginaire")
		s.purse.bought = ["statue"]
		var about := range(12).filter(func(n): return Field.complaint(s, n) in list).size()
		same(about, 4, "une plainte sur trois")

## Les places réservées ne chassent ni les invités, ni la file d'attente, ni la chèvre.
func test_decor_keeps_its_stars() -> void:
	for seed in [2034, 0, 1, 2, 3, 4, 5, 6]:
		var island := _island(seed)
		for pair in [[6, "guest"], [1, "queue"], [0, "goat"], [0, "statue"]]:
			island.decor.reserve({})
			island.show_tier(3)
			island.show_tier(pair[0])
			var before: int = island.decor.describe().get(pair[1], 0)
			island.decor.reserve(island.trophies.reserved())
			island.show_tier(3)
			island.show_tier(pair[0])
			same(island.decor.describe().get(pair[1], 0), before, "graine %d : %s" % [seed, pair[1]])
		island.free()

func test_show_goods_twice_is_stable() -> void:
	var island := _island(4)
	island.show_goods(_goods("island"))
	island.show_goods(_goods("island"))
	same(island.trophies.get_child_count(), 4, "monuments en double")
	island.free()
