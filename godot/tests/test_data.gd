extends "res://tests/case.gd"

func test_copies_match_sources() -> void:
	var hashes = fixture("data-hashes")
	check(hashes is Dictionary and not hashes.is_empty(), "empreintes absentes : lancer npm run godot:sync")
	if not hashes is Dictionary:
		return
	var copies := Array(DirAccess.get_files_at("res://data")).filter(func(f): return f.ends_with(".json"))
	same(copies.size(), hashes.size(), "nombre de fichiers copiés")
	for file in hashes:
		check(FileAccess.get_sha256("res://data/" + file) == hashes[file], "%s diffère de src/data" % file)
