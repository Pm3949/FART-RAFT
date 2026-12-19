class_name FartPropulsion
extends Node3D
## Modular fart propulsion system managing stamina, natural gas thrust, and billowing cloud feedback.

signal stamina_changed(current: float, maximum: float, is_locked: bool)
signal propulsion_state_changed(is_propelling: bool, is_boosting: bool)
signal gas_accident_triggered()

@export_group("Thrust")
@export var base_thrust_force: float = 420.0
@export var boost_multiplier: float = 2.05
@export var gas_accident_force: float = 280.0
@export var gas_accident_torque: float = 220.0

@export_group("Thrust Envelope")
## How fast a fart builds to full power (per second). 22 = ~0.045 s snappy burst.
@export var attack_per_sec: float = 22.0
## How fast the push fades after you let go (per second). 7 = about 0.14 s tail.
@export var release_per_sec: float = 7.0
## Below this tank level (0..1) the fart weakens and sputters.
@export_range(0.05, 1.0, 0.01) var weak_gas_ratio: float = 0.3
## Power left when the tank is almost empty (1.0 = no weakening).
@export_range(0.0, 1.0, 0.01) var min_gas_power: float = 0.55
## Short initial pressure pop when firing with healthy gas (0.42 = +42% punchy burst).
@export_range(0.0, 0.8, 0.02) var pressure_burst_bonus: float = 0.42
## Organic flutter amount during steady flow (increases automatically when low on gas).
@export_range(0.0, 0.3, 0.01) var gas_flutter_amount: float = 0.06

@export_group("Stamina")
@export var max_stamina: float = 100.0
@export var stamina_drain_per_sec: float = 5.5
@export var boost_drain_per_sec: float = 18.0
@export var stamina_regen_per_sec: float = 34.0
@export var regen_delay: float = 0.42
@export var unlock_threshold: float = 15.0

@export_group("Visuals")
@export var particles_path: NodePath = ^"FartCloudParticles"
## Converts solid sphere particles into soft, turbulent, expanding gas clouds automatically.
@export var use_soft_gas_billboard: bool = true

const MIN_ACTIVE_ENVELOPE: float = 0.02

static var _cached_gas_tex: ImageTexture = null

var stamina: float = 100.0
var is_propelling: bool = false
var is_boosting: bool = false
var is_overheated: bool = false

var _regen_timer: float = 0.0
var _envelope: float = 0.0
var _pressure_burst: float = 0.0
var _accident_burst_timer: float = 0.0
var _flutter_time: float = 0.0
var _last_base_power: float = 0.7
var _last_force_mag: float = 0.0
var _last_flat_dir: Vector3 = Vector3.ZERO
var _last_emitted_stamina: float = -1.0
var _last_emitted_locked: bool = false

var _particles: GPUParticles3D
var _particle_mat: ParticleProcessMaterial
var _gas_draw_mat: StandardMaterial3D
var _custom_color: Color = Color(0.55, 0.96, 0.25, 1.0)


func _ready() -> void:
	stamina = max_stamina
	_particles = get_node_or_null(particles_path) as GPUParticles3D
	if _particles:
		_setup_natural_gas_particles()
	_emit_stamina(true)


