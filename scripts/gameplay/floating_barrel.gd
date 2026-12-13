class_name FloatingBarrel
extends RigidBody3D
## Floating wooden barrel that bobs on ocean waves and gets knocked by the raft.

const OCEAN_GROUP: StringName = &"ocean_system"
const GRAVITY: float = 9.81
const BUOYANCY_SCALE: float = 0.12   ## Tuned so buoyancy_force ~24 floats a barrel nicely.
const SURFACE_OFFSET: float = 0.1    ## Barrel rides slightly below the wave crest.
const MAX_SUBMERSION: float = 1.5    ## Depth (m) beyond which lift stops growing.
const ANGULAR_DRAG: float = 1.4

@export var buoyancy_force: float = 24.0
@export var vertical_damping: float = 4.5
@export var water_drag: float = 1.6

var _ocean: OceanWaveSystem


func _physics_process(_delta: float) -> void:
	_resolve_ocean()
	var water_y: float = _ocean.get_wave_height(global_position) if _ocean else 0.0
	var depth: float = (water_y + SURFACE_OFFSET) - global_position.y
	if depth <= 0.0:
		return

	var lift: float = mass * GRAVITY * buoyancy_force * BUOYANCY_SCALE * minf(depth, MAX_SUBMERSION)
	var damping: float = linear_velocity.y * vertical_damping * mass
	apply_central_force(Vector3.UP * (lift - damping))
	apply_central_force(-Vector3(linear_velocity.x, 0.0, linear_velocity.z) * water_drag * mass)
	apply_torque(-angular_velocity * ANGULAR_DRAG * mass)


## Barrels live inside track scenes that are instanced BEFORE the main scene
## registers the ocean in its group, so looking it up once in _ready() found
## nothing and barrels floated on a flat sea. Look it up lazily instead.
func _resolve_ocean() -> void:
	if not is_instance_valid(_ocean):
		_ocean = get_tree().get_first_node_in_group(OCEAN_GROUP) as OceanWaveSystem
