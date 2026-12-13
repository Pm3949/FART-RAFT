class_name MobileControls
extends Control
## Loosely-coupled multi-touch mobile controls: virtual joystick + Fart, Boost, Jump buttons.

signal joystick_changed(vec: Vector2)
signal fart_held_changed(held: bool)
signal boost_held_changed(held: bool)
signal jump_triggered()

@export var joystick_radius: float = 68.0
@export var show_on_desktop: bool = true

@onready var _joy_base: Control = $JoystickArea/JoystickBase
@onready var _joy_knob: Control = $JoystickArea/JoystickBase/JoystickKnob
@onready var _fart_btn: Button = $ActionButtons/FartButton
@onready var _boost_btn: Button = $ActionButtons/BoostButton
@onready var _jump_btn: Button = $ActionButtons/JumpButton

var _joy_finger_id: int = -1
var _joy_vec: Vector2 = Vector2.ZERO


func _ready() -> void:
	visible = show_on_desktop or OS.has_feature("mobile")
	_reset_knob()
	if _fart_btn:
		_fart_btn.button_down.connect(func() -> void: fart_held_changed.emit(true))
		_fart_btn.button_up.connect(func() -> void: fart_held_changed.emit(false))
	if _boost_btn:
		_boost_btn.button_down.connect(func() -> void: boost_held_changed.emit(true))
		_boost_btn.button_up.connect(func() -> void: boost_held_changed.emit(false))
	if _jump_btn:
		_jump_btn.pressed.connect(func() -> void: jump_triggered.emit())


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			if _joy_finger_id == -1 and _is_point_in_joystick(touch.position):
				_joy_finger_id = touch.index
				_update_joystick(touch.position)
		else:
			if touch.index == _joy_finger_id:
				_joy_finger_id = -1
				_joy_vec = Vector2.ZERO
				_reset_knob()
				joystick_changed.emit(Vector2.ZERO)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _joy_finger_id:
			_update_joystick(drag.position)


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
	# Map screen Y-down to input_vec where up (-Y) is move_forward (+1? Note: Input.get_vector returns Y=-1 for forward!)
	_joy_vec = Vector2(delta.x / joystick_radius, delta.y / joystick_radius)
	joystick_changed.emit(_joy_vec)


func _reset_knob() -> void:
	if _joy_base and _joy_knob:
		_joy_knob.position = (_joy_base.size * 0.5) - (_joy_knob.size * 0.5)
