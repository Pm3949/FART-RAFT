class_name PlayerController
extends CharacterBody3D
## Controls character movement on the raft, procedural animations, and fart propulsion.

signal coin_collected(amount: int)

@export_group("Movement")
@export var move_speed: float = 4.6
@export var jump_velocity: float = 5.4
@export var rotation_speed: float = 11.0
@export var gravity: float = 16.0
@export var raft_boundary_half_extents: Vector2 = Vector2(1.25, 1.35)
@export var seat_index: int = -1
@export var seat_shift_radius: float = 0.24

@export_group("References")
@export var raft_path: NodePath
@export var camera_rig_path: NodePath
@export var input_provider_path: NodePath

var _raft: RaftController
var _camera_rig: Node3D
var _input_provider: PlayerInput
var _fart_propulsion: FartPropulsion
var _visual_root: Node3D
var _left_limb: Node3D
var _right_limb: Node3D
var _left_foot: Node3D
var _right_foot: Node3D

var _anim_time: float = 0.0
var _ocean: OceanWaveSystem
var _respawn_timer: float = 0.0
var _outcome_state: String = "playing"
var _touch_jump_queued: bool = false


func _ready() -> void:
	if not raft_path.is_empty():
		_raft = get_node_or_null(raft_path) as RaftController
	if not _raft:
		_raft = get_tree().get_first_node_in_group("raft") as RaftController

	if not camera_rig_path.is_empty():
		_camera_rig = get_node_or_null(camera_rig_path) as Node3D

	if not input_provider_path.is_empty():
		_input_provider = get_node_or_null(input_provider_path) as PlayerInput
	if not _input_provider:
		_input_provider = get_node_or_null(^"PlayerInput") as PlayerInput
	if not _input_provider:
		var default_input := LocalPlayerInput.new()
		default_input.name = "PlayerInput"
		add_child(default_input)
		_input_provider = default_input

	_ocean = get_tree().get_first_node_in_group("ocean_system") as OceanWaveSystem
	_fart_propulsion = get_node_or_null(^"FartPropulsion") as FartPropulsion
	_visual_root = get_node_or_null(^"VisualRoot") as Node3D
	_left_limb = get_node_or_null(^"VisualRoot/Body/LeftFlipper") as Node3D
	if not _left_limb:
		_left_limb = get_node_or_null(^"VisualRoot/Body/LeftArm") as Node3D
	_right_limb = get_node_or_null(^"VisualRoot/Body/RightFlipper") as Node3D
	if not _right_limb:
		_right_limb = get_node_or_null(^"VisualRoot/Body/RightArm") as Node3D
	_left_foot = get_node_or_null(^"VisualRoot/LeftFoot") as Node3D
	_right_foot = get_node_or_null(^"VisualRoot/RightFoot") as Node3D


func _physics_process(delta: float) -> void:
	if _outcome_state != "playing":
		_update_outcome_animation(delta)
		return

	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn_on_raft()
		return

	var sampled: PlayerInputData = _input_provider.sample_input(delta) if _input_provider else null
	var input_vec: Vector2 = sampled.aim if sampled else Vector2.ZERO
	var move_dir: Vector3 = _get_camera_relative_direction(input_vec)

	if seat_index >= 0 and _raft:
		_step_seated_movement(delta, move_dir)
	else:
		_step_free_movement(delta, move_dir)

	var wants_propel: bool = sampled.fart if sampled else false
	var wants_boost: bool = sampled.boost if sampled else false
	var thrust_dir: Vector3 = move_dir if move_dir.length_squared() > 0.05 else -global_transform.basis.z
	var thrust_origin: Vector3 = _raft.get_seat_world_position(seat_index) if (seat_index >= 0 and _raft) else global_position
	var is_propelling: bool = false
	if _fart_propulsion:
		is_propelling = _fart_propulsion.step_propulsion(
			delta,
			wants_propel,
			wants_boost,
			thrust_dir,
			_raft,
			thrust_origin
		)

	_update_procedural_animation(delta, move_dir.length(), is_propelling, not is_on_floor())
	_check_water_fall()


func set_seat(raft: RaftController, new_seat_index: int) -> void:
	_raft = raft
	seat_index = new_seat_index
	if _raft and seat_index >= 0:
		_raft.register_seat_player(seat_index, self)
		global_position = _raft.get_seat_world_position(seat_index)


