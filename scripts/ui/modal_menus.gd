extends CanvasLayer
class_name ModalMenus
## Modern, Fun & Clean Studio Modals with Real 3D LEGO Box Art Previews & Springy Micro-Animations:
##   1. Brick Shop — 3-Column Visual Storefront Grid with Real Box Art Covers, 14 Themes, 6 Rarities & Pagination
##   2. Sealed Set Boxes — 2-Column Visual Box Art Picker for Unboxing
##   3. Lucky Brick Roller — Theme Capsule Selector + Live Animated Box Art Reel
##   4. Museum Pedestal Manager — Visual Box Art Placement & Quick Museum Rename
##   5. Museum Curator & Rename Modal — Live Museum Renaming + 12-Pedestal Visual Gallery Overview
##   6. Studio Bed (Rest & Sleep) — Time-of-Day Picker + Rested Coin Bonus + Lie Down & Chill Mode
##   7. Builder's Library Book — Interactive Illustrated Hardcover Guide with Page-Flip SFX
##   8. Builder Profile & Stats Dashboard ([Tab]) — Lifetime Stats, Custom Museum Name & Box-Art Catalog

signal modal_closed()
signal box_selected_to_build(set_id: String)
signal pedestal_updated(pedestal_idx: int)
signal sleep_requested(target_tod: int)
signal lie_down_requested()

var _backdrop: ColorRect
var _panel: PanelContainer
var _accent_bar: Panel
var _accent_sb: StyleBoxFlat
var _title_lbl: Label
var _subtitle_lbl: Label
var _header_extra: HBoxContainer
var _main_scroll: ScrollContainer
var _content_box: VBoxContainer
var _is_open: bool = false
var _is_spinning: bool = false

# Persistent Shop, Roller, Profile & Library states
const SHOP_PAGE_SIZE: int = 12
var _shop_search: String = ""
var _shop_theme: String = "All"
var _shop_rarity: String = "All"
var _shop_page: int = 0
var _shop_count_lbl: Label
var _shop_grid_box: VBoxContainer
var _shop_theme_box: HFlowContainer
var _shop_rarity_box: HBoxContainer
var _shop_pager_box: HBoxContainer

var _roller_theme: String = "All"
var _profile_filter: String = "ALL"
var _library_page: int = 0


func _ready() -> void:
	layer = 10
	_build_shell()


func is_open() -> bool:
	return _is_open


func _build_shell() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.04, 0.04, 0.045, 0.64)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.visible = false
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(960, 620)
	_panel.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(StudioTheme.BG_SURFACE, StudioTheme.R_PANEL, 0, 0, StudioTheme.HAIRLINE_HI, 28))
	center.add_child(_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 0)
	_panel.add_child(root_v)

	# Playful station-colored glossy top ribbon with matching rounded top corners (no clip_children so nested box-art frames render crisply!)
	_accent_bar = Panel.new()
	_accent_bar.custom_minimum_size = Vector2(0, 5)
	_accent_sb = StyleBoxFlat.new()
	_accent_sb.bg_color = StudioTheme.ACCENT
	_accent_sb.corner_radius_top_left = StudioTheme.R_PANEL
	_accent_sb.corner_radius_top_right = StudioTheme.R_PANEL
	_accent_bar.add_theme_stylebox_override("panel", _accent_sb)
	root_v.add_child(_accent_bar)

	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 28)
	pad.add_theme_constant_override("margin_right", 28)
	pad.add_theme_constant_override("margin_top", 22)
	pad.add_theme_constant_override("margin_bottom", 22)
	root_v.add_child(pad)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 16)
	pad.add_child(outer_v)

	# Clean Header Row
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	outer_v.add_child(hdr)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 3)
	_title_lbl = StudioTheme.make_label("", 26, StudioTheme.TEXT_PRIMARY, 600)
	title_v.add_child(_title_lbl)
	_subtitle_lbl = StudioTheme.make_label("", 13, StudioTheme.TEXT_MUTED, 400)
	title_v.add_child(_subtitle_lbl)
	hdr.add_child(title_v)

	_header_extra = HBoxContainer.new()
	_header_extra.add_theme_constant_override("separation", 8)
	_header_extra.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_child(_header_extra)

	var close_row := HBoxContainer.new()
	close_row.add_theme_constant_override("separation", 8)
	close_row.alignment = BoxContainer.ALIGNMENT_CENTER
	close_row.add_child(StudioTheme.make_keycap("Esc"))
	var close_btn := StudioTheme.make_button("Close", "secondary", 36, 76)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		close_modal()
	)
	close_row.add_child(close_btn)
	hdr.add_child(close_row)

	outer_v.add_child(StudioTheme.make_divider_h())

	_main_scroll = ScrollContainer.new()
	_main_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer_v.add_child(_main_scroll)

	var scroll_pad := MarginContainer.new()
	scroll_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_pad.add_theme_constant_override("margin_right", 14)
	_main_scroll.add_child(scroll_pad)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 14)
	scroll_pad.add_child(_content_box)


func _open_with(title: String, subtitle: String, width: int = 980, height: int = 640, accent_col: Color = StudioTheme.ACCENT) -> void:
	for c in _content_box.get_children():
		c.queue_free()
	for c in _header_extra.get_children():
		c.queue_free()
	_shop_grid_box = null
	_shop_count_lbl = null
	_shop_theme_box = null
	_shop_rarity_box = null
	_shop_pager_box = null
	_main_scroll.scroll_vertical = 0
	_panel.custom_minimum_size = Vector2(width, height)
	_accent_sb.bg_color = accent_col
	_title_lbl.text = title
	_subtitle_lbl.text = subtitle
	_backdrop.visible = true
	_is_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Modern springy pop-in animation (subtle 0.94 -> 1.00 scale + backdrop fade!)
	_panel.pivot_offset = Vector2(float(width) * 0.5, float(height) * 0.5)
	_panel.scale = Vector2(0.94, 0.94)
	_panel.modulate.a = 0.0
	_backdrop.color.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_backdrop, "color:a", 0.64, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close_modal() -> void:
	if _is_spinning:
		return
	_backdrop.visible = false
	_is_open = false
	modal_closed.emit()


# ============================================================
# 1. BRICK SET SHOP — MODERN 3-COLUMN VISUAL BOX-ART STOREFRONT
# ============================================================

