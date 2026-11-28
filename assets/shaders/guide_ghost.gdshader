shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

uniform vec4 tint_color : source_color = vec4(0.18, 0.92, 0.98, 0.42);
uniform vec4 rim_color  : source_color = vec4(0.55, 1.0, 1.0, 0.95);
uniform float pulse_speed = 3.2;

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.2);
	float pulse = 0.80 + 0.20 * sin(TIME * pulse_speed);
	vec3 col = mix(tint_color.rgb, rim_color.rgb, fresnel);
	ALBEDO = col * (1.15 * pulse);
	ALPHA = clamp((tint_color.a + fresnel * 0.50) * pulse, 0.15, 0.90);
}
