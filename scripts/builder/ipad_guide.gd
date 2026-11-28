extends Node
class_name IPadGuide
## High-res 1280x850 OLED Brick Guide OS rendered onto the 3D iPad TabletScreen via SubViewportTexture.
## Redesigned under /unslop Warm Graphite tokens: quiet dark chrome, tabular mono readouts,
## zero emoji, crisp 3D manual view with cyan outline on current-step bricks, and scan-import animation.

var screen_viewport: SubViewport
var preview_viewport: SubViewport
var preview_root: Node3D
var preview_pivot: Node3D
var preview_cam: Camera3D

var _build_panel: Control
var _celebrate_panel: Control
var _idle_panel: Control
var _scan_overlay: Control
var _scan_bar: ColorRect
var _scan_status_lbl: Label

var _step_num_lbl: Label
var _step_total_lbl: Label
var _timer_lbl: Label
var _parts_list: VBoxContainer
var _set_name_lbl: Label
var _match_lbl: Label

var _cel_time_lbl: Label
var _cel_set_rarity_lbl: Label
var _cel_quality_lbl: Label
var _cel_rate_lbl: Label

var _preview_yaw: float = -34.0
var _preview_target_yaw: float = -34.0
var _center_offset: Vector3 = Vector3.ZERO
var _last_timer_sec: int = -1
var _preview_dirty_frames: int = 0
var _rendered_set_id: String = ""
var _rendered_step: int = -1


func setup(target_screen_mesh: MeshInstance3D) -> void:
	screen_viewport = SubViewport.new()
	screen_viewport.name = "IPadScreenViewport"
	screen_viewport.size = Vector2i(1280, 850)
	screen_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	screen_viewport.transparent_bg = false
	add_child(screen_viewport)

	_build_ui_tree()

	if target_screen_mesh != null:
		var scr_mat := StandardMaterial3D.new()
		scr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		scr_mat.albedo_texture = screen_viewport.get_texture()
		scr_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		target_screen_mesh.material_override = scr_mat

	show_idle()


func _process(delta: float) -> void:
	if preview_pivot != null and _build_panel != null and _build_panel.visible:
		if absf(_preview_yaw - _preview_target_yaw) > 0.08:
			_preview_yaw = lerpf(_preview_yaw, _preview_target_yaw, clampf(delta * 10.0, 0.0, 1.0))
			preview_pivot.rotation_degrees.y = _preview_yaw
			_request_manual_redraw()
		elif _preview_dirty_frames > 0:
			_preview_dirty_frames -= 1
			_request_manual_redraw()


func _request_manual_redraw() -> void:
	if preview_viewport != null:
		preview_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	if screen_viewport != null:
		screen_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func rotate_preview(delta_deg: float) -> void:
	_preview_target_yaw += delta_deg
	_request_manual_redraw()


