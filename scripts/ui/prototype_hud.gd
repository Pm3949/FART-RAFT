extends CanvasLayer
## Tropical party-game gameplay HUD listening to RaftController, FartPropulsion, and TrackMatchCoordinator.

signal character_selected(character_id: String)
signal raft_selected(raft_id: String)

@onready var _stamina_bar: ProgressBar = $MarginContainer/HudVBox/TopBar/TopLeftCard/TopLeft/StaminaRow/StaminaBar
@onready var _stamina_val: Label = $MarginContainer/HudVBox/TopBar/TopLeftCard/TopLeft/StaminaRow/StaminaVal
@onready var _stamina_status: Label = $MarginContainer/HudVBox/TopBar/TopLeftCard/TopLeft/HeaderRow/StatusLabel
@onready var _gas_icon: PartyIcon = $MarginContainer/HudVBox/TopBar/TopLeftCard/TopLeft/StaminaRow/GasIcon
@onready var _speed_label: Label = $MarginContainer/HudVBox/TopBar/TopLeftCard/TopLeft/MetricsRow/SpeedLabel
@onready var _zone_label: Label = $MarginContainer/HudVBox/TopBar/TopLeftCard/TopLeft/MetricsRow/ZoneLabel
@onready var _checkpoint_label: Label = $MarginContainer/HudVBox/TopBar/TopLeftCard/TopLeft/MetricsRow/CheckpointLabel
@onready var _crew_row: Control = $MarginContainer/HudVBox/TopBar/TopLeftCard/TopLeft/CrewGasRow
@onready var _crew_bars: Array[ProgressBar] = [
	$MarginContainer/HudVBox/TopBar/TopLeftCard/TopLeft/CrewGasRow/Seat0Bar,
	$MarginContainer/HudVBox/TopBar/TopLeftCard/TopLeft/CrewGasRow/Seat1Bar,
	$MarginContainer/HudVBox/TopBar/TopLeftCard/TopLeft/CrewGasRow/Seat2Bar,
	$MarginContainer/HudVBox/TopBar/TopLeftCard/TopLeft/CrewGasRow/Seat3Bar,
]

@onready var _progress_bar: ProgressBar = $MarginContainer/HudVBox/TopBar/TopCenterProgress/ProgressPill/Row/ProgressBar
@onready var _raft_marker: PartyIcon = $MarginContainer/HudVBox/TopBar/TopCenterProgress/ProgressPill/Row/ProgressBar/RaftMarker
@onready var _progress_label: Label = $MarginContainer/HudVBox/TopBar/TopCenterProgress/ProgressPill/Row/ProgressLabel
@onready var _progress_cp_label: Label = $MarginContainer/HudVBox/TopBar/TopCenterProgress/ProgressPill/Row/ProgressCpLabel
@onready var _sync_banner_pill: PanelContainer = $MarginContainer/HudVBox/TopBar/TopCenterProgress/SyncBannerPill
@onready var _sync_banner: Label = $MarginContainer/HudVBox/TopBar/TopCenterProgress/SyncBannerPill/SyncBanner

@onready var _track_name_label: Label = $MarginContainer/HudVBox/TopBar/TopRightCard/TopRight/TrackInfoRow/TrackNameLabel
@onready var _timer_label: Label = $MarginContainer/HudVBox/TopBar/TopRightCard/TopRight/TrackInfoRow/TimerLabel
@onready var _wipeouts_label: Label = $MarginContainer/HudVBox/TopBar/TopRightCard/TopRight/TrackInfoRow/WipeoutsLabel
@onready var _controls_hint: Label = $MarginContainer/HudVBox/ControlsHint
@onready var _mobile_controls: MobileControls = $MobileControls

@onready var _dim_backdrop: ColorRect = $DimBackdrop
@onready var _confetti: CPUParticles2D = $ConfettiAnchor/VictoryConfetti
@onready var _result_panel: PanelContainer = $ResultPanel
@onready var _new_record_pill: PanelContainer = $ResultPanel/Margin/VBox/NewRecordPill
@onready var _result_emblem: PanelContainer = $ResultPanel/Margin/VBox/HeroRow/Emblem
@onready var _result_emblem_icon: PartyIcon = $ResultPanel/Margin/VBox/HeroRow/Emblem/Center/EmblemIcon
@onready var _char_avatar_badge: PanelContainer = $ResultPanel/Margin/VBox/HeroRow/CharAvatarBadge
@onready var _char_avatar_tex: TextureRect = $ResultPanel/Margin/VBox/HeroRow/CharAvatarBadge/Center/CharAvatarTex
@onready var _char_fallback_icon: PartyIcon = $ResultPanel/Margin/VBox/HeroRow/CharAvatarBadge/Center/CharFallbackIcon
@onready var _result_title: Label = $ResultPanel/Margin/VBox/ResultTitle
@onready var _result_sub: Label = $ResultPanel/Margin/VBox/StatsBox/ResultSub
@onready var _victory_stats_row: HBoxContainer = $ResultPanel/Margin/VBox/VictoryStatsRow
@onready var _stat_time_val: Label = $ResultPanel/Margin/VBox/VictoryStatsRow/TimeCard/VBox/TimeVal
@onready var _stat_xp_val: Label = $ResultPanel/Margin/VBox/VictoryStatsRow/XpCard/VBox/XpVal
@onready var _stat_level_val: Label = $ResultPanel/Margin/VBox/VictoryStatsRow/LevelCard/VBox/LevelVal
@onready var _stat_cp_val: Label = $ResultPanel/Margin/VBox/VictoryStatsRow/CpCard/VBox/CpVal
@onready var _fail_stats_box: PanelContainer = $ResultPanel/Margin/VBox/FailStatsBox
@onready var _fail_reason_label: Label = $ResultPanel/Margin/VBox/FailStatsBox/VBox/ReasonRow/FailReasonLabel
@onready var _fail_cp_label: Label = $ResultPanel/Margin/VBox/FailStatsBox/VBox/FailCpLabel
@onready var _respawn_btn: Button = $ResultPanel/Margin/VBox/Buttons/RespawnBtn
@onready var _retry_btn: Button = $ResultPanel/Margin/VBox/Buttons/RetryBtn
@onready var _next_track_btn: Button = $ResultPanel/Margin/VBox/Buttons/NextTrackBtn
@onready var _result_home_btn: Button = $ResultPanel/Margin/VBox/Buttons/HomeBtn

