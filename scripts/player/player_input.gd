class_name PlayerInput
extends Node
## Abstract input provider interface returning a reusable PlayerInputData snapshot.

var _snapshot: PlayerInputData = PlayerInputData.new()


func sample_input(_delta: float) -> PlayerInputData:
	_snapshot.reset()
	return _snapshot


func get_latest_input() -> PlayerInputData:
	return _snapshot
