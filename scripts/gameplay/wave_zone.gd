class_name WaveZone
extends RaftTrigger
## Giant wave zone that applies periodic vertical/tilting wave surges to rafts inside.

@export var surge_force: float = 340.0
@export var tilt_torque: float = 190.0
@export var wave_frequency: float = 2.2

var _rafts_inside: Array = []
var _time: float = 0.0


func _ready() -> void:
	super()
	body_exited.connect(_on_body_exited)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_time += delta * wave_frequency
	var wave_sin: float = sin(_time)
	for entry: Variant in _rafts_inside:
		if not is_instance_valid(entry):
			continue
		var raft := entry as RigidBody3D
		raft.apply_central_force(Vector3(0.0, wave_sin * surge_force, absf(wave_sin) * -80.0))
		raft.apply_torque(Vector3(wave_sin * tilt_torque, 0.0, cos(_time) * tilt_torque * 0.6))


func _on_raft_entered(raft: Node3D) -> void:
	if raft is RigidBody3D and not _rafts_inside.has(raft):
		_rafts_inside.append(raft)
		set_physics_process(true)


func _on_body_exited(body: Node3D) -> void:
	_rafts_inside.erase(body)
	_rafts_inside = _rafts_inside.filter(is_instance_valid)
	set_physics_process(not _rafts_inside.is_empty())
