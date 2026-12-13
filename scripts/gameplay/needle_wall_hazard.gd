class_name NeedleWallHazard
extends RaftTrigger
## Needle/spike wall hazard that signals when a raft touches it.

signal hazard_triggered(raft_body: Node3D)


func _on_raft_entered(raft: Node3D) -> void:
	hazard_triggered.emit(raft)