func open_shop(preset_theme: String = "", preset_search: String = "", preset_rarity: String = "") -> void:
	if not preset_theme.is_empty():
		_shop_theme = preset_theme
		_shop_page = 0
	if not preset_search.is_empty():
		_shop_search = preset_search
		_shop_page = 0
	if not preset_rarity.is_empty():
		_shop_rarity = preset_rarity
		_shop_page = 0

	var theme_cnt := GameState.THEME_ORDER.size() - 1
	_open_with(
		"Brick shop",
		"Official studio storefront · %d collectible sets across %d themes with real box previews" % [GameState.set_order.size(), theme_cnt],
		1200,
		740,
		StudioTheme.ACCENT
	)

	# Search + Balance Strip
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_content_box.add_child(top_bar)

	var search_input := LineEdit.new()
	search_input.text = _shop_search
	search_input.placeholder_text = "Search %d sets (Lamborghini, Ninjago, Minecraft, Orient Express, Falcon...)" % GameState.set_order.size()
	search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_input.custom_minimum_size = Vector2(360, 38)
	search_input.add_theme_font_override("font", StudioTheme.font_sans(400))
	search_input.add_theme_font_size_override("font_size", 14)
	search_input.add_theme_color_override("font_color", StudioTheme.TEXT_PRIMARY)
	search_input.add_theme_color_override("font_placeholder_color", StudioTheme.TEXT_MUTED)
	search_input.add_theme_color_override("caret_color", StudioTheme.ACCENT)
	search_input.add_theme_stylebox_override("normal", StudioTheme.make_panel_box(StudioTheme.BG_DEEP, StudioTheme.R_CTRL, 14, 8, StudioTheme.HAIRLINE_HI))
	search_input.add_theme_stylebox_override("focus", StudioTheme.make_panel_box(StudioTheme.BG_DEEP, StudioTheme.R_CTRL, 14, 8, StudioTheme.ACCENT))
	search_input.text_changed.connect(func(new_txt: String) -> void:
		_shop_search = new_txt
		_shop_page = 0
		_rebuild_shop_list()
	)
	top_bar.add_child(search_input)

	var clear_btn := StudioTheme.make_button("Reset", "secondary", 38, 76)
	clear_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_shop_search = ""
		_shop_theme = "All"
		_shop_rarity = "All"
		_shop_page = 0
		search_input.text = ""
		_rebuild_shop_filter_chips()
		_rebuild_shop_list()
	)
	top_bar.add_child(clear_btn)

	_shop_count_lbl = StudioTheme.make_label("", 13, StudioTheme.TEXT_SECONDARY, 500, true)
	top_bar.add_child(_shop_count_lbl)

	# Theme Chips
	_shop_theme_box = HFlowContainer.new()
	_shop_theme_box.add_theme_constant_override("h_separation", 6)
	_shop_theme_box.add_theme_constant_override("v_separation", 6)
	_content_box.add_child(_shop_theme_box)

	# Rarity Chips + Pager
	var rar_and_pager := HBoxContainer.new()
	rar_and_pager.add_theme_constant_override("separation", 12)
	rar_and_pager.alignment = BoxContainer.ALIGNMENT_CENTER
	_content_box.add_child(rar_and_pager)

	_shop_rarity_box = HBoxContainer.new()
	_shop_rarity_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_rarity_box.add_theme_constant_override("separation", 6)
	rar_and_pager.add_child(_shop_rarity_box)

	_shop_pager_box = HBoxContainer.new()
	_shop_pager_box.add_theme_constant_override("separation", 6)
	_shop_pager_box.alignment = BoxContainer.ALIGNMENT_CENTER
	rar_and_pager.add_child(_shop_pager_box)

	_content_box.add_child(StudioTheme.make_divider_h())

	_shop_grid_box = VBoxContainer.new()
	_shop_grid_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_grid_box.add_theme_constant_override("separation", 12)
	_content_box.add_child(_shop_grid_box)

	_rebuild_shop_filter_chips()
	_rebuild_shop_list()


func _rebuild_shop_filter_chips() -> void:
	if _shop_theme_box == null or _shop_rarity_box == null:
		return
	for c in _shop_theme_box.get_children():
		c.queue_free()
	for c in _shop_rarity_box.get_children():
		c.queue_free()

	for theme_name in GameState.THEME_ORDER:
		var t_count := GameState.get_sets_for_theme(theme_name).size()
		if t_count == 0:
			continue
		var is_active := (_shop_theme == theme_name)
		var btn := StudioTheme.make_button("%s (%d)" % [theme_name, t_count], "primary" if is_active else "secondary", 28, 0)
		btn.add_theme_font_size_override("font_size", 12)
		var cap_theme: String = theme_name
		btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_shop_theme = cap_theme
			_shop_page = 0
			_rebuild_shop_filter_chips()
			_rebuild_shop_list()
		)
		_shop_theme_box.add_child(btn)

	var rar_lbl := StudioTheme.make_label("Rarity", 12, StudioTheme.TEXT_MUTED, 500)
	rar_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rar_lbl.custom_minimum_size = Vector2(44, 0)
	_shop_rarity_box.add_child(rar_lbl)

	var rar_choices: Array[String] = ["All"]
	rar_choices.append_array(GameState.RARITY_ORDER)
	for r_key in rar_choices:
		var is_active := (_shop_rarity == r_key)
		var txt := "All tiers" if r_key == "All" else str(GameState.SET_RARITY_META[r_key]["label"])
		var btn := StudioTheme.make_button(txt, "accent" if (is_active and r_key != "All") else ("primary" if is_active else "secondary"), 28, 0)
		btn.add_theme_font_size_override("font_size", 12)
		var cap_r: String = r_key
		btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_shop_rarity = cap_r
			_shop_page = 0
			_rebuild_shop_filter_chips()
			_rebuild_shop_list()
		)
		_shop_rarity_box.add_child(btn)


func _rebuild_shop_list() -> void:
	if _shop_grid_box == null:
		return
	for c in _shop_grid_box.get_children():
		c.queue_free()
	if _shop_pager_box != null:
		for c in _shop_pager_box.get_children():
			c.queue_free()

	var q := _shop_search.strip_edges().to_lower()
	var matched_ids: Array[String] = []
	for sid in GameState.set_order:
		var sd := GameState.get_set(sid)
		if _shop_theme != "All" and str(sd.get("theme", "")) != _shop_theme:
			continue
		if _shop_rarity != "All" and str(sd.get("rarity", "")) != _shop_rarity:
			continue
		if not q.is_empty():
			var hay := ("%s %s %s %s" % [
				str(sd.get("name", "")),
				str(sd.get("subtitle", "")),
				str(sd.get("theme", "")),
				str(sd.get("description", "")),
			]).to_lower()
			if not (q in hay):
				continue
		matched_ids.append(sid)

	var total_pages := maxi(1, int(ceil(float(matched_ids.size()) / float(SHOP_PAGE_SIZE))))
	_shop_page = clampi(_shop_page, 0, total_pages - 1)
	var start_i := _shop_page * SHOP_PAGE_SIZE
	var end_i := mini(matched_ids.size(), start_i + SHOP_PAGE_SIZE)

	if _shop_count_lbl != null:
		_shop_count_lbl.text = "%d of %d sets  ·  Coins: %s" % [
			matched_ids.size(), GameState.set_order.size(), StudioTheme.format_int(GameState.coins)
		]

	if _shop_pager_box != null and total_pages > 1:
		var prev_b := StudioTheme.make_button("Prev", "secondary", 28, 56)
		prev_b.add_theme_font_size_override("font_size", 12)
		prev_b.disabled = _shop_page <= 0
		prev_b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_shop_page -= 1
			_main_scroll.scroll_vertical = 0
			_rebuild_shop_list()
		)
		_shop_pager_box.add_child(prev_b)
		_shop_pager_box.add_child(StudioTheme.make_label("Page %d / %d" % [_shop_page + 1, total_pages], 12, StudioTheme.TEXT_SECONDARY, 500, true))
		var next_b := StudioTheme.make_button("Next", "secondary", 28, 56)
		next_b.add_theme_font_size_override("font_size", 12)
		next_b.disabled = _shop_page >= total_pages - 1
		next_b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_shop_page += 1
			_main_scroll.scroll_vertical = 0
			_rebuild_shop_list()
		)
		_shop_pager_box.add_child(next_b)

	if matched_ids.is_empty():
		_shop_grid_box.add_child(StudioTheme.make_label("No sets match your current search or filter.", 14, StudioTheme.TEXT_MUTED, 400))
		return

	# Modern 4-Column Visual LEGO Storefront Grid (exact 4:3 uncropped real box covers!)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_shop_grid_box.add_child(grid)

	for idx in range(start_i, end_i):
		var sid: String = matched_ids[idx]
		grid.add_child(_make_shop_visual_card(sid))


