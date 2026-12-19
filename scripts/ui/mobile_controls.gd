class_name MobileControls
extends Control
## Multi-touch tropical party mobile controls: virtual joystick + Fart, Boost, Jump, Slap pads.

signal joystick_changed(vec: Vector2)
signal fart_held_changed(held: bool)
signal boost_held_changed(held: bool)
signal jump_triggered()
signal slap_triggered()

@export var joystick_radius: float = 68.0
@export var show_on_desktop: bool = true

@onready var _joy_area: Control = $JoystickArea
@onready var _joy_glow: Panel = $JoystickArea/JoystickGlow
@onready var _joy_base: Control = $JoystickArea/JoystickBase
@onready var _joy_knob: Control = $JoystickArea/JoystickBase/JoystickKnob
@onready var _action_buttons: Control = $ActionButtons
@onready var _fart_btn: Button = $ActionButtons/FartButton
@onready var _boost_btn: Button = $ActionButtons/BoostButton
@onready var _jump_btn: Button = $ActionButtons/JumpButton
@onready var _slap_btn: Button = $ActionButtons/SlapButton
@onready var _role_pill: PanelContainer = $ActionButtons/RolePill
@onready var _role_icon: PartyIcon = $ActionButtons/RolePill/HBox/RoleIcon
@onready var _role_hint_label: Label = $ActionButtons/RolePill/HBox/RoleHintLabel

var _joy_finger_id: int = -1
var _joy_vec: Vector2 = Vector2.ZERO
var _touch_buttons: Dictionary = {} # finger_index (int) -> Button
var _touch_fart_held: bool = false
var _touch_boost_held: bool = false
var _last_touch_msec: int = -1000
var _knob_tween: Tween


func _ready() -> void:
	visible = show_on_desktop or OS.has_feature("mobile")
	_reset_knob(false)
	if _joy_glow:
		_joy_glow.pivot_offset = _joy_glow.size * 0.5
		_joy_glow.modulate.a = 0.45
	_wire_pad_feedback(_fart_btn)
	_wire_pad_feedback(_boost_btn)
	_wire_pad_feedback(_jump_btn)
	_wire_pad_feedback(_slap_btn)

	visibility_changed.connect(func() -> void:
		if not visible:
			_release_all_inputs()
	)
	if get_viewport():
		get_viewport().size_changed.connect(_on_viewport_resized)
		_on_viewport_resized.call_deferred()

	if _fart_btn:
		_fart_btn.button_down.connect(func() -> void:
			if not _touch_fart_held and not _is_recent_touch():
				fart_held_changed.emit(true)
		)
		_fart_btn.button_up.connect(func() -> void:
			if not _touch_fart_held and not _is_recent_touch():
				fart_held_changed.emit(false)
		)
	if _boost_btn:
		_boost_btn.button_down.connect(func() -> void:
			if not _touch_boost_held and not _is_recent_touch():
				boost_held_changed.emit(true)
		)
		_boost_btn.button_up.connect(func() -> void:
			if not _touch_boost_held and not _is_recent_touch():
				boost_held_changed.emit(false)
		)
	if _jump_btn:
		_jump_btn.pressed.connect(func() -> void:
			if not _is_recent_touch():
				jump_triggered.emit()
		)
	if _slap_btn:
		_slap_btn.pressed.connect(func() -> void:
			if not _is_recent_touch():
				slap_triggered.emit()
		)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all_inputs()


func _release_all_inputs() -> void:
	if _joy_finger_id != -1:
		_joy_finger_id = -1
		_joy_vec = Vector2.ZERO
		_set_joy_active(false)
		_reset_knob(false)
		joystick_changed.emit(Vector2.ZERO)
	for btn_var: Variant in _touch_buttons.values():
		var b := btn_var as Button
		if is_instance_valid(b):
			_set_pad_held(b, false)
	_touch_buttons.clear()
	_sync_touch_hold_buttons()


func _on_viewport_resized() -> void:
	var vp := get_viewport()
	var vp_size: Vector2 = vp.get_visible_rect().size if vp else Vector2(1280, 720)
	var compact: bool = vp_size.y < 500.0 or vp_size.x < 960.0
	var s: float = 0.86 if compact else 1.0
	if _joy_area:
		_joy_area.pivot_offset = Vector2(0.0, _joy_area.size.y)
		_joy_area.scale = Vector2(s, s)
	if _action_buttons:
		_action_buttons.pivot_offset = _action_buttons.size
		_action_buttons.scale = Vector2(s, s)


func _wire_pad_feedback(btn: Button) -> void:
	if not btn:
		return
	btn.pivot_offset = btn.size * 0.5
	btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
	btn.button_down.connect(func() -> void:
		_set_pad_held(btn, true)
	)
	btn.button_up.connect(func() -> void:
		_set_pad_held(btn, false)
	)


func _set_pad_held(btn: Button, held: bool) -> void:
	if not is_instance_valid(btn):
		return
	btn.pivot_offset = btn.size * 0.5
	var tw := btn.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if held:
		tw.tween_property(btn, "scale", Vector2(0.90, 0.90), 0.06)
		tw.parallel().tween_property(btn, "modulate", Color(1.08, 1.08, 1.08, 1.0), 0.06)
	else:
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.12)
		tw.parallel().tween_property(btn, "modulate", Color.WHITE, 0.12)


