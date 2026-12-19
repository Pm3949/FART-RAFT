class_name NetworkPlayerInput
extends PlayerInput
## Stores the latest input snapshot received from a remote client over the network.
##
## Safety: if packets stop arriving (lag spike / disconnect) the fart is released after
## [member stale_timeout] seconds instead of staying stuck on, and a slap is delivered once.

@export var stale_timeout: float = 0.4

var _since_last_packet: float = 0.0
var _slap_pending: bool = false


func apply_network_input(aim: Vector2, fart: bool, boost: bool, slap: bool) -> void:
	_since_last_packet = 0.0
	_slap_pending = _slap_pending or slap
	_snapshot.set_values(aim, fart, boost, false)


func sample_input(delta: float) -> PlayerInputData:
	_since_last_packet += delta
	if _since_last_packet > stale_timeout:
		_snapshot.set_values(Vector2.ZERO, false, false, false)
	_snapshot.slap = _slap_pending
	_slap_pending = false
	return _snapshot