func _step_seated_movement(delta: float, move_dir: Vector3) -> void:
	var seat_local: Vector3 = _raft.get_seat_local_position(seat_index)
	var shift_local := Vector3.ZERO
	if move_dir.length_squared() > 0.01:
		var local_dir: Vector3 = _raft.global_transform.basis.inverse() * move_dir
		local_dir.y = 0.0
		shift_local = local_dir.limit_length(1.0) * seat_shift_radius
		var target_yaw: float = atan2(-move_dir.x, -move_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, rotation_speed * delta)
	var target_world: Vector3 = _raft.to_global(seat_local + shift_local)
	global_position = global_position.lerp(target_world, clampf(16.0 * delta, 0.0, 1.0))
	velocity = _raft.linear_velocity
	_raft.apply_character_weight(global_position, 14.0)


func _step_free_movement(delta: float, move_dir: Vector3) -> void:
	var wants_jump: bool = Input.is_action_just_pressed("jump") or _touch_jump_queued
	_touch_jump_queued = false
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif wants_jump:
		velocity.y = jump_velocity

	var platform_vel: Vector3 = Vector3.ZERO
	if _raft and is_on_floor():
		var offset: Vector3 = global_position - _raft.global_position
		platform_vel = _raft.linear_velocity + _raft.angular_velocity.cross(offset)
		_raft.apply_character_weight(global_position)

	var target_horiz_vel: Vector3 = move_dir * move_speed
	velocity.x = platform_vel.x + target_horiz_vel.x
	velocity.z = platform_vel.z + target_horiz_vel.z

	if move_dir.length_squared() > 0.01:
		var target_yaw: float = atan2(-move_dir.x, -move_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, rotation_speed * delta)

	move_and_slide()
	_clamp_to_raft_boundary()


func set_input_provider(provider: PlayerInput) -> void:
	if _input_provider and _input_provider.get_parent() == self and _input_provider != provider:
		_input_provider.queue_free()
	_input_provider = provider
	if _input_provider and _input_provider.get_parent() == null:
		add_child(_input_provider)


func get_input_provider() -> PlayerInput:
	return _input_provider


func set_touch_move(vec: Vector2) -> void:
	if _input_provider is LocalPlayerInput:
		(_input_provider as LocalPlayerInput).set_touch_aim(vec)


func set_touch_fart(held: bool) -> void:
	if _input_provider is LocalPlayerInput:
		(_input_provider as LocalPlayerInput).set_touch_fart(held)


func set_touch_boost(held: bool) -> void:
	if _input_provider is LocalPlayerInput:
		(_input_provider as LocalPlayerInput).set_touch_boost(held)


func trigger_touch_slap() -> void:
	if _input_provider is LocalPlayerInput:
		(_input_provider as LocalPlayerInput).trigger_touch_slap()


func trigger_touch_jump() -> void:
	_touch_jump_queued = true


func set_match_outcome(outcome: String) -> void:
	_outcome_state = outcome
	if outcome != "playing" and _fart_propulsion:
		_fart_propulsion.step_propulsion(0.016, false, false, Vector3.ZERO, null, global_position)


func notify_coin_collected(amount: int) -> void:
	coin_collected.emit(amount)


func _clamp_to_raft_boundary() -> void:
	if not _raft:
		return
	var local_pos: Vector3 = _raft.to_local(global_position)
	local_pos.x = clampf(local_pos.x, -raft_boundary_half_extents.x, raft_boundary_half_extents.x)
	local_pos.z = clampf(local_pos.z, -raft_boundary_half_extents.y, raft_boundary_half_extents.y)
	if local_pos.y < 0.24:
		local_pos.y = 0.24
		velocity.y = maxf(velocity.y, 0.0)
	global_position = _raft.to_global(local_pos)


func get_fart_propulsion() -> FartPropulsion:
	return _fart_propulsion


func set_raft(raft: RaftController) -> void:
	_raft = raft


func set_camera_rig(rig: Node3D) -> void:
	_camera_rig = rig


func _get_camera_relative_direction(input_vec: Vector2) -> Vector3:
	if input_vec.length_squared() < 0.001:
		return Vector3.ZERO

	var cam_basis: Basis = Basis.IDENTITY
	if _camera_rig:
		cam_basis = _camera_rig.global_transform.basis
	elif get_viewport().get_camera_3d():
		cam_basis = get_viewport().get_camera_3d().global_transform.basis

	var forward: Vector3 = -cam_basis.z
	forward.y = 0.0
	forward = forward.normalized()

	var right: Vector3 = cam_basis.x
	right.y = 0.0
	right = right.normalized()

	var dir: Vector3 = (right * input_vec.x - forward * input_vec.y)
	if dir.length_squared() > 1.0:
		dir = dir.normalized()
	return dir