func _build_ui_tree() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_viewport.add_child(root)

	var bg := ColorRect.new()
	bg.color = Color("#0c0b0a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	# --- 1. ACTIVE MANUAL VIEW ---
	_build_panel = Control.new()
	_build_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_build_panel)

	# Live 3D Manual SubViewport (right 68% of tablet)
	var svc := SubViewportContainer.new()
	svc.position = Vector2(396, 88)
	svc.size = Vector2(852, 720)
	svc.stretch = true
	_build_panel.add_child(svc)

	preview_viewport = SubViewport.new()
	# Lighter 480x405 stretched resolution + ON-DEMAND rendering eliminates 60fps double-3D-world lag on Web!
	preview_viewport.size = Vector2i(480, 405) if OS.has_feature("web") else Vector2i(852, 720)
	preview_viewport.own_world_3d = true
	preview_viewport.transparent_bg = true
	preview_viewport.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("web") else Viewport.MSAA_4X
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	svc.add_child(preview_viewport)
	_setup_preview_world()

	# Top Header Bar inside Brick Guide OS (4px grid, hairline divider)
	var header_bar := Control.new()
	header_bar.position = Vector2(32, 24)
	header_bar.size = Vector2(1216, 60)
	_build_panel.add_child(header_bar)

	var step_row := HBoxContainer.new()
	step_row.position = Vector2(0, 0)
	step_row.add_theme_constant_override("separation", 8)
	header_bar.add_child(step_row)

	var step_cap := StudioTheme.make_label("Step", 18, StudioTheme.TEXT_MUTED, 400)
	step_cap.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	step_row.add_child(step_cap)

	_step_num_lbl = StudioTheme.make_label("1", 44, StudioTheme.TEXT_PRIMARY, 500, true)
	step_row.add_child(_step_num_lbl)

	_step_total_lbl = StudioTheme.make_label("of 6", 22, StudioTheme.TEXT_MUTED, 400, true)
	_step_total_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	step_row.add_child(_step_total_lbl)

	_timer_lbl = StudioTheme.make_label("00:00", 28, StudioTheme.TEXT_PRIMARY, 500, true)
	_timer_lbl.position = Vector2(520, 8)
	_timer_lbl.size = Vector2(176, 40)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_bar.add_child(_timer_lbl)

	_set_name_lbl = StudioTheme.make_label("Crown Frog", 22, StudioTheme.TEXT_SECONDARY, 500)
	_set_name_lbl.position = Vector2(880, 12)
	_set_name_lbl.size = Vector2(336, 36)
	_set_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header_bar.add_child(_set_name_lbl)

	var hdr_line := ColorRect.new()
	hdr_line.color = StudioTheme.HAIRLINE
	hdr_line.position = Vector2(32, 92)
	hdr_line.size = Vector2(1216, 1)
	_build_panel.add_child(hdr_line)

	# Left Parts Card (quiet matte card with hairline, 20px padding)
	var parts_card := PanelContainer.new()
	parts_card.position = Vector2(32, 112)
	parts_card.size = Vector2(348, 696)
	parts_card.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(StudioTheme.BG_SURFACE, StudioTheme.R_CARD, 20, 20, StudioTheme.HAIRLINE))
	_build_panel.add_child(parts_card)

	var card_v := VBoxContainer.new()
	card_v.add_theme_constant_override("separation", 16)
	parts_card.add_child(card_v)

	var parts_hdr := StudioTheme.make_label("Parts in this step", 18, StudioTheme.TEXT_SECONDARY, 500)
	card_v.add_child(parts_hdr)

	card_v.add_child(StudioTheme.make_divider_h())

	var parts_scroll := ScrollContainer.new()
	parts_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parts_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_v.add_child(parts_scroll)

	_parts_list = VBoxContainer.new()
	_parts_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_parts_list.add_theme_constant_override("separation", 8)
	parts_scroll.add_child(_parts_list)

	# Bottom alignment readout inside parts card
	card_v.add_child(StudioTheme.make_divider_h())
	_match_lbl = StudioTheme.make_label("Placed on mat: 0 of 26", 15, StudioTheme.TEXT_MUTED, 400, true)
	card_v.add_child(_match_lbl)

	# Subtle bottom-right manual controls line
	var rot_hint := StudioTheme.make_label("Q / E  Rotate diagram     Z / C  Flip step     Cyan edge marks new pieces", 16, StudioTheme.TEXT_MUTED, 400)
	rot_hint.position = Vector2(400, 804)
	rot_hint.size = Vector2(848, 28)
	rot_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_build_panel.add_child(rot_hint)

	# --- 2. CELEBRATION BACKDROP ---
	_celebrate_panel = Control.new()
	_celebrate_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_celebrate_panel.visible = false
	root.add_child(_celebrate_panel)

	var cel_title := StudioTheme.make_label("Set complete", 56, StudioTheme.TEXT_PRIMARY, 500)
	cel_title.position = Vector2(0, 32)
	cel_title.size = Vector2(1280, 72)
	cel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_celebrate_panel.add_child(cel_title)

	var stats_row := HBoxContainer.new()
	stats_row.position = Vector2(64, 116)
	stats_row.size = Vector2(1152, 44)
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_row.add_theme_constant_override("separation", 36)
	_celebrate_panel.add_child(stats_row)

	_cel_time_lbl = StudioTheme.make_label("00:00", 26, StudioTheme.TEXT_SECONDARY, 500, true)
	_cel_set_rarity_lbl = StudioTheme.make_label("Common set", 26, StudioTheme.TEXT_SECONDARY, 500)
	_cel_quality_lbl = StudioTheme.make_label("Evaluating finish", 26, StudioTheme.ACCENT, 500)
	_cel_rate_lbl = StudioTheme.make_label("+2/s", 26, StudioTheme.POSITIVE, 500, true)
	stats_row.add_child(_cel_time_lbl)
	stats_row.add_child(StudioTheme.make_divider_v(24))
	stats_row.add_child(_cel_set_rarity_lbl)
	stats_row.add_child(StudioTheme.make_divider_v(24))
	stats_row.add_child(_cel_quality_lbl)
	stats_row.add_child(StudioTheme.make_divider_v(24))
	stats_row.add_child(_cel_rate_lbl)

	# --- 3. STANDBY SCREEN (Waiting for Guide Map) ---
	_idle_panel = Control.new()
	_idle_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_idle_panel)

	var idle_v := VBoxContainer.new()
	idle_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	idle_v.alignment = BoxContainer.ALIGNMENT_CENTER
	idle_v.add_theme_constant_override("separation", 16)
	_idle_panel.add_child(idle_v)

	var idle_t := StudioTheme.make_label("Brick Guide OS", 48, StudioTheme.TEXT_PRIMARY, 500)
	idle_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	idle_v.add_child(idle_t)

	var idle_sub := StudioTheme.make_label("Move the printed guide booklet from the box onto this display to load instructions", 24, StudioTheme.TEXT_MUTED, 400)
	idle_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	idle_v.add_child(idle_sub)

	# --- 4. OPTICAL GUIDE SCAN OVERLAY ---
	_scan_overlay = Control.new()
	_scan_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scan_overlay.visible = false
	root.add_child(_scan_overlay)

	var scan_bg := ColorRect.new()
	scan_bg.color = Color("#0c0b0a")
	scan_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scan_overlay.add_child(scan_bg)

	_scan_status_lbl = StudioTheme.make_label("Scanning guide booklet...", 32, StudioTheme.TEXT_PRIMARY, 500)
	_scan_status_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scan_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scan_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_scan_overlay.add_child(_scan_status_lbl)

	_scan_bar = ColorRect.new()
	_scan_bar.color = StudioTheme.ACCENT
	_scan_bar.position = Vector2(0, 0)
	_scan_bar.size = Vector2(1280, 6)
	_scan_overlay.add_child(_scan_bar)


