## Base des tests : vérifications et lecture des parties de référence.
extends RefCounted

var failures: Array[String] = []
var current := ""

func check(condition: bool, what: String) -> void:
	if not condition:
		failures.append("%s : %s" % [current, what])

## Compare récursivement ; les nombres à `tolerance` près (relatif au-delà de 1).
func same(a: Variant, b: Variant, what: String, tolerance := 1e-6) -> void:
	var diff := difference(a, b, tolerance, "")
	if diff != "":
		failures.append("%s : %s (%s)" % [current, what, diff])

func difference(a: Variant, b: Variant, tolerance: float, path: String) -> String:
	var numbers := [TYPE_INT, TYPE_FLOAT]
	if typeof(a) in numbers and typeof(b) in numbers:
		var x := float(a)
		var y := float(b)
		if absf(x - y) <= tolerance * maxf(1.0, maxf(absf(x), absf(y))):
			return ""
		return "%s : %s au lieu de %s" % [path, a, b]
	if typeof(a) >= TYPE_PACKED_BYTE_ARRAY and typeof(a) <= TYPE_PACKED_VECTOR4_ARRAY:
		a = Array(a)
	if a is StringName:
		a = String(a)
	if b is StringName:
		b = String(b)
	if typeof(a) != typeof(b):
		return "%s : type %s au lieu de %s" % [path, type_string(typeof(a)), type_string(typeof(b))]
	if a is Array:
		if a.size() != b.size():
			return "%s : %d éléments au lieu de %d" % [path, a.size(), b.size()]
		for i in a.size():
			var d := difference(a[i], b[i], tolerance, "%s[%d]" % [path, i])
			if d != "":
				return d
		return ""
	if a is Dictionary:
		for k in b:
			if not a.has(k):
				return "%s.%s : absent" % [path, k]
		for k in a:
			if not b.has(k):
				return "%s.%s : en trop" % [path, k]
			var d := difference(a[k], b[k], tolerance, "%s.%s" % [path, k])
			if d != "":
				return d
		return ""
	return "" if a == b else "%s : %s au lieu de %s" % [path, a, b]

func fixture(name: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/%s.json" % name))