@onready var _pause_panel: PanelContainer = $PausePanel
@onready var _pause_track_label: Label = $PausePanel/Margin/VBox/TrackBox/PauseTrackLabel
@onready var _resume_btn: Button = $PausePanel/Margin/VBox/ResumeBtn
@onready var _sfx_toggle_btn: Button = $PausePanel/Margin/VBox/SfxToggleBtn
@onready var _touch_toggle_btn: Button = $PausePanel/Margin/VBox/TouchToggleBtn
@onready var _restart_pause_btn: Button = $PausePanel/Margin/VBox/BottomRow/RestartPauseBtn
@onready var _home_pause_btn: Button = $PausePanel/Margin/VBox/BottomRow/HomePauseBtn

@onready var _tuning_panel: PanelContainer = $TuningPanel
@onready var _thrust_slider: HSlider = $TuningPanel/Margin/VBox/ThrustCard/VBox/ThrustRow/Slider
@onready var _thrust_val: Label = $TuningPanel/Margin/VBox/ThrustCard/VBox/Top/Val
@onready var _steer_slider: HSlider = $TuningPanel/Margin/VBox/SteerCard/VBox/SteerRow/Slider
@onready var _steer_val: Label = $TuningPanel/Margin/VBox/SteerCard/VBox/Top/Val
@onready var _lin_damp_slider: HSlider = $TuningPanel/Margin/VBox/LinDampCard/VBox/LinDampRow/Slider
@onready var _lin_damp_val: Label = $TuningPanel/Margin/VBox/LinDampCard/VBox/Top/Val
@onready var _ang_damp_slider: HSlider = $TuningPanel/Margin/VBox/AngDampCard/VBox/AngDampRow/Slider
@onready var _ang_damp_val: Label = $TuningPanel/Margin/VBox/AngDampCard/VBox/Top/Val
@onready var _max_spd_slider: HSlider = $TuningPanel/Margin/VBox/MaxSpdCard/VBox/MaxSpdRow/Slider
@onready var _max_spd_val: Label = $TuningPanel/Margin/VBox/MaxSpdCard/VBox/Top/Val

var _raft: RaftController
var _fart_propulsion: FartPropulsion
var _player: PlayerController
var _coordinator: TrackMatchCoordinator
var _impact_flash_timer: float = 0.0
var _sync_banner_timer: float = 0.0
var _stamina_fill_sb: StyleBoxFlat
var _victory_stars_row: HBoxContainer
var _victory_stars: Array[PartyIcon] = []


func _ready() -> void:
	_style_hud_controls()
	if _mobile_controls:
		_mobile_controls.visible = SessionState.show_mobile_controls
		_mobile_controls.joystick_changed.connect(_on_mobile_joystick)
		_mobile_controls.fart_held_changed.connect(_on_mobile_fart)
		_mobile_controls.boost_held_changed.connect(_on_mobile_boost)
		_mobile_controls.jump_triggered.connect(_on_mobile_jump)
		_mobile_controls.slap_triggered.connect(_on_mobile_slap)
	_refresh_pause_toggle_labels()
	PartyUI.wire_button_juice(self)
	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized.call_deferred()


