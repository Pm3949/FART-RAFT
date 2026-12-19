extends Node3D
## Main gameplay scene: wires ocean, raft, player, camera, coordinator, audio and HUD together.

const CHARACTER_SCENES: Dictionary = {
	"shiba": "res://scenes/characters/ShibaCharacter.tscn",
	"monkey": "res://scenes/characters/MonkeyCharacter.tscn",
	"penguin": "res://scenes/characters/PenguinCharacter.tscn",
	"pig": "res://scenes/characters/PigCharacter.tscn",
	"frog": "res://scenes/characters/FrogCharacter.tscn",
	"cat": "res://scenes/characters/CatCharacter.tscn",
	"panda": "res://scenes/characters/PandaCharacter.tscn",
	"red_panda": "res://scenes/characters/RedPandaCharacter.tscn",
}
const BOT_ROSTER: PackedStringArray = ["penguin", "pig", "frog", "cat", "shiba", "monkey", "panda", "red_panda"]
const BOT_COLORS: PackedStringArray = ["toxic_green", "bubblegum_pink", "sunny_gold", "ocean_cyan"]
## The character already placed in the scene file ($PenguinCharacter).
const SCENE_DEFAULT_CHARACTER: String = "penguin"
const PLAYER_SPAWN_OFFSET: Vector3 = Vector3(0.0, 0.85, 0.0)
const OCEAN_GROUP: StringName = &"ocean_system"

@onready var _ocean: OceanWaveSystem = $TropicalOcean
@onready var _raft: RaftController = $Raft
@onready var _player: PlayerController = $PenguinCharacter
@onready var _camera_rig: ThirdPersonCameraRig = $CameraRig
@onready var _coordinator: TrackMatchCoordinator = $TrackMatchCoordinator
@onready var _audio: GameAudioController = $GameAudioController
@onready var _hud: CanvasLayer = $PrototypeHUD

var _bot_players: Array[PlayerController] = []
var _net_peer_inputs: Dictionary = {} # peer_id -> NetworkPlayerInput
var _client_local_input: LocalPlayerInput
var _shared_hazard_clock: float = 0.0


func _ready() -> void:
	_setup_ocean_and_raft()
	if _camera_rig and _raft:
		_camera_rig.set_target(_raft)

	_bind_active_player(_player)
	_connect_coordinator()
	_setup_hud()

	if SessionState.selected_character_id != SCENE_DEFAULT_CHARACTER:
		switch_character(SessionState.selected_character_id)
	elif _raft:
		_player.set_seat(_raft, 0)
	if _coordinator:
		if SessionState.selected_track_index != _coordinator.current_track_index:
			_coordinator.load_track(SessionState.selected_track_index)
		else:
			_on_track_loaded(_coordinator.get_current_track(), _coordinator.total_checkpoints)
	_setup_multiplayer_or_solo()


func _physics_process(delta: float) -> void:
	if _camera_rig and _raft:
		_camera_rig.set_track_forward_direction(_raft.get_track_forward_direction())
	var net := get_node_or_null("/root/NetworkManager")
	if not net or not net.is_multiplayer_active:
		return
	if net.is_host and _raft:
		_shared_hazard_clock += delta * SessionState.get_difficulty_hazard_multiplier()
		var snap: Dictionary = _raft.get_network_snapshot()
		snap["hazard_time"] = _shared_hazard_clock
		net.broadcast_raft_snapshot(snap)
	elif not net.is_host and _client_local_input:
		var snap: PlayerInputData = _client_local_input.sample_input(delta)
		var local_seat: int = _player.seat_index if _player else 0
		var pwr: float = 1.0 if snap.boost else 0.7
		net.send_client_input(local_seat, snap.aim, snap.fart, pwr, snap.slap)


## Android: the back button returns to the home screen, and progress is saved
## whenever the app is sent to the background (it may be killed there).
## Needs "application/config/quit_on_go_back=false" in project.godot.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			SessionState.save_data()
			get_tree().change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
		NOTIFICATION_APPLICATION_PAUSED:
			SessionState.save_data()


func switch_raft(raft_id: String) -> void:
	SessionState.select_raft(raft_id)
	if _raft:
		_raft.set_raft_model(raft_id)


