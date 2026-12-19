class_name RaftController
extends RigidBody3D
## Physics-based floating wooden raft with multi-point wave buoyancy and fart-thrust intake.

signal raft_collided(impact_speed: float, contact_pos: Vector3)
signal sync_fart_combo(combo_count: int)

const RAFT_MODEL_CONFIGS: Dictionary = {
	"wooden": {"path": "res://assets/models/raft.glb", "isolate": "", "width": 5.4, "bottom_y": -1.10, "seat_y": 0.38},
	"flamingo": {"path": "res://assets/models/pool_floatie_flamingo.glb", "isolate": "", "width": 4.2, "bottom_y": -0.24, "seat_y": 0.34},
	"shark": {"path": "res://assets/models/shark_floatie.glb", "isolate": "", "width": 4.2, "bottom_y": -0.24, "seat_y": 0.38},
	"tube": {"path": "res://assets/models/swimming_pool_floaty_-_tubes.glb", "isolate": "ColorPoolFloat_4", "width": 4.2, "bottom_y": -0.24, "seat_y": 0.32},
}

@export_group("Buoyancy")
@export var ocean_system_path: NodePath
@export var buoyancy_strength: float = 28.0
@export var water_vertical_damping: float = 7.5
@export var max_submersion_depth: float = 1.2
@export var float_offset_y: float = 0.15

@export_group("Water Resistance & Stability")
@export var water_linear_drag: float = 1.05
## Water resists spinning a flat raft; tuned for lively Fart Together-style turning & spin.
@export var water_angular_drag: float = 3.6
@export var upright_torque_strength: float = 13.5
@export var upright_damping: float = 3.5
@export var wave_drift_strength: float = 2.4
## Extra hull drag that grows with speed squared (real water drag is mostly quadratic).
@export var water_quadratic_drag: float = 0.028
## Beyond max_speed the raft is slowed smoothly instead of being clamped.
@export var overspeed_drag: float = 4.5

@export_group("Propulsion Tuning")
@export var thrust: float = 520.0
@export var steer_torque: float = 340.0
@export var max_speed: float = 17.5
@export var torque_arm_multiplier: float = 0.95
@export var collision_knockback_boost: float = 1.45
@export var min_collision_speed_feedback: float = 0.8

const MAX_SEATS: int = 4
const CHUTE_WATER_MASK: int = 8

var use_chute_surface: bool = false
var _ocean: OceanWaveSystem
var _buoyancy_probes: Array[Marker3D] = []
var _seat_markers: Array[Marker3D] = []
var _seat_players: Array[Node3D] = [null, null, null, null]
var _seat_slide_offsets: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _seat_fart_timers: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _last_sync_combo: int = 0
var _track_forward_dir: Vector3 = Vector3.FORWARD
var _submerged_ratio: float = 0.0
var _current_speed: float = 0.0
var _wake_particles: GPUParticles3D
var _impact_particles: GPUParticles3D
var _collision_cooldown: float = 0.0
## Remote clients must not simulate the raft: the host does. Frozen = driven only by snapshots.
var network_controlled_client: bool = false:
	set(value):
		network_controlled_client = value
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		freeze = value
var _last_cb_velocity: Vector3 = Vector3.ZERO
var _net_snapshot_age: float = 0.0
var _net_target_vel: Vector3 = Vector3.ZERO
var _net_target_pos: Vector3 = Vector3.ZERO
var _net_target_quat: Quaternion = Quaternion.IDENTITY
var _has_net_snapshot: bool = false