func _make_shop_visual_card(sid: String) -> PanelContainer:
	var sdata := GameState.get_set(sid)
	var rmeta: Dictionary = GameState.SET_RARITY_META[sdata["rarity"]]
	var price := int(sdata.get("shop_price", 60))
	var can_afford := GameState.coins >= price
	var owned_cnt := GameState.owned_boxes.count(sid)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var base_sb := StudioTheme.make_panel_box(StudioTheme.BG_CARD, StudioTheme.R_CARD, 14, 14, StudioTheme.HAIRLINE)
	var hov_sb := StudioTheme.make_panel_box(StudioTheme.BG_RAISED, StudioTheme.R_CARD, 14, 14, rmeta["color"])
	card.add_theme_stylebox_override("panel", base_sb)
	card.mouse_entered.connect(func() -> void:
		card.add_theme_stylebox_override("panel", hov_sb)
	)
	card.mouse_exited.connect(func() -> void:
		card.add_theme_stylebox_override("panel", base_sb)
	)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	# Large crisp real 4:3 LEGO Box Art cover (zero cropping of LFL badge or piece count!)
	var art := StudioTheme.make_box_art_frame(sid, Vector2(0, 180), 10)
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(art)

	# Crisp bold set title line
	var title_l := StudioTheme.make_label(str(sdata["name"]), 14, StudioTheme.TEXT_PRIMARY, 600)
	title_l.clip_text = true
	v.add_child(title_l)

	# Theme + Rarity pills + Owned badge
	var tag_row := HBoxContainer.new()
	tag_row.add_theme_constant_override("separation", 6)
	tag_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	tag_row.add_child(StudioTheme.make_badge_pill(str(rmeta["label"]).to_upper(), rmeta["color"], 10))
	var th_lbl := StudioTheme.make_label(str(sdata.get("theme", "")), 12, StudioTheme.TEXT_MUTED, 500)
	th_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th_lbl.clip_text = true
	tag_row.add_child(th_lbl)
	if owned_cnt > 0:
		tag_row.add_child(StudioTheme.make_badge_pill("×%d OWNED" % owned_cnt, StudioTheme.POSITIVE, 10))
	v.add_child(tag_row)

	# Specs & Footer Row (Compact unclipped tabular readout + Buy Button!)
	var spec := StudioTheme.make_label("%d pcs · %d steps · +%d/s" % [
		int(sdata["brick_count"]), int(sdata["steps"]), int(rmeta["base_rate"])
	], 12, StudioTheme.TEXT_SECONDARY, 400, true)
	spec.clip_text = true
	v.add_child(spec)

	var buy_btn := StudioTheme.make_button("Buy set  ·  %s coins" % StudioTheme.format_int(price), "accent" if can_afford else "secondary", 38, 0)
	buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_btn.disabled = not can_afford
	var cap_id: String = sid
	buy_btn.pressed.connect(func() -> void:
		if GameState.buy_set(cap_id):
			AudioManager.play_cash_register()
			_rebuild_shop_list()
	)
	v.add_child(buy_btn)
	return card


# ============================================================
# 2. SEALED SET BOXES — 2-COLUMN VISUAL BOX-ART PICKER
# ============================================================