func _style_hud_controls() -> void:
	var aqua_glass_sb := StyleBoxFlat.new()
	aqua_glass_sb.bg_color = Color(0.05, 0.24, 0.44, 0.80)
	aqua_glass_sb.border_color = Color(0.20, 0.88, 1.0, 0.92)
	aqua_glass_sb.set_border_width_all(2)
	aqua_glass_sb.border_width_bottom = 4
	aqua_glass_sb.set_corner_radius_all(20)
	aqua_glass_sb.content_margin_left = 12.0
	aqua_glass_sb.content_margin_right = 12.0
	aqua_glass_sb.content_margin_top = 8.0
	aqua_glass_sb.content_margin_bottom = 8.0
	aqua_glass_sb.shadow_color = Color(0.0, 0.55, 0.85, 0.26)
	aqua_glass_sb.shadow_size = 12
	aqua_glass_sb.shadow_offset = Vector2(0, 4)

	for card_path: NodePath in [
		^"MarginContainer/HudVBox/TopBar/TopLeftCard",
		^"MarginContainer/HudVBox/TopBar/TopRightCard",
	]:
		var card := get_node_or_null(card_path) as PanelContainer
		if card:
			card.add_theme_stylebox_override("panel", aqua_glass_sb.duplicate())

	var prog_pill := get_node_or_null(^"MarginContainer/HudVBox/TopBar/TopCenterProgress/ProgressPill") as PanelContainer
	if prog_pill:
		var pp_sb := aqua_glass_sb.duplicate() as StyleBoxFlat
		pp_sb.set_corner_radius_all(999)
		pp_sb.content_margin_left = 16.0
		pp_sb.content_margin_right = 16.0
		prog_pill.add_theme_stylebox_override("panel", pp_sb)

	for lbl: Label in [_stamina_val, _stamina_status, _speed_label, _zone_label, _checkpoint_label, _progress_label, _progress_cp_label, _track_name_label, _timer_label, _wipeouts_label]:
		if lbl:
			PartyUI.style_outlined_label(lbl, 12, Color.WHITE, Color(0.02, 0.12, 0.26, 0.90), 3)
	if _timer_label:
		PartyUI.style_outlined_label(_timer_label, 14, PartyUI.COL_YELLOW, Color(0.02, 0.12, 0.26, 0.95), 4)
	if _gas_icon:
		_gas_icon.icon_color = PartyUI.COL_AQUA

	if _stamina_bar:
		_stamina_bar.add_theme_stylebox_override("background", PartyUI.make_progress_bg(Color(0.04, 0.14, 0.28, 0.9), Color(0.20, 0.78, 0.96, 0.75)))
		_stamina_fill_sb = PartyUI.make_progress_fill(PartyUI.COL_AQUA)
		_stamina_bar.add_theme_stylebox_override("fill", _stamina_fill_sb)
	if _progress_bar:
		_progress_bar.add_theme_stylebox_override("background", PartyUI.make_progress_bg(Color(0.04, 0.14, 0.28, 0.9), Color(0.20, 0.78, 0.96, 0.75)))
		_progress_bar.add_theme_stylebox_override("fill", PartyUI.make_progress_fill(PartyUI.COL_AQUA))

	var tb := ^"MarginContainer/HudVBox/TopBar/TopRightCard/TopRight/TrackButtons/"
	PartyUI.apply_button_variant(get_node_or_null(NodePath(str(tb) + "Track1Btn")) as Button, "aqua", 12, 8.0, 4.0, 3)
	PartyUI.apply_button_variant(get_node_or_null(NodePath(str(tb) + "Track2Btn")) as Button, "aqua", 12, 8.0, 4.0, 3)
	PartyUI.apply_button_variant(get_node_or_null(NodePath(str(tb) + "RestartBtn")) as Button, "blue", 12, 8.0, 4.0, 3)
	PartyUI.apply_button_variant(get_node_or_null(NodePath(str(tb) + "TuneBtn")) as Button, "purple", 12, 8.0, 4.0, 3)
	PartyUI.apply_button_variant(get_node_or_null(NodePath(str(tb) + "PauseBtn")) as Button, "aqua", 999, 10.0, 4.0, 3)

	if _pause_panel:
		_pause_panel.add_theme_stylebox_override("panel", PartyUI.make_arcade_panel_style(PartyUI.COL_PURPLE_CARD, PartyUI.COL_PURPLE_DARK, 26, 22, 20))
		var p_title := _pause_panel.get_node_or_null(^"Margin/VBox/Title") as Label
		if p_title:
			p_title.add_theme_stylebox_override("normal", PartyUI.make_ribbon_style(PartyUI.COL_BLUE, Color("#087CB5"), 16))
			PartyUI.style_outlined_label(p_title, 20, Color.WHITE, Color(0.04, 0.14, 0.34, 0.9), 4)

	if _result_panel:
		_result_panel.add_theme_stylebox_override("panel", PartyUI.make_arcade_panel_style(PartyUI.COL_PURPLE_CARD, PartyUI.COL_PURPLE_DARK, 28, 22, 20))
		if _result_sub:
			_result_sub.add_theme_color_override("font_color", Color(0.92, 0.94, 1.0, 1.0))
		var rvbox := _result_panel.get_node_or_null(^"Margin/VBox") as VBoxContainer
		if rvbox and not rvbox.has_node("VictoryStarsRow"):
			_victory_stars_row = HBoxContainer.new()
			_victory_stars_row.name = "VictoryStarsRow"
			_victory_stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
			_victory_stars_row.add_theme_constant_override("separation", 12)
			rvbox.add_child(_victory_stars_row)
			if _victory_stats_row:
				rvbox.move_child(_victory_stars_row, _victory_stats_row.get_index())
			for s_i: int in range(3):
				var star := PartyIcon.new()
				star.icon_name = "star"
				star.icon_color = PartyUI.COL_GOLD
				star.custom_minimum_size = Vector2(44, 44) if s_i == 1 else Vector2(36, 36)
				_victory_stars_row.add_child(star)
				_victory_stars.append(star)

	PartyUI.apply_button_variant(_resume_btn, "green", 20, 18.0, 12.0, 6)
	PartyUI.apply_button_variant(_restart_pause_btn, "blue", 16, 14.0, 8.0, 4)
	PartyUI.apply_button_variant(_home_pause_btn, "coral", 16, 14.0, 8.0, 4)
	_attach_pause_btn_icon(_resume_btn, "play", Color("#FFFFFF"), 20)
	_attach_pause_btn_icon(_sfx_toggle_btn, "sound", PartyUI.COL_TEXT, 16)
	_attach_pause_btn_icon(_touch_toggle_btn, "fart", PartyUI.COL_TEXT, 16)
	_attach_pause_btn_icon(_restart_pause_btn, "restart", Color("#FFFFFF"), 16)
	_attach_pause_btn_icon(_home_pause_btn, "back", Color("#FFFFFF"), 15)

	PartyUI.apply_button_variant(_respawn_btn, "yellow_cta", 18, 16.0, 10.0, 5)
	PartyUI.apply_button_variant(_retry_btn, "coral", 18, 16.0, 10.0, 5)
	PartyUI.apply_button_variant(_next_track_btn, "green", 18, 16.0, 10.0, 5)
	PartyUI.apply_button_variant(_result_home_btn, "coral", 18, 16.0, 10.0, 5)

	var reset_btn := get_node_or_null(^"TuningPanel/Margin/VBox/TuneButtons/ResetBtn") as Button
	var close_btn := get_node_or_null(^"TuningPanel/Margin/VBox/TuneButtons/CloseBtn") as Button
	PartyUI.apply_button_variant(reset_btn, "yellow", 14, 12.0, 6.0, 3)
	PartyUI.apply_button_variant(close_btn, "coral", 14, 12.0, 6.0, 3)


