// Feuillage et herbe : teinte un peu différente pour chaque plante, léger balancement au vent.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 tint : source_color = vec3(0.30, 0.50, 0.25);
uniform float sway = 0.05;
uniform float vary = 0.22;
uniform float top = 1.0;   // hauteur du modèle, dans ses propres unités

varying float shade;
varying float warmth;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float pick = fract(sin(dot(root, vec2(12.9898, 78.233))) * 43758.5453);
	float rise = clamp(VERTEX.y / top, 0.0, 1.0);
	shade = mix(0.72, 1.12, rise) * (1.0 + (pick - 0.5) * 2.0 * vary);
	warmth = fract(pick * 7.13);
	VERTEX.x += sin(TIME * 1.4 + root.x * 0.15 + root.y * 0.1) * sway * top * rise * rise;
	VERTEX.z += cos(TIME * 1.1 + root.y * 0.17) * sway * 0.6 * top * rise * rise;
}

void fragment() {
	ALBEDO = tint * shade * mix(vec3(0.94, 1.0, 0.95), vec3(1.16, 1.03, 0.80), warmth);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
