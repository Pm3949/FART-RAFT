class_name PartySelectionCard
extends Button
## Reusable bright party-game selection card with 3D thumbnail/swatch/icon, title, badge & selection ring.

@onready var _preview_bg: PanelContainer = $Margin/VBox/PreviewBg
@onready var _thumb_rect: TextureRect = $Margin/VBox/PreviewBg/Center/ThumbRect
@onready var _swatch_panel: Panel = $Margin/VBox/PreviewBg/Center/SwatchPanel
@onready var _icon: PartyIcon = $Margin/VBox/PreviewBg/Center/Icon
@onready var _badge_label: Label = $Margin/VBox/PreviewBg/BadgeAnchor/BadgeLabel
@onready var _title_label: Label = $Margin/VBox/TitleLabel
@onready var _sub_label: Label = $Margin/VBox/SubLabel

var _accent: Color = PartyUI.COL_ORANGE
var _tint: Color = Color("#F5F8FF")
var _is_selected: bool = false


func setup(
	title_text: String,
	subtitle_text: String = "",
	accent: Color = PartyUI.COL_ORANGE,
	tint: Color = Color("#F5F8FF"),
	thumb: Texture2D = null,
	swatch_color: Color = Color.TRANSPARENT,
	icon_id: String = ""
) -> void:
	_accent = accent
	_tint = tint
	if _title_label:
		_title_label.text = title_text
	if _sub_label:
		_sub_label.text = subtitle_text
		_sub_label.visible = not subtitle_text.is_empty()
	if _thumb_rect:
		_thumb_rect.texture = thumb
		_thumb_rect.visible = thumb != null
	if _swatch_panel:
		_swatch_panel.visible = (thumb == null and swatch_color.a > 0.05)
		if _swatch_panel.visible:
			var sw := StyleBoxFlat.new()
			sw.bg_color = swatch_color
			sw.border_color = Color("#FFFFFF")
			sw.set_border_width_all(4)
			sw.set_corner_radius_all(999)
			sw.shadow_color = Color(swatch_color.r, swatch_color.g, swatch_color.b, 0.42)
			sw.shadow_size = 10
			sw.shadow_offset = Vector2(0, 4)
			_swatch_panel.add_theme_stylebox_override("panel", sw)
	if _icon:
		_icon.visible = (thumb == null and swatch_color.a <= 0.05 and not icon_id.is_empty())
		if _icon.visible:
			_icon.icon_name = icon_id
			_icon.icon_color = accent
	_apply_visual_state()


func set_preview_icon_size(px: int) -> void:
	if _thumb_rect:
		_thumb_rect.custom_minimum_size = Vector2(px, px)
	if _swatch_panel:
		var sw_sz: int = clampi(px - 10, 28, 52)
		_swatch_panel.custom_minimum_size = Vector2(sw_sz, sw_sz)
	if _icon:
		_icon.custom_minimum_size = Vector2(clampi(px - 12, 24, 48), clampi(px - 12, 24, 48))


func set_thumbnail(thumb: Texture2D) -> void:
	if not _thumb_rect or thumb == null:
		return
	_thumb_rect.texture = thumb
	_thumb_rect.visible = true
	if _icon:
		_icon.visible = false
	if _swatch_panel:
		_swatch_panel.visible = false


func set_selected_state(selected: bool, badge_text: String = "") -> void:
	_is_selected = selected
	if _badge_label:
		if not badge_text.is_empty():
			_badge_label.text = badge_text
			_badge_label.visible = true
			var b_sb := StyleBoxFlat.new()
			b_sb.bg_color = _accent if selected else Color("#17233D")
			b_sb.set_corner_radius_all(999)
			b_sb.content_margin_left = 8.0
			b_sb.content_margin_right = 8.0
			b_sb.content_margin_top = 2.0
			b_sb.content_margin_bottom = 2.0
			_badge_label.add_theme_stylebox_override("normal", b_sb)
			_badge_label.add_theme_color_override("font_color", Color("#FFFFFF"))
		else:
			_badge_label.visible = false
	_apply_visual_state()


func _apply_visual_state() -> void:
	var border_col: Color = _accent if _is_selected else Color("#DCE6F7")
	var lip_col: Color = _accent.darkened(0.18) if _is_selected else Color("#C4D3EE")
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#FFFFFF")
	normal.border_color = border_col
	normal.border_width_left = 3 if _is_selected else 2
	normal.border_width_top = 3 if _is_selected else 2
	normal.border_width_right = 3 if _is_selected else 2
	normal.border_width_bottom = 6 if _is_selected else 4
	if _is_selected:
		normal.border_color = _accent
	normal.set_corner_radius_all(20)
	normal.shadow_color = Color(_accent.r, _accent.g, _accent.b, 0.25) if _is_selected else PartyUI.COL_SHADOW
	normal.shadow_size = 16 if _is_selected else 10
	normal.shadow_offset = Vector2(0, 6)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#FAFCFF")
	hover.border_color = _accent if _is_selected else PartyUI.COL_BLUE

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#F0F5FF")
	pressed.border_width_bottom = 2
	pressed.border_color = lip_col

	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("focus", hover)
	add_theme_stylebox_override("pressed", pressed)

	if _preview_bg:
		var p_sb := StyleBoxFlat.new()
		p_sb.bg_color = Color(_accent.r, _accent.g, _accent.b, 0.14) if _is_selected else _tint
		p_sb.set_corner_radius_all(14)
		_preview_bg.add_theme_stylebox_override("panel", p_sb)