func step_propulsion(
	delta: float,
	wants_propel: bool,
	wants_boost: bool,
	thrust_direction: Vector3,
	raft: RaftController,
	origin_world_pos: Vector3,
	seat_idx: int = -1
) -> bool:
	_flutter_time += delta
	if _accident_burst_timer > 0.0:
		_accident_burst_timer = maxf(0.0, _accident_burst_timer - delta)

	var can_propel: bool = (wants_propel or wants_boost) and not is_overheated and stamina > 0.0
	var active_boost: bool = can_propel and wants_boost

	# Trigger initial natural pressure pop when starting a fresh fart with good tank pressure.
	if can_propel and not is_propelling:
		var pressure_factor: float = smoothstep(0.15, 0.65, get_stamina_ratio())
		_pressure_burst = pressure_burst_bonus * pressure_factor * (1.25 if active_boost else 1.0)
	_pressure_burst = move_toward(_pressure_burst, 0.0, delta * 3.8)

	if can_propel:
		var drain_mult: float = SessionState.get_difficulty_drain_multiplier()
		var drain_rate: float = (boost_drain_per_sec if active_boost else stamina_drain_per_sec) * drain_mult
		stamina = maxf(0.0, stamina - drain_rate * delta)
		_regen_timer = regen_delay
		if stamina <= 0.01:
			is_overheated = true
			can_propel = false
			active_boost = false
			_accident_burst_timer = 0.45
			gas_accident_triggered.emit()
			if raft:
				var rand_angle: float = randf() * TAU
				var rand_dir := Vector3(cos(rand_angle), 0.0, sin(rand_angle))
				raft.apply_fart_thrust(rand_dir * gas_accident_force, origin_world_pos)
				var spin_dir: float = 1.0 if randf() > 0.5 else -1.0
				raft.apply_torque(Vector3.UP * gas_accident_torque * spin_dir)
		else:
			var thrust_mult: float = SessionState.get_difficulty_thrust_multiplier()
			_last_base_power = clampf(thrust_mult * (boost_multiplier if active_boost else 0.7), 0.1, boost_multiplier * 1.3)
			_last_force_mag = base_thrust_force * thrust_mult * (boost_multiplier if active_boost else 1.0)
			var flat_dir := Vector3(thrust_direction.x, 0.0, thrust_direction.z)
			_last_flat_dir = flat_dir.normalized() if flat_dir.length_squared() > 0.001 else Vector3.ZERO
	else:
		if _regen_timer > 0.0:
			_regen_timer = maxf(0.0, _regen_timer - delta)
		elif stamina < max_stamina:
			stamina = minf(max_stamina, stamina + stamina_regen_per_sec * delta)
			if is_overheated and stamina >= unlock_threshold:
				is_overheated = false

	# Thrust builds up and trails off smoothly like pressurized gas.
	var rate: float = attack_per_sec if can_propel else release_per_sec
	_envelope = move_toward(_envelope, 1.0 if can_propel else 0.0, rate * delta)
	if raft and _envelope > MIN_ACTIVE_ENVELOPE:
		_apply_thrust(raft, origin_world_pos, seat_idx)

	if can_propel != is_propelling or active_boost != is_boosting:
		is_propelling = can_propel
		is_boosting = active_boost
		propulsion_state_changed.emit(is_propelling, is_boosting)

	_update_particles_live()
	_emit_stamina(false)
	return is_propelling


func get_stamina_ratio() -> float:
	return stamina / maxf(max_stamina, 0.01)


## Current thrust envelope 0..1 (useful for audio volume and particle strength).
func get_thrust_level() -> float:
	return _envelope


func set_custom_fart_color(col: Color) -> void:
	_custom_color = col
	_rebuild_gas_color_ramp()
	if _gas_draw_mat:
		_gas_draw_mat.emission = col
	_update_particles_live()


func set_network_visual_state(propelling: bool, boosting: bool) -> void:
	if propelling != is_propelling or boosting != is_boosting:
		is_propelling = propelling
		is_boosting = boosting
		_envelope = 1.0 if propelling else 0.0
		propulsion_state_changed.emit(is_propelling, is_boosting)
		_update_particles_live()


func _apply_thrust(raft: RaftController, origin_world_pos: Vector3, seat_idx: int) -> void:
	var ratio: float = get_stamina_ratio()
	var gas_factor: float = lerpf(min_gas_power, 1.0, smoothstep(0.0, weak_gas_ratio, ratio))

	# Natural pressure flutter; sputters more noticeably when almost empty.
	var low_gas: float = 1.0 - smoothstep(0.0, weak_gas_ratio, ratio)
	var wave: float = sin(_flutter_time * 19.0) * 0.6 + sin(_flutter_time * 31.3) * 0.4
	var flutter: float = 1.0 + wave * (gas_flutter_amount + low_gas * 0.14)
	var total_mult: float = maxf(0.15, _envelope * gas_factor * (1.0 + _pressure_burst) * flutter)

	if seat_idx >= 0:
		raft.apply_seat_fart(seat_idx, _last_base_power * total_mult)
	elif _last_flat_dir.length_squared() > 0.001:
		raft.apply_fart_thrust(_last_flat_dir * _last_force_mag * total_mult, origin_world_pos)


