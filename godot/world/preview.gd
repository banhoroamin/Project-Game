## Aperçu de l'île vue du ciel : godot --path godot res://world/preview.tscn -- --seed=2034 [--shot=fichier.png] [--all]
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
	var cam := Camera3D.new()
	cam.fov = 50
	add_child(cam)
	var c := island.point(island.terrain.places().capital)
	cam.position = Vector3(c.x * 0.3, 170, c.z * 0.3 + 190)
	cam.look_at(Vector3(c.x * 0.3, 0, c.z * 0.3))
	if args.has("shot"):
		Args.shot_later(self, args.shot)
