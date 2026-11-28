extends CanvasLayer
class_name GameHUD
## /unslop Studio HUD for Lego For Life (1920x1080 Warm Graphite architectural chrome):
##   - Zero Auto Guide button, zero emoji, zero exclamation marks, zero neon borders.
##   - Top-Left (Desk Mode): Quiet matte toolbar — Step < / > manual flipper, Check build, Boxes, Controls, Stand up
##   - Top-Right (Always): Tabular telemetry bar — Coins (+X/s), Built sets, Bricks snapped, Museum slots, [Tab] Profile
##   - Bottom-Center: Calm contextual workbench readout & [E] first-person prompt with keycap
##   - Celebration Footer: Clean typography finish roulette + primary/secondary actions

signal prev_step_requested()
signal next_step_requested()
signal check_build_requested()
signal help_requested()
signal profile_requested()
signal mouse_lock_toggle_requested()
signal stand_up_requested()
signal switch_box_requested()
signal roulette_landed(quality: String, reward: Dictionary)
signal celebration_claimed(go_to_museum: bool)

var _desk_bar: PanelContainer
var _step_readout_lbl: Label
var _coins_lbl: Label
var _rate_lbl: Label
var _built_lbl: Label
var _bricks_lbl: Label
var _museum_lbl: Label
var _displayed_coins: float = 100.0
var _coin_tween: Tween
var _delta_anchor: Control
var _mouse_lock_btn: Button
var _mouse_lock_dot: Panel
var _is_mouse_locked: bool = true

var _crosshair: Control
var _prompt_pill: PanelContainer
var _prompt_key_lbl: Label
var _prompt_text_lbl: Label

var _footer_box: VBoxContainer
var _hover_pill: PanelContainer
var _hover_lbl: Label
var _hint_pill: PanelContainer
var _hint_lbl: Label
var _toast_pill: PanelContainer
var _toast_lbl: Label

# Celebration finish reveal footer
var _cel_root: Control
var _cel_quality_lbl: Label
var _cel_sub_lbl: Label
var _cel_reward_lbl: Label
var _cel_btn_row: HBoxContainer
var _cel_claim_btn: Button
var _cel_stay_btn: Button


func _ready() -> void:
	layer = 5
	_build_hud()
	_connect_state()


func _connect_state() -> void:
	GameState.coins_changed.connect(_on_coins_changed)
	GameState.passive_rate_changed.connect(_on_rate_changed)
	GameState.inventory_changed.connect(_refresh_telemetry)
	GameState.museum_changed.connect(_refresh_telemetry)
	GameState.stats_changed.connect(_refresh_telemetry)
	_on_coins_changed(GameState.coins, 0)
	_on_rate_changed(GameState.get_passive_rate())
	_refresh_telemetry()