func switch_character(character_id: String) -> void:
	var scene_path: String = CHARACTER_SCENES.get(character_id, "")
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_warning("prototype_main: unknown or missing character '%s'." % character_id)
		return
	var new_player := (load(scene_path) as PackedScene).instantiate() as PlayerController
	if not new_player:
		return

	var spawn_pos: Vector3 = Vector3(0.0, 1.0, 0.0)
	if _raft:
		spawn_pos = _raft.global_position + PLAYER_SPAWN_OFFSET
	elif _player:
		spawn_pos = _player.global_position

	if _player:
		_player.queue_free()
	add_child(new_player)
	new_player.global_position = spawn_pos
	_player = new_player

	_bind_active_player(_player)
	if _raft:
		_player.set_seat(_raft, 0)
	if _coordinator:
		_coordinator.set_player(_player)
	if _hud:
		_hud.rebind_player(_player)
	if SessionState.selected_mode_id == "solo":
		for b: PlayerController in _bot_players:
			if is_instance_valid(b) and b.get_input_provider() is BotPlayerInput:
				(b.get_input_provider() as BotPlayerInput).set_leader_player(_player)
	SessionState.selected_character_id = character_id
	SessionState.save_data()


func _setup_multiplayer_or_solo() -> void:
	var net := get_node_or_null("/root/NetworkManager")
	if not net or not net.is_multiplayer_active:
		_spawn_bot_crew()
		return

	if net.is_host:
		net.client_input_received.connect(_on_net_client_input)
		net.peer_left_match.connect(_on_net_peer_left)
		if _coordinator:
			_coordinator.checkpoint_updated.connect(func(reached: int, total: int) -> void:
				net.broadcast_match_event("checkpoint", {"reached": reached, "total": total})
			)
			_coordinator.raft_popped.connect(func(reason: String, _pos: Vector3) -> void:
				net.broadcast_match_event("popped", {"reason": reason, "wipeouts": _coordinator.wipeouts})
			)
			_coordinator.match_won.connect(func(finish_time: float) -> void:
				net.broadcast_match_event("won", {"time": finish_time})
			)
		_spawn_network_crew(net, true)
	else:
		if _coordinator:
			_coordinator.is_network_client = true
		if _raft:
			_raft.network_controlled_client = true
			_raft.freeze = true
		if _player and _player.get_input_provider() is LocalPlayerInput:
			_client_local_input = _player.get_input_provider() as LocalPlayerInput
		else:
			_client_local_input = LocalPlayerInput.new()
			if _player:
				_player.set_input_provider(_client_local_input)
			else:
				add_child(_client_local_input)
		net.raft_snapshot_received.connect(_on_net_raft_snapshot)
		net.match_event_received.connect(_on_net_match_event)
		_spawn_network_crew(net, false)


func _spawn_network_crew(net: Node, as_host: bool) -> void:
	for b: PlayerController in _bot_players:
		if is_instance_valid(b):
			b.queue_free()
	_bot_players.clear()
	_net_peer_inputs.clear()
	if not _raft:
		return

	var seat_to_peer: Dictionary = {}
	for pid: Variant in net.peers:
		var info: Dictionary = net.peers[pid]
		seat_to_peer[int(info.get("seat_index", 0))] = info

	var local_pid: int = multiplayer.get_unique_id()
	var local_seat: int = 0
	if not as_host and net.peers.has(local_pid):
		local_seat = int(net.peers[local_pid].get("seat_index", 0))

	var is_dedi: bool = bool(net.get("is_dedicated_server"))
	if is_dedi and _player:
		_player.visible = false
		_player.set_physics_process(false)
	for seat_idx: int in range(_raft.get_seat_count()):
		if (as_host and not is_dedi and seat_idx == 0) or (not as_host and seat_idx == local_seat):
			_player.set_seat(_raft, seat_idx)
			continue
		if seat_to_peer.has(seat_idx):
			var info: Dictionary = seat_to_peer[seat_idx]
			var pid: int = int(info.get("peer_id", 0))
			var cid: String = str(info.get("character_id", "penguin"))
			var p := _spawn_seat_character(cid, seat_idx, str(info.get("fart_color_id", "toxic_green")))
			if p:
				var net_in := NetworkPlayerInput.new()
				p.set_input_provider(net_in)
				_net_peer_inputs[pid] = net_in
		else:
			_raft.register_seat_player(seat_idx, null)


func _spawn_seat_character(char_id: String, seat_idx: int, color_id: String) -> PlayerController:
	var scene_path: String = CHARACTER_SCENES.get(char_id, CHARACTER_SCENES["penguin"])
	var p := (load(scene_path) as PackedScene).instantiate() as PlayerController
	if not p:
		return null
	add_child(p)
	p.set_raft(_raft)
	p.set_camera_rig(_camera_rig)
	p.set_seat(_raft, seat_idx)
	var fart: FartPropulsion = p.get_fart_propulsion()
	if fart:
		fart.set_custom_fart_color(SessionState.FART_COLOR_PRESETS.get(color_id, Color.GREEN))
	_bot_players.append(p)
	return p


