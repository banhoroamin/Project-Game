## Relief de l'île, traduit de scripts/island.ts (lui-même tiré de src/ui/island/terrain.ts).
## Les calculs se font en unités d'île ; tout ce qui sort est en mètres (1 unité = 10 m).
## Pur : aucun nœud. L'affichage est dans world/island.gd.
class_name Terrain
extends RefCounted

const HALF := 21.0
const LEVELS := [-0.46, -0.28, -0.12, 0.0, 0.11, 0.22, 0.34, 0.46, 0.58]
const LAND := [0.0, 0.11, 0.22, 0.34, 0.46, 0.58]
const FIRST_LAND := 3
const METERS := 10.0
const STEP := 3.4
const N := 201
## Pente la plus raide que le dirigeant gravit à pied.
const MAX_SLOPE_DEGREES := 45.0

var half := HALF * METERS
var n := N
## Grille N × N des hauteurs (mètres) et des niveaux (−1 : mer), calculée à la première lecture.
var heights: PackedFloat64Array:
	get:
		_grid()
		return _heights
var levels: PackedInt32Array:
	get:
		_grid()
		return _levels
var _heights := PackedFloat64Array()
var _levels := PackedInt32Array()

var _country: Dictionary
var _table := PackedFloat64Array()
var _ox := 0
var _oz := 0
var _cos := 0.0
var _sin := 0.0
var _stretch := 0.0
var _scale := 0.0
var _layout: Dictionary = {}

static func make(country: Dictionary) -> Terrain:
	var t := Terrain.new()
	t._country = country
	t._scale = 0.72 + 0.4 * minf(1, log(country.area / 1500.0) / log(250.0))
	var rng := Rng.create(int(country.seed), "terrain")
	for i in 256:
		t._table.append(rng.next() * 2 - 1)
	t._ox = int(floor(rng.next() * 200))
	t._oz = int(floor(rng.next() * 200))
	var angle := rng.next() * PI
	t._cos = cos(angle)
	t._sin = sin(angle)
	t._stretch = 1.1 + rng.next() * 0.35
	return t

# --- Relief, en unités d'île ---

func _at(i: int, j: int) -> float:
	return _table[(Rng.imul(i + _ox, 73) ^ Rng.imul(j + _oz, 151) ^ (i * j)) & 255]

static func _ease(t: float) -> float:
	return t * t * t * (t * (t * 6 - 15) + 10)

func _noise(x: float, z: float) -> float:
	var i := int(floor(x))
	var j := int(floor(z))
	var u := _ease(x - i)
	var v := _ease(z - j)
	return (_at(i, j) * (1 - u) + _at(i + 1, j) * u) * (1 - v) + (_at(i, j + 1) * (1 - u) + _at(i + 1, j + 1) * u) * v

func raw_height(x: float, z: float) -> float:
	var a := (x * _cos + z * _sin) / _stretch
	var b := (-x * _sin + z * _cos) * _stretch * 0.9
	var noise := _noise(x * 0.15, z * 0.15) * 0.62 + _noise(x * 0.33 + 50, z * 0.33) * 0.26 + _noise(x * 0.7, z * 0.7 + 50) * 0.09
	var h := 0.36 - 0.62 * pow(sqrt(a * a + b * b) / (11 * _scale), 1.8) + noise * 0.52
	var edge := maxf(absf(x), absf(z))
	return h - (edge - 16) * 0.35 if edge > 16 else h   # la mer profonde touche toujours le bord

func level(x: float, z: float) -> int:
	var h := raw_height(x, z)
	var k := -1
	while k + 1 < LEVELS.size() and h >= LEVELS[k + 1]:
		k += 1
	return k

static func _land_level(h: float) -> int:
	var k := 0
	while k + 1 < LAND.size() and h >= LAND[k + 1]:
		k += 1
	return k

static func _smooth(t: float) -> float:
	return t * t * (3 - 2 * t)

## Hauteur en mètres ; terrasses aux bords en pente douce, pour qu'on puisse y marcher.
func _elevation(x: float, z: float) -> float:
	var h := raw_height(x, z)
	if h < 0:
		return maxf(h * 30, -14)
	var k := _land_level(h)
	var top: float = LAND[k + 1] if k + 1 < LAND.size() else LAND[k] + 0.12
	var t := minf(1, (h - LAND[k]) / (top - LAND[k]))
	return 0.5 + (k + _smooth(maxf(0, (t - 0.45) / 0.55))) * STEP

## Esplanade aplanie devant le palais (mètres) : sol du palais, raccordé au relief sur 6 m.
func _ground(x: float, z: float) -> float:
	var h := _elevation(x, z)
	var plaza: Dictionary = places().plaza
	var out := maxf(maxf(absf(x * METERS - plaza.x) - plaza.width / 2, absf(z * METERS - plaza.z) - plaza.depth / 2), 0)
	var w := _smooth(maxf(0, 1 - out / 6))
	if h < 0 or w == 0:
		return h
	return h + (_layout.floor - h) * w

