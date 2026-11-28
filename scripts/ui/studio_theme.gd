class_name StudioTheme
## Modern Fun + Clean Architectural Studio Design System for Lego For Life.
## Crisp Warm Graphite surfaces, joyful LEGO accent stripes, real 3D box-art framing,
## soft elevation shadows, tabular drafting numbers, and springy tactile hover/press motion.

# --- Neutral Ramp (Warm Graphite) ---
const BG_DEEP       := Color("#11100e")
const BG_SURFACE    := Color("#171614")
const BG_SURFACE_92 := Color(0.090, 0.086, 0.078, 0.94)
const BG_CARD       := Color("#1e1c19")
const BG_RAISED     := Color("#292622")
const BG_HOVER      := Color("#34302b")

# --- Hairline Borders ---
const HAIRLINE      := Color(0.95, 0.92, 0.87, 0.10)
const HAIRLINE_HI   := Color(0.95, 0.92, 0.87, 0.22)

# --- Text Roles ---
const TEXT_PRIMARY   := Color("#f5f0e6")
const TEXT_SECONDARY := Color("#b5aea2")
const TEXT_MUTED     := Color("#8e877c")

# --- Playful Restrained Accents ---
const ACCENT         := Color("#f0a228")
const ACCENT_HOVER   := Color("#ffb53d")
const ACCENT_INK     := Color("#161411")
const POSITIVE       := Color("#45cc8e")
const NEGATIVE       := Color("#eb5257")
const ROYAL          := Color("#4c9aff")
const LAVENDER       := Color("#b384f5")
const CORAL          := Color("#f06578")

# --- Nested Radii ---
const R_PANEL  := 18
const R_CARD   := 12
const R_CTRL   := 8
const R_KEYCAP := 5

static var _font_sans_reg: Font
static var _font_sans_med: Font
static var _font_mono_reg: Font
static var _font_mono_med: Font


static func font_sans(weight: int = 400) -> Font:
	if _font_sans_reg == null:
		# Use bundled open-source Instrument Sans TTFs so HTML5/Web & every OS render identically!
		_font_sans_reg = load("res://assets/fonts/InstrumentSans-Regular.ttf") as Font
		_font_sans_med = load("res://assets/fonts/InstrumentSans-Bold.ttf") as Font
		if _font_sans_reg == null:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Segoe UI", "Bahnschrift", "Arial"])
			sf.font_weight = 400
			_font_sans_reg = sf
		if _font_sans_med == null:
			var sfb := SystemFont.new()
			sfb.font_names = PackedStringArray(["Segoe UI", "Bahnschrift", "Arial"])
			sfb.font_weight = 600
			_font_sans_med = sfb
	return _font_sans_med if weight >= 500 else _font_sans_reg


static func font_mono(weight: int = 400) -> Font:
	if _font_mono_reg == null:
		# Use bundled open-source JetBrains Mono TTFs for tabular drafting numbers across Web & Desktop!
		_font_mono_reg = load("res://assets/fonts/JetBrainsMono-Regular.ttf") as Font
		_font_mono_med = load("res://assets/fonts/JetBrainsMono-Bold.ttf") as Font
		if _font_mono_reg == null:
			var mf := SystemFont.new()
			mf.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "Courier New"])
			mf.font_weight = 400
			_font_mono_reg = mf
		if _font_mono_med == null:
			var mfb := SystemFont.new()
			mfb.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "Courier New"])
			mfb.font_weight = 600
			_font_mono_med = mfb
	return _font_mono_med if weight >= 500 else _font_mono_reg


