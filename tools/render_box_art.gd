extends Node
## Studio Box Art Renderer — Generates crisp 320x240 real LEGO-style packaging cover art PNGs
## for EVERY SINGLE ONE of the 224 sets in res://assets/previews/<set_id>.png!
## Each cover shows:
##   - Styled theme-color studio backdrop + clean packaging frame
##   - Live 3D studio render of the actual assembled LEGO set at a hero 3/4 isometric angle
##   - Classic top-left red/amber brick brand badge + top-right piece count & rarity pill
##   - Bottom editorial title & official set subtitle strip

const OUT_DIR := "res://assets/previews"


func _ready() -> void:
	call_deferred("_render_all_sets")


func _render_all_sets() -> void:
	var abs_out := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_out)
	print("=== RENDERING REAL 3D LEGO BOX ART FOR ALL %d SETS ===" % GameState.set_order.size())

	# Build a dedicated 320x240 composite SubViewport (2D box chrome + live 3D studio render!)
	var box_vp := SubViewport.new()
	box_vp.size = Vector2i(320, 240)
	box_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	box_vp.transparent_bg = false
	add_child(box_vp)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	box_vp.add_child(root)

	# 1. Backdrop Gradient Shader Card (changes per set box_color & accent_color!)
	var bg_rect := ColorRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg_mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec4 col_a : source_color = vec4(0.14, 0.28, 0.48, 1.0);
