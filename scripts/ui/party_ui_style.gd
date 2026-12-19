class_name PartyUI
extends RefCounted
## Global FART RAFT tropical party-game design tokens, StyleBox builders, and UI animations.

const COL_ORANGE: Color = Color("#FF6B35")
const COL_YELLOW: Color = Color("#FFD166")
const COL_BLUE: Color = Color("#19B5FE")
const COL_GREEN: Color = Color("#39D98A")
const COL_PURPLE: Color = Color("#9B6DFF")
const COL_BG: Color = Color("#F5F8FF")
const COL_TEXT: Color = Color("#17233D")
const COL_TEXT_MUTED: Color = Color("#5A6B8C")
const COL_CARD: Color = Color("#FFFFFF")
const COL_CORAL: Color = Color("#FF4D6D")
const COL_BORDER: Color = Color("#DCE6F7")
const COL_BORDER_STRONG: Color = Color("#C2D4F0")
const COL_SHADOW: Color = Color(0.09, 0.14, 0.24, 0.18)
const COL_NAVY: Color = Color("#162038")
const COL_NAVY_GLASS: Color = Color(0.09, 0.14, 0.26, 0.84)
const COL_PURPLE_CARD: Color = Color("#6B4CE6")
const COL_PURPLE_DARK: Color = Color("#41279B")
const COL_GOLD: Color = Color("#FFB703")
const COL_AQUA: Color = Color("#00D4FF")

const VARIANT_PALETTES: Dictionary = {
	"orange": {
		"bg": Color("#FF6B35"),
		"hover": Color("#FF7F50"),
		"pressed": Color("#E55320"),
		"lip": Color("#C74214"),
		"text": Color("#FFFFFF"),
		"outline": Color(0.45, 0.12, 0.02, 0.55),
		"shadow": Color(1.0, 0.42, 0.21, 0.30),
	},
	"green": {
		"bg": Color("#39D98A"),
		"hover": Color("#4DE399"),
		"pressed": Color("#28B971"),
		"lip": Color("#1E9B5D"),
		"text": Color("#FFFFFF"),
		"outline": Color(0.04, 0.32, 0.16, 0.55),
		"shadow": Color(0.22, 0.85, 0.54, 0.30),
	},
	"blue": {
		"bg": Color("#19B5FE"),
		"hover": Color("#3AC2FF"),
		"pressed": Color("#0B9CE0"),
		"lip": Color("#087CB5"),
		"text": Color("#FFFFFF"),
		"outline": Color(0.02, 0.24, 0.45, 0.55),
		"shadow": Color(0.10, 0.71, 1.0, 0.30),
	},
	"purple": {
		"bg": Color("#9B6DFF"),
		"hover": Color("#AD85FF"),
		"pressed": Color("#8252EB"),
		"lip": Color("#6738CC"),
		"text": Color("#FFFFFF"),
		"outline": Color(0.20, 0.08, 0.46, 0.55),
		"shadow": Color(0.61, 0.43, 1.0, 0.30),
	},
	"yellow": {
		"bg": Color("#FFD166"),
		"hover": Color("#FFDC85"),
		"pressed": Color("#F0B83C"),
		"lip": Color("#D1971B"),
		"text": Color("#17233D"),
		"outline": Color(1.0, 1.0, 1.0, 0.0),
		"shadow": Color(1.0, 0.82, 0.40, 0.34),
	},
	"coral": {
		"bg": Color("#FF4D6D"),
		"hover": Color("#FF6682"),
		"pressed": Color("#DE3554"),
		"lip": Color("#B8203D"),
		"text": Color("#FFFFFF"),
		"outline": Color(0.42, 0.05, 0.14, 0.55),
		"shadow": Color(1.0, 0.30, 0.43, 0.30),
	},
	"white": {
		"bg": Color("#FFFFFF"),
		"hover": Color("#F5F8FF"),
		"pressed": Color("#E8EFFC"),
		"lip": Color("#C9D7F0"),
		"text": Color("#17233D"),
		"outline": Color(1.0, 1.0, 1.0, 0.0),
		"shadow": Color(0.09, 0.14, 0.24, 0.12),
	},
	"ghost": {
		"bg": Color("#EEF4FF"),
		"hover": Color("#E0ECFF"),
		"pressed": Color("#D1E2FF"),
		"lip": Color("#B7CEF5"),
		"text": Color("#17233D"),
		"outline": Color(1.0, 1.0, 1.0, 0.0),
		"shadow": Color(0.09, 0.14, 0.24, 0.08),
	},
	"yellow_cta": {
		"bg": Color("#FFD23F"),
		"hover": Color("#FFE066"),
		"pressed": Color("#F0B418"),
		"lip": Color("#C47D00"),
		"text": Color("#FFFFFF"),
		"outline": Color(0.32, 0.16, 0.0, 0.85),
		"shadow": Color(1.0, 0.72, 0.08, 0.42),
	},
	"pink": {
		"bg": Color("#FF47A3"),
		"hover": Color("#FF66B3"),
		"pressed": Color("#DB2782"),
		"lip": Color("#A8125E"),
		"text": Color("#FFFFFF"),
		"outline": Color(0.38, 0.04, 0.20, 0.75),
		"shadow": Color(1.0, 0.28, 0.64, 0.35),
	},
	"navy": {
		"bg": Color("#1D2B4D"),
		"hover": Color("#2A3D6B"),
		"pressed": Color("#141E38"),
		"lip": Color("#0B1124"),
		"text": Color("#FFFFFF"),
		"outline": Color(0.04, 0.07, 0.14, 0.70),
		"shadow": Color(0.05, 0.09, 0.20, 0.28),
	},
	"aqua": {
		"bg": Color(0.08, 0.79, 0.98, 0.95),
		"hover": Color(0.24, 0.85, 1.0, 0.98),
		"pressed": Color(0.04, 0.65, 0.84, 0.95),
		"lip": Color(0.02, 0.44, 0.64, 1.0),
		"text": Color("#FFFFFF"),
		"outline": Color(0.02, 0.20, 0.36, 0.80),
		"shadow": Color(0.0, 0.78, 1.0, 0.34),
	},
}


