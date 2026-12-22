## Nuages ronds de dessin animé, en couronne loin de l'île : ils ne passent jamais devant elle.
class_name Clouds
extends Node3D

const NEAREST := 420.0

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var puffs: Array[Transform3D] = []
	for c in 22:
		var a := c * TAU / 22 + rng.randf_range(-0.1, 0.1)
		var far := rng.randf_range(NEAREST + 60, 950)
		var at := Vector3(cos(a) * far, rng.randf_range(95, 210), sin(a) * far)
		var size := rng.randf_range(16, 30)
		var along := Vector3(-sin(a), 0, cos(a))
		for k in range(-2, 3):
			var r := size * (1.0 - absf(k) * 0.24) * rng.randf_range(0.85, 1.1)
			puffs.append(Transform3D(Basis.from_scale(Vector3(r * 1.25, r * 0.72, r)), at + along * k * size * 0.95 + Vector3(0, r * 0.3, 0)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Shapes.sphere(1.0, 16)
	mm.instance_count = puffs.size()
	for i in puffs.size():
		mm.set_instance_transform(i, puffs[i])
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffffff")
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mat.emission_enabled = true
	mat.emission = Color("b9cbd8")
	mat.emission_energy_multiplier = 0.45
	mat.disable_fog = true
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)

func _process(delta: float) -> void:
	rotation.y += delta * 0.0025