static func make_panel_box(bg: Color = BG_SURFACE_92, radius: int = R_PANEL, pad_x: int = 16, pad_y: int = 12, border: Color = HAIRLINE, shadow_sz: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if shadow_sz > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
		sb.shadow_size = shadow_sz
		sb.shadow_offset = Vector2(0, 8)
	return sb


static func make_label(text: String, size: int = 14, color: Color = TEXT_PRIMARY, weight: int = 400, is_mono: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_mono(weight) if is_mono else font_sans(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func make_badge_pill(text: String, tint: Color, font_sz: int = 11) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tint.r, tint.g, tint.b, 0.16)
	sb.border_color = Color(tint.r, tint.g, tint.b, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pc.add_theme_stylebox_override("panel", sb)
	var lbl := make_label(text, font_sz, tint.lerp(Color.WHITE, 0.22), 600, true)
	pc.add_child(lbl)
	return pc


static func make_box_art_frame(set_id: String, size_px: Vector2 = Vector2(128, 96), corner_r: int = 10) -> PanelContainer:
	## Displays a set's real 3D-rendered LEGO Box Art PNG inside a sleek framed container!
	var wrap := PanelContainer.new()
	wrap.custom_minimum_size = size_px
	wrap.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var sdata := GameState.get_set(set_id)
	var fallback_col := Color(str(sdata.get("box_color", "#26843c")))
	var sb := StyleBoxFlat.new()
	sb.bg_color = fallback_col.darkened(0.45)
	sb.border_color = HAIRLINE_HI
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(corner_r)
	sb.set_content_margin_all(0)
	wrap.add_theme_stylebox_override("panel", sb)

	var tex := BrickCatalog.get_set_box_art(set_id)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(tr)
	else:
		var lbl := make_label(str(int(sdata.get("brick_count", 0))), 18, TEXT_PRIMARY, 600, true)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		wrap.add_child(lbl)
	return wrap


static func make_keycap(key_text: String) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG_RAISED
	sb.border_color = HAIRLINE_HI
	sb.set_border_width_all(1)
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(R_KEYCAP)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pc.add_theme_stylebox_override("panel", sb)
	var l := make_label(key_text, 12, TEXT_SECONDARY, 500, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(l)
	return pc


static func make_dot(color: Color, sz: int = 8) -> Panel:
	var d := Panel.new()
	d.custom_minimum_size = Vector2(sz, sz)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(sz / 2)
	d.add_theme_stylebox_override("panel", sb)
	return d


static func make_divider_v(height: int = 20) -> ColorRect:
	var r := ColorRect.new()
	r.color = HAIRLINE_HI
	r.custom_minimum_size = Vector2(1, height)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


static func make_divider_h() -> ColorRect:
	var r := ColorRect.new()
	r.color = HAIRLINE
	r.custom_minimum_size = Vector2(0, 1)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


static func make_button(text: String, variant: String = "secondary", height: int = 36, min_w: int = 0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, height)
	b.add_theme_font_override("font", font_sans(500))
	b.add_theme_font_size_override("font_size", 14)

	var bg_norm := BG_RAISED
	var bg_hov := BG_HOVER
	var bg_prs := BG_CARD
	var border_norm := HAIRLINE_HI
	var txt_col := TEXT_PRIMARY

	match variant:
		"primary":
			bg_norm = TEXT_PRIMARY
			bg_hov = Color("#ffffff")
			bg_prs = Color("#ded6c8")
			border_norm = Color(1, 1, 1, 0.0)
			txt_col = ACCENT_INK
		"accent":
			bg_norm = ACCENT
			bg_hov = ACCENT_HOVER
			bg_prs = ACCENT.darkened(0.10)
			border_norm = Color(1, 1, 1, 0.0)
			txt_col = ACCENT_INK
		"royal":
			bg_norm = ROYAL
			bg_hov = ROYAL.lightened(0.12)
			bg_prs = ROYAL.darkened(0.10)
			border_norm = Color(1, 1, 1, 0.0)
			txt_col = Color("#0c111c")
		"ghost":
			bg_norm = Color(0, 0, 0, 0)
			bg_hov = BG_RAISED
			bg_prs = BG_CARD
			border_norm = Color(0, 0, 0, 0)
			txt_col = TEXT_SECONDARY
		"danger":
			bg_norm = Color(0.92, 0.32, 0.34, 0.16)
			bg_hov = Color(0.92, 0.32, 0.34, 0.28)
			bg_prs = Color(0.92, 0.32, 0.34, 0.36)
			border_norm = Color(0.92, 0.32, 0.34, 0.42)
			txt_col = Color("#f7b0b3")

	var norm := make_panel_box(bg_norm, R_CTRL, 14, 6, border_norm)
	var hov := make_panel_box(bg_hov, R_CTRL, 14, 6, HAIRLINE_HI if variant in ["secondary", "ghost"] else border_norm)
	var prs := make_panel_box(bg_prs, R_CTRL, 14, 6, border_norm)
	var dis := make_panel_box(BG_CARD, R_CTRL, 14, 6, HAIRLINE)

	b.add_theme_stylebox_override("normal", norm)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", prs)
	b.add_theme_stylebox_override("focus", hov)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_color_override("font_color", txt_col)
	b.add_theme_color_override("font_hover_color", txt_col)
	b.add_theme_color_override("font_pressed_color", txt_col)
	b.add_theme_color_override("font_focus_color", txt_col)
	b.add_theme_color_override("font_disabled_color", TEXT_MUTED)

	# Fun, crisp tactile hover lift (1.02) & springy press rebound (0.96 -> 1.00)!
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func() -> void:
		if b.disabled:
			return
		b.pivot_offset = b.size * 0.5
		AudioManager.play_ui_hover()
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.025, 1.025), 0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	b.mouse_exited.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.955, 0.955), 0.07).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	b.button_up.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	return b


static func format_time(sec: float) -> String:
	var s := maxi(0, int(floor(sec)))
	return "%02d:%02d" % [s / 60, s % 60]


static func format_int(n: int) -> String:
	var s := str(abs(n))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return ("-" + out) if n < 0 else out
