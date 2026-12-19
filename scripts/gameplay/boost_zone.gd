class_name BoostZone
extends RaftTrigger
## Water-jet boost pad that accelerates any raft crossing it along the pad's -Z direction.

@export var boost_impulse: float = 280.0
@export var cooldown_sec: float = 0.6

var _cooldown: float = 0.0


func _physics_process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)


func _on_raft_entered(raft: Node3D) -> void:
	if _cooldown > 0.0 or not (raft is RigidBody3D):
		return
	_cooldown = cooldown_sec
	var forward: Vector3 = -global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() > 0.001:
		(raft as RigidBody3D).apply_central_impulse(forward.normalized() * boost_impulse)
