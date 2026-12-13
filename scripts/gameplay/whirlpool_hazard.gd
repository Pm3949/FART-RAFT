class_name WhirlpoolHazard
extends RaftTrigger
## Rotating water vortex that pulls and spins any raft inside its radius.

@export var pull_strength: float = 185.0
@export var swirl_strength: float = 290.0
@export var spin_torque: float = 140.0
@export var visual_spin_speed: float = 3.2

const MIN_CENTER_DISTANCE: float = 0.4

var _visual: Node3D
## Untyped on purpose: a raft freed while inside would break a typed array.
var _rafts_inside: Array = []


func _ready() -> void:
	super()
	body_exited.connect(_on_body_exited)
	_visual = get_node_or_null(^"Visual") as Node3D
	set_process(_visual != null)
	set_physics_process(false) # only runs while something is inside


func _process(delta: float) -> void:
	_visual.rotation.y += visual_spin_speed * delta


func _physics_process(_delta: float) -> void:
	for entry: Variant in _rafts_inside:
		if not is_instance_valid(entry):
			continue
		var raft := entry as RigidBody3D
		var to_center: Vector3 = global_position - raft.global_position
		to_center.y = 0.0
		var dist: float = maxf(to_center.length(), MIN_CENTER_DISTANCE)
		var inward: Vector3 = to_center / dist
		var tangent := Vector3(-inward.z, 0.0, inward.x)
		raft.apply_central_force(inward * pull_strength + tangent * swirl_strength)
		raft.apply_torque(Vector3.UP * spin_torque)


func _on_raft_entered(raft: Node3D) -> void:
	if raft is RigidBody3D and not _rafts_inside.has(raft):
		_rafts_inside.append(raft)
		set_physics_process(true)


func _on_body_exited(body: Node3D) -> void:
	_rafts_inside.erase(body)
	_rafts_inside = _rafts_inside.filter(is_instance_valid)
	set_physics_process(not _rafts_inside.is_empty())