static func make_card_style(
	bg: Color = COL_CARD,
	border: Color = COL_BORDER,
	radius: int = 24,
	border_px: int = 2,
	pad_x: float = 20.0,
	pad_y: float = 18.0,
	shadow_px: int = 22
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_px)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = COL_SHADOW
	sb.shadow_size = shadow_px
	sb.shadow_offset = Vector2(0, 8)
	return sb


static func make_pill_style(
	bg: Color = COL_CARD,
	border: Color = COL_BORDER,
	pad_x: float = 14.0,
	pad_y: float = 6.0,
	border_px: int = 2
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_px)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0.09, 0.14, 0.24, 0.10)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func make_button_style(
	bg: Color,
	lip_color: Color,
	radius: int = 18,
	pad_x: float = 16.0,
	pad_y: float = 10.0,
	bottom_lip: int = 5,
	shadow_col: Color = COL_SHADOW,
	is_pressed: bool = false
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = lip_color
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2 if is_pressed else bottom_lip
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y + (2.0 if is_pressed else 0.0)
	sb.content_margin_bottom = maxf(4.0, pad_y - (1.0 if is_pressed else 0.0))
	if not is_pressed:
		sb.shadow_color = shadow_col
		sb.shadow_size = 12
		sb.shadow_offset = Vector2(0, 5)
	return sb


static func apply_button_variant(
	btn: Button,
	variant: String,
	radius: int = 18,
	pad_x: float = 16.0,
	pad_y: float = 10.0,
	bottom_lip: int = 5
) -> void:
	if not btn:
		return
	var pal: Dictionary = VARIANT_PALETTES.get(variant, VARIANT_PALETTES["blue"])
	var normal_sb := make_button_style(pal["bg"], pal["lip"], radius, pad_x, pad_y, bottom_lip, pal["shadow"], false)
	var hover_sb := make_button_style(pal["hover"], pal["lip"], radius, pad_x, pad_y, bottom_lip, pal["shadow"], false)
	var pressed_sb := make_button_style(pal["pressed"], pal["lip"], radius, pad_x, pad_y, bottom_lip, pal["shadow"], true)
	var disabled_sb := make_button_style(Color("#E8EEF8"), Color("#CFD9EC"), radius, pad_x, pad_y, 2, Color(0, 0, 0, 0), false)
	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("focus", hover_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	var txt_col: Color = pal["text"]
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col)
	btn.add_theme_color_override("font_pressed_color", txt_col)
	btn.add_theme_color_override("font_focus_color", txt_col)
	btn.add_theme_color_override("font_disabled_color", Color("#93A3BF"))
	btn.add_theme_color_override("font_outline_color", pal["outline"])
	var has_outline: bool = pal["outline"].a > 0.05
	btn.add_theme_constant_override("outline_size", 4 if has_outline else 0)


static func make_arcade_panel_style(
	bg: Color = COL_PURPLE_CARD,
	border: Color = COL_PURPLE_DARK,
	radius: int = 26,
	pad_x: float = 22.0,
	pad_y: float = 20.0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 4
	sb.border_width_top = 4
	sb.border_width_right = 4
	sb.border_width_bottom = 9
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0.05, 0.07, 0.16, 0.42)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, 10)
	return sb


