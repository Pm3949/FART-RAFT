extends CanvasLayer
## Loosely-coupled gameplay HUD listening to RaftController, FartPropulsion, and TrackMatchCoordinator.

signal character_selected(character_id: String)
signal raft_selected(raft_id: String)

@onready var _stamina_bar: ProgressBar = $MarginContainer/TopLeft/StaminaRow/StaminaBar
@onready var _stamina_status: Label = $MarginContainer/TopLeft/StaminaRow/StatusLabel
@onready var _speed_label: Label = $MarginContainer/TopLeft/SpeedLabel
@onready var _zone_label: Label = $MarginContainer/TopLeft/ZoneLabel
@onready var _checkpoint_label: Label = $MarginContainer/TopLeft/CheckpointLabel
@onready var _coins_label: Label = $MarginContainer/TopLeft/CoinsLabel
@onready var _crew_bars: Array[ProgressBar] = [
	$MarginContainer/TopLeft/CrewGasRow/Seat0Bar,
	$MarginContainer/TopLeft/CrewGasRow/Seat1Bar,
	$MarginContainer/TopLeft/CrewGasRow/Seat2Bar,
	$MarginContainer/TopLeft/CrewGasRow/Seat3Bar,
]
@onready var _track_name_label: Label = $MarginContainer/TopRight/TrackNameLabel
@onready var _timer_label: Label = $MarginContainer/TopRight/TimerLabel
@onready var _mobile_controls: MobileControls = $MobileControls

@onready var _result_panel: PanelContainer = $ResultPanel
@onready var _result_title: Label = $ResultPanel/Margin/VBox/ResultTitle
@onready var _result_sub: Label = $ResultPanel/Margin/VBox/ResultSub
@onready var _respawn_btn: Button = $ResultPanel/Margin/VBox/Buttons/RespawnBtn
@onready var _next_track_btn: Button = $ResultPanel/Margin/VBox/Buttons/NextTrackBtn
@onready var _pause_panel: PanelContainer = $PausePanel

var _raft: RaftController
var _fart_propulsion: FartPropulsion
var _player: PlayerController
var _coordinator: TrackMatchCoordinator
var _impact_flash_timer: float = 0.0


func _ready() -> void:
	if _mobile_controls:
		_mobile_controls.visible = SessionState.show_mobile_controls or OS.has_feature("mobile")
		_mobile_controls.joystick_changed.connect(_on_mobile_joystick)
		_mobile_controls.fart_held_changed.connect(_on_mobile_fart)
		_mobile_controls.boost_held_changed.connect(_on_mobile_boost)
		_mobile_controls.jump_triggered.connect(_on_mobile_jump)


func bind(
	raft: RaftController,
	fart_propulsion: FartPropulsion,
	player: PlayerController = null,
	coordinator: TrackMatchCoordinator = null
) -> void:
	_raft = raft
	_fart_propulsion = fart_propulsion
	_player = player
	_coordinator = coordinator

	if _raft and not _raft.raft_collided.is_connected(_on_raft_collided):
		_raft.raft_collided.connect(_on_raft_collided)
	if _fart_propulsion and not _fart_propulsion.stamina_changed.is_connected(_on_stamina_changed):
		_fart_propulsion.stamina_changed.connect(_on_stamina_changed)
		_on_stamina_changed(_fart_propulsion.stamina, _fart_propulsion.max_stamina, _fart_propulsion.is_overheated)
	if _coordinator:
		if not _coordinator.track_loaded.is_connected(_on_track_loaded):
			_coordinator.track_loaded.connect(_on_track_loaded)
			_coordinator.checkpoint_updated.connect(_on_checkpoint_updated)
			_coordinator.coins_updated.connect(_on_coins_updated)
			_coordinator.match_failed.connect(_on_match_failed)
			_coordinator.match_won.connect(_on_match_won)
		if _coordinator.current_track_index < _coordinator.tracks.size():
			_on_track_loaded(_coordinator.tracks[_coordinator.current_track_index], _coordinator.total_checkpoints)
			_on_checkpoint_updated(_coordinator.highest_checkpoint, _coordinator.total_checkpoints)
			_on_coins_updated(_coordinator.coins_collected)


func rebind_player(player: PlayerController) -> void:
	_player = player
	_fart_propulsion = player.get_fart_propulsion() if player else null
	if _fart_propulsion and not _fart_propulsion.stamina_changed.is_connected(_on_stamina_changed):
		_fart_propulsion.stamina_changed.connect(_on_stamina_changed)
		_on_stamina_changed(_fart_propulsion.stamina, _fart_propulsion.max_stamina, _fart_propulsion.is_overheated)


func _process(delta: float) -> void:
	if _impact_flash_timer > 0.0:
		_impact_flash_timer = maxf(0.0, _impact_flash_timer - delta)
	if _raft and _speed_label:
		var extra: String = "  [SPLASH!]" if _impact_flash_timer > 0.0 else ""
		_speed_label.text = "Raft Speed: %.1f m/s%s" % [_raft.get_horizontal_speed(), extra]
	if _raft and _player and _zone_label:
		_zone_label.text = "Raft Corner Zone: %s" % _raft.get_corner_zone_name(_player.global_position)
	if _raft:
		_update_crew_gas_bars()
	if _coordinator and _timer_label:
		_timer_label.text = "Time: %.1fs" % _coordinator.elapsed_time


