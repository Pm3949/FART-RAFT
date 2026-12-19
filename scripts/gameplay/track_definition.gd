class_name TrackDefinition
extends Resource
## Data-driven track descriptor for loosely-coupled track loading.

@export var track_id: String = ""
@export var track_name: String = ""
@export var subtitle: String = ""
@export var track_scene: PackedScene
@export var spawn_position: Vector3 = Vector3(0.0, 0.55, 0.0)
@export var spawn_rotation_y: float = 0.0
## 1 (easy) .. 5 (brutal). Handy for the track-select screen.
@export_range(1, 5) var difficulty: int = 1