func open_box_selector() -> void:
	_open_with("Sealed set boxes", "Pick a sealed LEGO box from your shelf to unbox on the cutting mat", 980, 620, StudioTheme.POSITIVE)

	if GameState.owned_boxes.is_empty():
		var msg := StudioTheme.make_label("No sealed boxes in storage. Visit the Brick shop or Lucky roller on the left side of your studio to pick up a set.", 14, StudioTheme.TEXT_SECONDARY, 400)
		msg.autowrap_mode = TextServer.AUTOWRAP_WORD
		_content_box.add_child(msg)
		return

	var counts: Dictionary = {}
	for sid in GameState.owned_boxes:
		counts[sid] = int(counts.get(sid, 0)) + 1

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	_content_box.add_child(grid)

	for sid in counts.keys():
		var sdata := GameState.get_set(sid)
		var qty: int = counts[sid]
		var rmeta: Dictionary = GameState.SET_RARITY_META[sdata["rarity"]]

		var card := _make_card(StudioTheme.BG_CARD)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(hb)

		hb.add_child(StudioTheme.make_box_art_frame(sid, Vector2(156, 117), 10))

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		iv.add_theme_constant_override("separation", 6)

		var badge_r := HBoxContainer.new()
		badge_r.add_theme_constant_override("separation", 6)
		badge_r.add_child(StudioTheme.make_badge_pill(str(rmeta["label"]).to_upper(), rmeta["color"], 10))
		badge_r.add_child(StudioTheme.make_badge_pill("×%d SEALED" % qty, StudioTheme.POSITIVE, 10))
		iv.add_child(badge_r)

		var nl := StudioTheme.make_label(str(sdata["name"]), 16, StudioTheme.TEXT_PRIMARY, 600)
		nl.clip_text = true
		iv.add_child(nl)

		iv.add_child(StudioTheme.make_label("%d bricks · %d steps · Base %s" % [
			int(sdata["brick_count"]), int(sdata["steps"]), StudioTheme.format_int(int(rmeta["base_coins"]))
		], 12, StudioTheme.TEXT_SECONDARY, 400, true))

		var btn := StudioTheme.make_button("Unbox set", "primary", 36, 0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap_id: String = sid
		btn.pressed.connect(func() -> void:
			AudioManager.play_box_tear()
			_backdrop.visible = false
			_is_open = false
			box_selected_to_build.emit(cap_id)
		)
		iv.add_child(btn)
		hb.add_child(iv)
		grid.add_child(card)


# ============================================================
# 3. LUCKY BRICK ROLLER — LIVE BOX-ART CAPSULE REEL!
# ============================================================

func open_gacha_roller(preset_theme: String = "") -> void:
	if not preset_theme.is_empty():
		_roller_theme = preset_theme
	_open_with(
		"Lucky brick roller",
		"Spend %d coins for a mystery sealed box from all %d sets or target any theme capsule" % [GameState.GACHA_ROLL_COST, GameState.set_order.size()],
		1000,
		690,
		StudioTheme.CORAL
	)

	# Theme Capsule Pool Picker
	var cap_card := _make_card(StudioTheme.BG_CARD)
	var cap_v := VBoxContainer.new()
	cap_v.add_theme_constant_override("separation", 8)
	cap_card.add_child(cap_v)
	cap_v.add_child(StudioTheme.make_label("Select capsule pool", 12, StudioTheme.TEXT_MUTED, 500))

	var cap_flow := HFlowContainer.new()
	cap_flow.add_theme_constant_override("h_separation", 6)
	cap_flow.add_theme_constant_override("v_separation", 6)
	cap_v.add_child(cap_flow)

	for theme_name in GameState.THEME_ORDER:
		var cnt := GameState.get_sets_for_theme(theme_name).size()
		if cnt == 0:
			continue
		var is_sel := (_roller_theme == theme_name)
		var b_txt := ("All sets (%d)" % cnt) if theme_name == "All" else ("%s (%d)" % [theme_name, cnt])
		var tb := StudioTheme.make_button(b_txt, "primary" if is_sel else "secondary", 28, 0)
		tb.add_theme_font_size_override("font_size", 12)
		var cap_t: String = theme_name
		tb.pressed.connect(func() -> void:
			if _is_spinning:
				return
			AudioManager.play_ui_click()
			_roller_theme = cap_t
			open_gacha_roller()
		)
		cap_flow.add_child(tb)
	_content_box.add_child(cap_card)

	# Live Exact Odds Row
	var odds := GameState.get_theme_rarity_odds(_roller_theme)
	var odds_card := _make_card(StudioTheme.BG_CARD)
	var odds_row := HBoxContainer.new()
	odds_row.alignment = BoxContainer.ALIGNMENT_CENTER
	odds_row.add_theme_constant_override("separation", 18)
	odds_card.add_child(odds_row)
	for r_key in GameState.RARITY_ORDER:
		if not odds.has(r_key):
			continue
		var rm: Dictionary = GameState.SET_RARITY_META[r_key]
		var pct: float = float(odds[r_key])
		var pct_str := ("%.1f%%" % pct) if pct < 5.0 else ("%d%%" % int(round(pct)))
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 6)
		item.alignment = BoxContainer.ALIGNMENT_CENTER
		item.add_child(StudioTheme.make_dot(rm["color"], 8))
		item.add_child(StudioTheme.make_label("%s %s" % [rm["label"], pct_str], 13, StudioTheme.TEXT_SECONDARY, 400, true))
		odds_row.add_child(item)
	_content_box.add_child(odds_card)

	# Live Box-Art Reel Showcase!
	var pool_ids := GameState.get_sets_for_theme(_roller_theme)
	var sample_id: String = pool_ids[0] if not pool_ids.is_empty() else "crown_frog"
	var spin_card := _make_card(StudioTheme.BG_DEEP)
	spin_card.custom_minimum_size = Vector2(0, 198)

	var reel_hb := HBoxContainer.new()
	reel_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	reel_hb.add_theme_constant_override("separation", 24)
	spin_card.add_child(reel_hb)

	var art_wrap := PanelContainer.new()
	art_wrap.custom_minimum_size = Vector2(216, 162)
	art_wrap.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var art_sb := StudioTheme.make_panel_box(StudioTheme.BG_CARD, 12, 0, 0, StudioTheme.HAIRLINE_HI)
	art_sb.set_content_margin_all(0)
	art_wrap.add_theme_stylebox_override("panel", art_sb)
	reel_hb.add_child(art_wrap)

	var reel_tex := TextureRect.new()
	reel_tex.texture = BrickCatalog.get_set_box_art(sample_id)
	reel_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reel_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	reel_tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reel_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_wrap.add_child(reel_tex)

	var sv := VBoxContainer.new()
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_theme_constant_override("separation", 8)
	reel_hb.add_child(sv)

	var cap_label := "All-catalog capsule (%d sets)" % pool_ids.size() if _roller_theme == "All" else "%s capsule (%d sets)" % [_roller_theme, pool_ids.size()]
	var reel_rarity := StudioTheme.make_label(cap_label, 14, StudioTheme.TEXT_MUTED, 500)
	sv.add_child(reel_rarity)

	var reel_name := StudioTheme.make_label("Press spin to roll a set", 30, StudioTheme.TEXT_PRIMARY, 600)
	sv.add_child(reel_name)

	var reel_info := StudioTheme.make_label("Balance: %s coins  ·  Sealed boxes: %d" % [
		StudioTheme.format_int(GameState.coins), GameState.owned_boxes.size()
	], 13, StudioTheme.TEXT_SECONDARY, 400, true)
	sv.add_child(reel_info)
	_content_box.add_child(spin_card)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_content_box.add_child(btn_row)

	var spin_btn := StudioTheme.make_button("Spin capsule  ·  %d coins" % GameState.GACHA_ROLL_COST, "accent", 44, 260)
	spin_btn.disabled = GameState.coins < GameState.GACHA_ROLL_COST
	btn_row.add_child(spin_btn)

	spin_btn.pressed.connect(func() -> void:
		if _is_spinning:
			return
		var active_theme := _roller_theme
		var won_id := GameState.roll_mystery_set(active_theme)
		if won_id.is_empty():
			AudioManager.play_error()
			return
		_is_spinning = true
		spin_btn.disabled = true
		reel_info.text = "Spinning mystery capsule..."

		var spin_pool := GameState.get_sets_for_theme(active_theme)
		if spin_pool.is_empty():
			spin_pool = GameState.set_order.duplicate()
		var ticks := 18
		for i in range(ticks):
			var sid: String = spin_pool[randi() % spin_pool.size()]
			var sd := GameState.get_set(sid)
			var rm: Dictionary = GameState.SET_RARITY_META[sd["rarity"]]
			reel_rarity.text = "%s  ·  %s set" % [str(sd.get("theme", "")), rm["label"]]
			reel_rarity.add_theme_color_override("font_color", rm["color"])
			reel_name.text = str(sd["name"])
			reel_name.add_theme_color_override("font_color", StudioTheme.TEXT_PRIMARY)
			reel_tex.texture = BrickCatalog.get_set_box_art(sid)
			AudioManager.play_roulette_tick(0.88 + float(i) * 0.024)
			await get_tree().create_timer(0.042 + pow(float(i) / float(ticks), 2.2) * 0.18).timeout

		var win_data := GameState.get_set(won_id)
		var win_meta: Dictionary = GameState.SET_RARITY_META[win_data["rarity"]]
		reel_rarity.text = "Awarded  ·  %s set  ·  %s" % [win_meta["label"], str(win_data.get("theme", ""))]
		reel_rarity.add_theme_color_override("font_color", win_meta["color"])
		reel_name.text = str(win_data["name"])
		reel_name.add_theme_color_override("font_color", win_meta["color"])
		reel_tex.texture = BrickCatalog.get_set_box_art(won_id)
		art_wrap.pivot_offset = art_wrap.size * 0.5
		var pop := create_tween()
		pop.tween_property(art_wrap, "scale", Vector2(1.07, 1.07), 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		pop.tween_property(art_wrap, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		reel_info.text = "Added to sealed boxes  ·  %d bricks · Value %s  ·  Balance: %s" % [
			int(win_data["brick_count"]), StudioTheme.format_int(int(win_data["shop_price"])), StudioTheme.format_int(GameState.coins)
		]
		AudioManager.play_rarity_reveal(win_data["rarity"])
		_is_spinning = false
		spin_btn.disabled = GameState.coins < GameState.GACHA_ROLL_COST
	)


# ============================================================
# 4. MUSEUM PEDESTAL MANAGER (With Real Box Art + Quick Rename!)
# ============================================================

func open_pedestal_manager(pedestal_idx: int) -> void:
	_open_with(
		"%s  ·  Pedestal %d" % [GameState.museum_name, pedestal_idx + 1],
		"Exhibit a completed LEGO set inside this illuminated glass vitrine to earn passive coins",
		920,
		580,
		StudioTheme.ROYAL
	)

	var rename_btn := StudioTheme.make_button("Rename museum", "secondary", 36, 136)
	rename_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		open_museum_curator()
	)
	_header_extra.add_child(rename_btn)

	if GameState.museum_slots.has(pedestal_idx):
		var uid: String = GameState.museum_slots[pedestal_idx]
		var rec := GameState.get_build_by_uid(uid)
		var sdata := GameState.get_set(rec.get("set_id", ""))
		var q: String = str(rec.get("quality", "COMMON"))
		var qm: Dictionary = GameState.QUALITY_META.get(q, GameState.QUALITY_META["COMMON"])

		var card := _make_card(StudioTheme.BG_CARD)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 16)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(hb)

		hb.add_child(StudioTheme.make_box_art_frame(str(rec.get("set_id", "")), Vector2(148, 111), 10))

		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 6)
		var r1 := HBoxContainer.new()
		r1.add_theme_constant_override("separation", 8)
		r1.add_child(StudioTheme.make_badge_pill(str(qm["label"]).to_upper(), qm["color"], 11))
		r1.add_child(StudioTheme.make_label(str(sdata.get("name", "Set")), 18, StudioTheme.TEXT_PRIMARY, 600))
		v.add_child(r1)
		v.add_child(StudioTheme.make_label("%s  ·  Built in %s  ·  Earning +%d coins/sec" % [
			str(sdata.get("theme", "")), StudioTheme.format_time(float(rec.get("build_time", 0.0))), int(rec.get("coins_per_sec", 2))
		], 13, StudioTheme.TEXT_SECONDARY, 400, true))
		hb.add_child(v)

		var rem_btn := StudioTheme.make_button("Return to storage", "danger", 40, 156)
		rem_btn.pressed.connect(func() -> void:
			GameState.remove_build_from_pedestal(pedestal_idx)
			AudioManager.play_ui_click()
			pedestal_updated.emit(-1)
			open_pedestal_manager(pedestal_idx)
		)
		hb.add_child(rem_btn)
		_content_box.add_child(card)
		return

	var unplaced := GameState.get_unplaced_builds()
	if unplaced.is_empty():
		var msg := StudioTheme.make_label("No completed builds waiting in storage yet. Finish assembling any set at the build desk to exhibit it here.", 14, StudioTheme.TEXT_SECONDARY, 400)
		msg.autowrap_mode = TextServer.AUTOWRAP_WORD
		_content_box.add_child(msg)
		return

	for rec in unplaced:
		var sid: String = str(rec["set_id"])
		var sdata := GameState.get_set(sid)
		var q: String = str(rec.get("quality", "COMMON"))
		var qm: Dictionary = GameState.QUALITY_META.get(q, GameState.QUALITY_META["COMMON"])

		var card := _make_card(StudioTheme.BG_CARD)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 16)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(hb)

		hb.add_child(StudioTheme.make_box_art_frame(sid, Vector2(128, 96), 8))

		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 5)
		var r1 := HBoxContainer.new()
		r1.add_theme_constant_override("separation", 8)
		r1.add_child(StudioTheme.make_badge_pill(str(qm["label"]).to_upper(), qm["color"], 10))
		r1.add_child(StudioTheme.make_label(str(sdata["name"]), 16, StudioTheme.TEXT_PRIMARY, 600))
		v.add_child(r1)
		v.add_child(StudioTheme.make_label("%s  ·  %s set  ·  %d bricks  ·  Built in %s  ·  +%d/s" % [
			str(sdata.get("theme", "")),
			GameState.SET_RARITY_META[sdata["rarity"]]["label"],
			int(sdata["brick_count"]),
			StudioTheme.format_time(float(rec.get("build_time", 0.0))),
			int(rec["coins_per_sec"])
		], 13, StudioTheme.TEXT_SECONDARY, 400, true))
		hb.add_child(v)

		var place_btn := StudioTheme.make_button("Place on display", "primary", 40, 152)
		var cap_uid: String = rec["uid"]
		place_btn.pressed.connect(func() -> void:
			if GameState.place_build_on_pedestal(cap_uid, pedestal_idx):
				AudioManager.play_step_complete()
				pedestal_updated.emit(pedestal_idx)
				close_modal()
		)
		hb.add_child(place_btn)
		_content_box.add_child(card)


