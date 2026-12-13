class_name SingleTubeVisual
extends Node3D
## Keeps only one colourful pool-float tube from the multi-tube GLB asset.

@export var keep_tube_name: String = "ColorPoolFloat_4"


func _ready() -> void:
	GlbAutoFit.isolate_child(self, keep_tube_name)
