class_name NetworkPlayerInput
extends PlayerInput
## Stores the latest input snapshot received from a remote client over the network.


func apply_network_input(aim: Vector2, fart: bool, boost: bool, slap: bool) -> void:
	_snapshot.set_values(aim, fart, boost, slap)


func sample_input(_delta: float) -> PlayerInputData:
	return _snapshot
