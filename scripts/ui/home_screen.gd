extends Control
## Premium tropical casual Home Screen with live 3D ocean/raft/character showcase.

const CHARACTER_SCENES: Dictionary = {
	"shiba": "res://scenes/characters/ShibaCharacter.tscn",
	"monkey": "res://scenes/characters/MonkeyCharacter.tscn",
	"penguin": "res://scenes/characters/PenguinCharacter.tscn",
	"pig": "res://scenes/characters/PigCharacter.tscn",
	"frog": "res://scenes/characters/FrogCharacter.tscn",
	"cat": "res://scenes/characters/CatCharacter.tscn",
}

const CHARACTER_BIOS: Dictionary = {
	"shiba": "Shiba — Loyal & goofy raft captain!",
	"monkey": "Monkey — Hyperactive acrobat!",
	"penguin": "Penguin — Clumsy & adorable navigator!",
	"pig": "Pig — Funny & energetic chaos-maker!",
	"frog": "Frog — Bouncy & playful swamp-hopper!",
	"cat": "Cat — Confident & expressive speedster!",
}

@onready var _showcase_viewport: SubViewport = $BackgroundViewportContainer/SubViewport
@onready var _showcase_cam_pivot: Node3D = $BackgroundViewportContainer/SubViewport/ShowcaseScene/CameraPivot
@onready var _showcase_raft: RaftController = $BackgroundViewportContainer/SubViewport/ShowcaseScene/Raft
@onready var _showcase_char_holder: Node3D = $BackgroundViewportContainer/SubViewport/ShowcaseScene/Raft/CharacterHolder

@onready var _profile_label: Label = $SafeMargin/TopBar/ProfilePill/ProfileLabel
@onready var _home_panel: Control = $SafeMargin/CenterArea/HomePanel
@onready var _mode_panel: Control = $SafeMargin/CenterArea/ModePanel
@onready var _char_panel: Control = $SafeMargin/CenterArea/CharacterPanel
@onready var _settings_panel: Control = $SafeMargin/CenterArea/SettingsPanel

@onready var _selected_summary: Label = $SafeMargin/CenterArea/HomePanel/VBox/SelectedSummary
@onready var _char_bio_label: Label = $SafeMargin/CenterArea/CharacterPanel/VBox/CharBioLabel
@onready var _fart_color_label: Label = $SafeMargin/CenterArea/CharacterPanel/VBox/FartColorLabel

@onready var _sfx_check: CheckButton = $SafeMargin/CenterArea/SettingsPanel/VBox/SfxCheck
@onready var _mobile_check: CheckButton = $SafeMargin/CenterArea/SettingsPanel/VBox/MobileCheck
@onready var _cam_check: CheckButton = $SafeMargin/CenterArea/SettingsPanel/VBox/AutoCamCheck


func _ready() -> void:
	var ocean: OceanWaveSystem = $BackgroundViewportContainer/SubViewport/ShowcaseScene/TropicalOcean as OceanWaveSystem
	if ocean and _showcase_raft:
		ocean.add_to_group("ocean_system")
		ocean.follow_target = _showcase_raft
		_showcase_raft.set_ocean_system(ocean)
		_showcase_raft.set_raft_model(SessionState.selected_raft_id)

	_sfx_check.button_pressed = SessionState.sfx_enabled
	_mobile_check.button_pressed = SessionState.show_mobile_controls
	_cam_check.button_pressed = SessionState.auto_follow_camera

	_show_panel(_home_panel)
	_refresh_showcase_character()
	_refresh_labels()


func _process(delta: float) -> void:
	if _showcase_cam_pivot:
		_showcase_cam_pivot.rotation.y += delta * 0.28


func _show_panel(target: Control) -> void:
	_home_panel.visible = (target == _home_panel)
	_mode_panel.visible = (target == _mode_panel)
	_char_panel.visible = (target == _char_panel)
	_settings_panel.visible = (target == _settings_panel)


