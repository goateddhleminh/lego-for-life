shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Plush royal-crimson museum velvet carpet runner with soft sheen & woven gold border!
uniform vec4 velvet_deep  : source_color = vec4(0.42, 0.07, 0.12, 1.0);
uniform vec4 velvet_sheen : source_color = vec4(0.64, 0.14, 0.20, 1.0);
uniform vec4 brocade_gold : source_color = vec4(0.84, 0.66, 0.24, 1.0);

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float sheen = pow(1.0 - ndotv, 2.2);
	float nap = sin(wp.x * 190.0) * sin(wp.z * 190.0) * 0.5 + 0.5;

	vec3 col = mix(velvet_deep.rgb, velvet_sheen.rgb, sheen * 0.68 + nap * 0.12);

	// Subtle woven gold accent stripe inset near edges of the 2.4m wide runner
	float edge_z = abs(wp.z);
	float stripe = smoothstep(1.06, 1.04, edge_z) * smoothstep(0.98, 1.00, edge_z);
	col = mix(col, brocade_gold.rgb, stripe * 0.82);

	ALBEDO = col;
	ROUGHNESS = 0.84 - sheen * 0.14;
	METALLIC = stripe * 0.35;
}