# ============================================================
# 5. MUSEUM CURATOR & RENAME MODAL (Live Sign Rename + 12-Slot Gallery Grid!)
# ============================================================

func open_museum_curator() -> void:
	_open_with(
		"Museum curator",
		"Customize your gallery's name on the grand exhibition signs and inspect all 12 display pedestals",
		1060,
		680,
		StudioTheme.ROYAL
	)

	# Rename Museum Bar
	var ren_card := _make_card(StudioTheme.BG_CARD)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	ren_card.add_child(rv)
	rv.add_child(StudioTheme.make_label("Museum name (displayed live on your gallery entrance & main hall wall)", 13, StudioTheme.TEXT_SECONDARY, 500))

	var inp_row := HBoxContainer.new()
	inp_row.add_theme_constant_override("separation", 10)
	rv.add_child(inp_row)

	var name_input := LineEdit.new()
	name_input.text = GameState.museum_name
	name_input.placeholder_text = "Enter your custom museum name..."
	name_input.max_length = 34
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_input.custom_minimum_size = Vector2(360, 40)
	name_input.add_theme_font_override("font", StudioTheme.font_sans(500))
	name_input.add_theme_font_size_override("font_size", 15)
	name_input.add_theme_color_override("font_color", StudioTheme.TEXT_PRIMARY)
	name_input.add_theme_color_override("caret_color", StudioTheme.ACCENT)
	name_input.add_theme_stylebox_override("normal", StudioTheme.make_panel_box(StudioTheme.BG_DEEP, StudioTheme.R_CTRL, 14, 8, StudioTheme.HAIRLINE_HI))
	name_input.add_theme_stylebox_override("focus", StudioTheme.make_panel_box(StudioTheme.BG_DEEP, StudioTheme.R_CTRL, 14, 8, StudioTheme.ROYAL))
	inp_row.add_child(name_input)

	var status_lbl := StudioTheme.make_label("", 12, StudioTheme.POSITIVE, 500)

	var save_btn := StudioTheme.make_button("Save name", "accent", 40, 128)
	save_btn.pressed.connect(func() -> void:
		var updated := GameState.set_museum_name(name_input.text)
		name_input.text = updated
		status_lbl.text = "Gallery sign updated to \"%s\"" % updated
		AudioManager.play_step_complete()
	)
	inp_row.add_child(save_btn)

	# Fun quick preset name chips
	var pre_row := HBoxContainer.new()
	pre_row.add_theme_constant_override("separation", 8)
	pre_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	pre_row.add_child(StudioTheme.make_label("Quick ideas:", 12, StudioTheme.TEXT_MUTED, 400))
	for idea in ["Grand Brick Gallery", "Master Builders Hall", "The Brick Vault", "Studio Showcase"]:
		var ib := StudioTheme.make_button(idea, "secondary", 28, 0)
		ib.add_theme_font_size_override("font_size", 12)
		var cap_idea: String = idea
		ib.pressed.connect(func() -> void:
			name_input.text = cap_idea
			var updated := GameState.set_museum_name(cap_idea)
			status_lbl.text = "Gallery sign updated to \"%s\"" % updated
			AudioManager.play_step_complete()
		)
		pre_row.add_child(ib)
	rv.add_child(pre_row)
	rv.add_child(status_lbl)
	_content_box.add_child(ren_card)

	# 12-Pedestal Visual Gallery Overview Grid (4 columns x 3 rows)
	_content_box.add_child(StudioTheme.make_label("Exhibition hall pedestals (%d / %d occupied  ·  +%d coins/sec)" % [
		GameState.museum_slots.size(), GameState.PEDESTAL_COUNT, int(round(GameState.get_passive_rate()))
	], 15, StudioTheme.TEXT_PRIMARY, 600))

	var p_grid := GridContainer.new()
	p_grid.columns = 4
	p_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_grid.add_theme_constant_override("h_separation", 12)
	p_grid.add_theme_constant_override("v_separation", 12)
	_content_box.add_child(p_grid)

	for i in range(GameState.PEDESTAL_COUNT):
		var slot_card := _make_card(StudioTheme.BG_CARD)
		slot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 6)
		slot_card.add_child(sv)

		if GameState.museum_slots.has(i):
			var rec := GameState.get_build_by_uid(str(GameState.museum_slots[i]))
			var sid: String = str(rec.get("set_id", ""))
			var sd := GameState.get_set(sid)
			var qm: Dictionary = GameState.QUALITY_META.get(str(rec.get("quality", "COMMON")), GameState.QUALITY_META["COMMON"])
			var art := StudioTheme.make_box_art_frame(sid, Vector2(0, 152), 8)
			art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sv.add_child(art)
			var tl := StudioTheme.make_label("P%d · %s" % [i + 1, str(sd.get("name", "Set"))], 13, StudioTheme.TEXT_PRIMARY, 500)
			tl.clip_text = true
			sv.add_child(tl)
			sv.add_child(StudioTheme.make_label("%s  ·  +%d/s" % [qm["label"], int(rec.get("coins_per_sec", 0))], 12, StudioTheme.POSITIVE, 500, true))
		else:
			var emp := PanelContainer.new()
			emp.custom_minimum_size = Vector2(0, 152)
			emp.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(StudioTheme.BG_DEEP, 8, 8, 8, StudioTheme.HAIRLINE))
			var el := StudioTheme.make_label("Pedestal %d\nEmpty" % (i + 1), 13, StudioTheme.TEXT_MUTED, 500)
			el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			el.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			emp.add_child(el)
			sv.add_child(emp)
			var m_btn := StudioTheme.make_button("Place set", "secondary", 30, 0)
			m_btn.add_theme_font_size_override("font_size", 12)
			var cap_i := i
			m_btn.pressed.connect(func() -> void:
				AudioManager.play_ui_click()
				open_pedestal_manager(cap_i)
			)
			sv.add_child(m_btn)
		p_grid.add_child(slot_card)


