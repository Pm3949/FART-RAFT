class_name MovingHazard
extends Node3D
## Oscillates a hazard node back and forth, scaled by SessionState difficulty.

@export var move_offset: Vector3 = Vector3(5.0, 0.0, 0.0)
@export var cycle_speed: float = 1.2

var _start_pos: Vector3
var _time: float = 0.0


func _ready() -> void:
	_start_pos = position


func _physics_process(delta: float) -> void:
	_time += delta * cycle_speed * SessionState.get_difficulty_hazard_multiplier()
	position = _start_pos + move_offset * sin(_time)
