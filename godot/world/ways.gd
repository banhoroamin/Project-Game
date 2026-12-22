## Ce que le sol montre : chemins de terre, pavés de l'esplanade et abords des maisons.
## Purement visuel et sans hasard : tout vient du relief.
class_name Ways
extends RefCounted

const SIZE := 512
const ROAD := 1.7   # demi-largeur d'un chemin, en mètres

## Tracés, du palais vers le port et la ville : { port: [Vector2…], town: […] }.
var routes := {}
## Rouge : terre battue. Vert : pavés.
var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
var _terrain: Terrain

func _init(t: Terrain) -> void:
	_terrain = t
	var p := t.places()
	var grid := _walk_grid()
	var from := Vector2(p.capital.x, p.capital.z + 12)
	routes.port = _route(grid, from, Vector2(p.port.x, p.port.z))
	routes.town = _route(grid, from, Vector2(p.town.x, p.town.z))
	for h in t.houses():
		_stamp(Vector2(h[0], h[1]), h[3] * 0.75, 0, 0.75)
	for route in routes.values():
		for q in route:
			_stamp(q, ROAD, 0, 1.0)
	_stamp(Vector2(p.town.x, p.town.z), 7.0, 1, 1.0)
	_pave(Rect2(p.capital.x - 11, p.capital.z - 8, 22, 26))

## Part de chemin ou de pavés en ce point, de 0 à 1.
func worn(x: float, z: float) -> float:
	var q := _pixel(Vector2(x, z))
	if q.x < 0 or q.y < 0 or q.x >= SIZE or q.y >= SIZE:
		return 0.0
	var c := image.get_pixel(int(q.x), int(q.y))
	return maxf(c.r, c.g)

func _walk_grid() -> AStarGrid2D:
	var n := _terrain.n
	var h := _terrain.heights
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, n, n)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for j in n:
		for i in n:
			var k := j * n + i
			if h[k] < 0.3:
				grid.set_point_solid(Vector2i(i, j))
			elif i > 0 and j > 0:
				# Un chemin contourne les pentes plutôt que de les gravir tout droit.
				grid.set_point_weight_scale(Vector2i(i, j), 1.0 + 4.0 * (absf(h[k] - h[k - 1]) + absf(h[k] - h[k - n])))
	for house in _terrain.houses():
		var c := _terrain._cell_of(house[0], house[1])
		for dj in range(-1, 2):
			for di in range(-1, 2):
				var q := c + Vector2i(di, dj)
				if grid.is_in_boundsv(q):
					grid.set_point_weight_scale(q, 12.0)
	return grid

func _route(grid: AStarGrid2D, from: Vector2, to: Vector2) -> Array[Vector2]:
	var a := _terrain.reachable_spot(from.x, from.y)
	var b := _terrain.reachable_spot(to.x, to.y)
	var cells := grid.get_id_path(_terrain._cell_of(a.x, a.y), _terrain._cell_of(b.x, b.y), true)
	var cell := 2.0 * _terrain.half / (_terrain.n - 1)
	var line: Array[Vector2] = []
	for c in cells:
		line.append(Vector2(-_terrain.half + c.x * cell, -_terrain.half + c.y * cell))
	for pass_ in 6:   # arrondit les angles de la grille
		for i in range(1, line.size() - 1):
			line[i] = (line[i - 1] + line[i] * 2 + line[i + 1]) / 4
	var out: Array[Vector2] = []
	for i in line.size() - 1:
		for k in 4:
			out.append(line[i].lerp(line[i + 1], k / 4.0))
	return out

func _pixel(p: Vector2) -> Vector2:
	return (p / (2 * _terrain.half) + Vector2(0.5, 0.5)) * SIZE

func _stamp(p: Vector2, radius: float, channel: int, strength: float) -> void:
	var c := _pixel(p)
	var r := radius / (2 * _terrain.half) * SIZE
	for y in range(maxi(0, int(c.y - r * 1.6)), mini(SIZE, int(c.y + r * 1.6) + 2)):
		for x in range(maxi(0, int(c.x - r * 1.6)), mini(SIZE, int(c.x + r * 1.6) + 2)):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / r
			_raise(x, y, channel, strength * (1.0 - smoothstep(0.6, 1.5, d)))

func _pave(area: Rect2) -> void:
	var a := _pixel(area.position)
	var b := _pixel(area.end)
	for y in range(maxi(0, int(a.y)), mini(SIZE, int(b.y) + 1)):
		for x in range(maxi(0, int(a.x)), mini(SIZE, int(b.x) + 1)):
			_raise(x, y, 1, 1.0)

func _raise(x: int, y: int, channel: int, value: float) -> void:
	var color := image.get_pixel(x, y)
	color[channel] = maxf(color[channel], value)
	image.set_pixel(x, y, color)
