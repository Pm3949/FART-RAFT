class_name LocalPlayerInput
extends PlayerInput
## Combines touch, keyboard, and gamepad inputs into a single PlayerInputData snapshot.

@export var gamepad_device: int = 0
@export var gamepad_deadzone: float = 0.2

var _touch_aim: Vector2 = Vector2.ZERO
var _touch_fart: bool = false
var _touch_boost: bool = false
var _touch_slap_queued: bool = false
var _pad_x_was_down: bool = false


func set_touch_aim(vec: Vector2) -> void:
	_touch_aim = vec.limit_length(1.0)


func set_touch_fart(held: bool) -> void:
	_touch_fart = held


func set_touch_boost(held: bool) -> void:
	_touch_boost = held


func trigger_touch_slap() -> void:
	_touch_slap_queued = true


func sample_input(_delta: float) -> PlayerInputData:
	var kb_aim: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var pad_aim: Vector2 = _read_gamepad_aim()

	var aim: Vector2 = _touch_aim
	if aim.length_squared() <= 0.001:
		aim = pad_aim if pad_aim.length_squared() > 0.001 else kb_aim

	var pad_connected: bool = Input.get_connected_joypads().has(gamepad_device)
	var pad_fart: bool = pad_connected and Input.is_joy_button_pressed(gamepad_device, JOY_BUTTON_A)
	var pad_boost: bool = pad_connected and Input.is_joy_button_pressed(gamepad_device, JOY_BUTTON_RIGHT_SHOULDER)
	var pad_x: bool = pad_connected and Input.is_joy_button_pressed(gamepad_device, JOY_BUTTON_X)
	var pad_slap: bool = pad_x and not _pad_x_was_down
	_pad_x_was_down = pad_x

	var fart: bool = _touch_fart or _action_pressed(&"fart_propel") or pad_fart
	var boost: bool = _touch_boost or _action_pressed(&"fart_boost") or pad_boost
	var slap: bool = _touch_slap_queued or _action_just_pressed(&"slap") or pad_slap
	_touch_slap_queued = false

	_snapshot.set_values(aim, fart, boost, slap)
	return _snapshot


## A missing InputMap action makes Godot print an error EVERY frame, so check first.
func _action_pressed(action: StringName) -> bool:
	return InputMap.has_action(action) and Input.is_action_pressed(action)


func _action_just_pressed(action: StringName) -> bool:
	return InputMap.has_action(action) and Input.is_action_just_pressed(action)


func _read_gamepad_aim() -> Vector2:
	if not Input.get_connected_joypads().has(gamepad_device):
		return Vector2.ZERO
	var raw := Vector2(
		Input.get_joy_axis(gamepad_device, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(gamepad_device, JOY_AXIS_LEFT_Y)
	)
	if raw.length() < gamepad_deadzone:
		return Vector2.ZERO
	return raw.limit_length(1.0)
