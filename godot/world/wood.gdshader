// Parquet : lames longues, de teintes un peu différentes.
shader_type spatial;

uniform vec3 tint : source_color = vec3(0.50, 0.31, 0.19);
uniform vec2 plank = vec2(0.32, 2.4);

varying vec3 local;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = local.xz / plank;
	float row = floor(p.x);
	p.y += hash(vec2(row, 3.0));
	vec2 cell = vec2(row, floor(p.y));
	vec2 border = abs(fract(p) - 0.5);
	float gap = max(smoothstep(0.46, 0.49, border.x), smoothstep(0.494, 0.499, border.y));
	float grain = sin(local.x * 90.0 + sin(local.z * 3.0 + hash(cell) * 6.0) * 2.0) * 0.03;
	ALBEDO = tint * (mix(0.82, 1.15, hash(cell)) + grain) * mix(1.0, 0.55, gap);
	ROUGHNESS = 0.55;
	SPECULAR = 0.3;
}