func _ready() -> void:
	if not ocean_system_path.is_empty():
		_ocean = get_node_or_null(ocean_system_path) as OceanWaveSystem
	if not _ocean:
		_ocean = get_tree().get_first_node_in_group("ocean_system") as OceanWaveSystem

	var probes_root: Node = get_node_or_null(^"BuoyancyProbes")
	if probes_root:
		for child: Node in probes_root.get_children():
			if child is Marker3D:
				_buoyancy_probes.append(child)

	var seats_root: Node = get_node_or_null(^"SeatMarkers")
	if seats_root:
		for child: Node in seats_root.get_children():
			if child is Marker3D:
				_seat_markers.append(child)

	_wake_particles = get_node_or_null(^"WakeSplashParticles") as GPUParticles3D
	_impact_particles = get_node_or_null(^"ImpactSplashParticles") as GPUParticles3D
	contact_monitor = true
	max_contacts_reported = 6


func _physics_process(delta: float) -> void:
	if network_controlled_client:
		if _has_net_snapshot:
			# Dead-reckon with the last known velocity, then glide toward it (frozen body, so no fight with physics).
			_net_snapshot_age += delta
			var predicted: Vector3 = _net_target_pos + _net_target_vel * minf(_net_snapshot_age, 0.25)
			var net_t: float = 1.0 - exp(-14.0 * delta)
			global_position = global_position.lerp(predicted, net_t)
			quaternion = quaternion.slerp(_net_target_quat, net_t)
		_update_wake_particles()
		return

	_current_speed = Vector2(linear_velocity.x, linear_velocity.z).length()
	if _collision_cooldown > 0.0:
		_collision_cooldown = maxf(0.0, _collision_cooldown - delta)
	for i: int in range(_seat_fart_timers.size()):
		if _seat_fart_timers[i] > 0.0:
			_seat_fart_timers[i] = maxf(0.0, _seat_fart_timers[i] - delta)
	_apply_buoyancy(delta)
	_apply_water_drag(delta)
	_apply_upright_stabilization()
	_apply_wave_drift()
	_apply_overspeed_drag()
	_update_wake_particles()


func get_network_snapshot() -> Dictionary:
	var staminas: Array[float] = []
	var propel_mask: int = 0
	var boost_mask: int = 0
	for i: int in range(_seat_players.size()):
		var p: Node3D = _seat_players[i]
		if is_instance_valid(p) and p is PlayerController and (p as PlayerController).get_fart_propulsion():
			var fart: FartPropulsion = (p as PlayerController).get_fart_propulsion()
			staminas.append(fart.stamina)
			if fart.is_propelling:
				propel_mask |= (1 << i)
			if fart.is_boosting:
				boost_mask |= (1 << i)
		else:
			staminas.append(100.0)
	return {
		"pos": global_position,
		"rot": rotation,
		"vel": linear_velocity,
		"staminas": staminas,
		"slides": _seat_slide_offsets.duplicate(),
		"propel_mask": propel_mask,
		"boost_mask": boost_mask,
	}


func apply_network_snapshot(snapshot: Dictionary) -> void:
	_net_target_pos = snapshot.get("pos", global_position)
	var r: Vector3 = snapshot.get("rot", rotation)
	_net_target_quat = Quaternion.from_euler(r)
	var v: Vector3 = snapshot.get("vel", Vector3.ZERO)
	_net_target_vel = v
	_net_snapshot_age = 0.0
	_current_speed = Vector2(v.x, v.z).length()
	_has_net_snapshot = true
	var slides: Array = snapshot.get("slides", [])
	for i: int in range(mini(slides.size(), _seat_slide_offsets.size())):
		_seat_slide_offsets[i] = float(slides[i])
	var staminas: Array = snapshot.get("staminas", [])
	var propel_mask: int = int(snapshot.get("propel_mask", 0))
	var boost_mask: int = int(snapshot.get("boost_mask", 0))
	for i: int in range(mini(staminas.size(), _seat_players.size())):
		var p: Node3D = _seat_players[i]
		if is_instance_valid(p) and p is PlayerController and (p as PlayerController).get_fart_propulsion():
			var fart: FartPropulsion = (p as PlayerController).get_fart_propulsion()
			fart.stamina = float(staminas[i])
			fart.set_network_visual_state((propel_mask & (1 << i)) != 0, (boost_mask & (1 << i)) != 0)