# ============================================================
# 6. COZY STUDIO BED — REST, SLEEP & TIME-OF-DAY SWITCHER!
# ============================================================

func open_bed_menu() -> void:
	var cur_tod_name: String = GameState.TIME_OF_DAY_NAMES[GameState.time_of_day]
	var rest_bonus := maxi(15, int(round(GameState.get_passive_rate() * 25.0)))
	_open_with(
		"Studio bed",
		"Current time: %s  ·  Take a cozy nap to shift studio lighting and collect +%s rested coins" % [cur_tod_name, StudioTheme.format_int(rest_bonus)],
		860,
		470,
		StudioTheme.LAVENDER
	)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_content_box.add_child(grid)

	var tod_descs := [
		["Golden Morning", "Warm sunrise beams across your oak desk and cutting mat", StudioTheme.ACCENT],
		["Bright Studio", "Crisp midday daylight ideal for inspecting intricate builds", StudioTheme.ROYAL],
		["Cozy Sunset", "Deep amber evening glow with soft gallery shadows", StudioTheme.CORAL],
		["Warm Night", "Peaceful twilight sky lit by your architect & bedside lamps", StudioTheme.LAVENDER],
	]
	for idx in range(tod_descs.size()):
		var item: Array = tod_descs[idx]
		var card := _make_card(StudioTheme.BG_CARD)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)

		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 8)
		hdr.add_child(StudioTheme.make_dot(item[2], 10))
		hdr.add_child(StudioTheme.make_label(item[0], 16, StudioTheme.TEXT_PRIMARY, 600))
		if idx == GameState.time_of_day:
			hdr.add_child(StudioTheme.make_badge_pill("NOW", item[2], 10))
		v.add_child(hdr)

		var dl := StudioTheme.make_label(item[1], 12, StudioTheme.TEXT_SECONDARY, 400)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		v.add_child(dl)

		var btn := StudioTheme.make_button("Sleep until %s  (+%s)" % [item[0], StudioTheme.format_int(rest_bonus)], "accent" if idx == (GameState.time_of_day + 1) % 4 else "secondary", 36, 0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap_tod := idx
		btn.pressed.connect(func() -> void:
			_backdrop.visible = false
			_is_open = false
			sleep_requested.emit(cap_tod)
		)
		v.add_child(btn)
		grid.add_child(card)

	var chill_row := HBoxContainer.new()
	chill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chill_row.add_theme_constant_override("separation", 12)
	_content_box.add_child(chill_row)

	var lie_btn := StudioTheme.make_button("Just lie down and relax in bed", "primary", 40, 248)
	lie_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_backdrop.visible = false
		_is_open = false
		lie_down_requested.emit()
	)
	chill_row.add_child(lie_btn)


# ============================================================
# 7. BUILDER'S LIBRARY — INTERACTIVE ILLUSTRATED HARDCOVER BOOK
# ============================================================

