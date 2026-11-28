shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Tactile warm architectural lime-plaster wall shader with soft height warmth & micro stucco grain!
uniform vec4 plaster_top : source_color = vec4(0.92, 0.89, 0.83, 1.0);
uniform vec4 plaster_bot : source_color = vec4(0.84, 0.79, 0.72, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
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
	vec2 surf = vec2(wp.x + wp.z, wp.y);
	float broad = noise(surf * 1.4);
	float fine = noise(surf * 18.0);
	float h_t = clamp(wp.y / 3.8, 0.0, 1.0);

	vec3 col = mix(plaster_bot.rgb, plaster_top.rgb, h_t);
	col *= 0.965 + broad * 0.055 + (fine - 0.5) * 0.025;

	ALBEDO = col;
	ROUGHNESS = 0.82 + (fine - 0.5) * 0.08;
	METALLIC = 0.0;
}
