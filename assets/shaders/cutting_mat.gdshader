shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Precision self-healing emerald craft cutting mat with ruler border ticks & tactile rubber grain!
uniform vec4 mat_green : source_color = vec4(0.032, 0.48, 0.26, 1.0);
uniform vec4 mat_green_edge : source_color = vec4(0.022, 0.38, 0.20, 1.0);
uniform vec4 line_color : source_color = vec4(0.90, 0.96, 0.92, 1.0);
uniform vec2 grid_cells = vec2(18.0, 12.0);
uniform float margin = 0.052;

void fragment() {
	vec2 uv = UV;
	float grain = fract(sin(dot(floor(uv * 360.0), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 base = mix(mat_green.rgb, mat_green_edge.rgb, length(uv - 0.5) * 0.52) + (grain - 0.5) * 0.016;

	vec2 inner = (uv - vec2(margin)) / (1.0 - 2.0 * margin);
	bool in_grid = inner.x >= 0.0 && inner.x <= 1.0 && inner.y >= 0.0 && inner.y <= 1.0;

	float ink = 0.0;
	if (in_grid) {
		float edge_d = min(min(inner.x, 1.0 - inner.x), min(inner.y, 1.0 - inner.y));
		ink = max(ink, smoothstep(0.008, 0.003, edge_d));

		vec2 g = inner * grid_cells;
		vec2 f = abs(fract(g + 0.5) - 0.5);
		float gx = smoothstep(0.038, 0.016, f.x);
		float gy = smoothstep(0.038, 0.016, f.y);
		float line_m = max(gx, gy) * 0.68;

		// Subtle 0.5-cm dashed cross ticks along the outer ruler perimeter
		vec2 half_f = abs(fract(g * 2.0 + 0.5) - 0.5);
		float near_edge = smoothstep(0.045, 0.038, edge_d);
		float tick = max(smoothstep(0.06, 0.02, half_f.x), smoothstep(0.06, 0.02, half_f.y)) * near_edge * 0.45;

		// Bolder center workshop crosshairs
		float cx = smoothstep(0.055, 0.020, abs(g.x - grid_cells.x * 0.5));
		float cy = smoothstep(0.055, 0.020, abs(g.y - grid_cells.y * 0.5));
		line_m = max(line_m, max(cx, cy) * 0.92);
		ink = max(ink, max(line_m, tick));
	}

	ALBEDO = mix(base, line_color.rgb, clamp(ink, 0.0, 1.0));
	ROUGHNESS = 0.74 - ink * 0.10;
	SPECULAR = 0.28;
	METALLIC = 0.0;
}
