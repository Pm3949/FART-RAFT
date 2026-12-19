class_name SessionState
extends RefCounted
## Static session state: player selections, settings and progression.
## Progress is saved to user:// (the app's private storage on Android) and is
## loaded automatically the first time this script is touched.

const SAVE_PATH: String = "user://fart_raft_save.cfg"
const DEFAULT_FART_COLOR_ID: String = "toxic_green"

const FART_COLOR_PRESETS: Dictionary = {
	"toxic_green": Color(0.55, 0.96, 0.25, 1.0),
	"bubblegum_pink": Color(1.0, 0.45, 0.78, 1.0),
	"sunny_gold": Color(1.0, 0.84, 0.22, 1.0),
	"ocean_cyan": Color(0.25, 0.92, 0.98, 1.0),
}

static var selected_character_id: String = "shiba"
static var selected_raft_id: String = "wooden"
static var selected_fart_color_id: String = DEFAULT_FART_COLOR_ID
static var selected_track_index: int = 0
static var selected_mode_id: String = "solo"
static var difficulty_id: String = "normal" # "easy", "normal", "hard"
static var graphics_quality: String = "medium" # "low", "medium", "high"
static var selected_hat_id: String = "none"
static var selected_glasses_id: String = "none"
static var unlocked_cosmetics: Array[String] = ["none", "wooden", "toxic_green"]

static var total_coins: int = 0
static var total_xp: int = 0
static var matches_won: int = 0
static var highest_unlocked_track: int = 1
static var last_run_new_record: bool = false
static var last_run_xp_earned: int = 0
## track_id (String) -> best finish time in seconds (float)
static var best_times: Dictionary = {}

static var sfx_enabled: bool = true
static var show_mobile_controls: bool = true
static var auto_follow_camera: bool = true


## Runs once, when the script is first loaded.
static func _static_init() -> void:
	load_data()


static func get_selected_fart_color() -> Color:
	return FART_COLOR_PRESETS.get(selected_fart_color_id, FART_COLOR_PRESETS[DEFAULT_FART_COLOR_ID])


static func get_difficulty_thrust_multiplier() -> float:
	match difficulty_id:
		"easy": return 1.2
		"hard": return 0.9
		_: return 1.0


static func get_difficulty_drain_multiplier() -> float:
	match difficulty_id:
		"easy": return 0.75
		"hard": return 1.25
		_: return 1.0


static func get_difficulty_hazard_multiplier() -> float:
	match difficulty_id:
		"easy": return 0.75
		"hard": return 1.4
		_: return 1.0


static func get_bot_reaction_interval() -> float:
	match difficulty_id:
		"easy": return 0.35
		"hard": return 0.04
		_: return 0.14


static func get_xp_level() -> int:
	return 1 + (total_xp / 200)


static func is_track_unlocked(track_idx: int) -> bool:
	return track_idx < highest_unlocked_track


static func unlock_next_track(finished_idx: int) -> void:
	highest_unlocked_track = maxi(highest_unlocked_track, finished_idx + 2)
	save_data()


static func unlock_or_equip_shop_item(category: String, item_id: String, _cost: int = 0) -> bool:
	if not unlocked_cosmetics.has(item_id):
		unlocked_cosmetics.append(item_id)
	match category:
		"hat": selected_hat_id = item_id
		"glasses": selected_glasses_id = item_id
		"raft": selected_raft_id = item_id
		"fart_color": selected_fart_color_id = item_id
	save_data()
	return true


static func unlock_or_equip_cosmetic(item_id: String, _cost: int, is_hat: bool) -> bool:
	if not unlocked_cosmetics.has(item_id):
		unlocked_cosmetics.append(item_id)
	if is_hat:
		selected_hat_id = item_id
	else:
		selected_glasses_id = item_id
	save_data()
	return true


## Adds XP for a finished match, saves, and returns the XP earned.
static func award_match_rewards(_coins: int, won: bool) -> int:
	var earned_xp: int = 50 + (100 if won else 0)
	total_xp += earned_xp
	if won:
		matches_won += 1
	save_data()
	return earned_xp