func open_library_book() -> void:
	var chapters := [
		{
			"title": "Chapter 1 · Supercars & Technic Engineering",
			"body": "Low-slung wedge noses, ribbed radiator grilles, and smoked canopy glass bring 1:8 collector hypercars to life. Build the Lamborghini Sián FKP 37, Bugatti Chiron, Ferrari Daytona SP3, or McLaren P1 — and watch your finished models rotate under gallery spotlights.",
			"featured": ["lamborghini_sian", "bugatti_chiron", "car_dom_charger"],
		},
		{
			"title": "Chapter 2 · Master Complex Mega-Builds",
			"body": "Our 20 Master Complex collector sets span up to 12 studs wide and pack 67 to 86 bricks across 14 to 15 steps — unpacking in 3 or 4 numbered plastic packs just like real flagship boxes. Each Master display generates +95 base coins/sec (up to +712/s in Mythic finish).",
			"featured": ["complex_orient_express", "complex_tower_bridge", "complex_ninjago_city_markets"],
		},
		{
			"title": "Chapter 3 · Ninjago Dragons, Mechs & Minecraft Worlds",
			"body": "From upturned golden pagoda eaves and swept dragon horns to blocky Overworld dioramas like The Creeper Mine and Crafting Table, you can target any theme capsule at the Lucky Brick Roller for 45 coins.",
			"featured": ["nin_source_dragon", "nin_cole_titan_mech", "mc_creeper_mine"],
		},
		{
			"title": "Chapter 4 · Pro Studio Building Tips",
			"body": "Hold Left-mouse to drag bricks smoothly from the tray onto the cutting mat, press R or Right-click while holding to rotate 90 degrees, and release to snap onto studs. Remember: you can build anywhere on the 15×9 cutting mat, and grab any misplaced brick to solve mistakes just like real life.",
			"featured": ["sw_millennium_falcon", "art_starry_night", "complex_grand_piano"],
		},
	]
	_library_page = clampi(_library_page, 0, chapters.size() - 1)
	var ch: Dictionary = chapters[_library_page]

	_open_with(
		"Builder's library",
		"Illustrated studio encyclopedia  ·  Page %d of %d" % [_library_page + 1, chapters.size()],
		980,
		630,
		StudioTheme.ACCENT
	)

	var page_card := _make_card(StudioTheme.BG_CARD)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 14)
	page_card.add_child(pv)

	pv.add_child(StudioTheme.make_label(str(ch["title"]), 20, StudioTheme.ACCENT, 600))
	var body_l := StudioTheme.make_label(str(ch["body"]), 14, StudioTheme.TEXT_PRIMARY, 400)
	body_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	pv.add_child(body_l)

	# 3 Illustrated Real Box Art plates for this chapter!
	var fig_row := HBoxContainer.new()
	fig_row.add_theme_constant_override("separation", 14)
	pv.add_child(fig_row)
	for sid in ch["featured"]:
		var sd := GameState.get_set(sid)
		var fv := VBoxContainer.new()
		fv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fv.add_theme_constant_override("separation", 6)
		var art := StudioTheme.make_box_art_frame(sid, Vector2(0, 206), 10)
		art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fv.add_child(art)
		var cap := StudioTheme.make_label("%s  ·  %d pcs" % [str(sd.get("name", sid)), int(sd.get("brick_count", 0))], 12, StudioTheme.TEXT_SECONDARY, 500, true)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fv.add_child(cap)
		fig_row.add_child(fv)

	_content_box.add_child(page_card)

	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 16)
	_content_box.add_child(nav)

	var prev_p := StudioTheme.make_button("Previous page", "secondary", 38, 136)
	prev_p.disabled = _library_page <= 0
	prev_p.pressed.connect(func() -> void:
		AudioManager.play_book_flip()
		_library_page -= 1
		open_library_book()
	)
	nav.add_child(prev_p)

	nav.add_child(StudioTheme.make_label("Page %d / %d" % [_library_page + 1, chapters.size()], 13, StudioTheme.TEXT_SECONDARY, 500, true))

	var next_p := StudioTheme.make_button("Next page", "primary", 38, 136)
	next_p.disabled = _library_page >= chapters.size() - 1
	next_p.pressed.connect(func() -> void:
		AudioManager.play_book_flip()
		_library_page += 1
		open_library_book()
	)
	nav.add_child(next_p)


# ============================================================
# 8. BUILDER PROFILE & STATS DASHBOARD ([Tab])
# ============================================================

