class_name TrackMatchCoordinator
extends Node
## Orchestrates track loading, checkpoints, coins, hazards and the finish flow.

signal track_loaded(track_def: TrackDefinition, total_checkpoints: int)
signal checkpoint_updated(reached_count: int, total_checkpoints: int)
signal coins_updated(total_coins: int)
signal wipeouts_updated(total_wipeouts: int)
signal raft_popped(reason: String, world_pos: Vector3)
signal match_failed(reason: String)
signal match_won(finish_time: float)
signal finish_blocked(reached_cp: int, total_cp: int)

enum MatchState { PLAYING, FAILED, WON }

const RESPAWN_HEIGHT: float = 0.55
const PLAYER_SPAWN_HEIGHT: float = 0.65
## How far ahead on the track centre line the "forward" direction is read (metres).
const GUIDE_LOOKAHEAD: float = 12.0
const GUIDE_SMOOTHING: float = 7.0
## If the raft is further than this from the remembered path segment it was teleported: search everywhere.
const GUIDE_RESEARCH_DISTANCE: float = 30.0

@export var tracks: Array[TrackDefinition] = []
@export var track_container_path: NodePath
@export var raft_path: NodePath
@export var player_path: NodePath
@export var auto_respawn_delay: float = 0.85

var current_track_index: int = 0
var match_state: MatchState = MatchState.PLAYING
var elapsed_time: float = 0.0
var highest_checkpoint: int = 0
var total_checkpoints: int = 0
var coins_collected: int = 0
var wipeouts: int = 0
var is_network_client: bool = false
var _auto_respawn_timer: float = 0.0

var _track_container: Node3D
var _active_track_node: Node3D
var _raft: RaftController
var _player: PlayerController
var _respawn_pos: Vector3 = Vector3(0.0, RESPAWN_HEIGHT, 0.0)
var _respawn_yaw: float = 0.0

# Track guidance: the centre line of the course (from the scene's "Waypoints" node, or checkpoints).
var _waypoints: PackedVector3Array = PackedVector3Array()
var _waypoints_y: PackedFloat32Array = PackedFloat32Array()
var _wp_distance: PackedFloat32Array = PackedFloat32Array() # arc length at each waypoint
var _guide_segment: int = 0
var _guide_forward: Vector3 = Vector3.FORWARD
var _guide_elevation: float = 0.0
var _lateral_offset: float = 0.0
var _progress: float = 0.0
var _checkpoint_nodes: Array[TrackCheckpoint] = []
var _finish_node: Node3D


func _ready() -> void:
	_track_container = get_node_or_null(track_container_path) as Node3D
	_raft = get_node_or_null(raft_path) as RaftController
	_player = get_node_or_null(player_path) as PlayerController

	if tracks.is_empty():
		_load_default_tracks()
	if not tracks.is_empty():
		load_track(SessionState.selected_track_index)


func _process(delta: float) -> void:
	if match_state == MatchState.PLAYING:
		elapsed_time += delta
		var floor_y: float = _guide_elevation if not _waypoints_y.is_empty() else _respawn_pos.y
		if not is_network_client and _raft and _raft.global_position.y < (floor_y - 14.0):
			fail_match("Fell off the course!")
	elif not is_network_client and match_state == MatchState.FAILED and _auto_respawn_timer > 0.0:
		elapsed_time += delta
		_auto_respawn_timer -= delta
		if _auto_respawn_timer <= 0.0:
			respawn_at_checkpoint()


func _physics_process(delta: float) -> void:
	if match_state == MatchState.PLAYING and _raft and _waypoints.size() >= 2:
		_update_guidance(delta)


## Signed distance (m) of the raft from the track centre line. Positive = right of the line.
func get_lateral_offset() -> float:
	return _lateral_offset


## 0..1 progress along the course (handy for race ranking and a progress bar).
func get_progress() -> float:
	return _progress


func get_track_progress() -> float:
	return _progress


## Direction the course runs at the raft's position (flat, normalized).
func get_guide_forward() -> Vector3:
	return _guide_forward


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
	if not is_network_client:
		SessionState.selected_track_index = current_track_index
	var track_def: TrackDefinition = tracks[current_track_index]

	_clear_active_track()
	total_checkpoints = 0
	_checkpoint_nodes.clear()
	_finish_node = null
	if track_def.track_scene and _track_container:
		_active_track_node = track_def.track_scene.instantiate() as Node3D
		_track_container.add_child(_active_track_node)
		_wire_track_signals(_active_track_node)
	_build_waypoints(_active_track_node, track_def)

	_respawn_pos = track_def.spawn_position
	_respawn_yaw = track_def.spawn_rotation_y
	highest_checkpoint = 0
	coins_collected = 0
	wipeouts = 0
	elapsed_time = 0.0
	_auto_respawn_timer = 0.0
	match_state = MatchState.PLAYING

	_reset_raft_and_player(_respawn_pos, _respawn_yaw)
	track_loaded.emit(track_def, total_checkpoints)
	checkpoint_updated.emit(highest_checkpoint, total_checkpoints)
	coins_updated.emit(coins_collected)
	wipeouts_updated.emit(wipeouts)