func _emit_stamina(force: bool) -> void:
	if force or not is_equal_approx(stamina, _last_emitted_stamina) or is_overheated != _last_emitted_locked:
		_last_emitted_stamina = stamina
		_last_emitted_locked = is_overheated
		stamina_changed.emit(stamina, max_stamina, is_overheated)


# ==============================================================================
# NATURAL GAS PARTICLE SETUP & LIVE MODULATION
# ==============================================================================

func _setup_natural_gas_particles() -> void:
	_particles.emitting = false
	_particles.local_coords = false
	_particles.amount = maxi(_particles.amount, 42)
	_particles.lifetime = 0.95
	_particles.randomness = 0.35

	# Duplicate per-instance so multiplayer characters never share/overwrite particle settings.
	var src_mat := _particles.process_material as ParticleProcessMaterial
	_particle_mat = src_mat.duplicate() if src_mat else ParticleProcessMaterial.new()
	_particles.process_material = _particle_mat

	# Nozzle emission + air drag + warm rising buoyancy + 3D curl turbulence
	_particle_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	_particle_mat.emission_sphere_radius = 0.14
	_particle_mat.direction = Vector3(0.0, 0.2, 1.0)
	_particle_mat.spread = 26.0
	_particle_mat.gravity = Vector3(0.0, 1.35, 0.0)
	_particle_mat.damping_min = 3.2
	_particle_mat.damping_max = 5.4
	_particle_mat.angle_min = -180.0
	_particle_mat.angle_max = 180.0
	_particle_mat.angular_velocity_min = -48.0
	_particle_mat.angular_velocity_max = 48.0

	_particle_mat.turbulence_enabled = true
	_particle_mat.turbulence_noise_strength = 1.55
	_particle_mat.turbulence_noise_scale = 2.6
	_particle_mat.turbulence_noise_speed_random = 0.45
	_particle_mat.turbulence_influence_min = 0.22
	_particle_mat.turbulence_influence_max = 0.62

	# Expand smoothly like real dispersing gas (small dense puff -> wide fading cloud)
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.32))
	curve.add_point(Vector2(0.18, 0.95))
	curve.add_point(Vector2(0.65, 1.45))
	curve.add_point(Vector2(1.0, 1.9))
	var curve_tex := CurveTexture.new()
	curve_tex.curve = curve
	_particle_mat.scale_curve = curve_tex

	_rebuild_gas_color_ramp()

	if use_soft_gas_billboard:
		_gas_draw_mat = StandardMaterial3D.new()
		_gas_draw_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_gas_draw_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_gas_draw_mat.vertex_color_use_as_albedo = true
		_gas_draw_mat.albedo_texture = _get_soft_gas_texture()
		_gas_draw_mat.roughness = 1.0
		_gas_draw_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_gas_draw_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_gas_draw_mat.billboard_keep_scale = true
		_gas_draw_mat.particles_anim_h_frames = 1
		_gas_draw_mat.particles_anim_v_frames = 1
		_gas_draw_mat.particles_anim_loop = false
		_gas_draw_mat.proximity_fade_enabled = true
		_gas_draw_mat.proximity_fade_distance = 0.45
		_gas_draw_mat.emission_enabled = true
		_gas_draw_mat.emission = _custom_color
		_gas_draw_mat.emission_energy_multiplier = 0.16

		var quad := QuadMesh.new()
		quad.size = Vector2(0.86, 0.86)
		quad.material = _gas_draw_mat
		_particles.draw_pass_1 = quad


func _rebuild_gas_color_ramp() -> void:
	if not _particle_mat:
		return
	var core: Color = _custom_color.lightened(0.28)
	var mid: Color = _custom_color
	var haze: Color = _custom_color.darkened(0.18)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.1, 0.42, 0.78, 1.0])
	grad.colors = PackedColorArray([
		Color(core.r, core.g, core.b, 0.0),
		Color(core.r, core.g, core.b, 0.72),
		Color(mid.r, mid.g, mid.b, 0.56),
		Color(haze.r, haze.g, haze.b, 0.24),
		Color(haze.r, haze.g, haze.b, 0.0),
	])
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = grad
	_particle_mat.color_ramp = grad_tex


