class_name BotPlayerInput
extends PlayerInput
## AI input provider placeholder (implemented in Step 6 for empty/disconnected seats).


func sample_input(_delta: float) -> PlayerInputData:
	_snapshot.reset()
	return _snapshot