func _on_viewport_resized() -> void:
	var vp := get_viewport()
	var vp_size: Vector2 = vp.get_visible_rect().size if vp else Vector2(1280, 720)
	if _controls_hint:
		_controls_hint.visible = (not OS.has_feature("mobile")) and vp_size.x >= 900.0 and vp_size.y >= 460.0
	if _tuning_panel:
		if vp_size.y < 500.0:
			_tuning_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		else:
			_tuning_panel.anchor_left = 1.0
			_tuning_panel.anchor_right = 1.0
			_tuning_panel.anchor_top = 0.44
			_tuning_panel.anchor_bottom = 0.44
			_tuning_panel.offset_left = -380.0
			_tuning_panel.offset_right = -16.0
			_tuning_panel.offset_top = -215.0
			_tuning_panel.offset_bottom = 215.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _result_panel and _result_panel.visible:
			return
		if _pause_panel and _pause_panel.visible:
			_on_resume_pressed()
		else:
			_on_pause_pressed()
		get_viewport().set_input_as_handled()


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
	if _raft and not _raft.sync_fart_combo.is_connected(_on_sync_fart_combo):
		_raft.sync_fart_combo.connect(_on_sync_fart_combo)
	if _fart_propulsion and not _fart_propulsion.stamina_changed.is_connected(_on_stamina_changed):
		_fart_propulsion.stamina_changed.connect(_on_stamina_changed)
		_on_stamina_changed(_fart_propulsion.stamina, _fart_propulsion.max_stamina, _fart_propulsion.is_overheated)
	if _coordinator:
		if not _coordinator.track_loaded.is_connected(_on_track_loaded):
			_coordinator.track_loaded.connect(_on_track_loaded)
			_coordinator.checkpoint_updated.connect(_on_checkpoint_updated)
			_coordinator.wipeouts_updated.connect(_on_wipeouts_updated)
			_coordinator.raft_popped.connect(_on_raft_popped)
			_coordinator.match_failed.connect(_on_match_failed)
			_coordinator.match_won.connect(_on_match_won)
			if not _coordinator.finish_blocked.is_connected(_on_finish_blocked):
				_coordinator.finish_blocked.connect(_on_finish_blocked)
		if _coordinator.current_track_index < _coordinator.tracks.size():
			_on_track_loaded(_coordinator.tracks[_coordinator.current_track_index], _coordinator.total_checkpoints)
			_on_checkpoint_updated(_coordinator.highest_checkpoint, _coordinator.total_checkpoints)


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
		_speed_label.text = "%.1f m/s" % _raft.get_horizontal_speed()
		_speed_label.add_theme_color_override("font_color", PartyUI.COL_ORANGE if _impact_flash_timer > 0.0 else Color("#0B6DA8"))
	if _raft and _player and _zone_label:
		var role: String = _raft.get_seat_role_hint(maxi(_player.seat_index, 0))
		var short_role: String = role.replace("ACCELERATE", "ACCEL").replace("STEER LEFT", "LEFT").replace("STEER RIGHT", "RIGHT")
		_zone_label.text = "S%d: %s" % [maxi(_player.seat_index, 0) + 1, short_role]
		if _mobile_controls:
			_mobile_controls.set_role_hint(role)
	if _raft:
		_update_crew_gas_bars()
	if _coordinator and _timer_label:
		_timer_label.text = "%.1fs" % _coordinator.elapsed_time
	if _coordinator and _progress_bar:
		var pct: float = clampf(_coordinator.get_track_progress() * 100.0, 0.0, 100.0)
		_progress_bar.value = lerpf(_progress_bar.value, pct, minf(1.0, delta * 12.0))
		if _raft_marker and _progress_bar.size.x > 16.0:
			_raft_marker.position.x = clampf((_progress_bar.value / 100.0) * _progress_bar.size.x - 8.0, 0.0, _progress_bar.size.x - 16.0)
		if _progress_label:
			_progress_label.text = "%d%%" % int(round(pct))
	if _sync_banner_pill and _sync_banner_timer > 0.0:
		_sync_banner_timer = maxf(0.0, _sync_banner_timer - delta)
		if _sync_banner_timer <= 0.0:
			var out_tw := _sync_banner_pill.create_tween()
			out_tw.tween_property(_sync_banner_pill, "modulate:a", 0.0, 0.16)
			out_tw.tween_callback(func() -> void:
				if _sync_banner_timer <= 0.0 and is_instance_valid(_sync_banner_pill):
					_sync_banner_pill.visible = false
					_sync_banner_pill.modulate.a = 1.0
			)