func _is_recent_touch() -> bool:
	return (Time.get_ticks_msec() - _last_touch_msec) < 150


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		_last_touch_msec = Time.get_ticks_msec()
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			if _joy_finger_id == -1 and _is_point_in_joystick(touch.position):
				_joy_finger_id = touch.index
				_set_joy_active(true)
				_update_joystick(touch.position)
				get_viewport().set_input_as_handled()
				return
			var hit_btn: Button = _find_action_button_at(touch.position)
			if hit_btn:
				_touch_buttons[touch.index] = hit_btn
				_set_pad_held(hit_btn, true)
				if hit_btn == _jump_btn:
					jump_triggered.emit()
				elif hit_btn == _slap_btn:
					slap_triggered.emit()
				_sync_touch_hold_buttons()
				get_viewport().set_input_as_handled()
		else:
			if touch.index == _joy_finger_id:
				_joy_finger_id = -1
				_joy_vec = Vector2.ZERO
				_set_joy_active(false)
				_reset_knob(true)
				joystick_changed.emit(Vector2.ZERO)
				get_viewport().set_input_as_handled()
			elif _touch_buttons.has(touch.index):
				var btn: Button = _touch_buttons[touch.index]
				_touch_buttons.erase(touch.index)
				_set_pad_held(btn, false)
				_sync_touch_hold_buttons()
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _joy_finger_id:
			_update_joystick(drag.position)
			get_viewport().set_input_as_handled()


func _find_action_button_at(screen_pos: Vector2) -> Button:
	for btn: Button in [_fart_btn, _boost_btn, _jump_btn, _slap_btn]:
		if btn and btn.is_visible_in_tree():
			var rect: Rect2 = btn.get_global_rect()
			var center: Vector2 = rect.get_center()
			var radius: float = (minf(rect.size.x, rect.size.y) * 0.5) + 6.0
			if screen_pos.distance_to(center) <= radius:
				return btn
	return null


func _sync_touch_hold_buttons() -> void:
	var fart_now: bool = false
	var boost_now: bool = false
	for btn_var: Variant in _touch_buttons.values():
		if btn_var == _fart_btn:
			fart_now = true
		elif btn_var == _boost_btn:
			boost_now = true
	if fart_now != _touch_fart_held:
		_touch_fart_held = fart_now
		fart_held_changed.emit(_touch_fart_held)
	if boost_now != _touch_boost_held:
		_touch_boost_held = boost_now
		boost_held_changed.emit(_touch_boost_held)


func _is_point_in_joystick(screen_pos: Vector2) -> bool:
	if not _joy_base:
		return false
	var center: Vector2 = _joy_base.global_position + _joy_base.size * 0.5
	return screen_pos.distance_to(center) <= joystick_radius * 1.6


func _update_joystick(screen_pos: Vector2) -> void:
	if not _joy_base or not _joy_knob:
		return
	var center: Vector2 = _joy_base.global_position + _joy_base.size * 0.5
	var delta: Vector2 = screen_pos - center
	if delta.length() > joystick_radius:
		delta = delta.normalized() * joystick_radius
	_joy_knob.position = (_joy_base.size * 0.5) - (_joy_knob.size * 0.5) + delta
	_joy_vec = Vector2(delta.x / joystick_radius, delta.y / joystick_radius)
	joystick_changed.emit(_joy_vec)


func set_role_hint(role_text: String) -> void:
	if _role_hint_label:
		_role_hint_label.text = role_text
	var icon_id: String = "cloud"
	var accent: Color = PartyUI.COL_YELLOW
	match role_text:
		"ACCELERATE":
			icon_id = "up"
			accent = PartyUI.COL_GREEN
		"BRAKE":
			icon_id = "down"
			accent = PartyUI.COL_CORAL
		"STEER LEFT":
			icon_id = "left"
			accent = PartyUI.COL_BLUE
		"STEER RIGHT":
			icon_id = "right"
			accent = PartyUI.COL_PURPLE
	if _role_icon:
		_role_icon.icon_name = icon_id
		_role_icon.icon_color = accent
	if _role_pill:
		var sb := _role_pill.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			sb.border_color = accent


func _set_joy_active(active: bool) -> void:
	if not _joy_glow:
		return
	_joy_glow.pivot_offset = _joy_glow.size * 0.5
	var tw := _joy_glow.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_joy_glow, "modulate:a", 1.0 if active else 0.45, 0.12)
	tw.parallel().tween_property(_joy_glow, "scale", Vector2(1.08, 1.08) if active else Vector2.ONE, 0.14)


func _reset_knob(animate: bool = true) -> void:
	if not _joy_base or not _joy_knob:
		return
	var target_pos: Vector2 = (_joy_base.size * 0.5) - (_joy_knob.size * 0.5)
	if _knob_tween and _knob_tween.is_valid():
		_knob_tween.kill()
	if animate:
		_knob_tween = _joy_knob.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_knob_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_knob_tween.tween_property(_joy_knob, "position", target_pos, 0.12)
	else:
		_joy_knob.position = target_pos