func _build_hud() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOP-LEFT DESK WORKBENCH TOOLBAR (No Auto Guide! Realistic Manual Flip + Check Build) ---
	_desk_bar = PanelContainer.new()
	_desk_bar.position = Vector2(24, 24)
	_desk_bar.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(StudioTheme.BG_SURFACE_92, StudioTheme.R_CARD, 12, 8, StudioTheme.HAIRLINE))
	_desk_bar.visible = false
	root.add_child(_desk_bar)

	var d_row := HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 8)
	d_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_desk_bar.add_child(d_row)

	var prev_btn := StudioTheme.make_button("Prev", "secondary", 36, 64)
	prev_btn.pressed.connect(func() -> void: prev_step_requested.emit())
	d_row.add_child(prev_btn)

	_step_readout_lbl = StudioTheme.make_label("Step 1 / 6", 14, StudioTheme.TEXT_PRIMARY, 500, true)
	_step_readout_lbl.custom_minimum_size = Vector2(96, 36)
	_step_readout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_step_readout_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	d_row.add_child(_step_readout_lbl)

	var next_btn := StudioTheme.make_button("Next", "secondary", 36, 64)
	next_btn.pressed.connect(func() -> void: next_step_requested.emit())
	d_row.add_child(next_btn)

	d_row.add_child(StudioTheme.make_divider_v(20))

	var check_btn := StudioTheme.make_button("Check build", "accent", 36, 112)
	check_btn.pressed.connect(func() -> void: check_build_requested.emit())
	d_row.add_child(check_btn)

	var box_btn := StudioTheme.make_button("Boxes", "secondary", 36, 76)
	box_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		switch_box_requested.emit()
	)
	d_row.add_child(box_btn)

	var help_btn := StudioTheme.make_button("Controls", "ghost", 36, 84)
	help_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		help_requested.emit()
	)
	d_row.add_child(help_btn)

	d_row.add_child(StudioTheme.make_divider_v(20))

	var stand_btn := StudioTheme.make_button("Stand up", "secondary", 36, 92)
	stand_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		stand_up_requested.emit()
	)
	d_row.add_child(stand_btn)
	d_row.add_child(StudioTheme.make_keycap("Esc"))

	# --- TOP-RIGHT QUIET TELEMETRY BAR (Always visible: Coins, Sets, Bricks, Museum, Profile) ---
	var tr_panel := PanelContainer.new()
	tr_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tr_panel.offset_top = 24
	tr_panel.offset_right = -24
	tr_panel.offset_bottom = 76
	tr_panel.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(StudioTheme.BG_SURFACE_92, StudioTheme.R_CARD, 16, 8, StudioTheme.HAIRLINE))
	root.add_child(tr_panel)

	var tr_row := HBoxContainer.new()
	tr_row.add_theme_constant_override("separation", 16)
	tr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tr_panel.add_child(tr_row)

	# Coins block (geometric amber disc + tabular figure + quiet rate)
	var coin_group := HBoxContainer.new()
	coin_group.add_theme_constant_override("separation", 8)
	coin_group.alignment = BoxContainer.ALIGNMENT_CENTER
	coin_group.add_child(StudioTheme.make_dot(StudioTheme.ACCENT, 10))
	_coins_lbl = StudioTheme.make_label("100", 16, StudioTheme.TEXT_PRIMARY, 500, true)
	coin_group.add_child(_coins_lbl)
	_rate_lbl = StudioTheme.make_label("+0/s", 13, StudioTheme.POSITIVE, 400, true)
	coin_group.add_child(_rate_lbl)
	tr_row.add_child(coin_group)

	tr_row.add_child(StudioTheme.make_divider_v(20))

	# Compact lifetime telemetry figures
	_built_lbl = _add_stat_chip(tr_row, "Built", "0")
	_bricks_lbl = _add_stat_chip(tr_row, "Bricks", "0")
	_museum_lbl = _add_stat_chip(tr_row, "Museum", "0/12")

	tr_row.add_child(StudioTheme.make_divider_v(20))

	# Compact Roblox-style [Alt] Lock / Free mouse toggle
	var lock_group := HBoxContainer.new()
	lock_group.add_theme_constant_override("separation", 6)
	lock_group.alignment = BoxContainer.ALIGNMENT_CENTER
	_mouse_lock_dot = StudioTheme.make_dot(StudioTheme.ACCENT, 8)
	lock_group.add_child(_mouse_lock_dot)
	_mouse_lock_btn = StudioTheme.make_button("Lock", "secondary", 34, 62)
	_mouse_lock_btn.focus_mode = Control.FOCUS_NONE
	_mouse_lock_btn.pressed.connect(func() -> void:
		mouse_lock_toggle_requested.emit()
	)
	lock_group.add_child(_mouse_lock_btn)
	lock_group.add_child(StudioTheme.make_keycap("Alt"))
	tr_row.add_child(lock_group)

	tr_row.add_child(StudioTheme.make_divider_v(20))

	var prof_btn := StudioTheme.make_button("Profile", "secondary", 34, 76)
	prof_btn.focus_mode = Control.FOCUS_NONE
	prof_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		profile_requested.emit()
	)
	tr_row.add_child(prof_btn)
	tr_row.add_child(StudioTheme.make_keycap("Tab"))

	# Anchor for floating coin delta tickers (+260 / -45) cleanly under the top-right bar
	_delta_anchor = Control.new()
	_delta_anchor.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_delta_anchor.offset_left = -380
	_delta_anchor.offset_top = 80
	_delta_anchor.offset_right = -24
	_delta_anchor.offset_bottom = 112
	_delta_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_delta_anchor)

	# --- FIRST-PERSON CROSSHAIR (Crisp 4px geometric dot) ---
	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_crosshair)

	var dot := Panel.new()
	dot.size = Vector2(6, 6)
	dot.position = Vector2(-3, -3)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d_sb := StyleBoxFlat.new()
	d_sb.bg_color = StudioTheme.TEXT_PRIMARY
	d_sb.border_color = Color(0.08, 0.08, 0.07, 0.65)
	d_sb.set_border_width_all(1)
	d_sb.set_corner_radius_all(3)
	dot.add_theme_stylebox_override("panel", d_sb)
	_crosshair.add_child(dot)

	# --- FIRST-PERSON CONTEXT PROMPT (Quiet slate card with E keycap) ---
	_prompt_pill = PanelContainer.new()
	_prompt_pill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_pill.offset_top = -96
	_prompt_pill.offset_bottom = -48
	_prompt_pill.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(StudioTheme.BG_SURFACE_92, StudioTheme.R_CTRL, 16, 10, StudioTheme.HAIRLINE_HI))
	_prompt_pill.visible = false
	_prompt_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_prompt_pill)

	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 10)
	p_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_pill.add_child(p_row)
	p_row.add_child(StudioTheme.make_keycap("E"))
	_prompt_text_lbl = StudioTheme.make_label("Sit at build desk", 15, StudioTheme.TEXT_PRIMARY, 500)
	p_row.add_child(_prompt_text_lbl)

	# --- BOTTOM DESK STATUS & PART HOVER FOOTER ---
	_footer_box = VBoxContainer.new()
	_footer_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_footer_box.offset_top = -124
	_footer_box.offset_bottom = -24
	_footer_box.alignment = BoxContainer.ALIGNMENT_END
	_footer_box.add_theme_constant_override("separation", 8)
	_footer_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_footer_box)

	_hover_pill = PanelContainer.new()
	_hover_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hover_pill.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(StudioTheme.BG_CARD, StudioTheme.R_CTRL, 14, 6, StudioTheme.HAIRLINE_HI))
	_hover_pill.visible = false
	_footer_box.add_child(_hover_pill)
	_hover_lbl = StudioTheme.make_label("", 14, StudioTheme.TEXT_PRIMARY, 500)
	_hover_pill.add_child(_hover_lbl)

	_hint_pill = PanelContainer.new()
	_hint_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hint_pill.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(StudioTheme.BG_SURFACE_92, StudioTheme.R_CTRL, 16, 8, StudioTheme.HAIRLINE))
	_hint_pill.visible = false
	_footer_box.add_child(_hint_pill)
	_hint_lbl = StudioTheme.make_label("", 14, StudioTheme.TEXT_SECONDARY, 400)
	_hint_pill.add_child(_hint_lbl)

	# --- CALM TOAST BAR (Bottom-center, never clips iPad or HUD) ---
	_toast_pill = PanelContainer.new()
	_toast_pill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_pill.offset_top = -152
	_toast_pill.offset_bottom = -112
	_toast_pill.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(StudioTheme.BG_SURFACE, StudioTheme.R_CTRL, 16, 8, StudioTheme.HAIRLINE_HI))
	_toast_pill.modulate.a = 0.0
	_toast_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast_pill)
	_toast_lbl = StudioTheme.make_label("", 14, StudioTheme.TEXT_PRIMARY, 500)
	_toast_pill.add_child(_toast_lbl)

	# --- BUILD COMPLETE QUALITY REVEAL FOOTER (Clean calm chrome letting the 3D Gold/Mythic model shine!) ---
	_cel_root = Control.new()
	_cel_root.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_cel_root.offset_top = -264
	_cel_root.offset_bottom = -28
	_cel_root.visible = false
	root.add_child(_cel_root)

	var cel_center := CenterContainer.new()
	cel_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cel_root.add_child(cel_center)

	var cel_card := PanelContainer.new()
	cel_card.custom_minimum_size = Vector2(560, 0)
	cel_card.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(StudioTheme.BG_SURFACE_92, StudioTheme.R_PANEL, 28, 20, StudioTheme.HAIRLINE_HI))
	cel_center.add_child(cel_card)

	var cel_v := VBoxContainer.new()
	cel_v.alignment = BoxContainer.ALIGNMENT_CENTER
	cel_v.add_theme_constant_override("separation", 8)
	cel_card.add_child(cel_v)

	_cel_sub_lbl = StudioTheme.make_label("Crown Frog  ·  Finish evaluation", 13, StudioTheme.TEXT_MUTED, 500)
	_cel_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cel_v.add_child(_cel_sub_lbl)

	_cel_quality_lbl = StudioTheme.make_label("Legendary", 52, StudioTheme.ACCENT, 500)
	_cel_quality_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cel_quality_lbl.pivot_offset = Vector2(252, 30)
	cel_v.add_child(_cel_quality_lbl)

	_cel_reward_lbl = StudioTheme.make_label("", 15, StudioTheme.TEXT_SECONDARY, 500, true)
	_cel_reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cel_v.add_child(_cel_reward_lbl)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	cel_v.add_child(spacer)

	_cel_btn_row = HBoxContainer.new()
	_cel_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cel_btn_row.add_theme_constant_override("separation", 12)
	_cel_btn_row.visible = false
	cel_v.add_child(_cel_btn_row)

	_cel_claim_btn = StudioTheme.make_button("Store and walk to museum", "primary", 44, 224)
	_cel_claim_btn.pressed.connect(func() -> void:
		AudioManager.play_coin_gain()
		_cel_root.visible = false
		celebration_claimed.emit(true)
	)
	_cel_btn_row.add_child(_cel_claim_btn)

	_cel_stay_btn = StudioTheme.make_button("Store and stay at desk", "secondary", 44, 196)
	_cel_stay_btn.pressed.connect(func() -> void:
		AudioManager.play_coin_gain()
		_cel_root.visible = false
		celebration_claimed.emit(false)
	)
	_cel_btn_row.add_child(_cel_stay_btn)