func set_ocean_system(ocean: OceanWaveSystem) -> void:
	_ocean = ocean


func set_raft_model(raft_id: String) -> void:
	var cfg: Dictionary = RAFT_MODEL_CONFIGS.get(raft_id, RAFT_MODEL_CONFIGS["wooden"])
	var holder: Node3D = get_node_or_null(^"Visuals/ModelHolder") as Node3D
	if not holder:
		return
	for c: Node in holder.get_children():
		c.queue_free()
	if not ResourceLoader.exists(cfg["path"]):
		push_warning("RaftController: model '%s' not found." % cfg["path"])
		return
	var packed := load(cfg["path"]) as PackedScene
	if not packed:
		return
	var fitter := GlbAutoFit.new()
	fitter.target_width = cfg["width"]
	fitter.bottom_y_offset = cfg["bottom_y"]
	fitter.isolate_node_name = cfg["isolate"]
	var model_inst: Node = packed.instantiate()
	fitter.add_child(model_inst)
	holder.add_child(fitter)

	var sy: float = float(cfg.get("seat_y", 0.36))
	for marker: Marker3D in _seat_markers:
		marker.position.y = sy


func get_seat_count() -> int:
	return _seat_markers.size() if not _seat_markers.is_empty() else MAX_SEATS


func get_seat_local_position(seat_idx: int) -> Vector3:
	var base := Vector3.ZERO
	if seat_idx >= 0 and seat_idx < _seat_markers.size():
		base = _seat_markers[seat_idx].position
	else:
		match clampi(seat_idx, 0, MAX_SEATS - 1):
			0: base = Vector3(0.0, 0.38, 1.2)
			1: base = Vector3(0.0, 0.38, -1.2)
			2: base = Vector3(-1.2, 0.38, 0.0)
			_: base = Vector3(1.2, 0.38, 0.0)
	var idx: int = clampi(seat_idx, 0, MAX_SEATS - 1)
	var slide_angle: float = _seat_slide_offsets[idx]
	if absf(slide_angle) > 0.0001:
		var radius: float = Vector2(base.x, base.z).length()
		var base_angle: float = atan2(base.x, base.z)
		var theta: float = base_angle + slide_angle
		base.x = radius * sin(theta)
		base.z = radius * cos(theta)
	return base


func set_seat_slide(seat_idx: int, slide_amount: float) -> void:
	if seat_idx >= 0 and seat_idx < _seat_slide_offsets.size():
		_seat_slide_offsets[seat_idx] = wrapf(slide_amount, -PI, PI)


func set_track_forward_direction(fwd: Vector3) -> void:
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	if flat.length_squared() > 0.0001:
		_track_forward_dir = flat.normalized()


func get_track_forward_direction() -> Vector3:
	return _track_forward_dir


func get_seat_outward_world(seat_idx: int) -> Vector3:
	var local_flat := get_seat_local_position(seat_idx)
	local_flat.y = 0.0
	if local_flat.length_squared() < 0.0001:
		return Vector3.BACK
	var o_w: Vector3 = global_basis * local_flat.normalized()
	o_w.y = 0.0
	return o_w.normalized() if o_w.length_squared() > 0.0001 else Vector3.BACK


