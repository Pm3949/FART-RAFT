class_name CollectibleCoin
extends RaftTrigger
## Spinning, bobbing collectible coin that pops when a raft collects it.

signal coin_collected(amount: int)

@export var coin_value: int = 1
@export var spin_speed: float = 2.8
@export var bob_speed: float = 2.5
@export var bob_height: float = 0.18

var _collected: bool = false
var _mesh: Node3D
var _mesh_base_scale: Vector3 = Vector3.ONE
var _bob_time: float = 0.0
var _pop_tween: Tween


func _ready() -> void:
	super()
	_mesh = get_node_or_null(^"CoinMesh") as Node3D
	if _mesh:
		_mesh_base_scale = _mesh.scale
	# Random phase so a row of coins ripples instead of bobbing in lockstep.
	_bob_time = randf() * TAU
	set_process(_mesh != null)


func _process(delta: float) -> void:
	_bob_time += delta * bob_speed
	_mesh.rotation.y += spin_speed * delta
	_mesh.position.y = sin(_bob_time) * bob_height


func reset_coin() -> void:
	_collected = false
	if _pop_tween:
		_pop_tween.kill()
	if _mesh:
		_mesh.scale = _mesh_base_scale
		set_process(true)
	visible = true
	set_deferred("monitoring", true)


func _on_raft_entered(_raft: Node3D) -> void:
	if _collected:
		return
	_collected = true
	set_deferred("monitoring", false)
	set_process(false)
	coin_collected.emit(coin_value)
	_play_pickup_pop()


func _play_pickup_pop() -> void:
	if not _mesh:
		visible = false
		return
	_pop_tween = create_tween().set_parallel(true)
	_pop_tween.tween_property(_mesh, "scale", _mesh_base_scale * 1.7, 0.18) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_property(_mesh, "position:y", _mesh.position.y + 0.9, 0.18)
	_pop_tween.chain().tween_callback(func() -> void: visible = false)
