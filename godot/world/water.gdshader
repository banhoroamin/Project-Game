// Mer : turquoise sur les hauts-fonds, profonde au large, écume qui vient lécher le rivage.
shader_type spatial;

uniform sampler2D relief : filter_linear, repeat_disable;   // hauteur du sol en mètres
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float half_size = 210.0;
uniform vec3 deep : source_color = vec3(0.05, 0.27, 0.45);
uniform vec3 middle : source_color = vec3(0.08, 0.47, 0.60);
uniform vec3 shallow : source_color = vec3(0.32, 0.76, 0.74);
uniform vec3 sky : source_color = vec3(0.70, 0.86, 0.92);

varying vec3 world;

float noise(vec2 p) {
	return texture(grain, p / 64.0).r;
}

float ripple(vec2 p) {
	return noise(p * 0.45 + vec2(TIME * 0.35, TIME * 0.2)) + 0.5 * noise(p * 1.1 - vec2(TIME * 0.4, -TIME * 0.3));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(world.x * 0.08 + TIME * 0.9) * 0.06 + sin(world.z * 0.11 - TIME * 0.7) * 0.05;
}

void fragment() {
	vec2 p = world.xz;
	vec2 uv = p / (2.0 * half_size) + 0.5;
	float floor_height = texture(relief, uv).r;
	float outside = smoothstep(0.42, 0.5, max(abs(uv.x - 0.5), abs(uv.y - 0.5)));
	float depth = mix(max(-floor_height, 0.0), 14.0, outside);

	float far = length(CAMERA_POSITION_WORLD - world);
	float calm = 1.0 - smoothstep(40.0, 320.0, far);
	float here = ripple(p);
	vec2 tilt = vec2(ripple(p + vec2(0.35, 0.0)) - here, ripple(p + vec2(0.0, 0.35)) - here);
	vec3 n = normalize(vec3(-tilt.x * 0.55 * calm, 1.0, -tilt.y * 0.55 * calm));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	vec3 color = mix(shallow, middle, smoothstep(0.2, 4.0, depth));
	color = mix(color, deep, smoothstep(3.5, 13.0, depth));
	color *= mix(0.92, 1.08, noise(p * 0.02 + TIME * 0.02));
	color += (here - 0.75) * 0.06 * calm;

	// Une bande au bord, puis des vaguelettes qui avancent vers la plage.
	float jitter = noise(p * 0.5 + TIME * 0.15);
	float shore = 1.0 - smoothstep(0.10, 0.42, depth + (jitter - 0.5) * 0.35);
	float roll = sin(depth * 3.2 + TIME * 1.1 + jitter * 3.0);
	float waves = smoothstep(0.86, 0.98, roll) * (1.0 - smoothstep(0.8, 3.0, depth)) * smoothstep(0.35, 0.6, noise(p * 0.25 - TIME * 0.05));
	// Au large, quelques moutons : de fines crêtes courbes, jamais de grandes taches.
	vec2 bent = p + 9.0 * vec2(noise(p * 0.05), noise(p * 0.05 + 40.0));
	float ridge = abs(noise(vec2(bent.x * 0.035, bent.y * 0.16 - TIME * 0.12)) - 0.5);
	float crest = (1.0 - smoothstep(0.006, 0.03, ridge)) * smoothstep(0.66, 0.84, noise(bent * 0.13 + 13.0 + TIME * 0.03)) * smoothstep(5.0, 12.0, depth) * 0.4 * (1.0 - smoothstep(200.0, 520.0, far));
	float foam = clamp(shore * 0.9 + waves * 0.7 + crest, 0.0, 1.0);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	color = mix(color, sky, fresnel * 0.3);
	ALBEDO = mix(color, vec3(0.97, 0.99, 0.98), foam);
	ROUGHNESS = mix(0.16, 0.9, foam);
	SPECULAR = 0.45;
	ALPHA = max(mix(0.55, 0.96, smoothstep(0.0, 3.0, depth)), foam);
}
