shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform float shimmer_speed = 1.6;

vec3 hsv_to_rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 1.8);
	// Swirling pastel-rainbow pearlescent ABS sheen matching reference Mythic quality!
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float swirl = sin(wp.x * 26.0 + TIME * shimmer_speed) * cos(wp.z * 26.0 - TIME * 0.9) + wp.y * 14.0;
	float hue = fract(0.55 + fresnel * 0.45 + swirl * 0.16 + TIME * 0.08);
	vec3 pearl = hsv_to_rgb(vec3(hue, 0.48, 0.98));
	vec3 base = mix(vec3(0.96, 0.86, 0.98), pearl, 0.72 + fresnel * 0.28);
	ALBEDO = base;
	METALLIC = 0.28;
	ROUGHNESS = 0.14;
	CLEARCOAT = 0.85;
	CLEARCOAT_ROUGHNESS = 0.08;
	EMISSION = pearl * (0.18 + fresnel * 0.35);
}
