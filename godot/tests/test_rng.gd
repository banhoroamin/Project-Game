extends "res://tests/case.gd"

func test_matches_typescript() -> void:
	var expected: Dictionary = fixture("rng")
	for key in expected:
		var parts: PackedStringArray = key.split("/")
		var seed := int(parts[0])
		var stream := parts[1]
		var want: Dictionary = expected[key]
		var a := Rng.create(seed, stream)
		var b := Rng.create(seed, stream)
		var c := Rng.create(seed, stream)
		var d := Rng.create(seed, stream)
		var e := Rng.create(seed, stream)
		same(range(1000).map(func(_i): return a.next() * 4294967296.0), want.next, key + " next", 0.0)
		same(range(100).map(func(_i): return b.between(-3, 7)), want.between, key + " between", 1e-12)
		same(range(300).map(func(_i): return c.bell()), want.bell, key + " bell", 1e-12)
		same(range(100).map(func(_i): return d.pick(["a", "b", "c", "d", "e", "f", "g"])), want.pick, key + " pick")
		same(range(100).map(func(_i): return e.weighted([["a", 1], ["b", 0], ["c", 2.5]])), want.weighted, key + " weighted")

func test_streams_are_independent() -> void:
	check(Rng.create(5, "game").next() != Rng.create(5, "terrain").next(), "deux flux identiques")