func restart_track() -> void:
	load_track(current_track_index)


func next_track() -> void:
	load_track(current_track_index + 1)


func respawn_at_checkpoint() -> void:
	match_state = MatchState.PLAYING
	_reset_raft_and_player(_respawn_pos, _respawn_yaw)


## Ends the run as a pop/wipeout. Auto-respawns at last checkpoint when auto_respawn_delay > 0.
func fail_match(reason: String) -> void:
	if match_state != MatchState.PLAYING:
		return
	match_state = MatchState.FAILED
	wipeouts += 1
	wipeouts_updated.emit(wipeouts)
	var pop_pos: Vector3 = _raft.global_position if _raft else Vector3.ZERO
	raft_popped.emit(reason, pop_pos)
	if _raft:
		_raft.pop_up()
	if auto_respawn_delay > 0.0:
		_auto_respawn_timer = auto_respawn_delay
	else:
		match_failed.emit(reason)


func _load_default_tracks() -> void:
	tracks.append_array(TrackCatalog.build_all())
	if tracks.is_empty():
		push_warning("TrackMatchCoordinator: no tracks found (check TrackCatalog.TRACK_DIR).")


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
			_checkpoint_nodes.append(checkpoint)
			checkpoint.checkpoint_reached.connect(_on_checkpoint_reached.bind(checkpoint))
		elif node is NeedleWallHazard:
			(node as NeedleWallHazard).hazard_triggered.connect(_on_hazard_triggered)
		elif node is FinishLineGate:
			_finish_node = node as FinishLineGate
			(node as FinishLineGate).finish_reached.connect(_on_finish_reached)


func _reset_raft_and_player(pos: Vector3, yaw: float) -> void:
	if _raft:
		_raft.teleport_to(Transform3D(Basis(Vector3.UP, yaw), pos))
	_guide_segment = 0
	_guide_forward = Vector3(-sin(yaw), 0.0, -cos(yaw))
	if _raft:
		_raft.set_track_forward_direction(_guide_forward)
	for player: PlayerController in _all_players():
		player.velocity = Vector3.ZERO
		if player.seat_index >= 0 and _raft:
			player.snap_to_seat()
		else:
			player.global_position = pos + Vector3(0.0, PLAYER_SPAWN_HEIGHT, 0.0)
			player.reset_physics_interpolation()
		player.visible = true
		player.set_match_outcome("playing")
		var fart: FartPropulsion = player.get_fart_propulsion()
		if fart:
			fart.stamina = fart.max_stamina
			fart.is_overheated = false


## Every player on the raft: seated players (registered with the raft) plus the main player.
func _all_players() -> Array[PlayerController]:
	var result: Array[PlayerController] = []
	if _raft:
		for node: Node3D in _raft.get_seat_players():
			if is_instance_valid(node) and node is PlayerController and not result.has(node):
				result.append(node as PlayerController)
	if _player and is_instance_valid(_player) and not result.has(_player):
		result.append(_player)
	return result


func get_all_players() -> Array[PlayerController]:
	return _all_players()


# ----------------------------------------------------------------------------- track guidance
func _build_waypoints(track_root: Node3D, track_def: TrackDefinition) -> void:
	_waypoints = PackedVector3Array()
	_waypoints_y = PackedFloat32Array()
	_wp_distance = PackedFloat32Array()
	var wp_root: Node = track_root.get_node_or_null(^"Waypoints") if track_root else null
	if wp_root:
		for child: Node in wp_root.get_children():
			if child is Node3D:
				var gp: Vector3 = (child as Node3D).global_position
				_waypoints.append(_flat(gp))
				_waypoints_y.append(gp.y)
	else:
		# Hand-made track without a Waypoints node: spawn -> checkpoints (in order) -> finish.
		_waypoints.append(_flat(track_def.spawn_position))
		_waypoints_y.append(track_def.spawn_position.y)
		var ordered: Array[TrackCheckpoint] = _checkpoint_nodes.duplicate()
		ordered.sort_custom(func(a: TrackCheckpoint, b: TrackCheckpoint) -> bool: return a.checkpoint_index < b.checkpoint_index)
		for cp: TrackCheckpoint in ordered:
			_waypoints.append(_flat(cp.global_position))
			_waypoints_y.append(cp.global_position.y)
		if _finish_node:
			_waypoints.append(_flat(_finish_node.global_position))
			_waypoints_y.append(_finish_node.global_position.y)
	var total: float = 0.0
	for i: int in range(_waypoints.size()):
		if i > 0:
			total += _waypoints[i].distance_to(_waypoints[i - 1])
		_wp_distance.append(total)
	_guide_segment = 0
	_guide_elevation = _waypoints_y[0] if not _waypoints_y.is_empty() else track_def.spawn_position.y
	_lateral_offset = 0.0
	_progress = 0.0


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _segment_dir(i: int) -> Vector3:
	var d: Vector3 = _waypoints[i + 1] - _waypoints[i]
	return d.normalized() if d.length_squared() > 0.0001 else Vector3.FORWARD


