class_name FloatingBarrel
extends RigidBody3D
## Floating wooden barrel that bobs on ocean waves and gets knocked by the raft.

const OCEAN_GROUP: StringName = &"ocean_system"
const CHUTE_TRACK_GROUP: StringName = &"chute_track"
const CHUTE_WATER_MASK: int = 8
const GRAVITY: float = 9.81
const BUOYANCY_SCALE: float = 0.12   ## Tuned so buoyancy_force ~24 floats a barrel nicely.
const SURFACE_OFFSET: float = 0.1    ## Barrel rides slightly below the wave crest.
const CHUTE_SURFACE_OFFSET: float = 0.52 ## Cylinder half-height is 0.675; keeps barrel resting/bobbing in chute water.
const MAX_SUBMERSION: float = 1.5    ## Depth (m) beyond which lift stops growing.
const ANGULAR_DRAG: float = 1.4

@export var buoyancy_force: float = 24.0
@export var vertical_damping: float = 4.5
@export var water_drag: float = 1.6

var _ocean: OceanWaveSystem


func _physics_process(_delta: float) -> void:
	var is_chute: bool = not get_tree().get_nodes_in_group(CHUTE_TRACK_GROUP).is_empty()
	var water_target_y: float = 0.0
	var has_water: bool = false

	if is_chute:
		var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * 2.0,
			global_position + Vector3.DOWN * 3.5,
			CHUTE_WATER_MASK
		)
		var hit: Dictionary = space_state.intersect_ray(q)
		if not hit.is_empty():
			water_target_y = (hit["position"] as Vector3).y + CHUTE_SURFACE_OFFSET
			has_water = true
	else:
		_resolve_ocean()
		water_target_y = (_ocean.get_wave_height(global_position) if _ocean else 0.0) + SURFACE_OFFSET
		has_water = true

	if not has_water:
		return
	var depth: float = water_target_y - global_position.y
	if depth <= 0.0:
		return

	var lift: float = mass * GRAVITY * buoyancy_force * BUOYANCY_SCALE * minf(depth, MAX_SUBMERSION)
	var damping: float = linear_velocity.y * vertical_damping * mass
	apply_central_force(Vector3.UP * maxf(lift - damping, 0.0))
	apply_central_force(-Vector3(linear_velocity.x, 0.0, linear_velocity.z) * water_drag * mass)
	apply_torque(-angular_velocity * ANGULAR_DRAG * mass)


## Barrels live inside track scenes that are instanced BEFORE the main scene
## registers the ocean in its group, so looking it up once in _ready() found
## nothing and barrels floated on a flat sea. Look it up lazily instead.
func _resolve_ocean() -> void:
	if not is_instance_valid(_ocean):
		_ocean = get_tree().get_first_node_in_group(OCEAN_GROUP) as OceanWaveSystem