## Exact seat fart physics:
## o_w = raft.global_basis * seat_local.normalized()
## F = -o_w * thrust * power, applied at raft.global_basis * seat_local
## yaw = steer_torque * power * o_w.dot(right)
func apply_seat_fart(seat_idx: int, power: float = 1.0) -> void:
	var p: float = clampf(power, 0.0, 2.5)
	if p <= 0.001:
		return
	var idx: int = clampi(seat_idx, 0, MAX_SEATS - 1)
	_seat_fart_timers[idx] = 0.25
	var active_count: int = 0
	for t: float in _seat_fart_timers:
		if t > 0.0:
			active_count += 1
	if active_count >= 2 and active_count != _last_sync_combo:
		sync_fart_combo.emit(active_count)
	_last_sync_combo = active_count if active_count >= 2 else 0
	var sync_mult: float = 1.0 + 0.22 * float(maxi(active_count - 1, 0))

	var seat_local: Vector3 = get_seat_local_position(seat_idx)
	var o_w: Vector3 = get_seat_outward_world(seat_idx)
	var force: Vector3 = -o_w * thrust * p * sync_mult
	var seat_offset: Vector3 = global_basis * seat_local
	seat_offset.y = 0.0
	apply_force(force, seat_offset)
	# Playful raft pitch/roll kick on each blast so farts feel physical.
	var kick_axis: Vector3 = o_w.cross(Vector3.UP)
	apply_torque(kick_axis * (thrust * 0.09 * p))

	var fwd: Vector3 = _track_forward_dir
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var yaw: float = steer_torque * p * o_w.dot(right)
	apply_torque(Vector3.UP * yaw)


## Live role hint derived purely from o_w.dot(fwd) and o_w.dot(right).
func get_seat_role_hint(seat_idx: int) -> String:
	var fwd: Vector3 = _track_forward_dir
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var o_w: Vector3 = get_seat_outward_world(seat_idx)
	var a: float = o_w.dot(fwd)
	var b: float = o_w.dot(right)
	if a < -0.7:
		return "ACCELERATE"
	if a > 0.7:
		return "BRAKE"
	if absf(b) > 0.7:
		return "STEER LEFT" if b > 0.0 else "STEER RIGHT"
	return "ASSIST"


## Soft speed limiter: above max_speed the hull drag ramps up, so the raft eases off
## instead of hitting an invisible wall. (Quadratic drag already makes real top speeds.)
func _apply_overspeed_drag() -> void:
	if max_speed <= 0.0:
		return
	var horiz := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	var speed: float = horiz.length()
	if speed > max_speed:
		apply_central_force(-horiz.normalized() * (speed - max_speed) * overspeed_drag * mass)


func get_seat_world_position(seat_idx: int) -> Vector3:
	return to_global(get_seat_local_position(seat_idx))


## Returns the inward push direction for a seat (from the seat edge toward the raft center).
func get_seat_inward_direction(seat_idx: int) -> Vector3:
	var dir: Vector3 = global_position - get_seat_world_position(seat_idx)
	dir.y = 0.0
	if dir.length_squared() > 0.0001:
		return dir.normalized()
	return -global_transform.basis.z


## Dynamically classifies a seat's current role ("ACCEL", "BRAKE", "STEER_R", "STEER_L")
## based on its world position relative to the raft's travel/camera forward direction.
func get_seat_dynamic_role(seat_idx: int, forward_dir: Vector3 = Vector3.ZERO) -> String:
	var fwd: Vector3 = Vector3(forward_dir.x, 0.0, forward_dir.z)
	if fwd.length_squared() < 0.01:
		fwd = _track_forward_dir # default: the live direction of the track
	fwd = fwd.normalized()
	var right: Vector3 = Vector3(-fwd.z, 0.0, fwd.x)
	var push: Vector3 = get_seat_inward_direction(seat_idx)
	var f_dot: float = push.dot(fwd)
	var r_dot: float = push.dot(right)
	if absf(f_dot) >= absf(r_dot):
		return "ACCEL" if f_dot > 0.0 else "BRAKE"
	return "STEER_R" if r_dot > 0.0 else "STEER_L"


## Finds which seat currently pushes most closely in [param desired_world_dir].
func find_best_seat_for_direction(desired_world_dir: Vector3) -> int:
	var target := Vector3(desired_world_dir.x, 0.0, desired_world_dir.z)
	if target.length_squared() < 0.0001:
		return 0
	target = target.normalized()
	var best_idx: int = 0
	var best_dot: float = -2.0
	for i: int in range(get_seat_count()):
		var d: float = get_seat_inward_direction(i).dot(target)
		if d > best_dot:
			best_dot = d
			best_idx = i
	return best_idx


