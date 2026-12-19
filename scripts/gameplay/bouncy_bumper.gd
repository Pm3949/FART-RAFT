class_name BouncyBumper
extends RaftTrigger
## Safe yellow/orange corner bumper that rebounds the raft without popping it.

@export var bounce_impulse: float = 28.0
@export var spin_kick: float = 3.5

var _cooldown: float = 0.0


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)


func _on_raft_entered(raft: Node3D) -> void:
	if _cooldown > 0.0 or not (raft is RigidBody3D):
		return
	_cooldown = 0.25
	var rb := raft as RigidBody3D
	var push: Vector3 = rb.global_position - global_position
	push.y = 0.0
	if push.length_squared() < 0.001:
		push = Vector3.BACK
	push = push.normalized()
	rb.apply_central_impulse(push * bounce_impulse)
	rb.apply_torque_impulse(Vector3.UP * (spin_kick if randf() > 0.5 else -spin_kick))