func _update_particles_live() -> void:
	if not _particles or not _particle_mat:
		return

	# 1. Big chaotic blow-out cloud on gas accident
	if _accident_burst_timer > 0.0:
		_particles.emitting = true
		_particles.amount_ratio = 1.0
		_particle_mat.spread = 68.0
		_particle_mat.initial_velocity_min = 3.8
		_particle_mat.initial_velocity_max = 7.4
		_particle_mat.scale_min = 0.75
		_particle_mat.scale_max = 1.35
		_particle_mat.color = _custom_color.lightened(0.32)
		return

	# 2. Lazy rising recovery wisps while tank is overheated
	if is_overheated:
		_particles.emitting = true
		_particles.amount_ratio = 0.24
		_particle_mat.spread = 48.0
		_particle_mat.initial_velocity_min = 0.4
		_particle_mat.initial_velocity_max = 1.2
		_particle_mat.scale_min = 0.35
		_particle_mat.scale_max = 0.65
		_particle_mat.color = Color(0.82, 0.9, 0.8, 0.65)
		return

	# 3. Active thrust + smooth release taper
	var active_visual: bool = is_propelling or _envelope > 0.08
	_particles.emitting = active_visual
	if not active_visual:
		return

	var ratio: float = get_stamina_ratio()
	var gas_strength: float = lerpf(min_gas_power, 1.0, smoothstep(0.0, weak_gas_ratio, ratio))
	var intensity: float = clampf(_envelope * gas_strength, 0.2, 1.0)

	if is_boosting:
		_particles.amount_ratio = clampf(0.75 + 0.25 * intensity, 0.35, 1.0)
		_particle_mat.spread = 22.0
		_particle_mat.initial_velocity_min = lerpf(3.8, 5.8, intensity)
		_particle_mat.initial_velocity_max = lerpf(6.0, 9.2, intensity)
		_particle_mat.scale_min = 0.62
		_particle_mat.scale_max = 1.15
		_particle_mat.color = _custom_color.lightened(0.24)
	else:
		_particles.amount_ratio = clampf(0.35 + 0.55 * intensity, 0.25, 0.9)
		_particle_mat.spread = lerpf(36.0, 26.0, intensity)
		_particle_mat.initial_velocity_min = lerpf(1.4, 3.0, intensity)
		_particle_mat.initial_velocity_max = lerpf(2.8, 5.2, intensity)
		_particle_mat.scale_min = lerpf(0.32, 0.46, intensity)
		_particle_mat.scale_max = lerpf(0.58, 0.88, intensity)
		_particle_mat.color = _custom_color


## Generates and caches a 64x64 soft wispy cloud puff texture (runs once for the whole game).
static func _get_soft_gas_texture() -> ImageTexture:
	if _cached_gas_tex != null:
		return _cached_gas_tex

	const SIZE: int = 64
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var half: float = (SIZE - 1) * 0.5

	for y in range(SIZE):
		for x in range(SIZE):
			var nx: float = (x - half) / half
			var ny: float = (y - half) / half
			var r: float = sqrt(nx * nx + ny * ny)
			if r >= 1.0:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.0))
				continue

			# Soft multi-lobe cloud shaping so each puff looks organic, not like a flat circle
			var ang: float = atan2(ny, nx)
			var wisp: float = 0.82 + 0.10 * sin(ang * 3.0 + r * 4.5) + 0.08 * cos(ang * 5.0 - r * 3.2)
			var falloff: float = pow(clampf(1.0 - r, 0.0, 1.0), 1.85)
			var alpha: float = clampf(falloff * wisp, 0.0, 1.0)
			# Brighter center, slightly softer rim for volumetric feel
			var lum: float = lerpf(0.76, 1.0, pow(1.0 - r, 1.2))
			img.set_pixel(x, y, Color(lum, lum, lum, alpha))

	_cached_gas_tex = ImageTexture.create_from_image(img)
	return _cached_gas_tex