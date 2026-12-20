## Aperçu : godot --path godot res://world/preview.tscn -- --seed=2034 [--all] [--tier=0..6] [--pop=20 --hidden --yaw=0] [--goods=statue,fontaine --near=statue] [--shot=fichier.png]
## Sans --pop : l'île vue du ciel. Avec --pop : le dirigeant devant le palais, entouré de la foule.
extends Node3D

func _ready() -> void:
	var args := Args.read()
	var country := Generator.generate(int(args.get("seed", "2034")))
	var island := Island.new()
	add_child(island)
	island.build(country, Terrain.make(country))
	if args.has("all"):
		var s := State.new_game(country)
		for id in island.sites:
			s.taken.append({"id": id, "year": s.year - 10, "forced": false})
		island.show_progress(s, {})
	if args.has("tier"):
		island.show_tier(int(args.tier))
		island.show_graffiti(0.6 if int(args.tier) <= 1 else 0.0)
	if args.has("goods"):
		island.show_goods(Array(args.goods.split(",", false)))
		var eye := Camera3D.new()
		add_child(eye)
		var at: Vector2 = island.trophies.spots().get(args.get("near", "statue"))
		var to := Vector3(at.x, island.ground(at.x, at.y) + 2.5, at.y)
		eye.position = to + Vector3(4, 4, 17)
		eye.look_at(to)
		eye.current = true
	elif args.has("pop"):
		var leader := Leader.new()
		add_child(leader)
		leader.position = island.door() + Vector3(0, 1, 14)
		leader.yaw = float(args.get("yaw", str(PI)))
		leader.camera.current = true
		var crowd := Crowd.new()
		add_child(crowd)
		crowd.popularity = int(args.pop)
		crowd.hidden = args.has("hidden")
		crowd.setup(island, leader, 1)
		for c in crowd.citizens.slice(0, 14):
			c.position = leader.position + Vector3(randf_range(-12, 12), 0, randf_range(-14, 4))
		island.show_graffiti(0.8 if crowd.hidden else 0.0)
	else:
		var cam := Camera3D.new()
		cam.fov = 50
		add_child(cam)
		var c := island.point(island.terrain.places().capital)
		cam.position = Vector3(c.x * 0.3, 170, c.z * 0.3 + 190)
		cam.look_at(Vector3(c.x * 0.3, 0, c.z * 0.3))
	if args.has("shot"):
		Args.shot_later(self, args.shot, int(args.get("frames", "40")))