func _update_crew_gas_bars() -> void:
	var seats: Array[Node3D] = _raft.get_seat_players()
	for i: int in range(mini(_crew_bars.size(), seats.size())):
		var bar: ProgressBar = _crew_bars[i]
		var seat_node: Node3D = seats[i]
		if not is_instance_valid(seat_node) or not (seat_node is PlayerController):
			bar.visible = false
			continue
		var fart: FartPropulsion = (seat_node as PlayerController).get_fart_propulsion()
		if not fart:
			bar.visible = false
			continue
		bar.visible = true
		bar.max_value = fart.max_stamina
		bar.value = fart.stamina
		bar.modulate = Color(1.0, 0.35, 0.35) if fart.is_overheated else Color(0.55, 0.96, 0.35)


func _on_mobile_joystick(vec: Vector2) -> void:
	if _player:
		_player.set_touch_move(vec)


func _on_mobile_fart(held: bool) -> void:
	if _player:
		_player.set_touch_fart(held)


func _on_mobile_boost(held: bool) -> void:
	if _player:
		_player.set_touch_boost(held)


func _on_mobile_jump() -> void:
	if _player:
		_player.trigger_touch_jump()


func _on_raft_collided(_impact_speed: float, _contact_pos: Vector3) -> void:
	_impact_flash_timer = 0.75


func _on_stamina_changed(current: float, maximum: float, is_locked: bool) -> void:
	if _stamina_bar:
		_stamina_bar.max_value = maximum
		_stamina_bar.value = current
	if _stamina_status:
		if is_locked:
			_stamina_status.text = "RECHARGING!"
			_stamina_status.modulate = Color(1.0, 0.35, 0.35)
		elif _fart_propulsion and _fart_propulsion.is_boosting:
			_stamina_status.text = "BOOST!"
			_stamina_status.modulate = Color(1.0, 0.85, 0.2)
		elif _fart_propulsion and _fart_propulsion.is_propelling:
			_stamina_status.text = "FARTING"
			_stamina_status.modulate = Color(0.55, 1.0, 0.35)
		else:
			_stamina_status.text = "READY"
			_stamina_status.modulate = Color(0.85, 0.96, 1.0)


func _on_track_loaded(track_def: TrackDefinition, total_cp: int) -> void:
	if _result_panel:
		_result_panel.visible = false
	if _track_name_label and track_def:
		_track_name_label.text = track_def.track_name
	_on_checkpoint_updated(0, total_cp)
	_on_coins_updated(0)


func _on_checkpoint_updated(reached: int, total: int) -> void:
	if _checkpoint_label:
		_checkpoint_label.text = "Checkpoints: %d / %d" % [reached, total]


func _on_coins_updated(total: int) -> void:
	if _coins_label:
		_coins_label.text = "Coins: %d" % total


func _on_match_failed(reason: String) -> void:
	if not _result_panel:
		return
	_result_panel.visible = true
	_result_title.text = "POPPED! TRACK FAILED!"
	_result_title.modulate = Color(1.0, 0.35, 0.35)
	_result_sub.text = reason
	_respawn_btn.visible = true
	_next_track_btn.visible = false


func _on_match_won(finish_time: float) -> void:
	if not _result_panel:
		return
	_result_panel.visible = true
	_result_title.text = "FINISH! VICTORY!"
	_result_title.modulate = Color(0.35, 1.0, 0.45)
	var coins_txt: String = " | Coins: %d" % _coordinator.coins_collected if _coordinator else ""
	_result_sub.text = "Cleared in %.1f seconds!%s" % [finish_time, coins_txt]
	_respawn_btn.visible = false
	_next_track_btn.visible = true


func _on_track_1_pressed() -> void:
	if _coordinator:
		_coordinator.load_track(0)


func _on_track_2_pressed() -> void:
	if _coordinator:
		_coordinator.load_track(1)


func _on_restart_pressed() -> void:
	if _coordinator:
		_coordinator.restart_track()


func _on_respawn_pressed() -> void:
	if _result_panel:
		_result_panel.visible = false
	if _coordinator:
		_coordinator.respawn_at_checkpoint()


func _on_next_track_pressed() -> void:
	if _coordinator:
		_coordinator.next_track()


func _on_char_penguin_pressed() -> void:
	character_selected.emit("shiba")


func _on_char_pig_pressed() -> void:
	character_selected.emit("monkey")


func _on_char_frog_pressed() -> void:
	character_selected.emit("penguin")


func _on_char_cat_pressed() -> void:
	character_selected.emit("frog")


func _on_raft_wooden_pressed() -> void:
	raft_selected.emit("wooden")


func _on_raft_flamingo_pressed() -> void:
	raft_selected.emit("flamingo")


func _on_raft_shark_pressed() -> void:
	raft_selected.emit("shark")


func _on_raft_tube_pressed() -> void:
	raft_selected.emit("tube")


func _on_pause_pressed() -> void:
	get_tree().paused = true
	if _pause_panel:
		_pause_panel.visible = true


func _on_resume_pressed() -> void:
	get_tree().paused = false
	if _pause_panel:
		_pause_panel.visible = false


func _on_home_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/HomeScreen.tscn")
