class_name PartyToggleRow
extends PanelContainer
## Reusable bright card row with icon, title, subtitle, and animated pill toggle switch.

signal toggled(pressed: bool)

@export var title_text: String = "Setting":
	set(v):
		title_text = v
		if _title_label:
			_title_label.text = v

@export var subtitle_text: String = "":
	set(v):
		subtitle_text = v
		if _sub_label:
			_sub_label.text = v
			_sub_label.visible = not v.is_empty()

@export var icon_name: String = "settings":
	set(v):
		icon_name = v
		if _icon:
			_icon.icon_name = v

@export var icon_tint: Color = Color("#19B5FE"):
	set(v):
		icon_tint = v
		_refresh_icon_badge()

@export var button_pressed: bool = true:
	set(v):
		if button_pressed == v:
			return
		button_pressed = v
		_update_switch_visual(true)

@onready var _icon_badge: PanelContainer = $HBox/IconBadge
@onready var _icon: PartyIcon = $HBox/IconBadge/Center/Icon
@onready var _title_label: Label = $HBox/TextCol/TitleLabel
@onready var _sub_label: Label = $HBox/TextCol/SubLabel
@onready var _switch_btn: Button = $HBox/SwitchBtn
@onready var _track: Panel = $HBox/SwitchBtn/Track
@onready var _knob: Panel = $HBox/SwitchBtn/Track/Knob
@onready var _state_label: Label = $HBox/SwitchBtn/Track/StateLabel

var _switch_tween: Tween


func _ready() -> void:
	add_theme_stylebox_override("panel", PartyUI.make_card_style(Color("#F8FAFF"), PartyUI.COL_BORDER, 18, 2, 14.0, 10.0, 6))
	if _title_label:
		_title_label.text = title_text
	if _sub_label:
		_sub_label.text = subtitle_text
		_sub_label.visible = not subtitle_text.is_empty()
	if _icon:
		_icon.icon_name = icon_name
	_refresh_icon_badge()
	if _switch_btn:
		_switch_btn.pressed.connect(_on_switch_clicked)
	_update_switch_visual(false)


func set_pressed_no_signal(pressed: bool) -> void:
	button_pressed = pressed
	_update_switch_visual(false)


func _on_switch_clicked() -> void:
	button_pressed = not button_pressed
	toggled.emit(button_pressed)


func _refresh_icon_badge() -> void:
	if _icon_badge:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(icon_tint.r, icon_tint.g, icon_tint.b, 0.14)
		sb.set_corner_radius_all(12)
		_icon_badge.add_theme_stylebox_override("panel", sb)
	if _icon:
		_icon.icon_color = icon_tint


func _update_switch_visual(animate: bool) -> void:
	if not _track or not _knob:
		return
	var track_sb := StyleBoxFlat.new()
	track_sb.bg_color = PartyUI.COL_GREEN if button_pressed else Color("#CBD8EE")
	track_sb.border_color = PartyUI.COL_GREEN.darkened(0.18) if button_pressed else Color("#B3C3DF")
	track_sb.set_border_width_all(2)
	track_sb.set_corner_radius_all(999)
	_track.add_theme_stylebox_override("panel", track_sb)

	var knob_sb := StyleBoxFlat.new()
	knob_sb.bg_color = Color("#FFFFFF")
	knob_sb.set_corner_radius_all(999)
	knob_sb.shadow_color = Color(0.09, 0.14, 0.24, 0.22)
	knob_sb.shadow_size = 5
	knob_sb.shadow_offset = Vector2(0, 2)
	_knob.add_theme_stylebox_override("panel", knob_sb)

	if _state_label:
		_state_label.text = "ON" if button_pressed else "OFF"
		_state_label.add_theme_color_override("font_color", Color("#FFFFFF") if button_pressed else PartyUI.COL_TEXT_MUTED)
		_state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if button_pressed else HORIZONTAL_ALIGNMENT_RIGHT

	var target_x: float = 34.0 if button_pressed else 4.0
	if animate and is_inside_tree():
		if _switch_tween and _switch_tween.is_running():
			_switch_tween.kill()
		_switch_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_switch_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_switch_tween.tween_property(_knob, "position:x", target_x, 0.16)
	else:
		_knob.position.x = target_x
