class_name TrackMatchCoordinator
extends Node
## Orchestrates track loading, checkpoints, coins, hazards and the finish flow.

signal track_loaded(track_def: TrackDefinition, total_checkpoints: int)
signal checkpoint_updated(reached_count: int, total_checkpoints: int)
signal coins_updated(total_coins: int)
signal match_failed(reason: String)
signal match_won(finish_time: float)

enum MatchState { PLAYING, FAILED, WON }

const DEFAULT_TRACK_PATHS: PackedStringArray = [
	"res://levels/tropical_ocean/track_01_sunny_lagoon.tres",
	"res://levels/tropical_ocean/track_02_spiky_rapids.tres",
	"res://levels/tropical_ocean/track_03_vortex_gauntlet.tres",
]
const RESPAWN_HEIGHT: float = 0.55
const PLAYER_SPAWN_HEIGHT: float = 0.65

@export var tracks: Array[TrackDefinition] = []
@export var track_container_path: NodePath
@export var raft_path: NodePath
@export var player_path: NodePath

var current_track_index: int = 0
var match_state: MatchState = MatchState.PLAYING
var elapsed_time: float = 0.0
var highest_checkpoint: int = 0
var total_checkpoints: int = 0
var coins_collected: int = 0

var _track_container: Node3D
var _active_track_node: Node3D
var _raft: RaftController
var _player: PlayerController
var _respawn_pos: Vector3 = Vector3(0.0, RESPAWN_HEIGHT, 0.0)
var _respawn_yaw: float = 0.0


func _ready() -> void:
	_track_container = get_node_or_null(track_container_path) as Node3D
	_raft = get_node_or_null(raft_path) as RaftController
	_player = get_node_or_null(player_path) as PlayerController

	if tracks.is_empty():
		_load_default_tracks()
	if not tracks.is_empty():
		load_track(0)


func _process(delta: float) -> void:
	if match_state == MatchState.PLAYING:
		elapsed_time += delta


func get_current_track() -> TrackDefinition:
	if tracks.is_empty():
		return null
	return tracks[current_track_index]


func set_player(player: PlayerController) -> void:
	_player = player


func load_track(index: int) -> void:
	if tracks.is_empty():
		return
	current_track_index = posmod(index, tracks.size())
	var track_def: TrackDefinition = tracks[current_track_index]

	_clear_active_track()
	total_checkpoints = 0
	if track_def.track_scene and _track_container:
		_active_track_node = track_def.track_scene.instantiate() as Node3D
		_track_container.add_child(_active_track_node)
		_wire_track_signals(_active_track_node)

	_respawn_pos = track_def.spawn_position
	_respawn_yaw = track_def.spawn_rotation_y
	highest_checkpoint = 0
	coins_collected = 0
	elapsed_time = 0.0
	match_state = MatchState.PLAYING

	_reset_raft_and_player(_respawn_pos, _respawn_yaw)
	track_loaded.emit(track_def, total_checkpoints)
	checkpoint_updated.emit(highest_checkpoint, total_checkpoints)
	coins_updated.emit(coins_collected)


func restart_track() -> void:
	load_track(current_track_index)


func next_track() -> void:
	load_track(current_track_index + 1)


func respawn_at_checkpoint() -> void:
	match_state = MatchState.PLAYING
	_reset_raft_and_player(_respawn_pos, _respawn_yaw)


## Ends the run as a failure. Safe to call from any hazard (needles, falling out of bounds...).
func fail_match(reason: String) -> void:
	if match_state != MatchState.PLAYING:
		return
	match_state = MatchState.FAILED
	if _raft:
		_raft.linear_velocity *= 0.15
		_raft.angular_velocity = Vector3.ZERO
	match_failed.emit(reason)


func _load_default_tracks() -> void:
	for path: String in DEFAULT_TRACK_PATHS:
		var track := load(path) as TrackDefinition if ResourceLoader.exists(path) else null
		if track:
			tracks.append(track)
		else:
			push_warning("TrackMatchCoordinator: could not load default track '%s'." % path)


func _clear_active_track() -> void:
	if not _active_track_node:
		return
	# Detach first so the old finish gate / hazards can't fire while waiting for queue_free.
	_active_track_node.get_parent().remove_child(_active_track_node)
	_active_track_node.queue_free()
	_active_track_node = null


func _wire_track_signals(track_root: Node) -> void:
	for node: Node in track_root.find_children("*", "Area3D", true, false):
		if node is TrackCheckpoint:
			var checkpoint := node as TrackCheckpoint
			total_checkpoints += 1
			checkpoint.checkpoint_reached.connect(_on_checkpoint_reached.bind(checkpoint))
		elif node is NeedleWallHazard:
			(node as NeedleWallHazard).hazard_triggered.connect(_on_hazard_triggered)
		elif node is FinishLineGate:
			(node as FinishLineGate).finish_reached.connect(_on_finish_reached)
		elif node is CollectibleCoin:
			(node as CollectibleCoin).coin_collected.connect(_on_coin_collected)


func _reset_raft_and_player(pos: Vector3, yaw: float) -> void:
	if _raft:
		_raft.linear_velocity = Vector3.ZERO
		_raft.angular_velocity = Vector3.ZERO
		_raft.global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
		_raft.reset_physics_interpolation()
	if _player:
		_player.velocity = Vector3.ZERO
		_player.global_position = pos + Vector3(0.0, PLAYER_SPAWN_HEIGHT, 0.0)
		_player.reset_physics_interpolation()
		_player.visible = true
		_player.set_match_outcome("playing")
		var fart: FartPropulsion = _player.get_fart_propulsion()
		if fart:
			fart.stamina = fart.max_stamina
			fart.is_overheated = false


func _on_checkpoint_reached(checkpoint_index: int, _raft_body: Node3D, checkpoint: TrackCheckpoint) -> void:
	if match_state != MatchState.PLAYING:
		return
	highest_checkpoint = maxi(highest_checkpoint, checkpoint_index)
	_respawn_pos = checkpoint.global_position + Vector3(0.0, RESPAWN_HEIGHT, 0.0)
	# _respawn_yaw is deliberately kept: it is the track's travel direction.
	checkpoint_updated.emit(highest_checkpoint, total_checkpoints)


func _on_hazard_triggered(_raft_body: Node3D) -> void:
	fail_match("Touched a Needle Wall!")


func _on_finish_reached(_raft_body: Node3D) -> void:
	if match_state != MatchState.PLAYING:
		return
	match_state = MatchState.WON
	match_won.emit(elapsed_time)


func _on_coin_collected(amount: int) -> void:
	if match_state != MatchState.PLAYING:
		return
	coins_collected += amount
	coins_updated.emit(coins_collected)
