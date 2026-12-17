// Mer : petites vagues, reflets du ciel, plus claire au bord de l'île.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 deep : source_color = vec3(0.10, 0.33, 0.45);
uniform vec3 shallow : source_color = vec3(0.30, 0.62, 0.66);
uniform float island_radius = 170.0;

varying float wave;
varying vec2 world_xz;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_xz = w.xz;
	wave = sin(w.x * 0.08 + TIME * 0.9) * 0.18 + sin(w.z * 0.11 - TIME * 0.7) * 0.14 + sin((w.x + w.z) * 0.21 + TIME * 1.6) * 0.05;
	VERTEX.y += wave;
	float dx = cos(w.x * 0.08 + TIME * 0.9) * 0.18 * 0.08 + cos((w.x + w.z) * 0.21 + TIME * 1.6) * 0.05 * 0.21;
	float dz = cos(w.z * 0.11 - TIME * 0.7) * 0.14 * 0.11 + cos((w.x + w.z) * 0.21 + TIME * 1.6) * 0.05 * 0.21;
	NORMAL = normalize(vec3(-dx, 1.0, -dz));
}

void fragment() {
	float near = 1.0 - smoothstep(island_radius * 0.6, island_radius * 1.6, length(world_xz));
	vec3 color = mix(deep, shallow, near * 0.65 + wave * 0.6);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(color, vec3(0.80, 0.90, 0.95), fresnel * 0.55);
	ROUGHNESS = 0.08;
	METALLIC = 0.1;
	SPECULAR = 0.6;
	ALPHA = 0.88;
}