static func make_ribbon_style(
	bg: Color = COL_BLUE,
	lip: Color = Color("#087CB5"),
	radius: int = 18
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = lip
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 26.0
	sb.content_margin_right = 26.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	sb.shadow_color = Color(0.04, 0.08, 0.20, 0.28)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 5)
	return sb


static func style_outlined_label(
	lbl: Label,
	font_size: int = 18,
	font_color: Color = Color.WHITE,
	outline_color: Color = Color(0.08, 0.13, 0.28, 0.90),
	outline_px: int = 5
) -> void:
	if not lbl:
		return
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", font_color)
	lbl.add_theme_color_override("font_outline_color", outline_color)
	lbl.add_theme_constant_override("outline_size", outline_px)
	lbl.add_theme_color_override("font_shadow_color", Color(0.04, 0.08, 0.18, 0.38))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 2)


static func set_chip_selected(btn: Button, selected: bool, active_variant: String = "orange") -> void:
	if not btn:
		return
	btn.modulate = Color.WHITE
	if selected:
		apply_button_variant(btn, active_variant, 15, 12.0, 8.0, 4)
	else:
		apply_button_variant(btn, "ghost", 15, 12.0, 8.0, 3)


static func make_progress_bg(bg: Color = Color("#E4ECFA"), border: Color = Color("#CBD9F0"), radius: int = 999) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	return sb


static func make_progress_fill(fill: Color = COL_GREEN, radius: int = 999) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(radius)
	return sb


static func wire_button_juice(root: Node) -> void:
	if not root:
		return
	for n: Node in root.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if not b or b.has_meta(&"party_juiced"):
			continue
		b.set_meta(&"party_juiced", true)
		b.pivot_offset = b.size * 0.5
		b.resized.connect(func() -> void:
			b.pivot_offset = b.size * 0.5
		)
		b.mouse_entered.connect(func() -> void:
			if not b.disabled:
				var tw := b.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(b, "scale", Vector2(1.04, 1.04), 0.11)
		)
		b.mouse_exited.connect(func() -> void:
			var tw := b.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(b, "scale", Vector2.ONE, 0.10)
		)
		b.button_down.connect(func() -> void:
			if not b.disabled:
				var tw := b.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(b, "scale", Vector2(0.95, 0.95), 0.06)
		)
		b.button_up.connect(func() -> void:
			var target: Vector2 = Vector2(1.03, 1.03) if b.is_hovered() and not b.disabled else Vector2.ONE
			var tw := b.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(b, "scale", target, 0.12)
		)


static func animate_panel_in(panel: Control, slide_offset: Vector2 = Vector2(0, 14)) -> void:
	if not panel:
		return
	panel.visible = true
	panel.pivot_offset = panel.size * 0.5
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.96, 0.96)
	var tw := panel.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.18)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.22)
	if slide_offset != Vector2.ZERO:
		var base_pos := panel.position
		panel.position = base_pos + slide_offset
		tw.tween_property(panel, "position", base_pos, 0.22)
