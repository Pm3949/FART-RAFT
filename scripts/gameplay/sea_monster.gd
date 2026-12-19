class_name SeaMonster
extends Node3D
## Stylized cartoon sea monster with animated emerging tentacles that bob and sweep.

@export var bob_speed: float = 1.8
@export var tentacle_sweep_speed: float = 1.4

var _head: Node3D
var _tentacles: Array[Node3D] = []
var _time: float = 0.0


func _ready() -> void:
	_head = get_node_or_null(^"Head") as Node3D
	var tent_root := get_node_or_null(^"Tentacles")
	if tent_root:
		for child: Node in tent_root.get_children():
			if child is Node3D:
				_tentacles.append(child as Node3D)


func _physics_process(delta: float) -> void:
	_time += delta
	if _head:
		_head.position.y = 0.6 + sin(_time * bob_speed) * 0.45
		_head.rotation.y = sin(_time * 0.7) * 0.25
	for i: int in range(_tentacles.size()):
		var t: Node3D = _tentacles[i]
		var phase: float = float(i) * 1.35
		t.position.y = -0.3 + sin(_time * tentacle_sweep_speed + phase) * 1.15
		t.rotation.z = sin(_time * 2.1 + phase) * 0.28
