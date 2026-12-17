extends "res://tests/case.gd"

func test_countries_match() -> void:
	for want in fixture("countries"):
		same(Generator.generate(int(want.seed)), want, "pays %d" % want.seed, 1e-9)

func test_parse_seed() -> void:
	same(Generator.parse_seed("2034"), 2034, "2034")
	same(Generator.parse_seed(" 12 "), 12, "espaces")
	for bad in ["abc", "-1", "1234567890", "", "1.5"]:
		same(Generator.parse_seed(bad), -1, "graine refusée : '%s'" % bad)