func _update_crew_gas_bars() -> void:
	var seats: Array[Node3D] = _raft.get_seat_players()
	var local_seat: int = maxi(_player.seat_index, 0) if _player else -1
	var active_count: int = 0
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
		active_count += 1
		bar.visible = true
		bar.max_value = fart.max_stamina
		bar.value = fart.stamina
		var is_active_seat: bool = (i == local_seat)
		bar.custom_minimum_size.y = 12.0 if is_active_seat else 9.0
		if fart.is_overheated:
			bar.modulate = Color(1.0, 0.45, 0.45)
		elif is_active_seat:
			bar.modulate = Color(1.15, 1.15, 0.92)
		else:
			bar.modulate = Color(0.88, 0.92, 0.98)
	if _crew_row:
		_crew_row.visible = active_count > 1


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


func _on_mobile_slap() -> void:
	if _player:
		_player.trigger_touch_slap()


func _on_raft_collided(_impact_speed: float, _contact_pos: Vector3) -> void:
	_impact_flash_timer = 0.75


func _on_stamina_changed(current: float, maximum: float, is_locked: bool) -> void:
	if _stamina_bar:
		_stamina_bar.max_value = maximum
		var stw := _stamina_bar.create_tween()
		stw.tween_property(_stamina_bar, "value", current, 0.08)
	if _stamina_val:
		var pct: int = int(round((current / maxf(maximum, 0.01)) * 100.0))
		_stamina_val.text = "%d%%" % clampi(pct, 0, 100)
	if not _stamina_status:
		return
	var state_col: Color = PartyUI.COL_GREEN
	var chip_bg := Color("#E6FBF0")
	var txt_col := Color("#1E9B5D")
	var txt := "READY"
	if is_locked:
		txt = "RECHARGING!"
		state_col = PartyUI.COL_CORAL
		chip_bg = Color("#FFECEF")
		txt_col = Color("#C92444")
	elif _fart_propulsion and _fart_propulsion.is_boosting:
		txt = "BOOST!"
		state_col = PartyUI.COL_YELLOW
		chip_bg = Color("#FFF6DF")
		txt_col = Color("#9B6400")
	elif _fart_propulsion and _fart_propulsion.is_propelling:
		txt = "FARTING"
		state_col = PartyUI.COL_GREEN
		chip_bg = Color("#E6FBF0")
		txt_col = Color("#1E9B5D")

	_stamina_status.text = txt
	_stamina_status.add_theme_color_override("font_color", txt_col)
	var sb := _stamina_status.get_theme_stylebox("normal") as StyleBoxFlat
	if sb:
		sb.bg_color = chip_bg
	if _stamina_fill_sb:
		_stamina_fill_sb.bg_color = state_col
	if _gas_icon:
		_gas_icon.icon_color = state_col


func _on_track_loaded(track_def: TrackDefinition, total_cp: int) -> void:
	if _result_panel:
		_result_panel.visible = false
	_sync_backdrop()
	if _track_name_label and track_def:
		var idx_str: String = "%d/%d" % [_coordinator.current_track_index + 1, _coordinator.tracks.size()] if _coordinator else ""
		_track_name_label.text = "%s: %s" % [idx_str, track_def.track_name]
	_on_checkpoint_updated(0, total_cp)


func _on_checkpoint_updated(reached: int, total: int) -> void:
	var cp_str: String = "CP %d/%d" % [reached, total]
	if _checkpoint_label:
		_checkpoint_label.text = cp_str
	if _progress_cp_label:
		_progress_cp_label.text = cp_str


func _on_wipeouts_updated(total: int) -> void:
	if _wipeouts_label:
		_wipeouts_label.text = "%d Pops" % total