func _setup_preview_world() -> void:
	preview_root = Node3D.new()
	preview_viewport.add_child(preview_root)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.045, 0.04, 0.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#f5eee2")
	e.ambient_light_energy = 0.80
	env.environment = e
	preview_root.add_child(env)

	var key_light := DirectionalLight3D.new()
	key_light.light_energy = 1.38
	key_light.rotation_degrees = Vector3(-42.0, -30.0, 0.0)
	preview_root.add_child(key_light)

	var fill_light := DirectionalLight3D.new()
	fill_light.light_energy = 0.62
	fill_light.light_color = Color("#c8dcff")
	fill_light.rotation_degrees = Vector3(-20.0, 140.0, 0.0)
	preview_root.add_child(fill_light)

	preview_pivot = Node3D.new()
	preview_pivot.rotation_degrees.y = _preview_yaw
	preview_root.add_child(preview_pivot)

	preview_cam = Camera3D.new()
	preview_cam.fov = 30.0
	preview_cam.position = Vector3(0.0, 0.42, 0.66)
	preview_root.add_child(preview_cam)
	preview_cam.look_at(Vector3(0.0, 0.09, 0.0), Vector3.UP)


func show_idle(custom_subtitle: String = "") -> void:
	_build_panel.visible = false
	_celebrate_panel.visible = false
	_scan_overlay.visible = false
	_idle_panel.visible = true
	_rendered_set_id = ""
	_rendered_step = -1
	if not custom_subtitle.is_empty():
		var vb: VBoxContainer = _idle_panel.get_child(0)
		(vb.get_child(1) as Label).text = custom_subtitle
	if preview_viewport != null:
		preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if screen_viewport != null:
		screen_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func play_scan_import_animation(set_name: String) -> void:
	_idle_panel.visible = false
	_build_panel.visible = false
	_celebrate_panel.visible = false
	_scan_overlay.visible = true
	if preview_viewport != null:
		preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if screen_viewport != null:
		screen_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_scan_status_lbl.text = "Importing manual  ·  %s" % set_name
	_scan_bar.position.y = 0.0
	var tw := create_tween()
	tw.tween_property(_scan_bar, "position:y", 844.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished
	_scan_overlay.visible = false


func show_build_step(set_data: Dictionary, current_step: int, placed_count: int, elapsed_sec: float) -> void:
	_idle_panel.visible = false
	_celebrate_panel.visible = false
	_scan_overlay.visible = false
	_build_panel.visible = true

	var bricks: Array = set_data.get("bricks", [])
	var set_id: String = str(set_data.get("id", ""))
	_step_num_lbl.text = str(current_step)
	_step_total_lbl.text = "of %d" % int(set_data.get("steps", 1))
	_set_name_lbl.text = str(set_data.get("name", ""))
	_match_lbl.text = "Placed on mat: %d of %d" % [placed_count, bricks.size()]
	update_timer(elapsed_sec)

	# Skip expensive 3D preview rebuild when only placed_count changed on the same step!
	if set_id == _rendered_set_id and current_step == _rendered_step:
		if screen_viewport != null:
			screen_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		return

	_rendered_set_id = set_id
	_rendered_step = current_step
	_preview_dirty_frames = 3
	_request_manual_redraw()
	_center_offset = BrickCatalog.compute_set_center_offset(bricks)

	for c in preview_pivot.get_children():
		c.queue_free()

	var min_x := 9999.0
	var max_x := -9999.0
	var min_z := 9999.0
	var max_z := -9999.0
	var max_y := 0.10
	var step_groups: Dictionary = {}

	# Like a real LEGO instruction manual: show ALL bricks up to current_step,
	# highlighting the pieces added in current_step with the crisp cyan edge outline!
	for idx in range(bricks.size()):
		var entry: Dictionary = bricks[idx]
		var st := int(entry["step"])
		if st > current_step:
			continue
		var is_cur_step := (st == current_step)
		var b_node := BrickCatalog.instantiate_brick(entry["brick"], entry["color"], "COMMON", is_cur_step)
		b_node.transform = BrickCatalog.compute_entry_transform(entry, _center_offset)
		_disable_preview_shadows(b_node)
		preview_pivot.add_child(b_node)
		var b_sz := BrickCatalog.get_brick_size(entry["brick"])
		var b_fp := BrickCatalog.get_footprint_dims(entry["brick"], int(entry.get("rot", 0)))
		var half_x := float(b_fp.x) * BrickCatalog.STUD * 0.5
		var half_z := float(b_fp.y) * BrickCatalog.STUD * 0.5
		min_x = minf(min_x, b_node.position.x - half_x)
		max_x = maxf(max_x, b_node.position.x + half_x)
		min_z = minf(min_z, b_node.position.z - half_z)
		max_z = maxf(max_z, b_node.position.z + half_z)
		max_y = maxf(max_y, b_node.position.y + float(b_sz.y) * BrickCatalog.PLATE_H + 0.015)

		if is_cur_step:
			var gkey := "%s|%s" % [entry["brick"], entry["color"]]
			if not step_groups.has(gkey):
				step_groups[gkey] = { "brick": entry["brick"], "color": entry["color"], "count": 0 }
			step_groups[gkey]["count"] += 1

	# Auto-fit camera cleanly to full 3D bounding sphere so wide 12-stud Master sets & tall towers never clip!
	var span_x := maxf(0.14, max_x - min_x) if min_x <= max_x else 0.16
	var span_z := maxf(0.14, max_z - min_z) if min_z <= max_z else 0.16
	var diag_xz := sqrt(span_x * span_x + span_z * span_z)
	var fit_radius := maxf(diag_xz * 0.50, max_y * 0.70)
	var dist := clampf(fit_radius / tan(deg_to_rad(13.0)), 0.46, 1.85)
	preview_cam.position = Vector3(0.0, max_y * 0.48 + dist * 0.50, dist * 0.88)
	preview_cam.look_at(Vector3(0.0, max_y * 0.44, 0.0), Vector3.UP)

	for c in _parts_list.get_children():
		c.queue_free()

	for gkey in step_groups.keys():
		var g: Dictionary = step_groups[gkey]
		_parts_list.add_child(_make_part_row(g["brick"], g["color"], int(g["count"])))


func _make_part_row(brick_id: String, color_key: String, count: int) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(StudioTheme.BG_CARD, StudioTheme.R_CTRL, 12, 10, StudioTheme.HAIRLINE))

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	pc.add_child(hb)

	var swatch := Panel.new()
	swatch.custom_minimum_size = Vector2(36, 36)
	var sw_sb := StyleBoxFlat.new()
	sw_sb.bg_color = BrickCatalog.get_color(color_key)
	sw_sb.border_color = Color(1, 1, 1, 0.22)
	sw_sb.set_border_width_all(1)
	sw_sb.set_corner_radius_all(6)
	swatch.add_theme_stylebox_override("panel", sw_sb)
	hb.add_child(swatch)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	vb.add_child(StudioTheme.make_label(BrickCatalog.get_brick_label(brick_id), 17, StudioTheme.TEXT_PRIMARY, 500))
	vb.add_child(StudioTheme.make_label(BrickCatalog.get_color_name(color_key), 14, StudioTheme.TEXT_MUTED, 400))
	hb.add_child(vb)

	var cnt := StudioTheme.make_label("×%d" % count, 20, StudioTheme.ACCENT, 500, true)
	hb.add_child(cnt)
	return pc