func _update_procedural_animation(delta: float, move_amount: float, is_propelling: bool, is_airborne: bool) -> void:
	if not _visual_root:
		return

	_anim_time += delta * (10.0 if move_amount > 0.1 else 3.0)

	if is_propelling:
		var wobble: float = sin(_anim_time * 3.5) * 0.08
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, -0.32 + wobble, 12.0 * delta)
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, wobble * 0.8, 12.0 * delta)
		_visual_root.scale = Vector3(1.0 + wobble * 0.6, 1.0 - wobble * 0.4, 1.0 + wobble * 0.6)
		if _left_limb and _right_limb:
			_left_limb.rotation.z = lerpf(_left_limb.rotation.z, 0.85, 10.0 * delta)
			_right_limb.rotation.z = lerpf(_right_limb.rotation.z, -0.85, 10.0 * delta)
	elif is_airborne:
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.12, 8.0 * delta)
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.0, 8.0 * delta)
		_visual_root.scale = _visual_root.scale.lerp(Vector3(0.92, 1.12, 0.92), 10.0 * delta)
		if _left_limb and _right_limb:
			_left_limb.rotation.z = lerpf(_left_limb.rotation.z, 1.1, 10.0 * delta)
			_right_limb.rotation.z = lerpf(_right_limb.rotation.z, -1.1, 10.0 * delta)
	elif move_amount > 0.1:
		var waddle: float = sin(_anim_time) * 0.18
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, waddle, 12.0 * delta)
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, -0.08, 10.0 * delta)
		_visual_root.position.y = absf(sin(_anim_time)) * 0.07
		_visual_root.scale = _visual_root.scale.lerp(Vector3.ONE, 10.0 * delta)
		if _left_limb and _right_limb:
			_left_limb.rotation.z = 0.35 + sin(_anim_time) * 0.28
			_right_limb.rotation.z = -0.35 + sin(_anim_time) * 0.28
		if _left_foot and _right_foot:
			_left_foot.position.z = sin(_anim_time) * 0.12
			_right_foot.position.z = -sin(_anim_time) * 0.12
	else:
		var breath: float = sin(_anim_time) * 0.03
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.0, 8.0 * delta)
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.0, 8.0 * delta)
		_visual_root.position.y = lerpf(_visual_root.position.y, 0.0, 8.0 * delta)
		_visual_root.scale = Vector3(1.0 + breath, 1.0 - breath, 1.0 + breath)
		if _left_limb and _right_limb:
			_left_limb.rotation.z = lerpf(_left_limb.rotation.z, 0.22 + breath * 1.5, 8.0 * delta)
			_right_limb.rotation.z = lerpf(_right_limb.rotation.z, -0.22 - breath * 1.5, 8.0 * delta)
		if _left_foot and _right_foot:
			_left_foot.position.z = lerpf(_left_foot.position.z, 0.0, 8.0 * delta)
			_right_foot.position.z = lerpf(_right_foot.position.z, 0.0, 8.0 * delta)


func _update_outcome_animation(delta: float) -> void:
	if not _visual_root:
		return
	_anim_time += delta * 6.0
	if _outcome_state == "victory":
		_visual_root.position.y = absf(sin(_anim_time * 1.5)) * 0.35
		_visual_root.rotation.y += delta * 4.5
		if _left_limb and _right_limb:
			_left_limb.rotation.z = 1.15 + sin(_anim_time * 2.0) * 0.25
			_right_limb.rotation.z = -1.15 - sin(_anim_time * 2.0) * 0.25
	elif _outcome_state == "defeat":
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.55, 6.0 * delta)
		_visual_root.rotation.z = sin(_anim_time) * 0.12
		_visual_root.position.y = lerpf(_visual_root.position.y, -0.1, 6.0 * delta)


func _check_water_fall() -> void:
	if seat_index >= 0:
		return
	var water_y: float = _ocean.get_wave_height(global_position) if _ocean else 0.0
	if global_position.y < water_y - 1.1:
		_respawn_timer = 0.65
		visible = false


func _respawn_on_raft() -> void:
	visible = true
	velocity = Vector3.ZERO
	if _raft:
		global_position = _raft.global_position + Vector3(0.0, 1.6, 0.0)
	else:
		global_position = Vector3(0.0, 2.0, 0.0)