func _show_banner(msg: String, border_col: Color, duration: float) -> void:
	if not _sync_banner_pill or not _sync_banner:
		return
	_sync_banner.text = msg
	var sb := _sync_banner_pill.get_theme_stylebox("panel") as StyleBoxFlat
	if sb:
		sb.border_color = border_col
	_sync_banner_pill.modulate.a = 1.0
	_sync_banner_pill.visible = true
	_sync_banner_timer = duration


func _on_raft_popped(reason: String, _pos: Vector3) -> void:
	_show_banner("POPPED! (%s)" % reason, PartyUI.COL_CORAL, 0.95)


func _on_sync_fart_combo(combo_count: int) -> void:
	_show_banner("FART TOGETHER x%d!" % combo_count, PartyUI.COL_GREEN, 1.0)


func _on_finish_blocked(reached: int, total: int) -> void:
	_show_banner("Pass all checkpoints first! (%d/%d)" % [reached, total], PartyUI.COL_YELLOW, 1.8)


func _on_match_failed(reason: String) -> void:
	if not _result_panel:
		return
	if _confetti:
		_confetti.emitting = false
	if _new_record_pill:
		_new_record_pill.visible = false
	if _result_emblem:
		var sb := _result_emblem.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			sb.bg_color = Color("#FFECEF")
			sb.border_color = PartyUI.COL_CORAL
	if _result_emblem_icon:
		_result_emblem_icon.icon_name = "warning"
		_result_emblem_icon.icon_color = PartyUI.COL_CORAL
		_result_emblem_icon.accent_color = Color("#FFFFFF")
	_result_title.text = "POPPED!"
	_result_title.add_theme_stylebox_override("normal", PartyUI.make_ribbon_style(PartyUI.COL_CORAL, Color("#A81832"), 18))
	PartyUI.style_outlined_label(_result_title, 24, Color.WHITE, Color(0.32, 0.04, 0.10, 0.92), 5)
	_result_sub.text = _get_failure_quip(reason)
	if _victory_stars_row:
		_victory_stars_row.visible = false
	if _victory_stats_row:
		_victory_stats_row.visible = false
	if _fail_stats_box:
		_fail_stats_box.visible = true
	if _fail_reason_label:
		_fail_reason_label.text = reason if not reason.is_empty() else "Raft popped on the course!"
	var cp_done: int = _coordinator.highest_checkpoint if _coordinator else 0
	var cp_total: int = _coordinator.total_checkpoints if _coordinator else 0
	if _fail_cp_label:
		_fail_cp_label.text = "Checkpoint Progress: %d / %d" % [cp_done, cp_total]
	_respawn_btn.visible = true
	_next_track_btn.visible = false
	_retry_btn.text = "Restart Track"
	_apply_result_avatar(false)
	_result_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_sync_backdrop(true)
	PartyUI.animate_panel_in(_result_panel, Vector2(0, 18))
	_animate_result_hero.call_deferred(false)


func _on_match_won(finish_time: float) -> void:
	if not _result_panel:
		return
	var is_record: bool = SessionState.last_run_new_record
	if _new_record_pill:
		_new_record_pill.visible = is_record
	if _result_emblem:
		var sb := _result_emblem.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			sb.bg_color = Color("#FFF4D4")
			sb.border_color = PartyUI.COL_YELLOW
	if _result_emblem_icon:
		_result_emblem_icon.icon_name = "trophy"
		_result_emblem_icon.icon_color = PartyUI.COL_ORANGE
	_result_title.text = "YOU WIN!"
	_result_title.add_theme_stylebox_override("normal", PartyUI.make_ribbon_style(PartyUI.COL_CORAL, Color("#A81832"), 18))
	PartyUI.style_outlined_label(_result_title, 26, Color.WHITE, Color(0.32, 0.04, 0.10, 0.92), 5)
	_result_sub.text = "NEW TRACK RECORD! Unstoppable crew!" if is_record else "Splashy finish! Ready for the next rapids?"
	var wipeouts_cnt: int = _coordinator.wipeouts if _coordinator else 0
	var earned_stars: int = 3 if wipeouts_cnt == 0 else (2 if wipeouts_cnt <= 2 else 1)
	if _victory_stars_row:
		_victory_stars_row.visible = true
		for s_i: int in range(_victory_stars.size()):
			_victory_stars[s_i].icon_color = PartyUI.COL_GOLD if s_i < earned_stars else Color(0.35, 0.28, 0.65, 0.75)
	if _victory_stats_row:
		_victory_stats_row.visible = true
	if _fail_stats_box:
		_fail_stats_box.visible = false
	var cp_done: int = _coordinator.highest_checkpoint if _coordinator else 0
	var cp_total: int = _coordinator.total_checkpoints if _coordinator else 0
	if _stat_time_val:
		_stat_time_val.text = "%.1fs" % finish_time
	if _stat_xp_val:
		_stat_xp_val.text = "+%d XP" % SessionState.last_run_xp_earned
	if _stat_level_val:
		_stat_level_val.text = "Lv.%d" % SessionState.get_xp_level()
	if _stat_cp_val:
		_stat_cp_val.text = "%d / %d" % [cp_done, cp_total]
	_respawn_btn.visible = false
	_next_track_btn.visible = true
	_retry_btn.text = "Restart"
	_apply_result_avatar(true)
	_result_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_sync_backdrop(true)
	PartyUI.animate_panel_in(_result_panel, Vector2(0, 18))
	if _confetti:
		_confetti.restart()
		_confetti.emitting = true
	_animate_result_hero.call_deferred(true)