func _refresh_labels() -> void:
	_profile_label.text = "Coins: %d   |   XP: %d" % [SessionState.total_coins, SessionState.total_xp]
	var track_names: PackedStringArray = ["Sunny Lagoon", "Spiky Rapids", "Vortex Gauntlet"]
	var track_name: String = track_names[clampi(SessionState.selected_track_index, 0, track_names.size() - 1)]
	var mode_name: String = SessionState.selected_mode_id.capitalize().replace("_", " ")
	var best_t1: float = SessionState.get_best_time("track_01")
	var best_t2: float = SessionState.get_best_time("track_02")
	var best_t3: float = SessionState.get_best_time("track_03")
	var lb_str: String = "Best: T1 %s | T2 %s | T3 %s" % [
		("%.1fs" % best_t1) if best_t1 > 0.0 else "--",
		("%.1fs" % best_t2) if best_t2 > 0.0 else "--",
		("%.1fs" % best_t3) if best_t3 > 0.0 else "--",
	]
	_selected_summary.text = "%s • %s • %s (%s)\n%s" % [
		SessionState.selected_character_id.capitalize().replace("_", " "),
		SessionState.selected_raft_id.capitalize(),
		track_name,
		SessionState.difficulty_id.capitalize(),
		lb_str,
	]
	_char_bio_label.text = CHARACTER_BIOS.get(SessionState.selected_character_id, "")
	_fart_color_label.text = "Fart Cloud Style: %s" % SessionState.selected_fart_color_id.capitalize().replace("_", " ")


func _refresh_showcase_character() -> void:
	if not _showcase_char_holder:
		return
	for c: Node in _showcase_char_holder.get_children():
		c.queue_free()
	var path: String = CHARACTER_SCENES.get(SessionState.selected_character_id, CHARACTER_SCENES["penguin"])
	var packed: PackedScene = load(path)
	if packed:
		var inst: Node = packed.instantiate()
		if inst is PlayerController:
			(inst as PlayerController).set_physics_process(false)
		_showcase_char_holder.add_child(inst)


func _on_play_now_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")


func _on_lobby_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/LobbyScreen.tscn")


func _on_modes_pressed() -> void:
	_show_panel(_mode_panel)


func _on_characters_pressed() -> void:
	_show_panel(_char_panel)


func _on_settings_pressed() -> void:
	_show_panel(_settings_panel)


func _on_back_home_pressed() -> void:
	_show_panel(_home_panel)


func _on_select_track(track_idx: int, mode_id: String) -> void:
	SessionState.selected_track_index = track_idx
	SessionState.selected_mode_id = mode_id
	_refresh_labels()
	_show_panel(_home_panel)


func _on_select_character(char_id: String) -> void:
	SessionState.selected_character_id = char_id
	_refresh_showcase_character()
	_refresh_labels()


func _on_select_raft(raft_id: String) -> void:
	SessionState.selected_raft_id = raft_id
	if _showcase_raft:
		_showcase_raft.set_raft_model(raft_id)
	_refresh_labels()


func _on_select_fart_color(color_id: String) -> void:
	SessionState.selected_fart_color_id = color_id
	_refresh_labels()


func _on_sfx_toggled(toggled: bool) -> void:
	SessionState.sfx_enabled = toggled


func _on_mobile_toggled(toggled: bool) -> void:
	SessionState.show_mobile_controls = toggled


func _on_auto_cam_toggled(toggled: bool) -> void:
	SessionState.auto_follow_camera = toggled


func _on_select_difficulty(diff_id: String) -> void:
	SessionState.difficulty_id = diff_id
	SessionState.save_data()
	_refresh_labels()


func _on_select_graphics(quality: String) -> void:
	SessionState.graphics_quality = quality
	SessionState.save_data()


func _on_select_cosmetic(item_id: String, cost: int, is_hat: bool) -> void:
	SessionState.unlock_or_equip_cosmetic(item_id, cost, is_hat)
	_refresh_labels()