func register_seat_player(seat_idx: int, player: Node3D) -> void:
	if seat_idx >= 0 and seat_idx < _seat_players.size():
		_seat_players[seat_idx] = player


func get_seat_players() -> Array[Node3D]:
	return _seat_players


func apply_fart_thrust(world_force: Vector3, world_origin: Vector3) -> void:
	var offset: Vector3 = world_origin - global_position
	offset.y = 0.0
	apply_central_force(world_force)
	var torque: Vector3 = offset.cross(world_force) * torque_arm_multiplier
	# Keep torque primarily around yaw (Y) with a tiny fun pitch/roll kick
	torque.x *= 0.2
	torque.z *= 0.2
	apply_torque(torque)


func apply_character_weight(world_pos: Vector3, weight_strength: float = 28.0) -> void:
	var offset: Vector3 = world_pos - global_position
	offset.y = 0.0
	var weight_torque: Vector3 = offset.cross(Vector3.DOWN * weight_strength)
	weight_torque.y = 0.0
	apply_torque(weight_torque)


## Real-time pop-up launch when hitting a spike/hazard before respawning.
func pop_up() -> void:
	linear_velocity.x *= 0.25
	linear_velocity.z *= 0.25
	linear_velocity.y = maxf(linear_velocity.y, 0.0)
	apply_central_impulse(Vector3(0.0, 14.5 * mass, 0.0))
	var spin_sign: float = 1.0 if randf() > 0.5 else -1.0
	apply_torque_impulse(Vector3(randf_range(-1.8, 1.8), 6.5 * spin_sign, randf_range(-1.8, 1.8)) * mass)
	if _impact_particles:
		_impact_particles.restart()
		_impact_particles.emitting = true


## Teleport the raft cleanly (respawn): new transform, no leftover motion.
func teleport_to(new_transform: Transform3D) -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = new_transform
	_last_cb_velocity = Vector3.ZERO
	_collision_cooldown = 0.0
	reset_physics_interpolation()


func get_horizontal_speed() -> float:
	return _current_speed


func get_submerged_ratio() -> float:
	return _submerged_ratio


func is_point_on_raft(world_pos: Vector3, margin: float = 2.1) -> bool:
	var local_pos: Vector3 = to_local(world_pos)
	return absf(local_pos.x) <= margin and absf(local_pos.z) <= (margin + 0.2)


func get_corner_zone_name(world_pos: Vector3) -> String:
	var local_pos: Vector3 = to_local(world_pos)
	if absf(local_pos.x) < 0.55 and absf(local_pos.z) < 0.55:
		return "Center"
	var fb: String = "Front" if local_pos.z < 0.0 else "Back"
	var lr: String = "Left" if local_pos.x < 0.0 else "Right"
	return "%s-%s" % [fb, lr]


