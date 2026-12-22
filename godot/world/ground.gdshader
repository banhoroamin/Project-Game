// Sol : herbe nuancée, sable au bord de l'eau, roche sur les pentes, chemins et pavés.
shader_type spatial;

uniform sampler2D ways : filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float half_size = 210.0;
uniform vec3 sand : source_color = vec3(0.93, 0.80, 0.57);
uniform vec3 wet : source_color = vec3(0.66, 0.55, 0.37);
uniform vec3 abyss : source_color = vec3(0.12, 0.33, 0.40);
uniform vec3 rock : source_color = vec3(0.53, 0.49, 0.42);
uniform vec3 earth : source_color = vec3(0.71, 0.56, 0.37);
uniform vec3 stone : source_color = vec3(0.80, 0.75, 0.65);

varying vec3 world;
varying vec3 up;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	return texture(grain, p / 64.0).r;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

void fragment() {
	vec2 p = world.xz;
	float broad = noise(p * 0.06) * 0.6 + noise(p * 0.19) * 0.4;
	float fine = noise(p * 1.7) * 0.6 + noise(p * 5.0) * 0.4;
	float edge = (broad - 0.5) * 0.9 + (fine - 0.5) * 0.25;

	vec3 color = COLOR.rgb * mix(0.80, 1.14, broad) * mix(0.93, 1.06, fine);
	// Brins d'herbe suggérés de près, fondus au loin.
	float close = 1.0 - smoothstep(12.0, 55.0, length(CAMERA_POSITION_WORLD - world));
	float blades = noise(p * vec2(9.0, 3.5)) * 0.5 + noise(p.yx * vec2(11.0, 4.0) + 5.0) * 0.5;
	color *= 1.0 + (blades - 0.5) * 0.45 * close;
	color = mix(color, color * vec3(1.10, 1.02, 0.78), smoothstep(0.55, 0.8, noise(p * 0.035 + 7.0)) * 0.6);
	float slope = 1.0 - normalize(up).y;
	color = mix(color, rock * mix(0.8, 1.15, fine), smoothstep(0.10, 0.22, slope + edge * 0.04));

	float beach = 1.0 - smoothstep(0.62, 1.05, world.y + edge * 0.45);
	color = mix(color, sand * mix(0.94, 1.05, fine), beach);
	color = mix(color, wet, (1.0 - smoothstep(0.12, 0.34, world.y + edge * 0.08)) * 0.8);
	color = mix(color, abyss, smoothstep(0.5, 9.0, -world.y));

	vec2 mask = texture(ways, p / (2.0 * half_size) + 0.5).rg;
	float dry = smoothstep(0.2, 0.5, world.y);
	float path = smoothstep(0.35, 0.65, mask.r + edge * 0.3) * dry;
	color = mix(color, earth * mix(0.86, 1.10, fine), path * 0.85);

	// Dalles décalées d'une rangée sur l'autre ; les joints s'effacent au loin.
	vec2 slab = p / vec2(1.6, 1.1);
	slab.x += 0.5 * mod(floor(slab.y), 2.0);
	vec2 inside = abs(fract(slab) - 0.5);
	vec2 soft = fwidth(slab) + 0.02;
	float joint = max(smoothstep(0.47 - soft.x, 0.47 + soft.x, inside.x), smoothstep(0.46 - soft.y, 0.46 + soft.y, inside.y));
	joint *= 1.0 - smoothstep(0.15, 0.6, max(soft.x, soft.y));
	vec3 paving = stone * mix(0.90, 1.06, hash(floor(slab))) * mix(1.0, 0.72, joint);
	color = mix(color, paving, smoothstep(0.4, 0.6, mask.g + edge * 0.12) * dry);

	ALBEDO = color;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
