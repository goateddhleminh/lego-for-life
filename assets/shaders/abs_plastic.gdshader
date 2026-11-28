shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Studio-grade injection-molded ABS LEGO plastic shader:
// Subtle micro-polymer roughness variation, glossy clearcoat rim, soft subsurface warmth, and interactive hover rim!
uniform vec4 base_color : source_color = vec4(0.85, 0.85, 0.85, 1.0);
instance uniform float hover_amount : hint_range(0.0, 1.0) = 0.0;
instance uniform float finish_pulse : hint_range(0.0, 1.0) = 0.0;

float hash31(vec3 p) {
	p = fract(p * vec3(443.897, 441.423, 437.195));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float micro = hash31(floor(wp * 420.0));
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 3.0);

	// Slight translucent ABS edge warmth on bright bricks
	vec3 warm_rim = base_color.rgb * 1.12 + vec3(0.04, 0.035, 0.025);
	vec3 col = mix(base_color.rgb, warm_rim, fresnel * 0.22);

	ALBEDO = col;
	METALLIC = 0.0;
	ROUGHNESS = clamp(0.19 + (micro - 0.5) * 0.045, 0.14, 0.26);
	SPECULAR = 0.58;
	CLEARCOAT = 0.48;
	CLEARCOAT_ROUGHNESS = 0.11;

	// Tactile studio hover highlight (quiet warm amber-ivory rim when cursor hovers over a brick!)
	vec3 em = vec3(0.0);
	if (hover_amount > 0.001) {
		em += mix(vec3(0.95, 0.72, 0.28), vec3(1.0, 0.96, 0.88), fresnel) * (0.14 + fresnel * 0.52) * hover_amount;
	}
	if (finish_pulse > 0.001) {
		em += vec3(1.0, 0.90, 0.58) * (0.30 + fresnel * 0.65) * finish_pulse;
	}
	EMISSION = em;
}