func _apply_buoyancy(_delta: float) -> void:
	if _buoyancy_probes.is_empty():
		return
	if not use_chute_surface and not _ocean:
		return

	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if use_chute_surface else null
	var submerged_count: int = 0
	var per_probe_buoyancy: float = (mass * 9.81 * buoyancy_strength * 0.12) / float(_buoyancy_probes.size())

	for probe: Marker3D in _buoyancy_probes:
		var probe_world: Vector3 = probe.global_position
		var water_h: float = 0.0
		var has_water: bool = false
		if use_chute_surface:
			var q := PhysicsRayQueryParameters3D.create(
				probe_world + Vector3.UP * 2.0,
				probe_world + Vector3.DOWN * 3.5,
				CHUTE_WATER_MASK
			)
			var hit: Dictionary = space_state.intersect_ray(q)
			if not hit.is_empty():
				water_h = (hit["position"] as Vector3).y + float_offset_y + 0.12
				has_water = true
		else:
			water_h = _ocean.get_wave_height(probe_world) + float_offset_y
			has_water = true

		if not has_water:
			continue
		var depth: float = water_h - probe_world.y
		if depth > 0.0:
			submerged_count += 1
			var ratio: float = clampf(depth / max_submersion_depth, 0.0, 2.0)
			var offset: Vector3 = probe_world - global_position
			var point_vel: Vector3 = linear_velocity + angular_velocity.cross(offset)
			var up_force: float = per_probe_buoyancy * ratio - point_vel.y * water_vertical_damping * (mass / float(_buoyancy_probes.size()))
			apply_force(Vector3.UP * maxf(up_force, 0.0), offset) # water pushes, it never sucks

	_submerged_ratio = float(submerged_count) / float(_buoyancy_probes.size())


func _apply_water_drag(_delta: float) -> void:
	if _submerged_ratio <= 0.01:
		return
	var horiz_vel: Vector3 = Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	var drag_coeff: float = water_linear_drag + water_quadratic_drag * horiz_vel.length()
	apply_central_force(-horiz_vel * drag_coeff * mass * _submerged_ratio)
	apply_torque(-angular_velocity * water_angular_drag * mass * _submerged_ratio)


func _apply_upright_stabilization() -> void:
	var current_up: Vector3 = global_transform.basis.y
	var correction_axis: Vector3 = current_up.cross(Vector3.UP)
	var stabilizing_torque: Vector3 = correction_axis * upright_torque_strength * mass
	stabilizing_torque.x -= angular_velocity.x * upright_damping * mass
	stabilizing_torque.z -= angular_velocity.z * upright_damping * mass
	stabilizing_torque.y = 0.0
	apply_torque(stabilizing_torque)


func _apply_wave_drift() -> void:
	if use_chute_surface or not _ocean or _submerged_ratio <= 0.05:
		return
	var drift: Vector3 = _ocean.get_wave_drift_force(global_position)
	apply_central_force(drift * wave_drift_strength * mass * _submerged_ratio)


func _update_wake_particles() -> void:
	if not _wake_particles:
		return
	_wake_particles.emitting = _submerged_ratio > 0.1 and _current_speed > 1.2


## Collision response using the REAL contact normal.
## (The old version pushed the raft away from the other body's origin, which for a 10 m wall
## is its middle, so hitting the side of a wall near its end shoved the raft sideways along it.)
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var velocity_before: Vector3 = _last_cb_velocity
	_last_cb_velocity = state.linear_velocity
	if network_controlled_client or _collision_cooldown > 0.0:
		return

	var best_closing: float = 0.0
	var best_normal := Vector3.ZERO
	var best_pos: Vector3 = global_position
	for i: int in range(state.get_contact_count()):
		if state.get_contact_collider_object(i) is PlayerController:
			continue
		var contact_pos: Vector3 = state.get_contact_collider_position(i)
		var n: Vector3 = state.get_contact_local_normal(i)
		n.y = 0.0
		if n.length_squared() < 0.01:
			continue # floor / water contact, not a wall
		n = n.normalized()
		if n.dot(global_position - contact_pos) < 0.0:
			n = -n # make sure it points from the obstacle toward the raft
		var closing: float = -velocity_before.dot(n)
		if closing > best_closing:
			best_closing = closing
			best_normal = n
			best_pos = contact_pos

	if best_closing < min_collision_speed_feedback:
		return
	_collision_cooldown = 0.25
	state.apply_central_impulse(best_normal * best_closing * mass * 0.25 * collision_knockback_boost)
	if _impact_particles:
		_impact_particles.global_position = best_pos + Vector3.UP * 0.25
		_impact_particles.restart()
		_impact_particles.emitting = true
	raft_collided.emit(best_closing, best_pos)