func _on_net_client_input(peer_id: int, _seat: int, aim: Vector2, fart_pressed: bool, power: float, slap: bool) -> void:
	var net_in: NetworkPlayerInput = _net_peer_inputs.get(peer_id)
	if net_in:
		net_in.apply_network_input(aim, fart_pressed, power > 0.85, slap)


func _on_net_peer_left(peer_id: int, seat_index: int) -> void:
	_net_peer_inputs.erase(peer_id)
	if not _raft or seat_index < 0 or seat_index >= _raft.get_seat_count():
		return
	var seats: Array[Node3D] = _raft.get_seat_players()
	var seat_node: Node3D = seats[seat_index]
	if is_instance_valid(seat_node) and seat_node is PlayerController:
		seat_node.queue_free()
	_raft.register_seat_player(seat_index, null)


func _on_net_raft_snapshot(snapshot: Dictionary) -> void:
	if _raft:
		_raft.apply_network_snapshot(snapshot)
	if snapshot.has("hazard_time") and _coordinator and _coordinator._active_track_node:
		var t: float = float(snapshot["hazard_time"])
		for node: Node in _coordinator._active_track_node.find_children("*", "HazardMover", true, false):
			if node is HazardMover:
				(node as HazardMover).set_time(t)


func _on_net_match_event(event_type: String, data: Dictionary) -> void:
	if not _coordinator:
		return
	match event_type:
		"checkpoint":
			_coordinator.highest_checkpoint = int(data.get("reached", _coordinator.highest_checkpoint))
			var total_cp: int = int(data.get("total", _coordinator.total_checkpoints))
			_coordinator.checkpoint_updated.emit(_coordinator.highest_checkpoint, total_cp)
		"popped":
			_coordinator.wipeouts = int(data.get("wipeouts", _coordinator.wipeouts + 1))
			_coordinator.wipeouts_updated.emit(_coordinator.wipeouts)
			_coordinator.raft_popped.emit(str(data.get("reason", "Popped!")), _raft.global_position if _raft else Vector3.ZERO)
		"won":
			_coordinator.match_state = TrackMatchCoordinator.MatchState.WON
			_coordinator.match_won.emit(float(data.get("time", _coordinator.elapsed_time)))


func _spawn_bot_crew() -> void:
	for b: PlayerController in _bot_players:
		if is_instance_valid(b):
			b.queue_free()
	_bot_players.clear()
	if not _raft or SessionState.selected_mode_id == "raft_rumble":
		return

	var bot_choices: Array[String] = []
	for cid: String in BOT_ROSTER:
		if cid != SessionState.selected_character_id:
			bot_choices.append(cid)

	var leader: PlayerController = _player if SessionState.selected_mode_id == "solo" else null
	for seat_idx: int in range(1, _raft.get_seat_count()):
		var char_id: String = bot_choices[(seat_idx - 1) % bot_choices.size()]
		var scene_path: String = CHARACTER_SCENES.get(char_id, "")
		if scene_path.is_empty():
			continue
		var bot := (load(scene_path) as PackedScene).instantiate() as PlayerController
		if not bot:
			continue
		var bot_input := BotPlayerInput.new()
		bot.set_input_provider(bot_input)
		add_child(bot)
		bot.set_raft(_raft)
		bot.set_camera_rig(_camera_rig)
		bot.set_seat(_raft, seat_idx)
		var fart: FartPropulsion = bot.get_fart_propulsion()
		if fart:
			var col_key: String = BOT_COLORS[seat_idx % BOT_COLORS.size()]
			fart.set_custom_fart_color(SessionState.FART_COLOR_PRESETS.get(col_key, Color.GREEN))
		bot_input.configure(_raft, fart, _coordinator, seat_idx, leader)
		_bot_players.append(bot)


func _setup_ocean_and_raft() -> void:
	if _ocean:
		_ocean.add_to_group(OCEAN_GROUP)
		_ocean.follow_target = _raft
		var sun := _ocean.get_node_or_null(^"SunLight") as DirectionalLight3D
		if sun:
			sun.shadow_enabled = SessionState.graphics_quality != "low"
	var vp := get_viewport()
	if vp:
		match SessionState.graphics_quality:
			"low": vp.scaling_3d_scale = 0.75
			"high": vp.scaling_3d_scale = 1.0
			_: vp.scaling_3d_scale = 0.9
	if _raft and _ocean:
		_raft.set_ocean_system(_ocean)
		_raft.set_raft_model(SessionState.selected_raft_id)
		_raft.raft_collided.connect(_on_raft_collided)


func _connect_coordinator() -> void:
	if not _coordinator:
		return
	_coordinator.track_loaded.connect(_on_track_loaded)
	_coordinator.checkpoint_updated.connect(_on_checkpoint_updated)
	_coordinator.match_failed.connect(_on_match_failed)
	_coordinator.match_won.connect(_on_match_won)