uniform vec4 col_b : source_color = vec4(0.08, 0.09, 0.11, 1.0);
uniform vec4 accent : source_color = vec4(0.95, 0.72, 0.18, 1.0);
void fragment() {
	vec2 uv = UV;
	float rad = length((uv - vec2(0.52, 0.44)) * vec2(1.15, 1.0));
	vec3 base = mix(col_a.rgb * 1.18, col_b.rgb * 0.55, smoothstep(0.05, 0.92, rad));
	// Subtle studio radial highlight + crisp architectural drafting dot grid
	float glow = exp(-rad * rad * 4.5) * 0.24;
	vec2 g = fract(uv * vec2(24.0, 18.0));
	float dot_m = smoothstep(0.09, 0.05, length(g - vec2(0.5))) * 0.07;
	// Subtle bottom dark editorial vignette for clean text legibility
	float bot = smoothstep(0.58, 0.96, uv.y) * 0.72;
	vec3 c = base + accent.rgb * glow + vec3(dot_m);
	c = mix(c, vec3(0.055, 0.052, 0.048), bot);
	COLOR = vec4(c, 1.0);
}
"""
	bg_mat.shader = sh
	bg_rect.material = bg_mat
	root.add_child(bg_rect)

	# 2. Inner 3D Model SubViewport (transparent background over the styled box art backdrop!)
	var svc := SubViewportContainer.new()
	svc.position = Vector2(12, 10)
	svc.size = Vector2(296, 196)
	svc.stretch = true
	root.add_child(svc)

	var vp3d := SubViewport.new()
	vp3d.size = Vector2i(296, 196)
	vp3d.own_world_3d = true
	vp3d.transparent_bg = true
	vp3d.msaa_3d = Viewport.MSAA_4X
	vp3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp3d)

	var world3d := Node3D.new()
	vp3d.add_child(world3d)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff6e8")
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	world3d.add_child(we)

	var key_l := DirectionalLight3D.new()
	key_l.light_color = Color("#fff5e4")
	key_l.light_energy = 1.55
	key_l.rotation_degrees = Vector3(-42.0, -34.0, 0.0)
	world3d.add_child(key_l)

	var rim_l := DirectionalLight3D.new()
	rim_l.light_color = Color("#b8d8ff")
	rim_l.light_energy = 0.72
	rim_l.rotation_degrees = Vector3(-18.0, 142.0, 0.0)
	world3d.add_child(rim_l)

	var model_pivot := Node3D.new()
	model_pivot.rotation_degrees = Vector3(0.0, -34.0, 0.0)
	world3d.add_child(model_pivot)

	var cam := Camera3D.new()
	cam.fov = 28.0
	cam.near = 0.02
	cam.far = 20.0
	world3d.add_child(cam)

	# 3. Authentic LEGO-inspired Packaging Chrome Overlay!
	# Top Accent Ribbon Bar (4px)
	var top_bar := ColorRect.new()
	top_bar.position = Vector2(0, 0)
	top_bar.size = Vector2(320, 4)
	root.add_child(top_bar)

	# Top-Left Classic Red/White Square Brick Brand Logo ("LFL" + 2 mini stud dots)
	var brand_badge := PanelContainer.new()
	brand_badge.position = Vector2(10, 10)
	brand_badge.custom_minimum_size = Vector2(34, 34)
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color("#d91e2b")
	b_sb.border_color = Color("#ffffff")
	b_sb.set_border_width_all(2)
	b_sb.set_corner_radius_all(5)
	brand_badge.add_theme_stylebox_override("panel", b_sb)
	root.add_child(brand_badge)

	var brand_lbl := StudioTheme.make_label("LFL", 12, Color("#ffffff"), 600, true)
	brand_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	brand_badge.add_child(brand_lbl)

	# Top-Right Compact Piece Count & Rarity Pill
	var pill := PanelContainer.new()
	pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pill.offset_top = 10
	pill.offset_right = -10
	pill.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(Color(0.08, 0.075, 0.07, 0.86), 6, 8, 3, Color(1, 1, 1, 0.22)))
	root.add_child(pill)

	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 5)
	pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pill.add_child(pill_row)

	var rar_dot := StudioTheme.make_dot(Color("#e59a24"), 7)
	pill_row.add_child(rar_dot)
	var pcs_lbl := StudioTheme.make_label("26 PCS", 11, Color("#f5f0e6"), 600, true)
	pill_row.add_child(pcs_lbl)

	# Bottom Packaging Strip: Theme & Set Number + Bold Clean Set Title
	var bot_v := VBoxContainer.new()
	bot_v.position = Vector2(12, 186)
	bot_v.size = Vector2(296, 46)
	bot_v.add_theme_constant_override("separation", 1)
	root.add_child(bot_v)

	var sub_lbl := StudioTheme.make_label("TECHNIC #42115", 10, Color("#e59a24"), 600, true)
	sub_lbl.clip_text = true
	bot_v.add_child(sub_lbl)

	var title_lbl := StudioTheme.make_label("Lamborghini Sián FKP 37", 15, Color("#ffffff"), 600)
	title_lbl.clip_text = true
	bot_v.add_child(title_lbl)

	# Crisp Inner Packaging Border Frame
	var border_panel := Panel.new()
	border_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var br_sb := StyleBoxFlat.new()
	br_sb.bg_color = Color(0, 0, 0, 0)
	br_sb.border_color = Color(1, 1, 1, 0.16)
	br_sb.set_border_width_all(2)
	border_panel.add_theme_stylebox_override("panel", br_sb)
	root.add_child(border_panel)

	await get_tree().process_frame
	await get_tree().process_frame

	var rendered := 0
	for sid in GameState.set_order:
		var sd := GameState.get_set(sid)
		var rmeta: Dictionary = GameState.SET_RARITY_META.get(sd["rarity"], GameState.SET_RARITY_META["COMMON"])
		var box_col := Color(str(sd.get("box_color", "#26843c")))
		var acc_col := Color(str(sd.get("accent_color", "#e59a24")))
		var rar_col: Color = rmeta["color"]

		# Update backdrop & packaging chrome
		bg_mat.set_shader_parameter("col_a", box_col)
		bg_mat.set_shader_parameter("col_b", box_col.darkened(0.68))
		bg_mat.set_shader_parameter("accent", acc_col)
		top_bar.color = rar_col
		var dot_sb := StyleBoxFlat.new()
		dot_sb.bg_color = rar_col
		dot_sb.set_corner_radius_all(4)
		rar_dot.add_theme_stylebox_override("panel", dot_sb)

		pcs_lbl.text = "%d PCS · %s" % [int(sd["brick_count"]), str(rmeta["label"]).to_upper()]
		var sub_txt := str(sd.get("subtitle", ""))
		var theme_txt := str(sd.get("theme", "Studio"))
		sub_lbl.text = (sub_txt if not sub_txt.is_empty() else theme_txt).to_upper()
		sub_lbl.add_theme_color_override("font_color", rar_col.lerp(Color.WHITE, 0.25))
		title_lbl.text = str(sd.get("name", sid))

		# Instantiate 3D model & auto-frame tightly in the upper 75% of the box art!
		for c in model_pivot.get_children():
			model_pivot.remove_child(c)
			c.free()

		var model := BrickCatalog.build_complete_model(sd, "COMMON")
		model_pivot.add_child(model)
		var bounds := BrickCatalog.compute_set_bounds(sd.get("bricks", []))
		var diag_xz := sqrt(bounds.x * bounds.x + bounds.z * bounds.z)
		var radius := maxf(diag_xz * 0.46, bounds.y * 0.64)
		var dist := clampf(radius / tan(deg_to_rad(12.2)), 0.36, 1.95)
		cam.position = Vector3(0.0, bounds.y * 0.44 + dist * 0.46, dist * 0.89)
		cam.look_at(Vector3(0.0, bounds.y * 0.42, 0.0), Vector3.UP)

		# Give Forward+ 2 frames to render cleanly before grabbing image
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw

		var img := box_vp.get_texture().get_image()
		var out_path := "%s/%s.png" % [abs_out, sid]
		img.save_png(out_path)
		rendered += 1
		if rendered % 40 == 0 or rendered == GameState.set_order.size():
			print("  Rendered %d / %d box art covers..." % [rendered, GameState.set_order.size()])

	print("=== FINISHED RENDERING ALL %d REAL 3D LEGO BOX ART COVERS! ===" % rendered)
	get_tree().quit(0)
