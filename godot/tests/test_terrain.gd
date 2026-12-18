extends "res://tests/case.gd"

var _islands: Array = []

func _reference() -> Array:
	if _islands.is_empty():
		_islands = fixture("islands")
	return _islands

func test_heights_match() -> void:
	for i in _reference().size():
		var want: Dictionary = _islands[i]
		var t := Terrain.make(Generator.generate(_seed_of(i)))
		same(t.heights, want.heights, "hauteurs, île %d" % i)
		same(t.levels, want.levels, "niveaux, île %d" % i)

func test_places_match() -> void:
	for i in _reference().size():
		var want: Dictionary = _islands[i]
		var t := Terrain.make(Generator.generate(_seed_of(i)))
		same(t.places(), want.places, "emplacements, île %d" % i)
		same(t.houses(), want.houses, "maisons, île %d" % i)
		same(t.trees(), want.trees, "arbres, île %d" % i)

func _seed_of(index: int) -> int:
	return [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 20, 34, 55, 89, 144, 2034, 999_999_999][index]

func test_every_island_is_playable() -> void:
	for seed in 300:
		var t := Terrain.make(Generator.generate(seed))
		var p := t.places()
		for name in ["capital", "town", "works", "plant"]:
			check(t.height(p[name].x, p[name].z) >= 0.5, "graine %d : %s dans l'eau" % [seed, name])
		# Port et base sont sur le rivage : la mer doit commencer juste devant, vers le large.
		for name in ["port", "navy"]:
			var q: Dictionary = p[name]
			check(t.height(q.x + q.dx * 6, q.z + q.dz * 6) < 0, "graine %d : pas de mer devant %s" % [seed, name])
		for turbine in p.turbines:
			check(t.height(turbine.x, turbine.z) < 0, "graine %d : éolienne sur la terre" % seed)
		# Devant le palais, au moins 2 m de place plate et sans maison.
		var c: Dictionary = p.capital
		for step in range(0, 10, 2):
			if t.height(c.x, c.z + step + 2) < 0:
				break   # palais au bord de l'eau : la plage descend dans la mer
			var rise := absf(t.height(c.x, c.z + step + 2) - t.height(c.x, c.z + step))
			check(rise < 2.0 * tan(deg_to_rad(Terrain.MAX_SLOPE_DEGREES)) * 0.9, "graine %d : pente trop raide devant le palais (%.1f m sur 2 m)" % [seed, rise])
		for h in t.houses():
			check(Vector2(h[0] - c.x, h[1] - c.z - 10).length() > 2, "graine %d : maison devant le palais" % seed)

func test_height_is_meters_and_follows_grid() -> void:
	var t := Terrain.make(Generator.generate(2034))
	var n: int = t.n
	var x := -t.half + 100 * (2 * t.half) / (n - 1)
	var z := -t.half + 60 * (2 * t.half) / (n - 1)
	same(t.height(x, z), t.heights[60 * n + 100], "hauteur au point de grille", 1e-9)
	check(t.height(1e5, 1e5) < 0, "loin de l'île, c'est la mer")

func test_every_site_can_be_reached_on_foot() -> void:
	for seed in 120:
		var t := Terrain.make(Generator.generate(seed))
		var p := t.places()
		for name in ["capital", "town", "works", "plant", "port", "navy"]:
			var spot := t.reachable_spot(p[name].x, p[name].z)
			check(t.walkable(spot.x, spot.y), "graine %d : %s hors d'atteinte" % [seed, name])
			check(spot.distance_to(Vector2(p[name].x, p[name].z)) < 120, "graine %d : %s trop loin du rivage (%.0f m)" % [seed, name, spot.distance_to(Vector2(p[name].x, p[name].z))])

func test_islet_site_is_reached_from_the_shore() -> void:
	var t := Terrain.make(Generator.generate(5))
	var town: Dictionary = t.places().town
	check(not t.walkable(town.x, town.z), "la ville de la graine 5 est sur un îlot : elle ne devrait pas être accessible")
	var spot := t.reachable_spot(town.x, town.z)
	check(t.height(spot.x, spot.y) >= 0, "le point d'inauguration est dans l'eau")

func test_season_starts_on_dry_land_near_door() -> void:
	for seed in 300:
		var t := Terrain.make(Generator.generate(seed))
		var c: Dictionary = t.places().capital
		var door := Vector2(c.x, c.z + 7)
		var p := t.season_start()
		check(t.height(p.x, p.y) >= 0.3, "graine %d : départ de saison dans l'eau (%.1f m)" % [seed, t.height(p.x, p.y)])
		check(t.walkable(p.x, p.y), "graine %d : départ de saison inaccessible" % seed)
		check(p.distance_to(door) <= 8.0, "graine %d : départ loin de la porte" % seed)
