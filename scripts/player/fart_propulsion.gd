class_name FartPropulsion
extends Node3D
## Modular fart propulsion system managing stamina, thrust, and cloud particle feedback.

signal stamina_changed(current: float, maximum: float, is_locked: bool)
signal propulsion_state_changed(is_propelling: bool, is_boosting: bool)
signal gas_accident_triggered()

@export_group("Thrust")
@export var base_thrust_force: float = 340.0
@export var boost_multiplier: float = 1.85
@export var gas_accident_force: float = 240.0
@export var gas_accident_torque: float = 180.0

@export_group("Stamina")
@export var max_stamina: float = 100.0
@export var stamina_drain_per_sec: float = 10.0
@export var boost_drain_per_sec: float = 36.0
@export var stamina_regen_per_sec: float = 28.0
@export var regen_delay: float = 0.55
@export var unlock_threshold: float = 15.0

@export_group("Visuals")
@export var particles_path: NodePath = ^"FartCloudParticles"

var stamina: float = 100.0
var is_propelling: bool = false
var is_boosting: bool = false
var is_overheated: bool = false

var _regen_timer: float = 0.0
var _particles: GPUParticles3D
var _particle_mat: ParticleProcessMaterial
var _custom_color: Color = Color(0.55, 0.96, 0.25, 1.0)


func _ready() -> void:
	stamina = max_stamina
	_particles = get_node_or_null(particles_path) as GPUParticles3D
	if _particles:
		_particles.emitting = false
		_particle_mat = _particles.process_material as ParticleProcessMaterial
	stamina_changed.emit(stamina, max_stamina, is_overheated)


func step_propulsion(
	delta: float,
	wants_propel: bool,
	wants_boost: bool,
	thrust_direction: Vector3,
	raft: RaftController,
	origin_world_pos: Vector3
) -> bool:
	var can_propel: bool = wants_propel and not is_overheated and stamina > 0.0
	var active_boost: bool = can_propel and wants_boost

	if can_propel:
		var drain_mult: float = SessionState.get_difficulty_drain_multiplier()
		var drain_rate: float = (boost_drain_per_sec if active_boost else stamina_drain_per_sec) * drain_mult
		stamina = maxf(0.0, stamina - drain_rate * delta)
		_regen_timer = regen_delay
		if stamina <= 0.01:
			is_overheated = true
			can_propel = false
			active_boost = false
			gas_accident_triggered.emit()
			if raft:
				var rand_angle: float = randf() * TAU
				var rand_dir := Vector3(cos(rand_angle), 0.0, sin(rand_angle))
				raft.apply_fart_thrust(rand_dir * gas_accident_force, origin_world_pos)
				var spin_dir: float = 1.0 if randf() > 0.5 else -1.0
				raft.apply_torque(Vector3.UP * gas_accident_torque * spin_dir)
		elif raft:
			var thrust_mult: float = SessionState.get_difficulty_thrust_multiplier()
			var force_mag: float = base_thrust_force * thrust_mult * (boost_multiplier if active_boost else 1.0)
			var flat_dir: Vector3 = Vector3(thrust_direction.x, 0.0, thrust_direction.z)
			if flat_dir.length_squared() > 0.001:
				flat_dir = flat_dir.normalized()
				raft.apply_fart_thrust(flat_dir * force_mag, origin_world_pos)
	else:
		if _regen_timer > 0.0:
			_regen_timer = maxf(0.0, _regen_timer - delta)
		elif stamina < max_stamina:
			stamina = minf(max_stamina, stamina + stamina_regen_per_sec * delta)
			if is_overheated and stamina >= unlock_threshold:
				is_overheated = false

	if can_propel != is_propelling or active_boost != is_boosting:
		is_propelling = can_propel
		is_boosting = active_boost
		propulsion_state_changed.emit(is_propelling, is_boosting)
		_update_particles()

	stamina_changed.emit(stamina, max_stamina, is_overheated)
	return is_propelling


func get_stamina_ratio() -> float:
	return stamina / maxf(max_stamina, 0.01)


func set_custom_fart_color(col: Color) -> void:
	_custom_color = col
	_update_particles()


func _update_particles() -> void:
	if not _particles:
		return
	_particles.emitting = is_propelling
	if _particle_mat:
		if is_boosting:
			_particle_mat.initial_velocity_min = 4.8
			_particle_mat.initial_velocity_max = 8.0
			_particle_mat.scale_min = 0.55
			_particle_mat.scale_max = 1.05
			_particle_mat.color = _custom_color.lightened(0.25)
		else:
			_particle_mat.initial_velocity_min = 2.5
			_particle_mat.initial_velocity_max = 4.8
			_particle_mat.scale_min = 0.35
			_particle_mat.scale_max = 0.75
			_particle_mat.color = _custom_color
