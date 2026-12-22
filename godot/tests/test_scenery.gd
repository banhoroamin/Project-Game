extends "res://tests/case.gd"

func _island(seed: int) -> Island:
	var c := Generator.generate(seed)
	var island := Island.new()
	island.build(c, Terrain.make(c))
	return island

func test_paths_lead_to_port_and_town_on_dry_land() -> void:
	for seed in 12:
		var t := Terrain.make(Generator.generate(seed))
		var ways := Ways.new(t)
		var p := t.places()
		for id in ["port", "town"]:
			var route: Array = ways.routes[id]
			check(route.size() > 0, "graine %d : pas de chemin vers %s" % [seed, id])
			if route.is_empty():
				continue
			var goal := t.reachable_spot(p[id].x, p[id].z)
			check(route[-1].distance_to(goal) < 8.0, "graine %d : %s loin du but (%.1f m)" % [seed, id, route[-1].distance_to(goal)])
			for q in route:
				check(t.height(q.x, q.y) > -0.5, "graine %d : chemin dans l'eau" % seed)
		same(ways.worn(p.capital.x, p.capital.z + 8), 1.0, "esplanade pavée")
		same(ways.worn(5000, 0), 0.0, "hors de la carte")

func test_same_seed_same_meadow() -> void:
	var a := _island(4)
	var b := _island(4)
	same(a.meadow.planted.grass.size() > 100, true, "île sans herbe")
	check(a.meadow.planted == b.meadow.planted, "deux prairies pour une graine")
	a.free()
	b.free()

func test_plants_leave_room() -> void:
	for seed in [0, 4, 2034]:
		var island := _island(seed)
		for kind in ["bush", "rock"]:
			for t in island.meadow.planted[kind]:
				var p := Vector2(t.origin.x, t.origin.z)
				check(p.distance_to(Vector2(island.door().x, island.door().z)) > Meadow.CLEAR, "%s devant la porte" % kind)
				for id in island.sites:
					var stand := island.stand_of(id)
					check(p.distance_to(Vector2(stand.x, stand.z)) > Meadow.CLEAR, "%s gêne %s" % [kind, id])
		same(island.meadow.find_children("*", "CollisionObject3D", true, false).size(), 0, "obstacles")
		island.free()

func test_houses_keep_their_paint_when_the_country_recovers() -> void:
	var island := _island(4)
	var model: Node3D = island.house_models[0]
	var wall: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	island.show_tier(0)
	check(wall.get_surface_override_material(0) != model.get_meta("paint"), "façade pas assombrie")
	island.show_tier(4)
	same(wall.get_surface_override_material(0) == model.get_meta("paint"), true, "couleur perdue")
	island.free()

func test_palace_is_drawn_in_few_pieces_but_stays_solid() -> void:
	var island := _island(4)
	var pieces := island.palace.find_children("*", "MeshInstance3D", true, false)
	check(pieces.size() < 20, "%d pièces au palais" % pieces.size())
	check(pieces.all(func(m): return m.has_meta("color")), "une pièce ne suit plus le palier")
	same(island.palace.find_children("*", "CollisionShape3D", true, false).size(), 8, "murs et colonnes")
	check(island.crown.get_parent() == island.palace and island.crown.get_child_count() > 0, "dôme fondu dans les murs")
	island.free()