func update_timer(elapsed_sec: float) -> void:
	var whole_sec := int(floor(elapsed_sec))
	if whole_sec == _last_timer_sec:
		return
	_last_timer_sec = whole_sec
	_timer_lbl.text = StudioTheme.format_time(elapsed_sec)
	if screen_viewport != null and _build_panel.visible:
		screen_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func show_celebration(elapsed_sec: float, set_rarity: String, quality_text: String, quality_color: Color, rate_per_sec: int) -> void:
	_idle_panel.visible = false
	_build_panel.visible = false
	_scan_overlay.visible = false
	_celebrate_panel.visible = true
	_rendered_set_id = ""
	_rendered_step = -1
	if preview_viewport != null:
		preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if screen_viewport != null:
		screen_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_cel_time_lbl.text = StudioTheme.format_time(elapsed_sec)
	var rmeta: Dictionary = GameState.SET_RARITY_META.get(set_rarity, GameState.SET_RARITY_META["COMMON"])
	_cel_set_rarity_lbl.text = "%s set" % rmeta["label"]
	_cel_set_rarity_lbl.add_theme_color_override("font_color", rmeta["color"])
	_cel_quality_lbl.text = quality_text
	_cel_quality_lbl.add_theme_color_override("font_color", quality_color)
	_cel_rate_lbl.text = "+%d/s" % rate_per_sec


func _disable_preview_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_disable_preview_shadows(c)
