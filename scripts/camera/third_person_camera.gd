class_name ThirdPersonCameraRig
extends Node3D
## Smooth third-person follow camera with orbit rotation and speed-based dynamic distance.

@export_group("Target & Follow")
@export var target_path: NodePath
@export var follow_offset: Vector3 = Vector3(0.0, 1.3, 0.0)
@export var follow_smoothness: float = 8.0

@export_group("Orbit & Distance")
@export var base_distance: float = 9.5
@export var max_speed_zoom_extra: float = 3.5
@export var speed_for_max_zoom: float = 12.0
@export var zoom_smoothness: float = 4.0
@export var sensitivity: float = 0.0055
@export var min_pitch_deg: float = -58.0
@export var max_pitch_deg: float = -12.0

var _target: Node3D
var _camera: Camera3D
var _yaw: float = 0.0
var _pitch: float = deg_to_rad(-26.0)
var _current_distance: float = 9.5
var _is_dragging: bool = false
var _shake_trauma: float = 0.0
var _cinematic_victory: bool = false


func _ready() -> void:
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D
	_camera = get_node_or_null(^"Camera3D") as Camera3D
	_current_distance = base_distance
	_apply_rig_transform(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_is_dragging = mb.pressed
	elif event is InputEventMouseMotion and _is_dragging:
		var mm: InputEventMouseMotion = event
		_yaw -= mm.relative.x * sensitivity
		_pitch = clampf(
			_pitch - mm.relative.y * sensitivity,
			deg_to_rad(min_pitch_deg),
			deg_to_rad(max_pitch_deg)
		)


func _process(delta: float) -> void:
	if not _target:
		return
	_apply_rig_transform(delta)


func set_target(target: Node3D) -> void:
	_target = target
	if _target:
		global_position = _target.global_position + follow_offset


func add_trauma(amount: float) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 1.0)


func set_cinematic_victory(enabled: bool) -> void:
	_cinematic_victory = enabled


func _apply_rig_transform(delta: float) -> void:
	if not _target:
		return
	var desired_pos: Vector3 = _target.global_position + follow_offset
	global_position = global_position.lerp(desired_pos, clampf(follow_smoothness * delta, 0.0, 1.0))

	if _cinematic_victory:
		_yaw += delta * 0.65
		_pitch = lerpf(_pitch, deg_to_rad(-18.0), 3.0 * delta)

	rotation = Vector3(_pitch, _yaw, 0.0)

	var speed: float = 0.0
	if _target is RaftController:
		speed = (_target as RaftController).get_horizontal_speed()

	var speed_t: float = clampf(speed / maxf(speed_for_max_zoom, 0.1), 0.0, 1.0)
	var desired_dist: float = 6.2 if _cinematic_victory else (base_distance + speed_t * max_speed_zoom_extra)
	_current_distance = lerpf(_current_distance, desired_dist, clampf(zoom_smoothness * delta, 0.0, 1.0))

	if _camera:
		var shake_offset: Vector3 = Vector3.ZERO
		if _shake_trauma > 0.001:
			var shake: float = _shake_trauma * _shake_trauma * 0.35
			shake_offset = Vector3(
				randf_range(-shake, shake),
				randf_range(-shake, shake),
				0.0
			)
			_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.8)
		_camera.position = Vector3(0.0, 0.0, _current_distance) + shake_offset