func _setup_hud() -> void:
	if not (_hud and _raft and _player):
		return
	_hud.bind(_raft, _player.get_fart_propulsion(), _player, _coordinator)
	_hud.character_selected.connect(switch_character)
	_hud.raft_selected.connect(switch_raft)


func _bind_active_player(player: PlayerController) -> void:
	if not player:
		return
	player.set_raft(_raft)
	player.set_camera_rig(_camera_rig)
	var visual_root: Node3D = player.get_node_or_null(^"VisualRoot") as Node3D
	if visual_root:
		var cos := visual_root.get_node_or_null(^"CharacterCosmetics") as CharacterCosmetics
		if not cos:
			cos = CharacterCosmetics.new()
			cos.name = "CharacterCosmetics"
			visual_root.add_child(cos)
		cos.apply_cosmetics(SessionState.selected_hat_id, SessionState.selected_glasses_id)
	if not player.jumped.is_connected(_on_player_jumped):
		player.jumped.connect(_on_player_jumped)
	if not player.slapped_teammate.is_connected(_on_player_slapped):
		player.slapped_teammate.connect(_on_player_slapped)
	var fart: FartPropulsion = player.get_fart_propulsion()
	if not fart:
		return
	fart.set_custom_fart_color(SessionState.get_selected_fart_color())
	if not fart.propulsion_state_changed.is_connected(_on_propulsion_state_changed):
		fart.propulsion_state_changed.connect(_on_propulsion_state_changed)
	if not fart.gas_accident_triggered.is_connected(_on_gas_accident):
		fart.gas_accident_triggered.connect(_on_gas_accident)


func _on_player_jumped() -> void:
	if _audio:
		_audio.play_jump()


func _on_player_slapped(_target: PlayerController) -> void:
	if _camera_rig:
		_camera_rig.add_trauma(0.22)
	if _audio:
		_audio.play_slap()


func _on_gas_accident() -> void:
	if _camera_rig:
		_camera_rig.add_trauma(0.45)
	if _audio:
		_audio.play_fart(true, true)


func _on_propulsion_state_changed(is_propelling: bool, is_boosting: bool) -> void:
	if not _audio:
		return
	if is_propelling:
		_audio.play_fart(is_boosting)
	else:
		_audio.stop_long_fart()


func _on_raft_collided(impact_speed: float, _contact_pos: Vector3) -> void:
	if _camera_rig:
		_camera_rig.add_trauma(clampf(impact_speed * 0.15, 0.25, 0.9))
	if _audio:
		_audio.play_collision()


func _on_track_loaded(_track_def: TrackDefinition, _total_cp: int) -> void:
	if _audio:
		_audio.stop_long_fart(true)
	if _camera_rig:
		_camera_rig.set_cinematic_victory(false)
	if _player:
		_player.set_match_outcome("playing")
	var track_container := get_node_or_null(^"TrackContainer")
	var has_chute_water: bool = track_container != null and track_container.find_child("ChuteWater*", true, false) != null
	var is_chute: bool = has_chute_water or not get_tree().get_nodes_in_group("chute_track").is_empty()
	if _ocean:
		var ocean_mesh := _ocean.get_node_or_null(^"OceanMesh") as Node3D
		var scenery := _ocean.get_node_or_null(^"Scenery") as Node3D
		if ocean_mesh:
			ocean_mesh.visible = not is_chute
		if scenery:
			scenery.visible = not is_chute
			for col: Node in scenery.find_children("*", "CollisionShape3D", true, false):
				if col is CollisionShape3D:
					(col as CollisionShape3D).disabled = is_chute
	if _raft:
		_raft.use_chute_surface = is_chute


func _on_checkpoint_updated(reached: int, _total: int) -> void:
	if reached > 0 and _audio:
		_audio.play_checkpoint()


func _on_match_failed(_reason: String) -> void:
	if _player:
		_player.set_match_outcome("defeat")
	if _audio:
		_audio.play_fail()


func _on_match_won(finish_time: float) -> void:
	if _coordinator:
		SessionState.last_run_xp_earned = SessionState.award_match_rewards(0, true)
		SessionState.unlock_next_track(_coordinator.current_track_index)
		var track: TrackDefinition = _coordinator.get_current_track()
		if track:
			SessionState.last_run_new_record = SessionState.record_finish_time(track.track_id, finish_time)
	if _camera_rig:
		_camera_rig.set_cinematic_victory(true)
	if _player:
		_player.set_match_outcome("victory")
	if _audio:
		_audio.play_victory()
