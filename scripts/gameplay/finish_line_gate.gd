class_name FinishLineGate
extends RaftTrigger
## Finish line trigger that signals when a raft completes the track.

signal finish_reached(raft_body: Node3D)


func _on_raft_entered(raft: Node3D) -> void:
	finish_reached.emit(raft)
