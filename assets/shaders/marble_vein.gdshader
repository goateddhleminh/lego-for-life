shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Polished Calacatta / Carrara Museum Marble Tile Floor with natural mineral veining & glossy reflection!
uniform vec4 marble_base : source_color = vec4(0.84, 0.81, 0.76, 1.0);
uniform vec4 vein_color  : source_color = vec4(0.62, 0.57, 0.49, 1.0);
uniform vec4 gold_vein   : source_color = vec4(0.76, 0.63, 0.36, 1.0);
uniform float tile_size  = 1.25;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.05;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 tile_uv = wp.xz / tile_size;
	vec2 tid = floor(tile_uv);
	vec2 tf = fract(tile_uv);
	float seed = hash21(tid) * 14.0;

	// Flowing marble mineral veins unique per stone slab
	float n = fbm(tile_uv * 1.8 + seed);
	float v_line = abs(sin((tile_uv.x * 2.4 + tile_uv.y * 1.9 + n * 4.2) * 3.14159));
	float vein = pow(1.0 - v_line, 7.0);
	float fine_v = pow(1.0 - abs(sin((tile_uv.x * 5.2 - tile_uv.y * 3.8 + n * 6.5) * 3.14159)), 12.0);

	vec3 col = marble_base.rgb * (0.95 + hash21(tid + 3.7) * 0.07);
	col = mix(col, vein_color.rgb, vein * 0.45);
	col = mix(col, gold_vein.rgb, fine_v * 0.35);

	// Crisp thin stone grout joint
	float grout = smoothstep(0.014, 0.0, min(min(tf.x, 1.0 - tf.x), min(tf.y, 1.0 - tf.y)));
	col = mix(col, vec3(0.50, 0.46, 0.41), grout * 0.68);

	ALBEDO = col;
	ROUGHNESS = clamp(0.14 + vein * 0.08 + grout * 0.65, 0.12, 0.85);
	SPECULAR = 0.62;
	CLEARCOAT = 0.45 * (1.0 - grout);
	CLEARCOAT_ROUGHNESS = 0.10;
}