func open_player_profile() -> void:
	_open_with(
		"Builder profile",
		"%s  ·  Lifetime studio stats and %d-set collection mastery" % [GameState.museum_name, GameState.set_order.size()],
		1140,
		700,
		StudioTheme.ACCENT
	)

	var rename_btn := StudioTheme.make_button("Rename museum", "secondary", 36, 136)
	rename_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		open_museum_curator()
	)
	_header_extra.add_child(rename_btn)

	# Row 1: Four equal-height Stat Cards
	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", 12)
	_content_box.add_child(stat_row)

	var rate := int(round(GameState.get_passive_rate()))
	stat_row.add_child(_make_stat_card(
		"Coins",
		StudioTheme.format_int(GameState.coins),
		"+%d/s from museum  ·  %s earned total" % [rate, StudioTheme.format_int(GameState.total_coins_earned)],
		StudioTheme.ACCENT
	))
	stat_row.add_child(_make_stat_card(
		"Sets built",
		str(GameState.total_sets_built),
		"%d of %d catalog designs completed" % [GameState.get_unique_sets_built_count(), GameState.set_order.size()],
		StudioTheme.TEXT_PRIMARY
	))
	stat_row.add_child(_make_stat_card(
		"Bricks placed",
		StudioTheme.format_int(GameState.total_bricks_snapped),
		"%d repositioned  ·  %s build time" % [GameState.total_bricks_removed, StudioTheme.format_time(GameState.total_build_seconds)],
		StudioTheme.TEXT_PRIMARY
	))
	stat_row.add_child(_make_stat_card(
		GameState.museum_name,
		"%d / %d" % [GameState.museum_slots.size(), GameState.PEDESTAL_COUNT],
		"%d in storage  ·  %d spins  ·  %d naps" % [GameState.get_unplaced_builds().size(), GameState.total_rolls_spun, GameState.total_naps_taken],
		StudioTheme.POSITIVE
	))

	# Row 2: 2-Column Split
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 16)
	split.custom_minimum_size = Vector2(0, 396)
	_content_box.add_child(split)

	# Left: Completed Builds Ledger
	var left_card := _make_card(StudioTheme.BG_CARD)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_stretch_ratio = 1.35
	split.add_child(left_card)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	left_card.add_child(lv)
	lv.add_child(StudioTheme.make_label("Completed builds", 15, StudioTheme.TEXT_PRIMARY, 600))

	if GameState.completed_builds.is_empty():
		lv.add_child(StudioTheme.make_label("No completed builds yet. Unbox a set at the build desk to record your first piece.", 13, StudioTheme.TEXT_MUTED, 400))
	else:
		var left_scroll := ScrollContainer.new()
		left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		lv.add_child(left_scroll)

		var rows_v := VBoxContainer.new()
		rows_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows_v.add_theme_constant_override("separation", 8)
		left_scroll.add_child(rows_v)

		var builds := GameState.completed_builds.duplicate()
		builds.reverse()
		for b in builds:
			var sid: String = str(b.get("set_id", ""))
			var sdata := GameState.get_set(sid)
			var q: String = str(b.get("quality", "COMMON"))
			var qm: Dictionary = GameState.QUALITY_META.get(q, GameState.QUALITY_META["COMMON"])
			var row := HBoxContainer.new()
			row.custom_minimum_size = Vector2(0, 44)
			row.add_theme_constant_override("separation", 10)
			row.alignment = BoxContainer.ALIGNMENT_CENTER

			row.add_child(StudioTheme.make_box_art_frame(sid, Vector2(56, 42), 6))

			var c1 := StudioTheme.make_label(str(sdata.get("name", "Set")), 14, StudioTheme.TEXT_PRIMARY, 500)
			c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c1.clip_text = true
			row.add_child(c1)

			row.add_child(StudioTheme.make_badge_pill(str(qm["label"]).to_upper(), qm["color"], 10))

			var c4 := StudioTheme.make_label("+%d/s" % int(b.get("coins_per_sec", 0)), 13, StudioTheme.POSITIVE, 500, true)
			c4.custom_minimum_size = Vector2(64, 0)
			c4.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(c4)

			var pidx := int(b.get("pedestal_idx", -1))
			var st_txt := ("P%d" % (pidx + 1)) if pidx != -1 else "Stored"
			var c5 := StudioTheme.make_label(st_txt, 12, StudioTheme.TEXT_PRIMARY if pidx != -1 else StudioTheme.TEXT_MUTED, 500, true)
			c5.custom_minimum_size = Vector2(48, 0)
			c5.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(c5)
			rows_v.add_child(row)

	# Right: Catalog & Mastery with Mini Box Art Thumbnails
	var right_card := _make_card(StudioTheme.BG_CARD)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_stretch_ratio = 1.15
	split.add_child(right_card)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right_card.add_child(rv)

	var r_hdr := HBoxContainer.new()
	r_hdr.add_theme_constant_override("separation", 8)
	r_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	var r_title := StudioTheme.make_label("Set catalog & mastery", 15, StudioTheme.TEXT_PRIMARY, 600)
	r_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_hdr.add_child(r_title)

	for pair in [["ALL", "All"], ["BUILT", "Built"], ["SEALED", "Sealed"]]:
		var f_key: String = pair[0]
		var f_btn := StudioTheme.make_button(pair[1], "primary" if _profile_filter == f_key else "secondary", 28, 56)
		f_btn.add_theme_font_size_override("font_size", 12)
		f_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_profile_filter = f_key
			open_player_profile()
		)
		r_hdr.add_child(f_btn)
	rv.add_child(r_hdr)
	rv.add_child(StudioTheme.make_divider_h())

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(right_scroll)

	var cat_pad := MarginContainer.new()
	cat_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cat_pad.add_theme_constant_override("margin_right", 14)
	right_scroll.add_child(cat_pad)

	var cat_list := VBoxContainer.new()
	cat_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cat_list.add_theme_constant_override("separation", 8)
	cat_pad.add_child(cat_list)

	var ordered_ids := GameState.set_order.duplicate()
	ordered_ids.sort_custom(func(a: String, b: String) -> bool:
		var a_built := int((GameState.set_mastery.get(a, {}) as Dictionary).get("count", 0))
		var b_built := int((GameState.set_mastery.get(b, {}) as Dictionary).get("count", 0))
		if (a_built > 0) != (b_built > 0):
			return a_built > 0
		var a_owned := GameState.owned_boxes.count(a)
		var b_owned := GameState.owned_boxes.count(b)
		if (a_owned > 0) != (b_owned > 0):
			return a_owned > 0
		return GameState.set_order.find(a) < GameState.set_order.find(b)
	)

	var shown := 0
	var total_matching := 0
	for sid in ordered_ids:
		var sd := GameState.get_set(sid)
		var rm: Dictionary = GameState.SET_RARITY_META[sd["rarity"]]
		var mastery: Dictionary = GameState.set_mastery.get(sid, {})
		var built_cnt := int(mastery.get("count", 0))
		var sealed_cnt := GameState.owned_boxes.count(sid)
		if _profile_filter == "BUILT" and built_cnt == 0:
			continue
		if _profile_filter == "SEALED" and sealed_cnt == 0:
			continue
		total_matching += 1
		if _profile_filter == "ALL" and built_cnt == 0 and sealed_cnt == 0 and shown >= 36:
			continue
		shown += 1

		var r_row := HBoxContainer.new()
		r_row.custom_minimum_size = Vector2(0, 44)
		r_row.add_theme_constant_override("separation", 10)
		r_row.alignment = BoxContainer.ALIGNMENT_CENTER
		r_row.add_child(StudioTheme.make_box_art_frame(sid, Vector2(56, 42), 6))

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		var name_l := StudioTheme.make_label(str(sd["name"]), 13, StudioTheme.TEXT_PRIMARY, 500)
		name_l.clip_text = true
		info.add_child(name_l)
		var sub := "%s · %s · %d pcs" % [str(sd.get("theme", "")), rm["label"], int(sd["brick_count"])]
		var sub_l := StudioTheme.make_label(sub, 11, StudioTheme.TEXT_MUTED, 400, true)
		sub_l.clip_text = true
		info.add_child(sub_l)
		r_row.add_child(info)

		var meta_txt := "%d built" % built_cnt
		if sealed_cnt > 0:
			meta_txt += " · %d box" % sealed_cnt
		r_row.add_child(StudioTheme.make_label(meta_txt, 12, StudioTheme.POSITIVE if built_cnt > 0 else StudioTheme.TEXT_MUTED, 500, true))
		cat_list.add_child(r_row)

	if shown == 0:
		cat_list.add_child(StudioTheme.make_label("No sets match this filter yet.", 13, StudioTheme.TEXT_MUTED, 400))
	elif total_matching > shown:
		cat_list.add_child(StudioTheme.make_label("Showing top %d of %d sets  ·  Browse all %d sets in the Brick shop" % [shown, total_matching, GameState.set_order.size()], 12, StudioTheme.TEXT_MUTED, 400))


# ============================================================
# 9. STUDIO CONTROLS GUIDE
# ============================================================

func open_help() -> void:
	_open_with("Studio controls", "Realistic unboxing, free-placement building, cozy room items & museum curation", 840, 580, StudioTheme.ACCENT)

	var sections := [
		["Studio movement", "WASD to walk, Shift to sprint, Mouse to look, Alt to toggle Lock/Free mouse (like Roblox), E or Left-click to interact with any station (Build Desk, Brick Shop, Lucky Roller, Bed, Bookshelf, Radio, Curator Podium, and Pedestals). Press Tab anytime for your Builder profile."],
		["Realistic unboxing", "Open the sealed box, click each numbered plastic pack once to cut its red tear strip, click again to pour bricks onto the desk, and click the printed Guide Map to scan it into Brick Guide OS."],
		["Free-placement building", "Hold Left-mouse on any brick in the tray, drag it onto the cutting mat, press R or Right-click while holding to rotate 90 degrees, and release to snap onto studs. Hold and drag placed bricks to adjust mistakes anytime."],
		["Cozy studio life", "Rest or sleep in your studio bed to switch between Morning, Daylight, Sunset, and Night while collecting rested museum coins, read the Builder's Library bookshelf, toggle cozy studio radio music, and rename your Museum at the Curator Podium."],
	]
	for item in sections:
		var card := _make_card(StudioTheme.BG_CARD)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		v.add_child(StudioTheme.make_label(item[0], 15, StudioTheme.TEXT_PRIMARY, 600))
		var b := StudioTheme.make_label(item[1], 13, StudioTheme.TEXT_SECONDARY, 400)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD
		v.add_child(b)
		card.add_child(v)
		_content_box.add_child(card)


# --- Helpers ---

func _make_card(bg: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", StudioTheme.make_panel_box(bg, StudioTheme.R_CARD, 18, 14, StudioTheme.HAIRLINE))
	return pc


func _make_stat_card(label_txt: String, figure_txt: String, sub_txt: String, fig_col: Color) -> PanelContainer:
	var pc := _make_card(StudioTheme.BG_CARD)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	pc.add_child(v)
	var l := StudioTheme.make_label(label_txt, 13, StudioTheme.TEXT_MUTED, 500)
	l.clip_text = true
	v.add_child(l)
	v.add_child(StudioTheme.make_label(figure_txt, 28, fig_col, 600, true))
	var s := StudioTheme.make_label(sub_txt, 12, StudioTheme.TEXT_SECONDARY, 400)
	s.clip_text = true
	v.add_child(s)
	return pc
