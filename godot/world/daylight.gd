## Lumière du jour commune à l'île et aux salles : ciel, brume, soleil et couleurs.
class_name Daylight
extends RefCounted

const HORIZON := Color("c3e0ea")

static func _browser() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"

static func environment() -> WorldEnvironment:
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("2f79bd")
	mat.sky_horizon_color = HORIZON
	mat.sky_curve = 0.12
	mat.ground_horizon_color = HORIZON
	mat.ground_bottom_color = Color("6f8a80")
	mat.sun_angle_max = 12
	mat.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# Un peu de blanc chaud dans les ombres, sinon le ciel les teinte en bleu.
	env.ambient_light_sky_contribution = 0.35
	env.ambient_light_color = Color("d9d3c8")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.ambient_light_energy = 0.62
	env.tonemap_exposure = 0.95
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.04
	env.fog_enabled = true
	env.fog_light_color = HORIZON
	env.fog_density = 0.00035
	env.fog_sky_affect = 0.0
	# Le rendu du navigateur (Compatibility) éclaire plus fort et n'a pas ces effets.
	if _browser():
		env.glow_enabled = false
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 0.85
	var world := WorldEnvironment.new()
	world.environment = env
	return world

static func sun() -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-42, -38, 0)
	light.light_color = Color("ffe9c2")
	light.light_energy = 0.85 if _browser() else 1.25
	light.shadow_enabled = true
	light.shadow_blur = 1.4
	light.directional_shadow_max_distance = 260
	light.directional_shadow_split_1 = 0.07   # des ombres nettes autour du dirigeant
	light.directional_shadow_split_2 = 0.2
	light.directional_shadow_split_3 = 0.5
	return light
