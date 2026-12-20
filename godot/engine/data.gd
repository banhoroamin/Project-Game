## Données du jeu (data/*.json), lues une seule fois.
class_name GameData
extends RefCounted

static var _cache: Dictionary = {}

static func _read(name: String) -> Variant:
	if not _cache.has(name):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % name))
		assert(parsed != null, "Données illisibles : %s.json" % name)
		_cache[name] = parsed
	return _cache[name]

static func generator() -> Dictionary: return _read("generator")
static func locations() -> Array: return _read("locations").locations
static func texts() -> Dictionary: return _read("texts")
static func traits() -> Array: return _read("traits").traits
static func rules() -> Dictionary: return _read("rules")
static func game_texts() -> Dictionary: return _read("game-texts")
static func purse() -> Dictionary: return _read("purse")
static func field() -> Dictionary: return _read("field")
static func tiers() -> Dictionary: return _read("tiers")
static func sources() -> Dictionary: return _read("sources")
## Valeur tirée d'une étude (voir sources.json).
static func study(key: String) -> float: return rules().study[key].value
## Réglage de jeu, inventé.
static func play(key: String) -> float: return rules().play[key]
