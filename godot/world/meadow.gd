## Touffes d'herbe, fleurs, buissons et rochers semés sur l'île. Purement visuel, sans obstacle.
class_name Meadow
extends Node3D

## Nombre de plantes essayées, selon le climat : un pays aride a plus de cailloux que d'herbe.
const GRASS := {"froid": 6000, "oceanique": 12000, "mediterraneen": 7000, "subtropical": 11000, "aride": 2400, "tropical": 13000}
const PETALS := ["f4d35e", "f7f3e8", "d9577a", "8f7ad1"]
## Rien de haut près de la porte ni des endroits où l'on se tient.
const CLEAR := 5.0

## Transformations semées par sorte : { grass, flower, bush, rock }.
var planted := {}

func setup(island: Island, ways: Ways) -> void:
	var climate: String = island.country.climate
	var land: Array = island.palette().land
	var leaf := Color(island.palette().tree)
	var many: int = GRASS[climate]
	var rng := Rng.create(int(island.country.seed), "meadow")
	var avoid: Array[Vector2] = [_flat(island.door()), _flat(island.season_start())]
	for id in island.sites:
		avoid.append(_flat(island.stand_of(id)))
		avoid.append(_flat(island.sites[id].spot))
	var green := Color(land[0]).lerp(leaf, 0.45)
	_sow(island, ways, rng, "grass", many, avoid, _tuft(), foliage(green, 0.18, 0.5))
	for k in PETALS.size():
		_sow(island, ways, rng, "flower", many / 50, avoid, _flower(), foliage(Color(PETALS[k]), 0.1, 0.55, 0.06))
	_sow(island, ways, rng, "bush", many / 55, avoid, Shapes.sphere(0.8, 7), foliage(leaf.lerp(green, 0.35), 0.03, 0.8))
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("8f8778") if climate != "aride" else Color("a8805c")
	stone.roughness = 0.95
	_sow(island, ways, rng, "rock", 150, avoid, Shapes.sphere(0.7, 5), stone)

## Matière d'un feuillage de couleur `color`, haut de `top` dans les unités de son modèle.
static func foliage(color: Color, sway: float, top: float, vary := 0.2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/foliage.gdshader")
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("vary", vary)
	return m

static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func _sow(island: Island, ways: Ways, rng: Rng, kind: String, tries: int, avoid: Array[Vector2], mesh: Mesh, mat: Material) -> void:
	var out: Array[Transform3D] = []
	var big := kind in ["bush", "rock"]
	for i in tries:
		var x := (rng.next() - 0.5) * 340
		var z := (rng.next() - 0.5) * 340
		var turn := rng.next() * TAU
		var size := 0.7 + rng.next() * 0.8
		var y := island.ground(x, z)
		if y < (0.2 if kind == "rock" else 1.0) or ways.worn(x, z) > 0.12:
			continue
		if big and avoid.any(func(q): return q.distance_to(Vector2(x, z)) < CLEAR):
			continue
		var shape := Vector3(size, size * (0.7 if big else 1.0), size * (0.8 if big else 1.0))
		out.append(Transform3D(Basis(Vector3.UP, turn).scaled(shape), Vector3(x, y - (0.12 if kind == "rock" else 0.05), z)))
	planted[kind] = planted.get(kind, []) + out
	var inst := island.many(mesh, mat, out)
	if not big:
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Cinq brins en éventail.
static func _tuft() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var a := k * TAU / 5 + 0.4
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * 0.055
		for v in [out * 0.06 - side, out * 0.06 + side, out * 0.24 + Vector3(0, 0.32 + 0.09 * (k % 3), 0)]:
			st.set_normal(Vector3(out.x * 0.3, 1, out.z * 0.3).normalized())   # éclairée comme le sol
			st.add_vertex(v)
	return st.commit()

static func _flower() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bloom in [Vector3(0, 0.42, 0), Vector3(0.28, 0.34, 0.12), Vector3(-0.16, 0.30, 0.24)]:
		for k in 5:
			var a := k * TAU / 5
			for v in [bloom, bloom + Vector3(cos(a - 0.5), 0.35, sin(a - 0.5)) * 0.11, bloom + Vector3(cos(a + 0.5), 0.35, sin(a + 0.5)) * 0.11]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	return st.commit()
