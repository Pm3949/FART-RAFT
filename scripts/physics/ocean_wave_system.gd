class_name OceanWaveSystem
extends Node3D
## Synchronizes visual ocean waves with deterministic physics wave sampling.

@export_group("Primary Wave")
@export var wave_amplitude_1: float = 0.28
@export var wave_frequency_1: float = 0.18
@export var wave_speed_1: float = 1.35
@export var wave_dir_1: Vector2 = Vector2(1.0, 0.35)

@export_group("Secondary Wave")
@export var wave_amplitude_2: float = 0.16
@export var wave_frequency_2: float = 0.31
@export var wave_speed_2: float = 1.9
@export var wave_dir_2: Vector2 = Vector2(-0.45, 0.89)

@export_group("Ocean Mesh Follow")
@export var follow_target: Node3D
@export var ocean_mesh_path: NodePath = ^"OceanMesh"
@export var mesh_size: float = 240.0
@export var mesh_subdivisions: int = 96

var wave_time: float = 0.0

var _dir1_norm: Vector2 = Vector2(1.0, 0.35).normalized()
var _dir2_norm: Vector2 = Vector2(-0.45, 0.89).normalized()
var _ocean_mesh: MeshInstance3D
var _ocean_material: ShaderMaterial


func _ready() -> void:
	_dir1_norm = wave_dir_1.normalized()
	_dir2_norm = wave_dir_2.normalized()
	_ocean_mesh = get_node_or_null(ocean_mesh_path) as MeshInstance3D
	if _ocean_mesh:
		_ocean_material = _ocean_mesh.get_active_material(0) as ShaderMaterial
		_sync_shader_params()


## Wave time advances in FIXED physics steps, so the buoyancy the physics sees is the same on
## every device and frame rate (and identical on host and clients in online play).
func _physics_process(delta: float) -> void:
	wave_time += delta


## The picture is drawn between two physics steps, so add the in-between fraction. This keeps
## the visible waves exactly in sync with the water the raft floats on.
func _process(_delta: float) -> void:
	if _ocean_material:
		var visual_time: float = wave_time + Engine.get_physics_interpolation_fraction() / float(Engine.physics_ticks_per_second)
		_ocean_material.set_shader_parameter("u_time", visual_time)
	_update_ocean_mesh_follow()


func get_wave_height(world_pos: Vector3) -> float:
	var p1: float = (world_pos.x * _dir1_norm.x + world_pos.z * _dir1_norm.y) * wave_frequency_1 + wave_time * wave_speed_1
	var p2: float = (world_pos.x * _dir2_norm.x + world_pos.z * _dir2_norm.y) * wave_frequency_2 + wave_time * wave_speed_2
	return sin(p1) * wave_amplitude_1 + sin(p2) * wave_amplitude_2


func get_wave_normal(world_pos: Vector3) -> Vector3:
	var eps: float = 0.35
	var h: float = get_wave_height(world_pos)
	var hx: float = get_wave_height(world_pos + Vector3(eps, 0.0, 0.0))
	var hz: float = get_wave_height(world_pos + Vector3(0.0, 0.0, eps))
	return Vector3(h - hx, eps, h - hz).normalized()


func get_wave_drift_force(world_pos: Vector3) -> Vector3:
	var slope: Vector3 = get_wave_normal(world_pos)
	return Vector3(slope.x, 0.0, slope.z)


func _sync_shader_params() -> void:
	if not _ocean_material:
		return
	_ocean_material.set_shader_parameter("u_amp_1", wave_amplitude_1)
	_ocean_material.set_shader_parameter("u_freq_1", wave_frequency_1)
	_ocean_material.set_shader_parameter("u_speed_1", wave_speed_1)
	_ocean_material.set_shader_parameter("u_dir_1", _dir1_norm)
	_ocean_material.set_shader_parameter("u_amp_2", wave_amplitude_2)
	_ocean_material.set_shader_parameter("u_freq_2", wave_frequency_2)
	_ocean_material.set_shader_parameter("u_speed_2", wave_speed_2)
	_ocean_material.set_shader_parameter("u_dir_2", _dir2_norm)


func _update_ocean_mesh_follow() -> void:
	if not _ocean_mesh or not follow_target:
		return
	var cell_size: float = mesh_size / float(maxi(mesh_subdivisions, 1))
	var snapped_x: float = snappedf(follow_target.global_position.x, cell_size)
	var snapped_z: float = snappedf(follow_target.global_position.z, cell_size)
	_ocean_mesh.global_position = Vector3(snapped_x, 0.0, snapped_z)