## Position on the centre line `s` metres from the start.
func _tangent_at(s: float) -> Vector3:
	var last: int = _waypoints.size() - 2
	var i: int = 0
	while i < last and _wp_distance[i + 1] < s:
		i += 1
	return _segment_dir(i)


func _update_guidance(delta: float) -> void:
	var p: Vector3 = _flat(_raft.global_position)
	var last: int = _waypoints.size() - 2
	var lo: int = maxi(_guide_segment - 2, 0)
	var hi: int = mini(_guide_segment + 8, last)
	var best: Dictionary = _closest_on_path(p, lo, hi)
	if float(best["dist"]) > GUIDE_RESEARCH_DISTANCE: # teleported (respawn / restart)
		best = _closest_on_path(p, 0, last)
	_guide_segment = int(best["seg"])
	var closest: Vector3 = best["point"]
	var seg_dir: Vector3 = _segment_dir(_guide_segment)
	var here: float = _wp_distance[_guide_segment] + _waypoints[_guide_segment].distance_to(closest)
	var seg_len: float = maxf(_waypoints[_guide_segment].distance_to(_waypoints[_guide_segment + 1]), 0.001)
	var seg_t: float = clampf(_waypoints[_guide_segment].distance_to(closest) / seg_len, 0.0, 1.0)
	if _guide_segment + 1 < _waypoints_y.size():
		_guide_elevation = lerpf(_waypoints_y[_guide_segment], _waypoints_y[_guide_segment + 1], seg_t)
	var total: float = maxf(_wp_distance[_wp_distance.size() - 1], 0.001)
	_progress = clampf(here / total, 0.0, 1.0)
	_lateral_offset = (p - closest).dot(seg_dir.cross(Vector3.UP).normalized())

	# "Forward" = how the course runs just ahead, smoothed so corners don't snap the role hints.
	var ahead: Vector3 = _tangent_at(minf(here + GUIDE_LOOKAHEAD, total))
	var wanted: Vector3 = (seg_dir + ahead).normalized()
	_guide_forward = _guide_forward.lerp(wanted, clampf(GUIDE_SMOOTHING * delta, 0.0, 1.0)).normalized()
	_raft.set_track_forward_direction(_guide_forward)


func _closest_on_path(p: Vector3, lo: int, hi: int) -> Dictionary:
	var best_dist: float = INF
	var best_seg: int = lo
	var best_point: Vector3 = _waypoints[lo]
	for i: int in range(lo, hi + 1):
		var a: Vector3 = _waypoints[i]
		var ab: Vector3 = _waypoints[i + 1] - a
		var len_sq: float = ab.length_squared()
		var t: float = clampf((p - a).dot(ab) / len_sq, 0.0, 1.0) if len_sq > 0.0001 else 0.0
		var q: Vector3 = a + ab * t
		var d: float = p.distance_to(q)
		if d < best_dist:
			best_dist = d
			best_seg = i
			best_point = q
	return {"dist": best_dist, "seg": best_seg, "point": best_point}


func _on_checkpoint_reached(checkpoint_index: int, _raft_body: Node3D, checkpoint: TrackCheckpoint) -> void:
	if is_network_client or match_state != MatchState.PLAYING:
		return
	# Enforce sequential checkpoint order (no skipping checkpoints).
	if checkpoint_index != highest_checkpoint + 1:
		checkpoint.reset_checkpoint()
		return
	highest_checkpoint = checkpoint_index
	_respawn_pos = checkpoint.global_position + Vector3(0.0, RESPAWN_HEIGHT, 0.0)
	# Curvy tracks set a per-checkpoint yaw; otherwise keep the track's own travel direction.
	if checkpoint.override_respawn_yaw:
		_respawn_yaw = checkpoint.respawn_yaw
	checkpoint_updated.emit(highest_checkpoint, total_checkpoints)


func _on_hazard_triggered(_raft_body: Node3D) -> void:
	if is_network_client:
		return
	fail_match("Touched a Needle Wall!")


func _on_finish_reached(_raft_body: Node3D) -> void:
	if is_network_client or match_state != MatchState.PLAYING:
		return
	if total_checkpoints > 0 and highest_checkpoint < total_checkpoints:
		finish_blocked.emit(highest_checkpoint, total_checkpoints)
		return
	match_state = MatchState.WON
	match_won.emit(elapsed_time)


func _on_coin_collected(amount: int) -> void:
	if match_state != MatchState.PLAYING:
		return
	coins_collected += amount
	coins_updated.emit(coins_collected)