## Hauteur du sol en mètres, au point (x, z) en mètres. Négative : sous la mer.
func height(x: float, z: float) -> float:
	return _ground(x / METERS, z / METERS)

func _grid() -> void:
	if _heights.size() > 0:
		return
	_heights.resize(N * N)
	_levels.resize(N * N)
	for j in N:
		for i in N:
			var x := -HALF + (i * 2 * HALF) / (N - 1)
			var z := -HALF + (j * 2 * HALF) / (N - 1)
			var h := raw_height(x, z)
			_heights[j * N + i] = _ground(x, z)
			_levels[j * N + i] = -1 if h < 0 else _land_level(h)

# --- Emplacements, maisons et arbres (en mètres) ---

func places() -> Dictionary:
	return _layout_once().places

## [x, z, angle, hauteur] de chaque maison.
func houses() -> Array:
	return _layout_once().houses

## [x, z, taille] de chaque arbre.
func trees() -> Array:
	return _layout_once().trees

## Cherche un emplacement plat et éloigné des autres. `used` grandit à chaque appel.
func _find(rng: Rng, used: Array, radius: float, gap: float, score: Callable) -> Vector2:
	var r := radius
	var far := gap
	while r > 0.3:
		var best = null
		var top := -INF
		for attempt in 1200:
			var x := (rng.next() - 0.5) * 30
			var z := (rng.next() - 0.5) * 30
			var k := level(x, z)
			if k < FIRST_LAND or k > FIRST_LAND + 2 or used.any(func(u): return Vector2(u.x - x, u.y - z).length() < far):
				continue
			var flat := true
			var a := 0
			while a < 12 and flat:
				flat = level(x + cos(a * 0.5236) * r, z + sin(a * 0.5236) * r) == k
				a += 1
			var value: float = score.call(x, z) + rng.next() * 0.5
			if flat and value > top:
				top = value
				best = Vector2(x, z)
		if best != null:
			used.append(best)
			return best
		r *= 0.8
		far *= 0.85
	used.append(Vector2.ZERO)
	return Vector2.ZERO

## Point de mer libre le plus proche, avec la direction du large (dx, dz).
func _coast(p: Vector2, avoid: Array) -> Dictionary:
	var best: Dictionary = {}
	for a in 64:
		var dx := cos((a / 64.0) * 2 * PI)
		var dz := sin((a / 64.0) * 2 * PI)
		var d := 0.3
		while d < 22:
			var x := p.x + dx * d
			var z := p.y + dz * d
			if raw_height(x, z) >= 0:
				d += 0.15
				continue
			var open := [1.5, 3.0, 4.5].all(func(e): return raw_height(x + dx * e, z + dz * e) < -0.02)
			if open and not avoid.any(func(s): return Vector2(s.x - x, s.z - z).length() < 5) and (best.is_empty() or d < best.d):
				best = {"x": x, "z": z, "dx": dx, "dz": dz, "d": d}
			break
	if best.is_empty():
		return {"x": 14.0, "z": 0.0, "dx": 1.0, "dz": 0.0}
	best.erase("d")
	return best

static func _meters(x: float, z: float) -> Dictionary:
	return {"x": Calc.js_round(x * METERS * 10) / 10, "z": Calc.js_round(z * METERS * 10) / 10}

