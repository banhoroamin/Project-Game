## Hasard du jeu, identique à src/engine/rng.ts. Chaque flux (`stream`) a son propre hasard.
## Les calculs de JavaScript se font sur 32 bits : on garde ici des entiers non signés de 32 bits.
class_name Rng
extends RefCounted

const MASK := 0xFFFFFFFF
var _state := 0

## Multiplication sur 32 bits (Math.imul), sans dépasser les entiers de 64 bits.
static func imul(a: int, b: int) -> int:
	a &= MASK
	b &= MASK
	return ((a & 0xFFFF) * b + ((((a >> 16) * b) & 0xFFFF) << 16)) & MASK

static func create(seed: int, stream: String) -> Rng:
	var r := Rng.new()
	var state := (2166136261 ^ (seed & MASK)) & MASK
	var units := stream.to_utf16_buffer()
	for i in range(0, units.size(), 2):
		state = imul(state ^ (units[i] | (units[i + 1] << 8)), 16777619)
	r._state = state
	r.next()
	r.next()
	return r

func next() -> float:
	_state = (_state + 0x6d2b79f5) & MASK
	var s := _state
	var t := imul(s ^ (s >> 15), 1 | s)
	t = ((t + imul(t ^ (t >> 7), 61 | t)) & MASK) ^ t
	return float((t ^ (t >> 14)) & MASK) / 4294967296.0

func between(min_value: float, max_value: float) -> float:
	return min_value + next() * (max_value - min_value)

## Tirage en cloche, centré sur 0, borné à ±2,5.
func bell() -> float:
	var radius := sqrt(-2.0 * log(1.0 - next()))
	return clampf(radius * cos(2.0 * PI * next()), -2.5, 2.5)

func pick(list: Array) -> Variant:
	assert(not list.is_empty(), "Liste vide")
	return list[int(floor(next() * list.size()))]

## `entries` : couples [valeur, poids].
func weighted(entries: Array) -> Variant:
	var usable := entries.filter(func(e): return e[1] > 0)
	var total := 0.0
	for e in usable:
		total += e[1]
	var left := next() * total
	for e in usable:
		left -= e[1]
		if left < 0:
			return e[0]
	assert(not usable.is_empty(), "Aucun choix possible")
	return usable[-1][0]
