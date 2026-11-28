shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Upgraded warm walnut-oak workbench shader with subtle depth-normal wood relief & soft edge vignette!
uniform vec4 wood_light : source_color = vec4(0.66, 0.38, 0.15, 1.0);
uniform vec4 wood_dark  : source_color = vec4(0.45, 0.23, 0.08, 1.0);
uniform float plank_count = 6.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float wood_height(vec2 uv) {
	float plank_id = floor(uv.y * plank_count);
	float offset = hash21(vec2(plank_id, 7.3)) * 12.0;
	float g1 = noise(vec2(uv.x * 3.5 + offset, uv.y * 42.0));
	float g2 = noise(vec2(uv.x * 9.0 + offset, uv.y * 95.0 + g1 * 2.2));
	float rings = sin((uv.y * 55.0 + g1 * 4.5 + g2 * 1.4)) * 0.5 + 0.5;
	return mix(g2, rings, 0.52);
}

void fragment() {
	vec2 uv = UV;
	float plank_id = floor(uv.y * plank_count);
	float plank_f = fract(uv.y * plank_count);
	float grain = wood_height(uv);

	// Analytical micro-normal perturbation from wood grain!
	float eps = 0.0018;
	float hx = wood_height(uv + vec2(eps, 0.0)) - grain;
	float hy = wood_height(uv + vec2(0.0, eps)) - grain;
	NORMAL_MAP = normalize(vec3(-hx * 1.4, -hy * 1.8, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.42;

	vec3 col = mix(wood_dark.rgb, wood_light.rgb, clamp(grain * 0.85 + 0.14, 0.0, 1.0));
	col *= 0.93 + hash21(vec2(plank_id, 2.1)) * 0.14;
	float seam = smoothstep(0.016, 0.0, min(plank_f, 1.0 - plank_f));
	col = mix(col, wood_dark.rgb * 0.45, seam * 0.68);

	ALBEDO = col;
	ROUGHNESS = clamp(0.36 - grain * 0.08 + seam * 0.25, 0.24, 0.72);
	SPECULAR = 0.52;
	CLEARCOAT = 0.34 * (1.0 - seam);
	CLEARCOAT_ROUGHNESS = 0.22;
}