func _layout_once() -> Dictionary:
	if not _layout.is_empty():
		return _layout
	var seed := int(_country.seed)
	var used := []
	var finder := Rng.create(seed, "places")
	var front := func(x: float, z: float) -> float: return z * 0.14 - absf(x) * 0.08
	var side := func(_x: float, z: float) -> float: return z * 0.05
	var capital := _find(finder, used, 2.1, 0, front)
	var plant := _find(finder, used, 1.5, 6, side)
	var town := _find(finder, used, 1.4, 5.5, side)
	var works := _find(finder, used, 1.2, 4, side)
	var port := _coast(capital, [])
	var navy := _coast(town, [port])

	var rng := Rng.create(seed, "godot")
	var crowd := minf(1, _country.population.density / 200.0)
	var houses_list := []
	var homes := func(p: Vector2, count: int, from: float, to: float, is_capital: bool) -> void:
		var home_level := level(p.x, p.y)
		var placed := 0
		var tries := 0
		while placed < count and tries < 2000:
			tries += 1
			var a := rng.next() * 7
			var d := from + sqrt(rng.next()) * (to - from)
			var x := p.x + cos(a) * d
			var z := p.y + sin(a) * d
			var plaza := is_capital and absf(x - p.x) < 1.6 and z > p.y - 1 and z < p.y + 3.2
			if plaza or level(x, z) != home_level or houses_list.any(func(h): return Vector2(h[0] / METERS - x, h[1] / METERS - z).length() < 0.72):
				continue
			var w := _meters(x, z)
			houses_list.append([w.x, w.z, Calc.js_round(rng.next() * 314) / 100, Calc.js_round((3.6 + rng.next() * 1.8) * 10) / 10])
			placed += 1
	homes.call(capital, int(Calc.js_round(10 + crowd * 22)), 1.4, 3.6, true)
	homes.call(town, int(Calc.js_round(5 + crowd * 10)), 0.8, 2.2, false)

	var trees_list := []
	var busy := [[capital, 4.0], [plant, 2.0], [town, 2.4], [works, 1.8]]
	var tries := 0
	while tries < 20000 and trees_list.size() < 1400:
		tries += 1
		var x := (rng.next() - 0.5) * 34
		var z := (rng.next() - 0.5) * 34
		var k := level(x, z)
		if k < FIRST_LAND or k > FIRST_LAND + 4 or raw_height(x, z) < 0.03 or busy.any(func(b): return Vector2(b[0].x - x, b[0].y - z).length() < b[1]):
			continue
		if sin(x * 0.8 + 3) + sin(z * 0.9 + 1) < -0.2:
			continue
		var w := _meters(x, z)
		trees_list.append([w.x, w.z, Calc.js_round((0.7 + rng.next() * 0.7) * 100) / 100])

	var turbines := []
	for k in [-1.5, -0.5, 0.5, 1.5]:
		var x: float = navy.x + navy.dx * 3.2 - navy.dz * k * 1.7
		var z: float = navy.z + navy.dz * 3.2 + navy.dx * k * 1.7
		if raw_height(x, z) < -0.05:
			turbines.append(_meters(x, z))
	var c := _meters(capital.x, capital.y)
	var coast := func(p: Dictionary) -> Dictionary:
		var m := _meters(p.x, p.z)
		m.dx = p.dx
		m.dz = p.dz
		return m
	_layout = {
		"places": {
			"capital": c, "town": _meters(town.x, town.y), "works": _meters(works.x, works.y), "plant": _meters(plant.x, plant.y),
			"port": coast.call(port), "navy": coast.call(navy), "turbines": turbines,
			"plaza": {"x": c.x, "z": c.z + 11, "width": 32.0, "depth": 42.0},
		},
		"houses": houses_list, "trees": trees_list, "floor": _elevation(c.x / METERS, c.z / METERS),
	}
	return _layout

# --- Ce qu'on atteint à pied depuis le palais ---

var _reach := PackedByteArray()

func _cell_of(x: float, z: float) -> Vector2i:
	var cell := 2 * half / (N - 1)
	return Vector2i(clampi(roundi((x + half) / cell), 0, N - 1), clampi(roundi((z + half) / cell), 0, N - 1))

## Cases de la grille reliées au palais par la terre ferme, sans pente plus raide que MAX_SLOPE_DEGREES.
func _reachable() -> PackedByteArray:
	if _reach.size() > 0:
		return _reach
	var h := heights
	var cell := 2 * half / (N - 1)
	var max_rise := cell * tan(deg_to_rad(MAX_SLOPE_DEGREES)) * 0.95
	_reach.resize(N * N)
	var c: Dictionary = places().capital
	var start := _cell_of(c.x, c.z)
	var queue: Array[int] = [start.y * N + start.x]
	_reach[queue[0]] = 1
	var head := 0
	while head < queue.size():
		var k := queue[head]
		head += 1
		var i := k % N
		var j := k / N
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var ni: int = i + d.x
			var nj: int = j + d.y
			if ni < 0 or nj < 0 or ni >= N or nj >= N:
				continue
			var nk := nj * N + ni
			if _reach[nk] == 0 and h[nk] >= 0 and absf(h[nk] - h[k]) < max_rise:
				_reach[nk] = 1
				queue.append(nk)
	return _reach

## Vrai si l'on peut marcher jusqu'à ce point depuis le palais.
func walkable(x: float, z: float) -> bool:
	var c := _cell_of(x, z)
	return _reachable()[c.y * N + c.x] == 1

## Le point accessible à pied le plus proche : sur un îlot, c'est le rivage d'en face.
func reachable_spot(x: float, z: float) -> Vector2:
	if walkable(x, z):
		return Vector2(x, z)
	var reach := _reachable()
	var cell := 2 * half / (N - 1)
	var best := Vector2.ZERO
	var best_distance := INF
	for k in reach.size():
		if reach[k] == 0:
			continue
		var p := Vector2(-half + (k % N) * cell, -half + (k / N) * cell)
		var d := p.distance_squared_to(Vector2(x, z))
		if d < best_distance:
			best_distance = d
			best = p
	return best

## Où le dirigeant commence sa saison : 6 m devant la porte du palais, ou plus près
## si la plage y descend déjà dans la mer. Toujours sur la terre ferme.
func season_start() -> Vector2:
	var c: Dictionary = places().capital
	for step in range(6, -1, -1):
		var p := Vector2(c.x, c.z + 7 + step)
		if height(p.x, p.y) >= 0.3 and walkable(p.x, p.y):
			return p
	return reachable_spot(c.x, c.z + 7)
