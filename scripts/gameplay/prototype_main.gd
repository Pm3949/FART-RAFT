extends Node3D
## Main gameplay scene: wires ocean, raft, player, camera, coordinator, audio and HUD together.

const CHARACTER_SCENES: Dictionary = {
	"shiba": "res://scenes/characters/ShibaCharacter.tscn",
	"monkey": "res://scenes/characters/MonkeyCharacter.tscn",
	"penguin": "res://scenes/characters/PenguinCharacter.tscn",
	"pig": "res://scenes/characters/PigCharacter.tscn",
	"frog": "res://scenes/characters/FrogCharacter.tscn",
	"cat": "res://scenes/characters/CatCharacter.tscn",
}
const BOT_ROSTER: PackedStringArray = ["penguin", "pig", "frog", "cat", "shiba", "monkey"]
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
	if _coordinator and SessionState.selected_track_index != _coordinator.current_track_index:
		_coordinator.load_track(SessionState.selected_track_index)
	_spawn_bot_crew()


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
	SessionState.selected_character_id = character_id
	SessionState.save_data()


func _spawn_bot_crew() -> void:
	for b: PlayerController in _bot_players:
		if is_instance_valid(b):
			b.queue_free()
	_bot_players.clear()
	if not _raft:
		return

	var bot_choices: Array[String] = []
	for cid: String in BOT_ROSTER:
		if cid != SessionState.selected_character_id:
			bot_choices.append(cid)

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
		bot_input.configure(_raft, fart, _coordinator, seat_idx)
		_bot_players.append(bot)


func _setup_ocean_and_raft() -> void:
	if _ocean:
		_ocean.add_to_group(OCEAN_GROUP)
		_ocean.follow_target = _raft
	if _raft and _ocean:
		_raft.set_ocean_system(_ocean)
		_raft.set_raft_model(SessionState.selected_raft_id)
		_raft.raft_collided.connect(_on_raft_collided)


func _connect_coordinator() -> void:
	if not _coordinator:
		return
	_coordinator.track_loaded.connect(_on_track_loaded)
	_coordinator.checkpoint_updated.connect(_on_checkpoint_updated)
	_coordinator.coins_updated.connect(_on_coins_updated)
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
	var fart: FartPropulsion = player.get_fart_propulsion()
	if not fart:
		return
	fart.set_custom_fart_color(SessionState.get_selected_fart_color())
	if not fart.propulsion_state_changed.is_connected(_on_propulsion_state_changed):
		fart.propulsion_state_changed.connect(_on_propulsion_state_changed)
	if not fart.gas_accident_triggered.is_connected(_on_gas_accident):
		fart.gas_accident_triggered.connect(_on_gas_accident)


func _on_gas_accident() -> void:
	if _camera_rig:
		_camera_rig.add_trauma(0.45)
	if _audio:
		_audio.play_fart(true)


func _on_propulsion_state_changed(is_propelling: bool, is_boosting: bool) -> void:
	if is_propelling and _audio:
		_audio.play_fart(is_boosting)


func _on_raft_collided(impact_speed: float, _contact_pos: Vector3) -> void:
	if _camera_rig:
		_camera_rig.add_trauma(clampf(impact_speed * 0.15, 0.25, 0.9))
	if _audio:
		_audio.play_collision()


func _on_track_loaded(_track_def: TrackDefinition, _total_cp: int) -> void:
	if _camera_rig:
		_camera_rig.set_cinematic_victory(false)
	if _player:
		_player.set_match_outcome("playing")


func _on_checkpoint_updated(reached: int, _total: int) -> void:
	if reached > 0 and _audio:
		_audio.play_checkpoint()


func _on_coins_updated(total: int) -> void:
	if total > 0 and _audio:
		_audio.play_coin()


func _on_match_failed(_reason: String) -> void:
	if _player:
		_player.set_match_outcome("defeat")
	if _audio:
		_audio.play_fail()


func _on_match_won(finish_time: float) -> void:
	if _coordinator:
		SessionState.award_match_rewards(_coordinator.coins_collected, true)
		var track: TrackDefinition = _coordinator.get_current_track()
		if track:
			SessionState.record_finish_time(track.track_id, finish_time)
	if _camera_rig:
		_camera_rig.set_cinematic_victory(true)
	if _player:
		_player.set_match_outcome("victory")
	if _audio:
		_audio.play_victory()
