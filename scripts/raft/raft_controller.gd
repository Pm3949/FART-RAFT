class_name RaftController
extends RigidBody3D
## Physics-based floating wooden raft with multi-point wave buoyancy and fart-thrust intake.

signal raft_collided(impact_speed: float, contact_pos: Vector3)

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
@export var water_linear_drag: float = 1.35
@export var water_angular_drag: float = 2.4
@export var upright_torque_strength: float = 18.0
@export var upright_damping: float = 4.5
@export var wave_drift_strength: float = 2.2

@export_group("Propulsion Tuning")
@export var torque_arm_multiplier: float = 0.95
@export var collision_knockback_boost: float = 1.35
@export var min_collision_speed_feedback: float = 0.8

const MAX_SEATS: int = 4

var _ocean: OceanWaveSystem
var _buoyancy_probes: Array[Marker3D] = []
var _seat_markers: Array[Marker3D] = []
var _seat_players: Array[Node3D] = [null, null, null, null]
var _submerged_ratio: float = 0.0
var _current_speed: float = 0.0
var _wake_particles: GPUParticles3D
var _impact_particles: GPUParticles3D
var _collision_cooldown: float = 0.0
var network_controlled_client: bool = false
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
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if network_controlled_client:
		if _has_net_snapshot:
			global_position = global_position.lerp(_net_target_pos, clampf(14.0 * delta, 0.0, 1.0))
			quaternion = quaternion.slerp(_net_target_quat, clampf(14.0 * delta, 0.0, 1.0))
		_update_wake_particles()
		return

	_current_speed = Vector2(linear_velocity.x, linear_velocity.z).length()
	if _collision_cooldown > 0.0:
		_collision_cooldown = maxf(0.0, _collision_cooldown - delta)
	_apply_buoyancy(delta)
	_apply_water_drag(delta)
	_apply_upright_stabilization()
	_apply_wave_drift()
	_update_wake_particles()


func get_network_snapshot() -> Dictionary:
	var staminas: Array[float] = []
	for p: Node3D in _seat_players:
		if is_instance_valid(p) and p is PlayerController and (p as PlayerController).get_fart_propulsion():
			staminas.append((p as PlayerController).get_fart_propulsion().stamina)
		else:
			staminas.append(100.0)
	return {
		"pos": global_position,
		"rot": rotation,
		"vel": linear_velocity,
		"staminas": staminas,
	}


func apply_network_snapshot(snapshot: Dictionary) -> void:
	_net_target_pos = snapshot.get("pos", global_position)
	var r: Vector3 = snapshot.get("rot", rotation)
	_net_target_quat = Quaternion.from_euler(r)
	var v: Vector3 = snapshot.get("vel", Vector3.ZERO)
	_current_speed = Vector2(v.x, v.z).length()
	_has_net_snapshot = true
	var staminas: Array = snapshot.get("staminas", [])
	for i: int in range(mini(staminas.size(), _seat_players.size())):
		var p: Node3D = _seat_players[i]
		if is_instance_valid(p) and p is PlayerController and (p as PlayerController).get_fart_propulsion():
			(p as PlayerController).get_fart_propulsion().stamina = float(staminas[i])


func set_ocean_system(ocean: OceanWaveSystem) -> void:
	_ocean = ocean


func set_raft_model(raft_id: String) -> void:
	var cfg: Dictionary = RAFT_MODEL_CONFIGS.get(raft_id, RAFT_MODEL_CONFIGS["wooden"])
	var holder: Node3D = get_node_or_null(^"Visuals/ModelHolder") as Node3D
	if not holder:
		return
	for c: Node in holder.get_children():
		c.queue_free()
	var packed: PackedScene = load(cfg["path"])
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
	if seat_idx >= 0 and seat_idx < _seat_markers.size():
		return _seat_markers[seat_idx].position
	match clampi(seat_idx, 0, MAX_SEATS - 1):
		0: return Vector3(-0.95, 0.3, -1.05)
		1: return Vector3(0.95, 0.3, -1.05)
		2: return Vector3(-0.95, 0.3, 1.05)
		_: return Vector3(0.95, 0.3, 1.05)


func get_seat_world_position(seat_idx: int) -> Vector3:
	return to_global(get_seat_local_position(seat_idx))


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
	if not _ocean or _buoyancy_probes.is_empty():
		return

	var submerged_count: int = 0
	var per_probe_buoyancy: float = (mass * 9.81 * buoyancy_strength * 0.12) / float(_buoyancy_probes.size())

	for probe: Marker3D in _buoyancy_probes:
		var probe_world: Vector3 = probe.global_position
		var water_h: float = _ocean.get_wave_height(probe_world) + float_offset_y
		var depth: float = water_h - probe_world.y
		if depth > 0.0:
			submerged_count += 1
			var ratio: float = clampf(depth / max_submersion_depth, 0.0, 2.0)
			var offset: Vector3 = probe_world - global_position
			var point_vel: Vector3 = linear_velocity + angular_velocity.cross(offset)
			var up_force: float = per_probe_buoyancy * ratio - point_vel.y * water_vertical_damping * (mass / float(_buoyancy_probes.size()))
			apply_force(Vector3.UP * up_force, offset)

	_submerged_ratio = float(submerged_count) / float(_buoyancy_probes.size())


func _apply_water_drag(_delta: float) -> void:
	if _submerged_ratio <= 0.01:
		return
	var horiz_vel: Vector3 = Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	apply_central_force(-horiz_vel * water_linear_drag * mass * _submerged_ratio)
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
	if not _ocean or _submerged_ratio <= 0.05:
		return
	var drift: Vector3 = _ocean.get_wave_drift_force(global_position)
	apply_central_force(drift * wave_drift_strength * mass * _submerged_ratio)


func _update_wake_particles() -> void:
	if not _wake_particles:
		return
	_wake_particles.emitting = _submerged_ratio > 0.1 and _current_speed > 1.2


func _on_body_entered(body: Node) -> void:
	if body is PlayerController or _collision_cooldown > 0.0:
		return
	var impact_speed: float = maxf(_current_speed, linear_velocity.length())
	if impact_speed < min_collision_speed_feedback:
		return
	_collision_cooldown = 0.25
	var hit_pos: Vector3 = global_position
	if body is Node3D:
		var other_pos: Vector3 = (body as Node3D).global_position
		hit_pos = global_position.lerp(other_pos, 0.5)
		var away: Vector3 = global_position - other_pos
		away.y = 0.0
		if away.length_squared() > 0.001:
			apply_central_impulse(away.normalized() * impact_speed * mass * 0.25 * collision_knockback_boost)
	if _impact_particles:
		_impact_particles.global_position = hit_pos + Vector3.UP * 0.25
		_impact_particles.restart()
		_impact_particles.emitting = true
	raft_collided.emit(impact_speed, hit_pos)
