## Calculs qui doivent se comporter exactement comme en JavaScript.
class_name Calc
extends RefCounted

## Math.round : la moitié s'arrondit vers le haut (−2,5 → −2), pas loin de zéro comme round().
static func js_round(v: float) -> float:
	return floor(v + 0.5)

static func clamp_num(v: float, min_value: float, max_value: float) -> float:
	return maxf(min_value, minf(max_value, v))

## Note de 0 à 100, entière.
static func score(v: float) -> float:
	return js_round(clamp_num(v, 0, 100))

static func round_to(v: float, step: float) -> float:
	return js_round(v / step) * step

## Tri stable comme Array.sort de JavaScript, du plus grand au plus petit `key`.
static func sort_desc(list: Array, key: Callable) -> Array:
	var indexed := []
	for i in list.size():
		indexed.append([key.call(list[i]), i, list[i]])
	indexed.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	return indexed.map(func(e): return e[2])