## Stores [param seconds] if it beats the saved best. Returns true on a new record.
static func record_finish_time(track_id: String, seconds: float) -> bool:
	if track_id.is_empty():
		return false
	var previous: float = best_times.get(track_id, INF)
	if seconds >= previous:
		return false
	best_times[track_id] = seconds
	save_data()
	return true


static func get_best_time(track_id: String) -> float:
	return best_times.get(track_id, -1.0)


static func select_character(id: String) -> void:
	selected_character_id = id
	save_data()


static func select_raft(id: String) -> void:
	selected_raft_id = id
	save_data()


static func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "total_coins", total_coins)
	cfg.set_value("profile", "total_xp", total_xp)
	cfg.set_value("profile", "matches_won", matches_won)
	cfg.set_value("profile", "highest_unlocked_track", highest_unlocked_track)
	cfg.set_value("profile", "best_times", best_times)
	cfg.set_value("profile", "unlocked_cosmetics", unlocked_cosmetics)
	cfg.set_value("selection", "character", selected_character_id)
	cfg.set_value("selection", "raft", selected_raft_id)
	cfg.set_value("selection", "fart_color", selected_fart_color_id)
	cfg.set_value("selection", "track_index", selected_track_index)
	cfg.set_value("selection", "mode", selected_mode_id)
	cfg.set_value("selection", "difficulty", difficulty_id)
	cfg.set_value("selection", "hat", selected_hat_id)
	cfg.set_value("selection", "glasses", selected_glasses_id)
	cfg.set_value("settings", "graphics_quality", graphics_quality)
	cfg.set_value("settings", "sfx_enabled", sfx_enabled)
	cfg.set_value("settings", "show_mobile_controls", show_mobile_controls)
	cfg.set_value("settings", "auto_follow_camera", auto_follow_camera)
	var err: Error = cfg.save(SAVE_PATH)
	if err != OK:
		push_warning("SessionState: could not save progress (error %d)." % err)


static func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return # first launch: keep defaults

	total_coins = maxi(int(cfg.get_value("profile", "total_coins", 0)), 0)
	total_xp = maxi(int(cfg.get_value("profile", "total_xp", 0)), 0)
	matches_won = maxi(int(cfg.get_value("profile", "matches_won", 0)), 0)
	highest_unlocked_track = maxi(int(cfg.get_value("profile", "highest_unlocked_track", 1)), 1)
	var saved_times: Variant = cfg.get_value("profile", "best_times", {})
	best_times = saved_times if saved_times is Dictionary else {}
	var saved_cos: Variant = cfg.get_value("profile", "unlocked_cosmetics", ["none", "wooden", "toxic_green"])
	if saved_cos is Array:
		unlocked_cosmetics.clear()
		for item: Variant in saved_cos:
			unlocked_cosmetics.append(str(item))

	selected_character_id = str(cfg.get_value("selection", "character", selected_character_id))
	selected_raft_id = str(cfg.get_value("selection", "raft", selected_raft_id))
	var color_id: String = str(cfg.get_value("selection", "fart_color", DEFAULT_FART_COLOR_ID))
	selected_fart_color_id = color_id if FART_COLOR_PRESETS.has(color_id) else DEFAULT_FART_COLOR_ID
	selected_track_index = maxi(int(cfg.get_value("selection", "track_index", 0)), 0)
	selected_mode_id = str(cfg.get_value("selection", "mode", selected_mode_id))
	var diff: String = str(cfg.get_value("selection", "difficulty", difficulty_id))
	difficulty_id = diff if ["easy", "normal", "hard"].has(diff) else "normal"
	var saved_hat: String = str(cfg.get_value("selection", "hat", "none"))
	selected_hat_id = saved_hat if unlocked_cosmetics.has(saved_hat) else "none"
	var saved_glasses: String = str(cfg.get_value("selection", "glasses", "none"))
	selected_glasses_id = saved_glasses if unlocked_cosmetics.has(saved_glasses) else "none"

	var gfx: String = str(cfg.get_value("settings", "graphics_quality", graphics_quality))
	graphics_quality = gfx if ["low", "medium", "high"].has(gfx) else "medium"
	sfx_enabled = bool(cfg.get_value("settings", "sfx_enabled", true))
	show_mobile_controls = bool(cfg.get_value("settings", "show_mobile_controls", true))
	auto_follow_camera = bool(cfg.get_value("settings", "auto_follow_camera", true))
