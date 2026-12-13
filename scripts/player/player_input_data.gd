class_name PlayerInputData
extends RefCounted
## Lightweight input snapshot shared across local, touch, gamepad, network, and bot providers.

var aim: Vector2 = Vector2.ZERO
var fart: bool = false
var boost: bool = false
var slap: bool = false


func reset() -> void:
	aim = Vector2.ZERO
	fart = false
	boost = false
	slap = false


func copy_from(other: PlayerInputData) -> void:
	if not other:
		return
	aim = other.aim
	fart = other.fart
	boost = other.boost
	slap = other.slap


func set_values(new_aim: Vector2, new_fart: bool, new_boost: bool, new_slap: bool) -> void:
	aim = new_aim.limit_length(1.0)
	fart = new_fart
	boost = new_boost
	slap = new_slap
