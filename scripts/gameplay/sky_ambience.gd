class_name SkyAmbience
extends Node3D
## Gently drifts clouds and circles stylized seabirds overhead.

@export var cloud_speed: float = 1.6
@export var bird_orbit_speed: float = 0.45

var _clouds: Node3D
var _birds: Node3D


func _ready() -> void:
	_clouds = get_node_or_null(^"Clouds") as Node3D
	_birds = get_node_or_null(^"Birds") as Node3D


func _process(delta: float) -> void:
	if _clouds:
		for c: Node in _clouds.get_children():
			if c is Node3D:
				var n := c as Node3D
				n.position.x += cloud_speed * delta
				if n.position.x > 120.0:
					n.position.x = -120.0
	if _birds:
		_birds.rotation.y += bird_orbit_speed * delta