func _apply_result_avatar(is_victory: bool) -> void:
	var tex: Texture2D = PreviewThumbnailBaker.get_cached("char:" + SessionState.selected_character_id)
	if _char_avatar_tex and _char_fallback_icon:
		if tex:
			_char_avatar_tex.texture = tex
			_char_avatar_tex.visible = true
			_char_fallback_icon.visible = false
		else:
			_char_avatar_tex.visible = false
			_char_fallback_icon.visible = true
			_char_fallback_icon.icon_name = "crown" if is_victory else "fart"
			_char_fallback_icon.icon_color = PartyUI.COL_ORANGE if is_victory else PartyUI.COL_CORAL
	if _char_avatar_badge:
		var sb := _char_avatar_badge.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			if is_victory:
				sb.bg_color = Color("#E9FFF3")
				sb.border_color = PartyUI.COL_YELLOW if SessionState.last_run_new_record else PartyUI.COL_GREEN
			else:
				sb.bg_color = Color("#FFF0F3")
				sb.border_color = PartyUI.COL_CORAL


func _animate_result_hero(is_victory: bool) -> void:
	if _char_avatar_badge:
		_char_avatar_badge.pivot_offset = _char_avatar_badge.size * 0.5
		_char_avatar_badge.rotation_degrees = 0.0
		_char_avatar_badge.scale = Vector2.ONE
		var tw := _char_avatar_badge.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		if is_victory:
			tw.tween_property(_char_avatar_badge, "scale", Vector2(1.16, 0.88), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(_char_avatar_badge, "scale", Vector2(0.94, 1.14), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(_char_avatar_badge, "rotation_degrees", -7.0, 0.14)
			tw.tween_property(_char_avatar_badge, "scale", Vector2(1.06, 1.06), 0.12)
			tw.parallel().tween_property(_char_avatar_badge, "rotation_degrees", 7.0, 0.12)
			tw.tween_property(_char_avatar_badge, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(_char_avatar_badge, "rotation_degrees", 0.0, 0.14)
		else:
			tw.tween_property(_char_avatar_badge, "rotation_degrees", -12.0, 0.09)
			tw.tween_property(_char_avatar_badge, "rotation_degrees", 11.0, 0.11)
			tw.tween_property(_char_avatar_badge, "rotation_degrees", -7.0, 0.10)
			tw.tween_property(_char_avatar_badge, "rotation_degrees", 4.0, 0.09)
			tw.tween_property(_char_avatar_badge, "rotation_degrees", 0.0, 0.10)
	if _result_emblem:
		_result_emblem.pivot_offset = _result_emblem.size * 0.5
		_result_emblem.scale = Vector2(0.65, 0.65)
		var etw := _result_emblem.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		etw.tween_property(_result_emblem, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _get_failure_quip(reason: String) -> String:
	var char_name: String = SessionState.selected_character_id.replace("_", " ").capitalize()
	var lower: String = reason.to_lower()
	if "needle" in lower or "spike" in lower or "pop" in lower:
		return "Whoa! %s gave that sharp hazard a high-five. Patch up and jump back in!" % char_name
	if "water" in lower or "fell" in lower or "overboard" in lower or "void" in lower:
		return "Splashdown! %s went for an unscheduled swim. Ready for round two?" % char_name
	if "time" in lower:
		return "Time's up! %s needs an extra-spicy bean boost on the next run!" % char_name
	return "Oops! %s wiped out in style. Shake off the bubbles and try again!"


func _attach_pause_btn_icon(btn: Button, icon_id: String, col: Color, px: int) -> void:
	if not btn:
		return
	var ic := btn.get_node_or_null("PauseBtnIcon") as PartyIcon
	if not ic:
		ic = PartyIcon.new()
		ic.name = "PauseBtnIcon"
		ic.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		ic.offset_left = 14
		ic.offset_right = 14 + px
		ic.offset_top = -px * 0.5
		ic.offset_bottom = px * 0.5
		btn.add_child(ic)
	ic.icon_name = icon_id
	ic.icon_color = col


func _sync_backdrop(force_show: bool = false) -> void:
	if not _dim_backdrop:
		return
	var any_modal: bool = force_show or (_pause_panel != null and _pause_panel.visible) or (_result_panel != null and _result_panel.visible)
	if any_modal:
		if not _dim_backdrop.visible:
			_dim_backdrop.modulate.a = 0.0
			_dim_backdrop.visible = true
			var tw := _dim_backdrop.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(_dim_backdrop, "modulate:a", 1.0, 0.16)
	else:
		_dim_backdrop.visible = false


func _on_prev_track_pressed() -> void:
	if _coordinator:
		_coordinator.load_track(_coordinator.current_track_index - 1)


func _on_next_track_hud_pressed() -> void:
	if _coordinator:
		_coordinator.next_track()


func _on_restart_pressed() -> void:
	if _confetti:
		_confetti.emitting = false
	if _result_panel:
		_result_panel.visible = false
	_sync_backdrop()
	if _coordinator:
		_coordinator.restart_track()


func _on_respawn_pressed() -> void:
	if _confetti:
		_confetti.emitting = false
	if _result_panel:
		_result_panel.visible = false
	_sync_backdrop()
	if _coordinator:
		_coordinator.respawn_at_checkpoint()


func _on_next_track_pressed() -> void:
	if _confetti:
		_confetti.emitting = false
	if _result_panel:
		_result_panel.visible = false
	_sync_backdrop()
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
	if _pause_track_label and _track_name_label:
		_pause_track_label.text = _track_name_label.text
	_refresh_pause_toggle_labels()
	if _pause_panel:
		_sync_backdrop(true)
		PartyUI.animate_panel_in(_pause_panel, Vector2(0, 16))


func _on_resume_pressed() -> void:
	get_tree().paused = false
	if _pause_panel:
		_pause_panel.visible = false
	_sync_backdrop()


func _on_pause_sfx_toggled() -> void:
	SessionState.sfx_enabled = not SessionState.sfx_enabled
	SessionState.save_data()
	_refresh_pause_toggle_labels()


func _on_pause_touch_toggled() -> void:
	SessionState.show_mobile_controls = not SessionState.show_mobile_controls
	SessionState.save_data()
	if _mobile_controls:
		_mobile_controls.visible = SessionState.show_mobile_controls
	_refresh_pause_toggle_labels()


func _refresh_pause_toggle_labels() -> void:
	if _sfx_toggle_btn:
		_sfx_toggle_btn.text = "Sound Effects: %s" % ("ON" if SessionState.sfx_enabled else "OFF")
		PartyUI.apply_button_variant(_sfx_toggle_btn, "yellow" if SessionState.sfx_enabled else "ghost", 16, 14.0, 8.0, 4)
		_attach_pause_btn_icon(_sfx_toggle_btn, "sound", PartyUI.COL_TEXT, 16)
	if _touch_toggle_btn:
		_touch_toggle_btn.text = "Touch Controls: %s" % ("ON" if SessionState.show_mobile_controls else "OFF")
		PartyUI.apply_button_variant(_touch_toggle_btn, "blue" if SessionState.show_mobile_controls else "ghost", 16, 14.0, 8.0, 4)
		_attach_pause_btn_icon(_touch_toggle_btn, "fart", Color("#FFFFFF") if SessionState.show_mobile_controls else PartyUI.COL_TEXT, 16)


func _on_home_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/HomeScreen.tscn")


func _on_tune_pressed() -> void:
	if not _tuning_panel:
		return
	var opening: bool = not _tuning_panel.visible
	if opening:
		if _raft:
			_sync_tuning_sliders()
		PartyUI.animate_panel_in(_tuning_panel, Vector2(28, 0))
	else:
		_tuning_panel.visible = false


func _on_tune_reset_pressed() -> void:
	if not _raft:
		return
	_raft.thrust = 420.0
	_raft.steer_torque = 280.0
	_raft.water_linear_drag = 1.35
	_raft.water_angular_drag = 2.4
	_raft.max_speed = 14.0
	_sync_tuning_sliders()


func _sync_tuning_sliders() -> void:
	if not _raft:
		return
	_thrust_slider.value = _raft.thrust
	_steer_slider.value = _raft.steer_torque
	_lin_damp_slider.value = _raft.water_linear_drag
	_ang_damp_slider.value = _raft.water_angular_drag
	_max_spd_slider.value = _raft.max_speed
	_refresh_tuning_labels()


func _refresh_tuning_labels() -> void:
	if _thrust_val: _thrust_val.text = "%d" % int(round(_thrust_slider.value))
	if _steer_val: _steer_val.text = "%d" % int(round(_steer_slider.value))
	if _lin_damp_val: _lin_damp_val.text = "%.2f" % _lin_damp_slider.value
	if _ang_damp_val: _ang_damp_val.text = "%.1f" % _ang_damp_slider.value
	if _max_spd_val: _max_spd_val.text = "%.1f" % _max_spd_slider.value


func _on_thrust_changed(val: float) -> void:
	if _raft: _raft.thrust = val
	if _thrust_val: _thrust_val.text = "%d" % int(round(val))


func _on_steer_changed(val: float) -> void:
	if _raft: _raft.steer_torque = val
	if _steer_val: _steer_val.text = "%d" % int(round(val))


func _on_lin_damp_changed(val: float) -> void:
	if _raft: _raft.water_linear_drag = val
	if _lin_damp_val: _lin_damp_val.text = "%.2f" % val


func _on_ang_damp_changed(val: float) -> void:
	if _raft: _raft.water_angular_drag = val
	if _ang_damp_val: _ang_damp_val.text = "%.1f" % val


func _on_max_spd_changed(val: float) -> void:
	if _raft: _raft.max_speed = val
	if _max_spd_val: _max_spd_val.text = "%.1f" % val