func _add_stat_chip(parent: HBoxContainer, label_txt: String, val_txt: String) -> Label:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(StudioTheme.make_label(label_txt, 13, StudioTheme.TEXT_MUTED, 400))
	var vl := StudioTheme.make_label(val_txt, 14, StudioTheme.TEXT_PRIMARY, 500, true)
	hb.add_child(vl)
	parent.add_child(hb)
	return vl


# ============================================================
# PUBLIC HUD API
# ============================================================

func set_mouse_lock_state(locked: bool) -> void:
	_is_mouse_locked = locked
	if _mouse_lock_btn != null:
		_mouse_lock_btn.text = "Lock" if locked else "Free"
	if _mouse_lock_dot != null:
		var dot_sb := StyleBoxFlat.new()
		dot_sb.bg_color = StudioTheme.ACCENT if locked else StudioTheme.ROYAL
		dot_sb.set_corner_radius_all(4)
		_mouse_lock_dot.add_theme_stylebox_override("panel", dot_sb)
	if _crosshair != null and _desk_bar != null:
		_crosshair.visible = (not _desk_bar.visible) and _is_mouse_locked


func set_desk_mode(in_desk: bool) -> void:
	var was_vis := _desk_bar.visible
	_desk_bar.visible = in_desk
	_crosshair.visible = (not in_desk) and _is_mouse_locked
	_toast_pill.modulate.a = 0.0
	if in_desk:
		_prompt_pill.visible = false
		if not was_vis:
			_desk_bar.modulate.a = 0.0
			_desk_bar.position.y = 10.0
			var tw := create_tween().set_parallel(true)
			tw.tween_property(_desk_bar, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(_desk_bar, "position:y", 24.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_hint_pill.visible = false
		_hover_pill.visible = false


func set_step_readout(current_step: int, total_steps: int) -> void:
	_step_readout_lbl.text = "Step %d / %d" % [current_step, total_steps]


func set_fp_prompt(text: String) -> void:
	if _desk_bar.visible or text.is_empty():
		_prompt_pill.visible = false
		return
	var clean := text.replace("[E] ", "").strip_edges()
	var changed := (not _prompt_pill.visible) or (_prompt_text_lbl.text != clean)
	_prompt_text_lbl.text = clean
	_prompt_pill.visible = true
	if changed:
		_prompt_pill.pivot_offset = _prompt_pill.size * 0.5
		_prompt_pill.scale = Vector2(0.92, 0.92)
		_prompt_pill.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_prompt_pill, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_prompt_pill, "modulate:a", 1.0, 0.14)


func set_status_hint(text: String) -> void:
	if _cel_root.visible or text.is_empty():
		_hint_pill.visible = false
		return
	_hint_lbl.text = text
	_hint_pill.visible = true


func set_hover_part(text: String) -> void:
	if _cel_root.visible or text.is_empty():
		_hover_pill.visible = false
		return
	_hover_lbl.text = text
	_hover_pill.visible = true


func show_toast(text: String, col: Color = StudioTheme.TEXT_PRIMARY) -> void:
	_toast_lbl.text = text
	_toast_lbl.add_theme_color_override("font_color", col)
	_toast_pill.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(_toast_pill, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func play_quality_roulette(set_data: Dictionary, final_quality: String, reward: Dictionary) -> void:
	_hint_pill.visible = false
	_hover_pill.visible = false
	_cel_root.visible = true
	_cel_btn_row.visible = false
	_cel_reward_lbl.text = "Evaluating build finish..."
	_cel_sub_lbl.text = "%s  ·  %s set" % [
		str(set_data.get("name", "Set")),
		GameState.SET_RARITY_META[reward["set_rarity"]]["label"]
	]

	var order := GameState.QUALITY_ORDER
	var ticks := 16
	for i in range(ticks):
		var q_key: String = order[i % order.size()]
		var qm: Dictionary = GameState.QUALITY_META[q_key]
		_cel_quality_lbl.text = qm["label"]
		_cel_quality_lbl.add_theme_color_override("font_color", qm["color"])
		AudioManager.play_roulette_tick(0.86 + float(i) * 0.028)
		var delay := 0.05 + pow(float(i) / float(ticks), 2.2) * 0.22
		await get_tree().create_timer(delay).timeout

	var final_meta: Dictionary = GameState.QUALITY_META[final_quality]
	_cel_quality_lbl.text = final_meta["label"]
	_cel_quality_lbl.add_theme_color_override("font_color", final_meta["color"])
	_cel_quality_lbl.scale = Vector2(1.14, 1.14)
	var tw := create_tween()
	tw.tween_property(_cel_quality_lbl, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	AudioManager.play_rarity_reveal(final_quality)
	roulette_landed.emit(final_quality, reward)

	_cel_reward_lbl.text = "+%s coins reward   ·   +%d/s in museum" % [
		StudioTheme.format_int(int(reward["instant_coins"])),
		int(reward["museum_rate"])
	]
	await get_tree().create_timer(0.32).timeout
	_cel_btn_row.visible = true
	_cel_claim_btn.grab_focus()


# --- State Refresh ---

func _on_coins_changed(new_coins: int, delta: int) -> void:
	if delta == 0:
		_displayed_coins = float(new_coins)
		_coins_lbl.text = StudioTheme.format_int(new_coins)
		return
	# Smooth tabular roll-up / roll-down animation!
	if _coin_tween != null and _coin_tween.is_valid():
		_coin_tween.kill()
	_coin_tween = create_tween()
	_coin_tween.tween_method(func(v: float) -> void:
		_displayed_coins = v
		_coins_lbl.text = StudioTheme.format_int(int(round(v)))
	, _displayed_coins, float(new_coins), 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Show floating tabular delta ticker only for active player coin events (purchases, rolls, set rewards — never passive museum ticks)
	if not GameState.is_passive_coin_tick and abs(delta) >= 5 and _delta_anchor != null:
		var lbl := StudioTheme.make_label(
			("%s%s coins" % ["+" if delta > 0 else "", StudioTheme.format_int(delta)]),
			14,
			StudioTheme.POSITIVE if delta > 0 else StudioTheme.NEGATIVE,
			500,
			true
		)
		lbl.position = Vector2(0, 0)
		_delta_anchor.add_child(lbl)
		var dtw := create_tween().set_parallel(true)
		dtw.tween_property(lbl, "position:y", 22.0, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		dtw.tween_property(lbl, "modulate:a", 0.0, 0.45).set_delay(0.50)
		dtw.chain().tween_callback(lbl.queue_free)


func _on_rate_changed(rate: float) -> void:
	_rate_lbl.text = "+%d/s" % int(round(rate))


func _refresh_telemetry() -> void:
	_built_lbl.text = str(GameState.total_sets_built)
	_bricks_lbl.text = StudioTheme.format_int(GameState.total_bricks_snapped)
	_museum_lbl.text = "%d/%d" % [GameState.museum_slots.size(), GameState.PEDESTAL_COUNT]
