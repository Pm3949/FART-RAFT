class_name BotPlayerInput
extends PlayerInput
## AI input provider that assists with steering toward checkpoints/finish while managing gas.

@export var rest_threshold: float = 32.0
@export var resume_threshold: float = 65.0
@export var burst_on_sec: float = 0.65
@export var burst_off_sec: float = 0.45

var _raft: RaftController
var _fart: FartPropulsion
var _coordinator: TrackMatchCoordinator
var _leader_player: PlayerController
var _resting: bool = false
var _phase_timer: float = 0.0
var _phase_offset: float = 0.0


func configure(
	raft: RaftController,
	fart: FartPropulsion,
	coordinator: TrackMatchCoordinator,
	seat_idx: int,
	leader_player: PlayerController = null
) -> void:
	_raft = raft
	_fart = fart
	_coordinator = coordinator
	_leader_player = leader_player
	_phase_offset = float(seat_idx) * 0.27
	_phase_timer = _phase_offset


func sample_input(delta: float) -> PlayerInputData:
	if not _raft or not is_instance_valid(_raft):
		_snapshot.reset()
		return _snapshot

	if _fart:
		if _fart.is_overheated or _fart.stamina < rest_threshold:
			_resting = true
		elif _fart.stamina >= resume_threshold:
			_resting = false

	_phase_timer += delta
	var cycle: float = burst_on_sec + burst_off_sec
	var in_burst: bool = fmod(_phase_timer, cycle) < burst_on_sec

	var target_pos: Vector3 = _find_navigation_target()
	var to_target: Vector3 = target_pos - _raft.global_position
	to_target.y = 0.0
	var dir_2d := Vector2(to_target.x, to_target.z)
	if dir_2d.length_squared() > 0.001:
		dir_2d = dir_2d.normalized()
	else:
		dir_2d = Vector2(0.0, -1.0)

	# If paired with a human leader on the same raft, only assist while the human is active.
	var leader_active: bool = true
	if _leader_player and is_instance_valid(_leader_player):
		var leader_in: PlayerInput = _leader_player.get_input_provider()
		if leader_in:
			var l_snap: PlayerInputData = leader_in.get_latest_input()
			leader_active = l_snap.fart or l_snap.aim.length_squared() > 0.01

	if not leader_active:
		_snapshot.reset()
		return _snapshot

	var wants_fart: bool = (not _resting) and in_burst
	var wants_boost: bool = wants_fart and _fart != null and _fart.stamina > 80.0 and to_target.length() > 14.0
	_snapshot.set_values(dir_2d, wants_fart, wants_boost, false)
	return _snapshot


func _find_navigation_target() -> Vector3:
	if _coordinator and _coordinator._active_track_node:
		var best_cp: TrackCheckpoint = null
		var best_idx: int = 999999
		for node: Node in _coordinator.get_tree().get_nodes_in_group("checkpoint"):
			if node is TrackCheckpoint:
				var cp := node as TrackCheckpoint
				if not cp.is_activated() and cp.checkpoint_index < best_idx:
					best_idx = cp.checkpoint_index
					best_cp = cp
		if best_cp:
			return best_cp.global_position
		var finish := _coordinator.get_tree().get_first_node_in_group("finish_gate") as Node3D
		if finish:
			return finish.global_position
	return _raft.global_position + Vector3(0.0, 0.0, -20.0)
