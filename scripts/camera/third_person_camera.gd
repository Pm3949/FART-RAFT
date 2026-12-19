class_name ThirdPersonCameraRig
extends Node3D
## Smooth third-person follow camera with orbit rotation and speed-based dynamic distance.

@export_group("Target & Follow")
@export var target_path: NodePath
@export var follow_offset: Vector3 = Vector3(0.0, 1.8, 0.0)
@export var follow_smoothness: float = 8.0

@export_group("Orbit & Distance")
@export var base_distance: float = 13.5
@export var max_speed_zoom_extra: float = 3.5
@export var speed_for_max_zoom: float = 12.0
@export var zoom_smoothness: float = 4.5
@export var base_fov: float = 68.0
@export var max_speed_fov_extra: float = 9.0
@export var fov_smoothness: float = 5.0
@export var sensitivity: float = 0.0055
@export var touch_sensitivity: float = 0.0065
@export var auto_follow_resume_delay: float = 1.8
@export var min_pitch_deg: float = -58.0
@export var max_pitch_deg: float = -12.0

var _target: Node3D
var _camera: Camera3D
var _yaw: float = 0.0
var _pitch: float = deg_to_rad(-38.0)
var _current_distance: float = 13.5
var _is_dragging: bool = false
var _touch_drag_index: int = -1
var _auto_follow_pause_timer: float = 0.0
var _shake_trauma: float = 0.0
var _cinematic_victory: bool = false
var _track_forward_dir: Vector3 = Vector3.FORWARD


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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
			if not mb.pressed:
				_auto_follow_pause_timer = auto_follow_resume_delay
	elif event is InputEventMouseMotion and _is_dragging:
		var mm: InputEventMouseMotion = event
		_apply_orbit_delta(mm.relative, sensitivity)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed and _touch_drag_index == -1:
			_touch_drag_index = st.index
		elif not st.pressed and st.index == _touch_drag_index:
			_touch_drag_index = -1
			_auto_follow_pause_timer = auto_follow_resume_delay
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == _touch_drag_index:
			_apply_orbit_delta(sd.relative, touch_sensitivity)


func _apply_orbit_delta(rel: Vector2, sens: float) -> void:
	_yaw -= rel.x * sens
	_pitch = clampf(
		_pitch - rel.y * sens,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)
	_auto_follow_pause_timer = auto_follow_resume_delay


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


func set_track_forward_direction(fwd: Vector3) -> void:
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	if flat.length_squared() > 0.0001:
		_track_forward_dir = flat.normalized()


func _apply_rig_transform(delta: float) -> void:
	if not _target:
		return
	var target_origin: Vector3 = (
		_target.get_global_transform_interpolated().origin
		if _target.is_inside_tree()
		else _target.global_position
	)
	var desired_pos: Vector3 = target_origin + follow_offset
	var pos_t: float = 1.0 - exp(-follow_smoothness * delta)
	global_position = global_position.lerp(desired_pos, pos_t)

	if _auto_follow_pause_timer > 0.0:
		_auto_follow_pause_timer = maxf(0.0, _auto_follow_pause_timer - delta)

	if _cinematic_victory:
		_yaw += delta * 0.65
		_pitch = lerpf(_pitch, deg_to_rad(-18.0), 1.0 - exp(-3.0 * delta))
	elif SessionState.auto_follow_camera and not _is_dragging and _touch_drag_index == -1 and _auto_follow_pause_timer <= 0.0:
		var track_yaw: float = atan2(-_track_forward_dir.x, -_track_forward_dir.z)
		_yaw = lerp_angle(_yaw, track_yaw, 1.0 - exp(-3.6 * delta))

	rotation = Vector3(_pitch, _yaw, 0.0)

	var speed: float = 0.0
	if _target is RaftController:
		speed = (_target as RaftController).get_horizontal_speed()

	var speed_t: float = clampf(speed / maxf(speed_for_max_zoom, 0.1), 0.0, 1.0)
	var desired_dist: float = 6.2 if _cinematic_victory else (base_distance + speed_t * max_speed_zoom_extra)
	_current_distance = lerpf(_current_distance, desired_dist, 1.0 - exp(-zoom_smoothness * delta))

	if _camera:
		var desired_fov: float = base_fov if _cinematic_victory else (base_fov + speed_t * max_speed_fov_extra)
		_camera.fov = lerpf(_camera.fov, desired_fov, 1.0 - exp(-fov_smoothness * delta))
		var target_dist: float = _current_distance
		var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if get_world_3d() else null
		if space_state and not _cinematic_victory:
			var cam_dir: Vector3 = global_transform.basis.z
			var query := PhysicsRayQueryParameters3D.create(
				global_position,
				global_position + cam_dir * _current_distance,
				1
			)
			var hit: Dictionary = space_state.intersect_ray(query)
			if not hit.is_empty():
				target_dist = maxf(3.2, global_position.distance_to(hit["position"] as Vector3) - 0.6)
		var shake_offset: Vector3 = Vector3.ZERO
		if _shake_trauma > 0.001:
			var shake: float = _shake_trauma * _shake_trauma * 0.35
			shake_offset = Vector3(
				randf_range(-shake, shake),
				randf_range(-shake, shake),
				0.0
			)
			_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.8)
		_camera.position = Vector3(0.0, 0.0, target_dist) + shake_offset
