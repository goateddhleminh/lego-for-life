shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Warm European oak wide-plank studio hardwood floor with staggered plank seams & natural satin sheen!
uniform vec4 oak_light : source_color = vec4(0.64, 0.44, 0.25, 1.0);
uniform vec4 oak_dark  : source_color = vec4(0.46, 0.29, 0.15, 1.0);
uniform float tile_scale = 1.6;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = wp.xz * tile_scale;

	float row = floor(p.y * 2.6);
	float row_f = fract(p.y * 2.6);
	float row_shift = hash21(vec2(row, 4.1)) * 3.0;
	float col_id = floor(p.x * 0.48 + row_shift);
	float col_f = fract(p.x * 0.48 + row_shift);
	float plank_seed = hash21(vec2(col_id, row));

	float g1 = noise(vec2(p.x * 2.5 + plank_seed * 19.0, p.y * 34.0));
	float g2 = noise(vec2(p.x * 7.5 + plank_seed * 9.0, p.y * 78.0 + g1 * 2.4));
	float grain = mix(g1, g2, 0.55);

	vec3 base = mix(oak_dark.rgb, oak_light.rgb, clamp(grain * 0.8 + 0.15, 0.0, 1.0));
	base *= 0.88 + plank_seed * 0.22;

	// Chamfered micro-bevel plank joints
	float seam_y = smoothstep(0.028, 0.0, min(row_f, 1.0 - row_f));
	float seam_x = smoothstep(0.012, 0.0, min(col_f, 1.0 - col_f));
	float seam = max(seam_y, seam_x);
	base = mix(base, oak_dark.rgb * 0.42, seam * 0.72);

	ALBEDO = base;
	ROUGHNESS = clamp(0.36 + (1.0 - grain) * 0.14 + seam * 0.35, 0.28, 0.82);
	SPECULAR = 0.45;
	CLEARCOAT = 0.18 * (1.0 - seam);
	CLEARCOAT_ROUGHNESS = 0.32;
}
