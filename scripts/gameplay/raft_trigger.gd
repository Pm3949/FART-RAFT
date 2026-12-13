class_name RaftTrigger
extends Area3D
## Base class for every Area3D that reacts to the player's raft
## (checkpoints, coins, finish gate, hazards).
##
## Subclasses override [method _on_raft_entered]. If a subclass also needs
## [method _ready], it must call [code]super()[/code] first.

const RAFT_GROUP: StringName = &"raft"
## Physics layer 2 (bit value 2) is the layer the raft lives on (see Raft.tscn).
const RAFT_LAYER_BIT: int = 2


func _ready() -> void:
	# Guarantees triggers can "see" the raft even if a track scene forgot to
	# set the mask. Triggers only listen, so nothing needs to detect them.
	collision_mask |= RAFT_LAYER_BIT
	monitorable = false
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(RAFT_GROUP):
		_on_raft_entered(body)


## Called once for every raft body that enters this trigger.
func _on_raft_entered(_raft: Node3D) -> void:
	pass
