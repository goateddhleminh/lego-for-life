shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Cozy Scandinavian woven wool studio rug with stitched cream border!
uniform vec4 rug_color   : source_color = vec4(0.16, 0.28, 0.36, 1.0);
uniform vec4 weave_alt   : source_color = vec4(0.21, 0.34, 0.43, 1.0);
uniform vec4 border_col  : source_color = vec4(0.84, 0.79, 0.70, 1.0);

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 local = wp.xz - vec2(0.0, 0.6);
	vec2 uv_r = (local / vec2(3.4, 2.6)) + 0.5;

	// Crisp woven herringbone wool texture
	float wx = sin(local.x * 165.0) * 0.5 + 0.5;
	float wz = sin(local.y * 165.0 + floor(local.x * 52.0) * 1.5) * 0.5 + 0.5;
	float weave = mix(wx, wz, 0.5);

	vec3 col = mix(rug_color.rgb, weave_alt.rgb, weave * 0.65);

	// Double stitched cream trim border inset cleanly from the rug edge
	float edge = min(min(uv_r.x, 1.0 - uv_r.x), min(uv_r.y, 1.0 - uv_r.y));
	float band = smoothstep(0.052, 0.048, edge) * smoothstep(0.030, 0.034, edge);
	col = mix(col, border_col.rgb * (0.88 + weave * 0.16), band * 0.85);

	// Soft fabric Fresnel sheen
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	col += vec3(0.05) * fres;

	ALBEDO = col;
	ROUGHNESS = 0.90 - weave * 0.06;
	METALLIC = 0.0;
}
