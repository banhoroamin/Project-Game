extends "res://tests/case.gd"

func _root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root

func test_mood_thresholds() -> void:
	same(Crowd.mood_for(65, false), "fans", "65 : fans")
	same(Crowd.mood_for(64, false), "calm", "64 : calme")
	same(Crowd.mood_for(35, false), "calm", "35 : calme")
	same(Crowd.mood_for(34, false), "hostile", "34 en démocratie : hostile")
	same(Crowd.mood_for(34, true), "afraid", "34 en dictature : peur")
	same(Crowd.mood_for(80, true), "fans", "80 en dictature : fans")

func test_crowd_never_slows_leader() -> void:
	var leader := Leader.new()
	_root().add_child(leader)
	var citizens: Array[Citizen] = []
	for i in 10:
		var c := Citizen.new()
		_root().add_child(c)
		c.setup(i, Vector3(cos(i) * 0.5, 0, sin(i) * 0.5), func(_x, _z): return 0.0)
		citizens.append(c)
		check(c.find_children("*", "CollisionObject3D", true, false).is_empty(), "un habitant a un corps physique")
	same(leader.speed(false), Leader.WALK, "vitesse de marche entourée de manifestants")
	same(leader.speed(true), Leader.RUN, "vitesse de course entourée de manifestants")
	same(Leader.WALK, 5.0, "marche à 5 m/s")
	check(leader.collision_mask & Citizen.LAYER == 0, "le dirigeant se cogne aux habitants")
	for c in citizens:
		c.free()
	leader.free()

func test_leader_rescued_from_water() -> void:
	var leader := Leader.new()
	_root().add_child(leader)
	leader.remember_safe(Vector3(10, 3, 20))
	leader.position = Vector3(40, -1.5, 60)
	leader.rescue_if_needed()
	same(leader.position, Vector3(10, 3.5, 20), "retour au dernier point sûr")
	leader.position = Vector3(40, -0.5, 60)
	leader.rescue_if_needed()
	same(leader.position, Vector3(40, -0.5, 60), "les pieds dans l'eau, on reste")
	leader.free()

func test_projectiles_only_cosmetic() -> void:
	var state := State.new_game(Generator.generate(4))
	var before := state.duplicate(true)
	var leader := Leader.new()
	_root().add_child(leader)
	leader.position = Vector3(0, 0, 0)
	var p := Projectile.throw(_root(), "tomato", Vector3(8, 1.5, 0), leader)
	for i in 120:
		p.step(1.0 / 60)
		if not is_instance_valid(p) or p.done:
			break
	same(leader.stains, 1, "la tomate a taché le costume")
	leader.new_year()
	same(leader.stains, 0, "costume propre l'année suivante")
	same(state, before, "un lancer a modifié la partie")
	if is_instance_valid(p):
		p.free()
	leader.free()

## Un habitant fâché ou apeuré reste à portée de parole d'un dirigeant immobile.
func test_angry_and_afraid_citizens_stay_in_talk_range() -> void:
	for mood in ["hostile", "afraid"]:
		for i in 12:
			var c := Citizen.new()
			_root().add_child(c)
			c.setup(i, Vector3(cos(i) * 2.0, 0, sin(i) * 2.0), func(_x, _z): return 1.0)
			for k in 200:
				c.think(0.05, Vector3.ZERO, mood, true)
			var d := Vector2(c.position.x, c.position.z).length()
			check(d <= Crowd.TALK_RADIUS, "%s %d : à %.1f m, trop loin pour parler" % [mood, i, d])
			c.free()
