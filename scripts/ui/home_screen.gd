extends Control
## Vibrant tropical AAA-style 3D Home Screen with live ocean/raft/character showcase.

const CARD_SCENE: PackedScene = preload("res://scenes/ui/components/PartySelectionCard.tscn")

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

const CHARACTER_LABELS: Dictionary = {
	"shiba": "Shiba",
	"monkey": "Monkey",
	"penguin": "Penguin",
	"frog": "Frog",
	"pig": "Pig",
	"cat": "Cat",
	"panda": "Panda",
	"red_panda": "Red Panda",
}

const CHARACTER_ORDER: PackedStringArray = ["shiba", "monkey", "penguin", "frog", "pig", "cat", "panda", "red_panda"]

const CHARACTER_BIOS: Dictionary = {
	"shiba": "Shiba — Loyal & goofy raft captain!",
	"monkey": "Monkey — Hyperactive acrobat!",
	"penguin": "Penguin — Clumsy & adorable navigator!",
	"pig": "Pig — Funny & energetic chaos-maker!",
	"frog": "Frog — Bouncy & playful swamp-hopper!",
	"cat": "Cat — Confident & expressive speedster!",
	"panda": "Panda — Heavyweight kung-fu floater!",
	"red_panda": "Red Panda — Speedy & fiery trickster!",
}

const CHARACTER_DESCRIPTIONS: Dictionary = {
	"shiba": "Steady paws on slippery log decks and always ready to rip a clutch turbo boost.",
	"monkey": "Bounces across whirlpools with fearless timing and maximum jungle chaos energy.",
	"penguin": "Waddles low for tight turns and glides smoothly through frosty Arctic chutes.",
	"frog": "Spring-loaded webbed hops keep the raft popping cleanly over nasty needle walls.",
	"pig": "Plump, bubbly, and fueled by nonstop belly power when the crew hits rapids.",
	"cat": "Laser-focused whiskers spot shortcuts early while dodging swinging hammers.",
	"panda": "Drops serious heavyweight momentum for straight-line plunges down big waterfalls.",
	"red_panda": "Fiery tail flair brings high-spirit party vibes to every splashdown finish.",
}

const MODE_LABELS: Dictionary = {
	"solo": "Solo Practice",
	"team_survival": "Team Survival",
	"raft_rumble": "Solo Captain",
}

const MODE_CARD_DATA: Array = [
	[
		"solo",
		"SOLO PRACTICE",
		"Master the raft and improve your skills.",
		"character",
		Color("#19B5FE"),
		"SOLO",
	],
	[
		"team_survival",
		"TEAM SURVIVAL",
		"Work together and survive the chaos.",
		"lobby",
		Color("#39D98A"),
		"CREW CO-OP",
	],
	[
		"raft_rumble",
		"SOLO CAPTAIN",
		"Take control of the raft yourself.",
		"captain",
		Color("#9B6DFF"),
		"CAPTAIN",
	],
]

const DIFF_CARD_DATA: Array = [
	["easy", "EASY", "Extra boost", Color("#39D98A"), 1, "Balanced boost +20%, calmer hazards"],
	["normal", "NORMAL", "Balanced", Color("#FFD166"), 2, "Standard thrust, physics & party chaos"],
	["hard", "HARD", "Intense", Color("#FF4D6D"), 3, "Pro bots & +40% hazard punch"],
]

const TRACK_BANNER_COLORS: Dictionary = {
	"track_01_tropical_waterfall_adventure": Color("#24C8B4"),
	"track_02_canyon_rush": Color("#FF7B3B"),
	"track_03_sky_high_water_park": Color("#19B5FE"),
	"track_04_frozen_arctic_rapids": Color("#5BA9FF"),
}

const FART_STYLES: Array = [
	["toxic_green", "Toxic Green", "Classic Swamp Blast", Color("#39D98A")],
	["bubblegum_pink", "Bubblegum Pink", "Sweet Chaos Puff", Color("#FF4D8D")],
	["sunny_gold", "Sunny Gold", "Turbo Golden Cloud", Color("#FFD166")],
	["ocean_cyan", "Ocean Cyan", "Breezy Lagoon Mist", Color("#19B5FE")],
]

const RAFT_STYLES: Array = [
	["wooden", "Wooden Raft", "Sturdy Island Logs", Color("#FF6B35")],
	["flamingo", "Flamingo", "Bright Pool Party", Color("#FF4D8D")],
	["shark", "Shark", "Chomp Wave Racer", Color("#19B5FE")],
	["tube", "Pool Tube", "Bouncy Donut Ring", Color("#FFD166")],
]

const SHOP_CATALOG_ITEMS: Array = [
	["hat", "crown", "Crown", "Hat", Color("#FFD166"), "cos:crown", "crown"],
	["hat", "pirate", "Pirate Hat", "Hat", Color("#9B6DFF"), "cos:pirate", "star"],
	["glasses", "shades", "Shades", "Glasses", Color("#19B5FE"), "cos:shades", "star"],
	["raft", "flamingo", "Flamingo", "Raft Skin", Color("#FF4D8D"), "raft:flamingo", "flag"],
	["raft", "shark", "Shark", "Raft Skin", Color("#19B5FE"), "raft:shark", "flag"],
	["raft", "tube", "Tube", "Raft Skin", Color("#FF6B35"), "raft:tube", "flag"],
]

@onready var _showcase_viewport: SubViewport = $BackgroundViewportContainer/SubViewport
@onready var _showcase_cam_pivot: Node3D = $BackgroundViewportContainer/SubViewport/ShowcaseScene/CameraPivot
@onready var _showcase_cam: Camera3D = $BackgroundViewportContainer/SubViewport/ShowcaseScene/CameraPivot/Camera3D
@onready var _showcase_raft: RaftController = $BackgroundViewportContainer/SubViewport/ShowcaseScene/Raft
@onready var _showcase_char_holder: Node3D = $BackgroundViewportContainer/SubViewport/ShowcaseScene/Raft/CharacterHolder

@onready var _left_dock: Control = $SafeMargin/RootVBox/CenterArea/LeftDock
@onready var _center_area: Control = $SafeMargin/RootVBox/CenterArea
@onready var _avatar_tex: TextureRect = $SafeMargin/RootVBox/TopBar/RightNav/ProfilePill/Margin/AvatarFrame/AvatarTex
@onready var _lv_badge: Label = $SafeMargin/RootVBox/TopBar/RightNav/ProfilePill/Margin/LvBadge
@onready var _profile_label: Label = $SafeMargin/RootVBox/TopBar/RightNav/ProfilePill/Margin/XpCol/ProfileLabel
@onready var _xp_bar: ProgressBar = $SafeMargin/RootVBox/TopBar/RightNav/ProfilePill/Margin/XpCol/XpBar
@onready var _tracks_badge: Label = $SafeMargin/RootVBox/TopBar/RightNav/ProfilePill/Margin/TracksBadge
@onready var _top_settings_btn: Button = $SafeMargin/RootVBox/TopBar/RightNav/TopSettingsBtn
@onready var _tagline_pill: Control = $SafeMargin/RootVBox/TopBar/BrandBox/TaglinePill

@onready var _home_panel: PanelContainer = $SafeMargin/RootVBox/CenterArea/LeftDock/HomePanel
@onready var _mode_panel: PanelContainer = $SafeMargin/RootVBox/CenterArea/ModePanel
@onready var _char_panel: PanelContainer = $SafeMargin/RootVBox/CenterArea/CharacterPanel
@onready var _shop_panel: PanelContainer = $SafeMargin/RootVBox/CenterArea/LeftDock/ShopPanel
@onready var _settings_panel: PanelContainer = $SafeMargin/RootVBox/CenterArea/LeftDock/SettingsPanel

@onready var _play_btn: Button = $SafeMargin/RootVBox/CenterArea/LeftDock/HomePanel/Scroll/VBox/PlayNowBtn
@onready var _best_record_pill: Label = $SafeMargin/RootVBox/CenterArea/LeftDock/HomePanel/Scroll/VBox/LoadoutCard/LoadoutVBox/TopLoadoutRow/BestRecordPill
@onready var _selected_summary: Label = $SafeMargin/RootVBox/CenterArea/LeftDock/HomePanel/Scroll/VBox/LoadoutCard/LoadoutVBox/SelectedSummary
@onready var _loadout_chips: HBoxContainer = $SafeMargin/RootVBox/CenterArea/LeftDock/HomePanel/Scroll/VBox/LoadoutCard/LoadoutVBox/LoadoutChips
@onready var _adventure_columns: GridContainer = $SafeMargin/RootVBox/CenterArea/ModePanel/VBox/ContentScroll/AdventureColumns
@onready var _adventure_summary_pill: Label = $SafeMargin/RootVBox/CenterArea/ModePanel/VBox/Header/AdventureSummaryPill
@onready var _play_adventure_btn: Button = $SafeMargin/RootVBox/CenterArea/ModePanel/VBox/Header/PlayAdventureBtn
@onready var _tracks_unlocked_pill: Label = $SafeMargin/RootVBox/CenterArea/ModePanel/VBox/ContentScroll/AdventureColumns/RightCol/TrackHeaderRow/TracksUnlockedPill
@onready var _diff_effect_pill: Label = $SafeMargin/RootVBox/CenterArea/ModePanel/VBox/ContentScroll/AdventureColumns/LeftCol/DiffHeaderRow/DiffEffectPill
@onready var _track_list: GridContainer = $SafeMargin/RootVBox/CenterArea/ModePanel/VBox/ContentScroll/AdventureColumns/RightCol/TrackGrid

@onready var _studio_columns: BoxContainer = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns
@onready var _studio_summary_pill: Label = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/Header/StudioSummaryPill
@onready var _studio_stage_box: SubViewportContainer = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/LeftPreviewCol/StageCard/StageViewportBox
@onready var _studio_viewport: SubViewport = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/LeftPreviewCol/StageCard/StageViewportBox/StudioSubViewport
@onready var _stage_selected_badge: Label = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/LeftPreviewCol/StageCard/StageOverlay/OverlayVBox/TopBadges/StageSelectedBadge
@onready var _studio_cosmetics_badge: Label = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/LeftPreviewCol/StageCard/StageOverlay/OverlayVBox/TopBadges/CosmeticsBadge
@onready var _char_name_label: Label = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/LeftPreviewCol/CharBioBox/InfoVBox/NameRow/CharNameLabel
@onready var _char_state_pill: Label = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/LeftPreviewCol/CharBioBox/InfoVBox/NameRow/CharStatePill
@onready var _char_bio_label: Label = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/LeftPreviewCol/CharBioBox/InfoVBox/CharBioLabel
@onready var _char_desc_label: Label = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/LeftPreviewCol/CharBioBox/InfoVBox/CharDescLabel
@onready var _studio_scroll: ScrollContainer = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/StudioScroll
@onready var _char_section: Control = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/StudioScroll/StudioBody/CharSection
@onready var _fart_section: Control = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/StudioScroll/StudioBody/FartSection
@onready var _raft_section: Control = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/StudioScroll/StudioBody/RaftSection
@onready var _char_grid: GridContainer = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/StudioScroll/StudioBody/CharSection/CharGrid
@onready var _color_grid: GridContainer = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/StudioScroll/StudioBody/FartSection/ColorGrid
@onready var _raft_grid: GridContainer = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/StudioScroll/StudioBody/RaftSection/RaftGrid
@onready var _fart_color_label: Label = $SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/StudioScroll/StudioBody/FartSection/FartSecHeader/FartColorLabel

@onready var _shop_status_box: PanelContainer = $SafeMargin/RootVBox/CenterArea/LeftDock/ShopPanel/VBox/ShopStatusBox
@onready var _shop_toast_row: HBoxContainer = $SafeMargin/RootVBox/CenterArea/LeftDock/ShopPanel/VBox/ShopStatusBox/ToastRow
@onready var _shop_status_label: Label = $SafeMargin/RootVBox/CenterArea/LeftDock/ShopPanel/VBox/ShopStatusBox/ToastRow/ShopStatusLabel
@onready var _shop_coins_label: Label = $SafeMargin/RootVBox/CenterArea/LeftDock/ShopPanel/VBox/Header/BalancePill/BalRow/CoinsLabel
@onready var _shop_grid: GridContainer = $SafeMargin/RootVBox/CenterArea/LeftDock/ShopPanel/VBox/ShopScroll/ShopBody/ShopGrid
@onready var _shop_cat_all_btn: Button = $SafeMargin/RootVBox/CenterArea/LeftDock/ShopPanel/VBox/ShopCategoryTabs/CatAllBtn
@onready var _shop_cat_hats_btn: Button = $SafeMargin/RootVBox/CenterArea/LeftDock/ShopPanel/VBox/ShopCategoryTabs/CatHatsBtn
@onready var _shop_cat_glasses_btn: Button = $SafeMargin/RootVBox/CenterArea/LeftDock/ShopPanel/VBox/ShopCategoryTabs/CatGlassesBtn
@onready var _shop_cat_rafts_btn: Button = $SafeMargin/RootVBox/CenterArea/LeftDock/ShopPanel/VBox/ShopCategoryTabs/CatRaftsBtn

@onready var _sfx_check: PartyToggleRow = $SafeMargin/RootVBox/CenterArea/LeftDock/SettingsPanel/VBox/SettingsScroll/SettingsBody/AudioSection/AudioVBox/SfxCheck
@onready var _mobile_check: PartyToggleRow = $SafeMargin/RootVBox/CenterArea/LeftDock/SettingsPanel/VBox/SettingsScroll/SettingsBody/GameplaySection/GameplayVBox/MobileCheck
@onready var _cam_check: PartyToggleRow = $SafeMargin/RootVBox/CenterArea/LeftDock/SettingsPanel/VBox/SettingsScroll/SettingsBody/GameplaySection/GameplayVBox/AutoCamCheck
@onready var _gfx_status_label: Label = $SafeMargin/RootVBox/CenterArea/LeftDock/SettingsPanel/VBox/SettingsScroll/SettingsBody/GraphicsSection/GraphicsVBox/GfxHeaderRow/GfxStatusLabel

@onready var _stage_overlay: Control = $SafeMargin/RootVBox/CenterArea/StageOverlay
@onready var _stage_name_label: Label = $SafeMargin/RootVBox/CenterArea/StageOverlay/StageNamePill/StageNameLabel
@onready var _stage_toot_btn: Button = $SafeMargin/RootVBox/CenterArea/StageOverlay/StageTootBtn

var _all_tracks: Array[TrackDefinition] = []
var _mode_card_refs: Dictionary = {} # mode_id -> {btn, pill, badge_panel}
var _diff_card_refs: Dictionary = {} # diff_id -> {btn, pill, dots}
var _track_card_btns: Array[Button] = []
var _char_cards: Dictionary = {} # char_id -> PartySelectionCard
var _color_cards: Dictionary = {} # color_id -> PartySelectionCard
var _raft_cards: Dictionary = {} # raft_id -> PartySelectionCard
var _shop_cards: Array = [] # Array[{btn, cat, id, thumb_key, thumb_rect, fallback_icon, accent, owned_pill, eq_pill, action_pill, action_lbl}]
var _shop_category: String = "all"
var _shop_toast_icon: PartyIcon
var _gfx_card_refs: Dictionary = {} # quality -> {btn, pill, title, tip, accent}
var _studio_tab: int = 0
var _showcase_char_inst: Node3D
var _studio_turntable: Node3D
var _studio_char_holder: Node3D
var _studio_char_inst: Node3D
var _studio_puff_cpu: CPUParticles3D
var _studio_puff_mat: StandardMaterial3D
var _studio_dragging: bool = false
var _studio_last_drag_x: float = 0.0
var _showcase_idle_t: float = 0.0
var _showcase_dragging: bool = false
var _last_drag_x: float = 0.0
var _preview_puff_timer: float = 0.0
var _bounce_offset_y: float = 0.0
var _holder_base_pos: Vector3 = Vector3(0.14, 0.98, 0.48)
var _top_nav_pill: PanelContainer
var _top_nav_btns: Dictionary = {}
var _top_nav_home_lbl: Label
var _top_coins_label: Label
var _hub_logo_rect: TextureRect
var _hub_logo_base_y: float = -4.0
var _showcase_floaters: Array[Dictionary] = []
var _right_hub_dock: VBoxContainer
var _hub_lobby_pill_btn: Button
var _hub_play_btn: Button
var _hub_track_thumb: TextureRect
var _hub_track_name_lbl: Label
var _hub_challenge_1_lbl: Label
var _hub_challenge_1_bar: ProgressBar
var _hub_challenge_2_lbl: Label
var _hub_challenge_2_bar: ProgressBar
var _hub_pass_bar: ProgressBar
var _hub_pass_lbl: Label


func _ready() -> void:
	if _showcase_cam_pivot:
		_showcase_cam_pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_setup_showcase_ocean()
	_setup_studio_stage()
	_style_buttons()

	if _sfx_check:
		_sfx_check.set_pressed_no_signal(SessionState.sfx_enabled)
	if _mobile_check:
		_mobile_check.set_pressed_no_signal(SessionState.show_mobile_controls)
	if _cam_check:
		_cam_check.set_pressed_no_signal(SessionState.auto_follow_camera)

	_all_tracks = TrackCatalog.build_all()
	if not _all_tracks.is_empty():
		SessionState.selected_track_index = clampi(SessionState.selected_track_index, 0, _all_tracks.size() - 1)
	var mode_title := get_node_or_null(^"SafeMargin/RootVBox/CenterArea/ModePanel/VBox/Header/Title") as Label
	if mode_title:
		mode_title.text = "CHOOSE YOUR ADVENTURE"

	_build_mode_cards()
	_build_difficulty_cards()
	_build_character_cards()
	_build_fart_color_cards()
	_build_raft_cards()
	_build_shop_cards()
	_build_graphics_cards()
	_setup_shop_chrome()
	_setup_arcade_hub_chrome()
	_on_shop_category_pressed("all")
	_apply_graphics_quality()
	_populate_track_list()
	_on_studio_tab_pressed(0)
	_show_panel(_home_panel, false)
	_refresh_showcase_raft()
	_refresh_showcase_character()
	_refresh_labels()
	_refresh_shop_buttons()
	_refresh_selection_highlights()
	PartyUI.wire_button_juice(self)
	_start_play_highlight_pulse()

	get_viewport().size_changed.connect(_on_viewport_resized)
	if _center_area:
		_center_area.resized.connect(_on_viewport_resized)
	_on_viewport_resized.call_deferred()
	_start_thumbnail_bake()
	_refresh_hub_track_preview()


func _process(delta: float) -> void:
	_showcase_idle_t += delta
	if _showcase_cam_pivot and not _showcase_dragging:
		_showcase_cam_pivot.rotation.y = sin(_showcase_idle_t * 0.42) * 0.28
	for f: Dictionary in _showcase_floaters:
		var fn := f["node"] as Node3D
		if is_instance_valid(fn):
			fn.position.y = float(f["base_y"]) + sin(_showcase_idle_t * 1.6 + float(f["phase"])) * 0.08
	if _showcase_char_holder and is_instance_valid(_showcase_char_holder):
		var breath: float = sin(_showcase_idle_t * 2.6) * 0.025
		_showcase_char_holder.position.y = _holder_base_pos.y + _bounce_offset_y + maxf(breath, 0.0)
	if _hub_logo_rect and _hub_logo_rect.visible:
		var logo_float: float = sin(_showcase_idle_t * 1.9) * 3.5
		var logo_h: float = _hub_logo_rect.offset_bottom - _hub_logo_rect.offset_top
		_hub_logo_rect.offset_top = _hub_logo_base_y + logo_float
		_hub_logo_rect.offset_bottom = _hub_logo_rect.offset_top + logo_h
	if _studio_char_holder and is_instance_valid(_studio_char_holder):
		var s_breath: float = sin(_showcase_idle_t * 2.6) * 0.022
		_studio_char_holder.position.y = 0.16 + _bounce_offset_y * 0.85 + maxf(s_breath, 0.0)
	if _studio_turntable and _char_panel and _char_panel.visible and not _studio_dragging:
		_studio_turntable.rotation.y += delta * 0.48
	if _preview_puff_timer > 0.0:
		_preview_puff_timer = maxf(0.0, _preview_puff_timer - delta)
		if _preview_puff_timer <= 0.0:
			_set_showcase_puff_emitting(false)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and mb.position.x > (_left_dock.global_position.x + _left_dock.size.x):
				_showcase_dragging = true
				_last_drag_x = mb.position.x
			elif not mb.pressed:
				_showcase_dragging = false
	elif event is InputEventMouseMotion and _showcase_dragging:
		var mm := event as InputEventMouseMotion
		if _showcase_cam_pivot:
			_showcase_cam_pivot.rotation.y -= (mm.position.x - _last_drag_x) * 0.008
		_last_drag_x = mm.position.x


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not _home_panel.visible:
			_show_panel(_home_panel)


func _setup_showcase_ocean() -> void:
	var showcase := get_node_or_null(^"BackgroundViewportContainer/SubViewport/ShowcaseScene") as Node3D
	var ocean: OceanWaveSystem = $BackgroundViewportContainer/SubViewport/ShowcaseScene/TropicalOcean as OceanWaveSystem
	if ocean and _showcase_raft:
		ocean.add_to_group("ocean_system")
		ocean.follow_target = _showcase_raft
		_showcase_raft.set_ocean_system(ocean)
		var sun := ocean.get_node_or_null(^"SunLight") as DirectionalLight3D
		if sun:
			sun.light_energy = 1.42
			sun.light_color = Color(1.0, 0.97, 0.88, 1.0)
	if showcase and not showcase.has_node("ShowcaseFillLight"):
		var fill := OmniLight3D.new()
		fill.name = "ShowcaseFillLight"
		fill.position = Vector3(0.8, 3.6, 4.8)
		fill.light_color = Color(0.95, 0.98, 1.0, 1.0)
		fill.light_energy = 1.05
		fill.light_specular = 0.0
		fill.omni_range = 18.0
		showcase.add_child(fill)
		var rim := OmniLight3D.new()
		rim.name = "ShowcaseRimLight"
		rim.position = Vector3(-2.5, 2.8, -3.5)
		rim.light_color = Color(0.70, 0.92, 1.0, 1.0)
		rim.light_energy = 0.70
		rim.light_specular = 0.0
		rim.omni_range = 16.0
		showcase.add_child(rim)
	if _showcase_cam_pivot:
		_showcase_cam_pivot.position = Vector3(0.0, 1.15, 0.0)
		_showcase_cam_pivot.rotation_degrees.x = -10.5
	if _showcase_cam:
		_showcase_cam.position = Vector3(0.0, 0.18, 7.8)
		_showcase_cam.fov = 40.0
	if _showcase_raft:
		_showcase_raft.position.y = 0.02
		_showcase_raft.scale = Vector3(0.84, 0.84, 0.84)
	if not showcase or showcase.has_node("HomeSceneryProps"):
		return
	var props := Node3D.new()
	props.name = "HomeSceneryProps"
	showcase.add_child(props)

	var island_scene: PackedScene = load("res://scenes/environments/TropicalIslandProp.tscn") as PackedScene
	if island_scene:
		for cfg: Array in [
			[Vector3(-19.0, -0.75, -34.0), Vector3(0.85, 0.85, 0.85), 0.35],
			[Vector3(22.0, -0.75, -36.0), Vector3(0.92, 0.90, 0.92), -0.48],
			[Vector3(12.5, -0.85, -26.5), Vector3(0.54, 0.52, 0.54), 1.15],
		]:
			var isl := island_scene.instantiate() as Node3D
			if isl:
				isl.position = cfg[0]
				isl.scale = cfg[1]
				isl.rotation.y = float(cfg[2])
				props.add_child(isl)

	# Colorful striped pool rings + foam halos around the raft
	var ring_specs: Array = [
		[Vector3(-3.9, 0.14, 0.6), 0.88, Color("#FFC933"), Color("#FF7B1C"), 0.2],
		[Vector3(-3.0, 0.14, -3.2), 0.76, Color("#FF5CA8"), Color("#FFE6F2"), 1.3],
		[Vector3(3.4, 0.14, -2.4), 0.82, Color("#24D4FF"), Color("#FFFFFF"), 2.4],
		[Vector3(2.8, 0.14, 1.8), 0.68, Color("#FF595E"), Color("#FFD166"), 3.7],
	]
	for rspec: Array in ring_specs:
		var ring_node := _make_striped_tube(rspec[2], rspec[3], float(rspec[1]))
		var rp: Vector3 = rspec[0]
		ring_node.position = rp
		ring_node.rotation.y = float(rspec[4])
		props.add_child(ring_node)
		_showcase_floaters.append({"node": ring_node, "base_y": rp.y, "phase": float(rspec[4])})

	# Colorful 6-panel beach balls
	for bspec: Array in [
		[Vector3(-5.2, 0.36, -1.2), 0.44, 0.8],
		[Vector3(3.6, 0.34, -2.9), 0.38, 2.9],
	]:
		var ball := _make_beach_ball(float(bspec[1]))
		var bp: Vector3 = bspec[0]
		ball.position = bp
		ball.rotation = Vector3(0.25, float(bspec[2]), -0.18)
		props.add_child(ball)
		_showcase_floaters.append({"node": ball, "base_y": bp.y, "phase": float(bspec[2])})


func _style_buttons() -> void:
	PartyUI.apply_button_variant(_play_btn, "orange", 22, 22.0, 14.0, 6)
	_attach_btn_icon(_play_btn, "play", Color("#FFFFFF"), 24)

	var modes_btn := get_node_or_null(^"SafeMargin/RootVBox/CenterArea/LeftDock/HomePanel/Scroll/VBox/GridRow1/ModesBtn") as Button
	_build_menu_card_button(modes_btn, "MODES & TRACKS", "4 Tracks • Solo / Team", "flag", "blue")

	var lobby_btn := get_node_or_null(^"SafeMargin/RootVBox/CenterArea/LeftDock/HomePanel/Scroll/VBox/GridRow1/LobbyBtn") as Button
	_build_menu_card_button(lobby_btn, "ONLINE LOBBY", "Host or Join Crew", "lobby", "purple")

	var chars_btn := get_node_or_null(^"SafeMargin/RootVBox/CenterArea/LeftDock/HomePanel/Scroll/VBox/GridRow2/CharactersBtn") as Button
	_build_menu_card_button(chars_btn, "CHARACTERS", "Crew, Fart & Rafts", "character", "yellow")

	var shop_btn := get_node_or_null(^"SafeMargin/RootVBox/CenterArea/LeftDock/HomePanel/Scroll/VBox/GridRow2/ShopBtn") as Button
	_build_menu_card_button(shop_btn, "SHOP", "Hats, Shades & Skins", "shop", "green")

	var settings_btn := get_node_or_null(^"SafeMargin/RootVBox/CenterArea/LeftDock/HomePanel/Scroll/VBox/SettingsBtn") as Button
	PartyUI.apply_button_variant(settings_btn, "ghost", 16, 14.0, 8.0, 4)
	_attach_btn_icon(settings_btn, "settings", PartyUI.COL_TEXT, 18)

	if _top_settings_btn:
		PartyUI.apply_button_variant(_top_settings_btn, "white", 999, 8.0, 8.0, 4)
		var g_icon := PartyIcon.new()
		g_icon.icon_name = "settings"
		g_icon.icon_color = PartyUI.COL_TEXT
		g_icon.set_anchors_preset(Control.PRESET_CENTER)
		g_icon.offset_left = -11
		g_icon.offset_top = -11
		g_icon.offset_right = 11
		g_icon.offset_bottom = 11
		_top_settings_btn.add_child(g_icon)

	for back_path: NodePath in [
		^"SafeMargin/RootVBox/CenterArea/ModePanel/VBox/Header/BackBtn",
		^"SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/FooterActions/BackTopBtn",
		^"SafeMargin/RootVBox/CenterArea/LeftDock/ShopPanel/VBox/Header/BackBtn",
		^"SafeMargin/RootVBox/CenterArea/LeftDock/SettingsPanel/VBox/Header/BackBtn",
	]:
		var bb := get_node_or_null(back_path) as Button
		PartyUI.apply_button_variant(bb, "ghost", 14, 14.0, 6.0, 3)
		if bb:
			bb.custom_minimum_size = Vector2(108, 40)
			for st: String in ["normal", "hover", "pressed", "focus"]:
				var sb := bb.get_theme_stylebox(st)
				if sb:
					var dup := sb.duplicate() as StyleBox
					dup.content_margin_left = 30.0
					dup.content_margin_right = 12.0
					bb.add_theme_stylebox_override(st, dup)
		_attach_btn_icon(bb, "back", PartyUI.COL_TEXT, 14)

	var done_btn := get_node_or_null(^"SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/FooterActions/BackBtn") as Button
	PartyUI.apply_button_variant(done_btn, "green", 18, 18.0, 10.0, 5)
	_attach_btn_icon(done_btn, "check", Color("#FFFFFF"), 18)

	var puff_btn := get_node_or_null(^"SafeMargin/RootVBox/CenterArea/CharacterPanel/VBox/StudioColumns/LeftPreviewCol/StageCard/StageOverlay/OverlayVBox/BottomControls/PreviewPuffBtn") as Button
	PartyUI.apply_button_variant(puff_btn, "green", 999, 14.0, 6.0, 4)
	_attach_btn_icon(puff_btn, "fart", Color("#FFFFFF"), 16)
	if puff_btn:
		for st: String in ["normal", "hover", "pressed", "focus"]:
			var sb := puff_btn.get_theme_stylebox(st)
			if sb:
				var dup := sb.duplicate() as StyleBox
				dup.content_margin_left = 32.0
				puff_btn.add_theme_stylebox_override(st, dup)

	if _stage_selected_badge:
		var sel_sb := StyleBoxFlat.new()
		sel_sb.bg_color = PartyUI.COL_ORANGE
		sel_sb.set_corner_radius_all(999)
		sel_sb.content_margin_left = 10.0
		sel_sb.content_margin_right = 10.0
		sel_sb.content_margin_top = 4.0
		sel_sb.content_margin_bottom = 4.0
		_stage_selected_badge.add_theme_stylebox_override("normal", sel_sb)

	if _stage_toot_btn:
		PartyUI.apply_button_variant(_stage_toot_btn, "green", 999, 14.0, 8.0, 4)
		_attach_btn_icon(_stage_toot_btn, "fart", Color("#FFFFFF"), 18)

	if _play_adventure_btn:
		PartyUI.apply_button_variant(_play_adventure_btn, "orange", 18, 18.0, 8.0, 5)
		_attach_btn_icon(_play_adventure_btn, "play", Color("#FFFFFF"), 18)
		for st: String in ["normal", "hover", "pressed", "focus"]:
			var sb := _play_adventure_btn.get_theme_stylebox(st)
			if sb:
				var dup := sb.duplicate() as StyleBox
				dup.content_margin_left = 34.0
				_play_adventure_btn.add_theme_stylebox_override(st, dup)


func _build_menu_card_button(btn: Button, title: String, subtitle: String, icon_id: String, variant: String) -> void:
	if not btn:
		return
	PartyUI.apply_button_variant(btn, variant, 20, 12.0, 10.0, 5)
	var pal: Dictionary = PartyUI.VARIANT_PALETTES.get(variant, PartyUI.VARIANT_PALETTES["blue"])
	var text_col: Color = pal["text"]
	var badge_bg: Color = Color(1.0, 1.0, 1.0, 0.24) if variant != "yellow" else Color(0.09, 0.14, 0.24, 0.12)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 10)
	btn.add_child(margin)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	margin.add_child(row)

	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(40, 40)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = badge_bg
	b_sb.set_corner_radius_all(999)
	badge.add_theme_stylebox_override("panel", b_sb)
	row.add_child(badge)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(center)

	var ic := PartyIcon.new()
	ic.icon_name = icon_id
	ic.icon_color = text_col
	ic.custom_minimum_size = Vector2(20, 20)
	center.add_child(ic)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 1)
	row.add_child(col)

	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.add_theme_font_size_override("font_size", 13)
	t_lbl.add_theme_color_override("font_color", text_col)
	t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = subtitle
	s_lbl.add_theme_font_size_override("font_size", 10)
	s_lbl.add_theme_color_override("font_color", Color(text_col.r, text_col.g, text_col.b, 0.84))
	s_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(s_lbl)


func _start_play_highlight_pulse() -> void:
	if not _play_btn:
		return
	var tw := create_tween().set_loops()
	tw.tween_property(_play_btn, "modulate", Color(1.06, 1.04, 1.0, 1.0), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_play_btn, "modulate", Color.WHITE, 0.9).set_trans(Tween.TRANS_SINE)


func _attach_btn_icon(btn: Button, icon_id: String, col: Color, px: int) -> void:
	if not btn or btn.has_node("PartyBtnIcon"):
		return
	var icon := PartyIcon.new()
	icon.name = "PartyBtnIcon"
	icon.icon_name = icon_id
	icon.icon_color = col
	icon.custom_minimum_size = Vector2(px, px)
	icon.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	icon.offset_left = 14
	icon.offset_right = 14 + px
	icon.offset_top = -px * 0.5
	icon.offset_bottom = px * 0.5
	btn.add_child(icon)


func _on_viewport_resized() -> void:
	if not _left_dock or not _center_area:
		return
	var vp_size: Vector2 = get_viewport_rect().size
	var compact: bool = vp_size.y < 520.0
	var portrait: bool = vp_size.y > vp_size.x
	var avail_w: float = _center_area.size.x if _center_area.size.x > 10.0 else maxf(320.0, vp_size.x - 28.0)
	var is_home: bool = _home_panel != null and _home_panel.visible
	var is_settings: bool = _settings_panel != null and _settings_panel.visible
	var dock_w: float = minf(520.0, avail_w) if (portrait or vp_size.x < 760.0) else (clampf(vp_size.x * 0.25, 250.0, 320.0) if is_home else clampf(vp_size.x * 0.42, 340.0, 480.0))

	if is_settings and not portrait and vp_size.x >= 760.0:
		_left_dock.anchor_left = 1.0
		_left_dock.anchor_right = 1.0
		_left_dock.offset_left = -dock_w
		_left_dock.offset_right = 0.0
	else:
		_left_dock.anchor_left = 0.0
		_left_dock.anchor_right = 0.0
		_left_dock.offset_left = 0.0
		_left_dock.offset_right = dock_w

	if _tagline_pill:
		_tagline_pill.visible = false
	if _top_nav_pill:
		_top_nav_pill.visible = vp_size.x >= 600.0
	if _showcase_cam:
		if is_home:
			_showcase_cam.h_offset = 0.0
		elif is_settings and not portrait and vp_size.x >= 760.0:
			_showcase_cam.h_offset = 1.25
		else:
			_showcase_cam.h_offset = 0.0 if portrait else (-1.25 if vp_size.x < 960.0 else -1.45)

	var avail_h: float = _center_area.size.y if _center_area.size.y > 10.0 else maxf(240.0, vp_size.y - 108.0)

	if _right_hub_dock:
		_right_hub_dock.visible = is_home and not portrait and vp_size.x >= 620.0
		var r_w: float = clampf(vp_size.x * 0.235, 228.0, 326.0)
		var r_h: float = minf(396.0, maxf(250.0, avail_h - 8.0)) if (avail_h > 10.0) else 380.0
		_right_hub_dock.offset_left = -r_w
		_right_hub_dock.offset_top = -r_h - 4.0
		_right_hub_dock.offset_bottom = -4.0
		if _hub_play_btn:
			_hub_play_btn.custom_minimum_size.y = clampf(vp_size.y * 0.105, 52.0, 84.0)

	if _stage_overlay:
		var is_overlay_open: bool = (_mode_panel != null and _mode_panel.visible) or (_char_panel != null and _char_panel.visible)
		_stage_overlay.visible = (not is_home) and (not is_overlay_open)
	if _hub_logo_rect:
		_hub_logo_rect.visible = is_home and not portrait and vp_size.y >= 360.0
		var logo_w: float = clampf(vp_size.x * 0.24, 180.0, 340.0)
		var logo_h: float = logo_w * 0.58
		_hub_logo_base_y = -8.0 if compact else -4.0
		_hub_logo_rect.offset_left = -logo_w * 0.5
		_hub_logo_rect.offset_right = logo_w * 0.5
		_hub_logo_rect.offset_top = _hub_logo_base_y
		_hub_logo_rect.offset_bottom = _hub_logo_base_y + logo_h

	if _home_panel:
		var target_h: float = minf(220.0, avail_h) if is_home else minf(510.0, avail_h)
		_home_panel.anchor_top = 1.0 if is_home else 0.5
		_home_panel.anchor_bottom = 1.0 if is_home else 0.5
		_home_panel.offset_left = 0.0
		_home_panel.offset_right = 0.0
		_home_panel.offset_top = (-target_h - 4.0) if is_home else (-target_h * 0.5)
		_home_panel.offset_bottom = -4.0 if is_home else (target_h * 0.5)

	if _studio_columns:
		_studio_columns.vertical = vp_size.x < 900.0
	if _char_panel:
		_char_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _mode_panel:
		_mode_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _char_grid:
		_char_grid.columns = 2 if vp_size.x < 680.0 else 4
	if _color_grid:
		_color_grid.columns = 2 if vp_size.x < 680.0 else 4
	if _raft_grid:
		_raft_grid.columns = 2 if vp_size.x < 680.0 else 4
	var shop_cols: int = 2 if dock_w < 420.0 else 3
	if _shop_grid:
		_shop_grid.columns = shop_cols
	if _adventure_columns:
		_adventure_columns.columns = 1 if vp_size.x < 920.0 else 2
	if _track_list:
		_track_list.columns = 1 if vp_size.x < 680.0 else 2


func _start_thumbnail_bake() -> void:
	var baker := PreviewThumbnailBaker.new()
	add_child(baker)
	var sel_cid: String = SessionState.selected_character_id
	var sel_char_map: Dictionary = {}
	if CHARACTER_SCENES.has(sel_cid):
		sel_char_map[sel_cid] = CHARACTER_SCENES[sel_cid]
	await baker.bake_all_async(sel_char_map, {})
	_refresh_top_avatar()
	if not _all_tracks.is_empty():
		var sel_ti: int = clampi(SessionState.selected_track_index, 0, _all_tracks.size() - 1)
		await baker.bake_tracks_async([_all_tracks[sel_ti]])
		_refresh_hub_track_preview()
	await baker.bake_all_async(CHARACTER_SCENES, RaftController.RAFT_MODEL_CONFIGS)
	for cid: String in _char_cards:
		var card: PartySelectionCard = _char_cards[cid]
		var tex: Texture2D = PreviewThumbnailBaker.get_cached("char:" + cid)
		if card and tex:
			card.set_thumbnail(tex)
	for rid: String in _raft_cards:
		var card: PartySelectionCard = _raft_cards[rid]
		var tex: Texture2D = PreviewThumbnailBaker.get_cached("raft:" + rid)
		if card and tex:
			card.set_thumbnail(tex)
	for entry: Dictionary in _shop_cards:
		var thumb_rect: TextureRect = entry.get("thumb_rect") as TextureRect
		var fallback: PartyIcon = entry.get("fallback_icon") as PartyIcon
		var key: String = str(entry["thumb_key"])
		var tex: Texture2D = PreviewThumbnailBaker.get_cached(key)
		if thumb_rect and tex:
			thumb_rect.texture = tex
			thumb_rect.visible = true
			if fallback:
				fallback.visible = false
	_refresh_top_avatar()
	await baker.bake_tracks_async(_all_tracks)
	_populate_track_list()
	_refresh_hub_track_preview()
	baker.queue_free()


func _refresh_top_avatar() -> void:
	if not _avatar_tex:
		return
	var tex: Texture2D = PreviewThumbnailBaker.get_cached("char:" + SessionState.selected_character_id)
	if tex:
		_avatar_tex.texture = tex


func _show_panel(target: Control, animate: bool = true) -> void:
	var is_full_overlay: bool = (target == _mode_panel) or (target == _char_panel)
	if _left_dock:
		_left_dock.visible = not is_full_overlay
	if _stage_overlay:
		_stage_overlay.visible = (target != _home_panel) and (not is_full_overlay)
	if _hub_logo_rect:
		_hub_logo_rect.visible = (target == _home_panel)
	_home_panel.visible = (target == _home_panel)
	_mode_panel.visible = (target == _mode_panel)
	_char_panel.visible = (target == _char_panel)
	_shop_panel.visible = (target == _shop_panel)
	_settings_panel.visible = (target == _settings_panel)
	if is_full_overlay and target:
		target.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _right_hub_dock:
		_right_hub_dock.visible = (target == _home_panel)
	_update_top_nav_highlight(target)
	_on_viewport_resized()
	if animate and target:
		var slide_from := Vector2.ZERO if is_full_overlay else Vector2(-12, 0)
		PartyUI.animate_panel_in(target, slide_from)
	if is_full_overlay and target:
		target.set_anchors_and_offsets_preset.call_deferred(Control.PRESET_FULL_RECT)


func _build_mode_cards() -> void:
	_mode_card_refs.clear()
	var btn_map: Dictionary = {
		"solo": get_node_or_null(^"SafeMargin/RootVBox/CenterArea/ModePanel/VBox/ContentScroll/AdventureColumns/LeftCol/ModeRow/SoloBtn") as Button,
		"team_survival": get_node_or_null(^"SafeMargin/RootVBox/CenterArea/ModePanel/VBox/ContentScroll/AdventureColumns/LeftCol/ModeRow/CoopBtn") as Button,
		"raft_rumble": get_node_or_null(^"SafeMargin/RootVBox/CenterArea/ModePanel/VBox/ContentScroll/AdventureColumns/LeftCol/ModeRow/RaceBtn") as Button,
	}
	for entry: Array in MODE_CARD_DATA:
		var mode_id: String = str(entry[0])
		var title: String = str(entry[1])
		var desc: String = str(entry[2])
		var icon_id: String = str(entry[3])
		var accent: Color = entry[4]
		var tag_txt: String = str(entry[5])
		var btn: Button = btn_map.get(mode_id) as Button
		if not btn:
			continue
		for ch: Node in btn.get_children():
			ch.queue_free()

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 14)
		margin.add_theme_constant_override("margin_right", 14)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_bottom", 12)
		btn.add_child(margin)

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12)
		margin.add_child(row)

		var icon_circle := PanelContainer.new()
		icon_circle.custom_minimum_size = Vector2(52, 52)
		icon_circle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic_sb := StyleBoxFlat.new()
		ic_sb.bg_color = accent
		ic_sb.set_corner_radius_all(999)
		icon_circle.add_theme_stylebox_override("panel", ic_sb)
		row.add_child(icon_circle)

		var cc := CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_circle.add_child(cc)

		var picon := PartyIcon.new()
		picon.icon_name = icon_id
		picon.icon_color = Color("#FFFFFF")
		picon.custom_minimum_size = Vector2(28, 28)
		cc.add_child(picon)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)

		var top_line := HBoxContainer.new()
		top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_line.add_theme_constant_override("separation", 8)
		col.add_child(top_line)

		var t_lbl := Label.new()
		t_lbl.text = title
		t_lbl.add_theme_font_size_override("font_size", 15)
		t_lbl.add_theme_color_override("font_color", PartyUI.COL_TEXT)
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_line.add_child(t_lbl)

		var tag_pill := Label.new()
		tag_pill.text = tag_txt
		tag_pill.add_theme_font_size_override("font_size", 10)
		tag_pill.add_theme_color_override("font_color", accent.darkened(0.28))
		var t_sb := StyleBoxFlat.new()
		t_sb.bg_color = Color(accent.r, accent.g, accent.b, 0.14)
		t_sb.set_corner_radius_all(999)
		t_sb.content_margin_left = 8.0
		t_sb.content_margin_right = 8.0
		t_sb.content_margin_top = 2.0
		t_sb.content_margin_bottom = 2.0
		tag_pill.add_theme_stylebox_override("normal", t_sb)
		tag_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_line.add_child(tag_pill)

		var d_lbl := Label.new()
		d_lbl.text = desc
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.add_theme_color_override("font_color", PartyUI.COL_TEXT_MUTED)
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(d_lbl)

		var sel_pill := PanelContainer.new()
		sel_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sel_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sp_sb := StyleBoxFlat.new()
		sp_sb.bg_color = accent
		sp_sb.set_corner_radius_all(999)
		sp_sb.content_margin_left = 8.0
		sp_sb.content_margin_right = 8.0
		sp_sb.content_margin_top = 4.0
		sp_sb.content_margin_bottom = 4.0
		sel_pill.add_theme_stylebox_override("panel", sp_sb)
		row.add_child(sel_pill)

		var sp_row := HBoxContainer.new()
		sp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp_row.add_theme_constant_override("separation", 4)
		sel_pill.add_child(sp_row)

		var chk := PartyIcon.new()
		chk.icon_name = "check"
		chk.icon_color = Color("#FFFFFF")
		chk.custom_minimum_size = Vector2(12, 12)
		sp_row.add_child(chk)

		var sp_lbl := Label.new()
		sp_lbl.text = "ACTIVE"
		sp_lbl.add_theme_font_size_override("font_size", 10)
		sp_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
		sp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp_row.add_child(sp_lbl)

		_mode_card_refs[mode_id] = {"btn": btn, "sel_pill": sel_pill, "accent": accent}


func _build_difficulty_cards() -> void:
	_diff_card_refs.clear()
	var btn_map: Dictionary = {
		"easy": get_node_or_null(^"SafeMargin/RootVBox/CenterArea/ModePanel/VBox/ContentScroll/AdventureColumns/LeftCol/DiffRow/EasyBtn") as Button,
		"normal": get_node_or_null(^"SafeMargin/RootVBox/CenterArea/ModePanel/VBox/ContentScroll/AdventureColumns/LeftCol/DiffRow/NormalBtn") as Button,
		"hard": get_node_or_null(^"SafeMargin/RootVBox/CenterArea/ModePanel/VBox/ContentScroll/AdventureColumns/LeftCol/DiffRow/HardBtn") as Button,
	}
	for entry: Array in DIFF_CARD_DATA:
		var diff_id: String = str(entry[0])
		var title: String = str(entry[1])
		var tag_txt: String = str(entry[2])
		var accent: Color = entry[3]
		var pips: int = int(entry[4])
		var tip: String = str(entry[5])
		var btn: Button = btn_map.get(diff_id) as Button
		if not btn:
			continue
		for ch: Node in btn.get_children():
			ch.queue_free()

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_bottom", 10)
		btn.add_child(margin)

		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 5)
		margin.add_child(col)

		var dots_row := HBoxContainer.new()
		dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
		dots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dots_row.add_theme_constant_override("separation", 5)
		for d_i: int in range(3):
			var pip := PanelContainer.new()
			pip.custom_minimum_size = Vector2(18, 8)
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var p_sb := StyleBoxFlat.new()
			p_sb.bg_color = accent if d_i < pips else Color("#DCE5F2")
			p_sb.set_corner_radius_all(999)
			pip.add_theme_stylebox_override("panel", p_sb)
			dots_row.add_child(pip)
		col.add_child(dots_row)

		var t_lbl := Label.new()
		t_lbl.text = title
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.add_theme_font_size_override("font_size", 15)
		t_lbl.add_theme_color_override("font_color", PartyUI.COL_TEXT)
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(t_lbl)

		var badge_lbl := Label.new()
		badge_lbl.text = tag_txt
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		badge_lbl.add_theme_font_size_override("font_size", 10)
		badge_lbl.add_theme_color_override("font_color", accent.darkened(0.32))
		var b_sb := StyleBoxFlat.new()
		b_sb.bg_color = Color(accent.r, accent.g, accent.b, 0.16)
		b_sb.set_corner_radius_all(999)
		b_sb.content_margin_left = 8.0
		b_sb.content_margin_right = 8.0
		b_sb.content_margin_top = 2.0
		b_sb.content_margin_bottom = 2.0
		badge_lbl.add_theme_stylebox_override("normal", b_sb)
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(badge_lbl)

		_diff_card_refs[diff_id] = {"btn": btn, "badge": badge_lbl, "accent": accent, "tip": tip, "tag": tag_txt}


func _style_adventure_card_button(btn: Button, selected: bool, accent: Color, unlocked: bool = true) -> void:
	var bg: Color = Color("#FFFFFF").lerp(accent, 0.08) if selected else (Color("#FFFFFF") if unlocked else Color("#F1F5FC"))
	var border: Color = accent if selected else (Color("#D6E2F5") if unlocked else Color("#DFE7F5"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.border_color = border
	normal.border_width_left = 3 if selected else 2
	normal.border_width_top = 3 if selected else 2
	normal.border_width_right = 3 if selected else 2
	normal.border_width_bottom = 6 if selected else 4
	normal.set_corner_radius_all(18)
	normal.shadow_color = Color(accent.r, accent.g, accent.b, 0.24) if selected else Color(0.09, 0.14, 0.24, 0.09)
	normal.shadow_size = 14 if selected else 7
	normal.shadow_offset = Vector2(0, 5)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#FFFFFF").lerp(accent, 0.12) if selected else Color("#F7FAFF")
	hover.border_color = accent

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.border_width_bottom = 2

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", normal)


func _animate_card_pop(ctrl: Control) -> void:
	if not ctrl or not is_inside_tree():
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2(1.035, 1.035), 0.11)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.16)


func _populate_track_list() -> void:
	if not _track_list:
		return
	for c: Node in _track_list.get_children():
		c.queue_free()
	_track_card_btns.clear()

	var selected_idx: int = clampi(SessionState.selected_track_index, 0, maxi(_all_tracks.size() - 1, 0))
	var unlocked_total: int = 0
	for i: int in range(_all_tracks.size()):
		if SessionState.is_track_unlocked(i):
			unlocked_total += 1
	if _tracks_unlocked_pill:
		_tracks_unlocked_pill.text = "%d / %d Unlocked" % [unlocked_total, maxi(_all_tracks.size(), 1)]

	for i: int in range(_all_tracks.size()):
		var t: TrackDefinition = _all_tracks[i]
		var unlocked: bool = SessionState.is_track_unlocked(i)
		var best: float = SessionState.get_best_time(t.track_id)
		var is_sel: bool = unlocked and i == selected_idx
		var banner_col: Color = TRACK_BANNER_COLORS.get(t.track_id, PartyUI.COL_BLUE)
		var prev_name: String = _all_tracks[i - 1].track_name if i > 0 else "Previous Track"

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 198)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.disabled = not unlocked
		btn.text = ""
		_style_adventure_card_button(btn, is_sel, PartyUI.COL_ORANGE, unlocked)

		var root_margin := MarginContainer.new()
		root_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		root_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_margin.add_theme_constant_override("margin_left", 8)
		root_margin.add_theme_constant_override("margin_right", 8)
		root_margin.add_theme_constant_override("margin_top", 8)
		root_margin.add_theme_constant_override("margin_bottom", 10)
		btn.add_child(root_margin)

		var card_vbox := VBoxContainer.new()
		card_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_vbox.add_theme_constant_override("separation", 8)
		root_margin.add_child(card_vbox)

		# 1. Tall Scenic Environment Thumbnail Frame (Track Selection Card Style)
		var thumb_frame := Panel.new()
		thumb_frame.custom_minimum_size = Vector2(0, 118)
		thumb_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		thumb_frame.clip_contents = true
		thumb_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tf_sb := StyleBoxFlat.new()
		tf_sb.bg_color = banner_col if unlocked else Color("#4C5B78")
		tf_sb.set_corner_radius_all(12)
		thumb_frame.add_theme_stylebox_override("panel", tf_sb)
		card_vbox.add_child(thumb_frame)

		var thumb_tex: Texture2D = PreviewThumbnailBaker.get_cached("track:" + t.track_id)
		var tex_rect := TextureRect.new()
		tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if thumb_tex:
			tex_rect.texture = thumb_tex
		tex_rect.modulate = Color.WHITE if unlocked else Color(0.65, 0.70, 0.80, 1.0)
		thumb_frame.add_child(tex_rect)

		# Overlay top badges on thumbnail
		var top_overlay := MarginContainer.new()
		top_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		top_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_overlay.add_theme_constant_override("margin_left", 8)
		top_overlay.add_theme_constant_override("margin_right", 8)
		top_overlay.add_theme_constant_override("margin_top", 8)
		top_overlay.add_theme_constant_override("margin_bottom", 8)
		thumb_frame.add_child(top_overlay)

		var badge_bar := HBoxContainer.new()
		badge_bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		badge_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_overlay.add_child(badge_bar)

		var track_pill := Label.new()
		track_pill.text = "%02d" % (i + 1)
		track_pill.add_theme_font_size_override("font_size", 12)
		track_pill.add_theme_color_override("font_color", Color("#17233D"))
		var tp_sb := StyleBoxFlat.new()
		tp_sb.bg_color = Color("#FFFFFF") if unlocked else Color("#B4C0D4")
		tp_sb.set_corner_radius_all(8)
		tp_sb.content_margin_left = 8.0
		tp_sb.content_margin_right = 8.0
		tp_sb.content_margin_top = 3.0
		tp_sb.content_margin_bottom = 3.0
		track_pill.add_theme_stylebox_override("normal", tp_sb)
		track_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_bar.add_child(track_pill)

		var badge_spacer := Control.new()
		badge_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		badge_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_bar.add_child(badge_spacer)

		if is_sel:
			var active_pill := PanelContainer.new()
			active_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var ap_sb := StyleBoxFlat.new()
			ap_sb.bg_color = PartyUI.COL_ORANGE
			ap_sb.set_corner_radius_all(999)
			ap_sb.content_margin_left = 8.0
			ap_sb.content_margin_right = 8.0
			ap_sb.content_margin_top = 3.0
			ap_sb.content_margin_bottom = 3.0
			active_pill.add_theme_stylebox_override("panel", ap_sb)
			badge_bar.add_child(active_pill)

			var ap_row := HBoxContainer.new()
			ap_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ap_row.add_theme_constant_override("separation", 4)
			active_pill.add_child(ap_row)

			var ap_ic := PartyIcon.new()
			ap_ic.icon_name = "check"
			ap_ic.icon_color = Color("#FFFFFF")
			ap_ic.custom_minimum_size = Vector2(11, 11)
			ap_row.add_child(ap_ic)

			var ap_lbl := Label.new()
			ap_lbl.text = "SELECTED"
			ap_lbl.add_theme_font_size_override("font_size", 10)
			ap_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
			ap_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ap_row.add_child(ap_lbl)

		if not unlocked:
			var lock_scrim := ColorRect.new()
			lock_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
			lock_scrim.color = Color(0.08, 0.13, 0.24, 0.62)
			lock_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
			thumb_frame.add_child(lock_scrim)

			var lock_center := CenterContainer.new()
			lock_center.set_anchors_preset(Control.PRESET_FULL_RECT)
			lock_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
			thumb_frame.add_child(lock_center)

			var lock_pill := PanelContainer.new()
			lock_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var lp_sb := StyleBoxFlat.new()
			lp_sb.bg_color = Color(0.09, 0.14, 0.24, 0.88)
			lp_sb.border_width_left = 2
			lp_sb.border_width_top = 2
			lp_sb.border_width_right = 2
			lp_sb.border_width_bottom = 2
			lp_sb.border_color = PartyUI.COL_YELLOW
			lp_sb.set_corner_radius_all(999)
			lp_sb.content_margin_left = 12.0
			lp_sb.content_margin_right = 12.0
			lp_sb.content_margin_top = 6.0
			lp_sb.content_margin_bottom = 6.0
			lock_pill.add_theme_stylebox_override("panel", lp_sb)
			lock_center.add_child(lock_pill)

			var lp_row := HBoxContainer.new()
			lp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lp_row.add_theme_constant_override("separation", 6)
			lock_pill.add_child(lp_row)

			var lock_ic := PartyIcon.new()
			lock_ic.icon_name = "lock"
			lock_ic.icon_color = PartyUI.COL_YELLOW
			lock_ic.custom_minimum_size = Vector2(16, 16)
			lp_row.add_child(lock_ic)

			var lock_lbl := Label.new()
			lock_lbl.text = "LOCKED"
			lock_lbl.add_theme_font_size_override("font_size", 12)
			lock_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
			lock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lp_row.add_child(lock_lbl)

		# 2. Card Body: Title + Subtitle + Stars/Best Time Footer
		var body := VBoxContainer.new()
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_theme_constant_override("separation", 4)
		card_vbox.add_child(body)

		var title_lbl := Label.new()
		title_lbl.text = t.track_name
		title_lbl.add_theme_font_size_override("font_size", 15)
		title_lbl.add_theme_color_override("font_color", PartyUI.COL_TEXT if unlocked else Color("#6C7D9B"))
		title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(title_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = t.subtitle if unlocked else ("Unlock: Finish Track %d (%s)" % [i, prev_name])
		sub_lbl.add_theme_font_size_override("font_size", 11)
		sub_lbl.add_theme_color_override("font_color", PartyUI.COL_TEXT_MUTED if unlocked else Color("#7F8FA8"))
		sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(sub_lbl)

		var footer_spacer := Control.new()
		footer_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		footer_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(footer_spacer)

		var footer := HBoxContainer.new()
		footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		footer.add_theme_constant_override("separation", 8)
		body.add_child(footer)

		var stars_row := HBoxContainer.new()
		stars_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars_row.add_theme_constant_override("separation", 3)
		for s_i: int in range(5):
			var st := PartyIcon.new()
			st.icon_name = "star"
			var lit: bool = s_i < clampi(t.difficulty, 1, 5)
			st.icon_color = (PartyUI.COL_YELLOW if lit else Color("#DCE5F2")) if unlocked else (Color("#BAC6DA") if lit else Color("#E5ECF6"))
			st.custom_minimum_size = Vector2(14, 14)
			stars_row.add_child(st)
		footer.add_child(stars_row)

		var foot_gap := Control.new()
		foot_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		footer.add_child(foot_gap)

		var time_pill := PanelContainer.new()
		time_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tm_sb := StyleBoxFlat.new()
		if not unlocked:
			tm_sb.bg_color = Color("#E7EDF8")
		elif best > 0.0:
			tm_sb.bg_color = Color("#E8FBF2")
		else:
			tm_sb.bg_color = Color("#F0F5FF")
		tm_sb.set_corner_radius_all(999)
		tm_sb.content_margin_left = 9.0
		tm_sb.content_margin_right = 9.0
		tm_sb.content_margin_top = 3.0
		tm_sb.content_margin_bottom = 3.0
		time_pill.add_theme_stylebox_override("panel", tm_sb)
		footer.add_child(time_pill)

		var tm_row := HBoxContainer.new()
		tm_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tm_row.add_theme_constant_override("separation", 4)
		time_pill.add_child(tm_row)

		var tm_ic := PartyIcon.new()
		tm_ic.icon_name = "lock" if not unlocked else "timer"
		tm_ic.icon_color = Color("#7D8DA8") if not unlocked else (PartyUI.COL_GREEN.darkened(0.25) if best > 0.0 else PartyUI.COL_TEXT_MUTED)
		tm_ic.custom_minimum_size = Vector2(12, 12)
		tm_row.add_child(tm_ic)

		var status_lbl := Label.new()
		status_lbl.add_theme_font_size_override("font_size", 11)
		status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not unlocked:
			status_lbl.text = "Locked"
			status_lbl.add_theme_color_override("font_color", Color("#7D8DA8"))
		elif best > 0.0:
			status_lbl.text = "Best %.1fs" % best
			status_lbl.add_theme_color_override("font_color", PartyUI.COL_GREEN.darkened(0.28))
		else:
			status_lbl.text = "No Record Yet"
			status_lbl.add_theme_color_override("font_color", PartyUI.COL_TEXT_MUTED)
		tm_row.add_child(status_lbl)

		btn.pressed.connect(_on_select_track_only.bind(i))
		_track_list.add_child(btn)
		_track_card_btns.append(btn)


func _refresh_labels() -> void:
	var unlocked_count: int = 0
	for i: int in range(_all_tracks.size()):
		if SessionState.is_track_unlocked(i):
			unlocked_count += 1

	var lv: int = SessionState.get_xp_level()
	var xp_in_lv: int = SessionState.total_xp % 200
	if _lv_badge:
		_lv_badge.text = str(lv)
	if _profile_label:
		var char_name_top: String = CHARACTER_LABELS.get(SessionState.selected_character_id, "Player1")
		_profile_label.text = char_name_top
	if _xp_bar:
		_xp_bar.value = float(xp_in_lv)
		_xp_bar.max_value = 200.0
	if _tracks_badge:
		_tracks_badge.text = "%d/%d Tracks" % [unlocked_count, maxi(_all_tracks.size(), 1)]
	if _top_coins_label:
		_top_coins_label.text = str(SessionState.total_coins)
	if _hub_pass_bar:
		_hub_pass_bar.max_value = 200.0
		var tw_pass := _hub_pass_bar.create_tween()
		tw_pass.tween_property(_hub_pass_bar, "value", float(xp_in_lv), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _hub_pass_lbl:
		_hub_pass_lbl.text = "TIER %d  •  %d / 200 XP" % [lv, xp_in_lv]
	if _hub_challenge_1_bar and _hub_challenge_1_lbl:
		var win_goal: int = 3
		var win_prog: int = mini(SessionState.matches_won, win_goal)
		_hub_challenge_1_bar.max_value = float(win_goal)
		var tw_c1 := _hub_challenge_1_bar.create_tween()
		tw_c1.tween_property(_hub_challenge_1_bar, "value", float(win_prog), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_hub_challenge_1_lbl.text = "%d/%d" % [win_prog, win_goal]
	if _hub_challenge_2_bar and _hub_challenge_2_lbl:
		var coin_goal: int = 50
		var coin_prog: int = mini(SessionState.total_coins, coin_goal)
		_hub_challenge_2_bar.max_value = float(coin_goal)
		var tw_c2 := _hub_challenge_2_bar.create_tween()
		tw_c2.tween_property(_hub_challenge_2_bar, "value", float(coin_prog), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_hub_challenge_2_lbl.text = "%d/%d" % [coin_prog, coin_goal]
	_refresh_hub_track_preview()
	_refresh_top_avatar()

	var track_idx: int = clampi(SessionState.selected_track_index, 0, maxi(_all_tracks.size() - 1, 0))
	var track_name: String = _all_tracks[track_idx].track_name if not _all_tracks.is_empty() else "Track 1"
	var track_id: String = _all_tracks[track_idx].track_id if not _all_tracks.is_empty() else "track_01"
	var best_t: float = SessionState.get_best_time(track_id)
	var best_str: String = ("Best: %.1fs" % best_t) if best_t > 0.0 else "No Record Yet"
	var mode_name: String = MODE_LABELS.get(SessionState.selected_mode_id, SessionState.selected_mode_id.capitalize().replace("_", " "))
	var char_name: String = CHARACTER_LABELS.get(SessionState.selected_character_id, SessionState.selected_character_id.capitalize())
	var raft_name: String = SessionState.selected_raft_id.capitalize()
	var diff_name: String = SessionState.difficulty_id.capitalize()

	if _best_record_pill:
		_best_record_pill.text = best_str
	_selected_summary.text = "%s  •  %s" % [track_name, mode_name]
	if _adventure_summary_pill:
		_adventure_summary_pill.text = "%s  •  %s  •  %s" % [mode_name, diff_name, track_name]
	_rebuild_loadout_chips(char_name, raft_name, diff_name)

	if _stage_name_label:
		_stage_name_label.text = "%s  •  %s" % [char_name, raft_name]
	var sel_cid: String = SessionState.selected_character_id
	if _char_name_label:
		_char_name_label.text = char_name
	if _char_state_pill:
		var idx: int = CHARACTER_ORDER.find(sel_cid)
		_char_state_pill.text = "SELECTED  •  #%d/%d" % [maxi(idx + 1, 1), CHARACTER_ORDER.size()]
	_char_bio_label.text = CHARACTER_BIOS.get(sel_cid, "")
	if _char_desc_label:
		_char_desc_label.text = CHARACTER_DESCRIPTIONS.get(sel_cid, "")

	var fart_name: String = SessionState.selected_fart_color_id.capitalize().replace("_", " ")
	var fart_col: Color = SessionState.get_selected_fart_color()
	_fart_color_label.text = "%s Cloud" % fart_name
	_fart_color_label.add_theme_color_override("font_color", fart_col.darkened(0.28))

	if _studio_summary_pill:
		_studio_summary_pill.text = "%s  •  %s Raft  •  %s" % [char_name, raft_name, fart_name]
	if _studio_cosmetics_badge:
		var hat_str: String = "" if SessionState.selected_hat_id == "none" else SessionState.selected_hat_id.capitalize()
		var glass_str: String = "" if SessionState.selected_glasses_id == "none" else "Shades"
		var parts: PackedStringArray = []
		if not hat_str.is_empty():
			parts.append(hat_str)
		if not glass_str.is_empty():
			parts.append(glass_str)
		_studio_cosmetics_badge.text = ("Gear: " + " + ".join(parts)) if not parts.is_empty() else "Gear: Standard"


func _rebuild_loadout_chips(char_name: String, raft_name: String, diff_name: String) -> void:
	if not _loadout_chips:
		return
	for c: Node in _loadout_chips.get_children():
		c.queue_free()
	var chips: Array = [
		[char_name, Color("#FFF0EA"), PartyUI.COL_ORANGE],
		[raft_name + " Raft", Color("#EAF7FF"), Color("#0B7BB5")],
		[diff_name, Color("#FFF6DF"), Color("#9B6400")],
	]
	for entry: Array in chips:
		var lbl := Label.new()
		lbl.text = str(entry[0])
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", entry[2])
		var sb := StyleBoxFlat.new()
		sb.bg_color = entry[1]
		sb.set_corner_radius_all(999)
		sb.content_margin_left = 10.0
		sb.content_margin_right = 10.0
		sb.content_margin_top = 3.0
		sb.content_margin_bottom = 3.0
		lbl.add_theme_stylebox_override("normal", sb)
		_loadout_chips.add_child(lbl)


func _refresh_showcase_raft() -> void:
	if _showcase_raft:
		_showcase_raft.set_raft_model(SessionState.selected_raft_id)
	if _showcase_char_holder:
		var rid: String = SessionState.selected_raft_id
		if rid == "wooden":
			_holder_base_pos = Vector3(-0.42, 1.96, 0.52)
		else:
			var cfg: Dictionary = RaftController.RAFT_MODEL_CONFIGS.get(rid, {})
			var sy: float = float(cfg.get("seat_y", 0.36))
			_holder_base_pos = Vector3(0.0, sy + 0.14, 0.18)
		_showcase_char_holder.position = _holder_base_pos
		_showcase_char_holder.scale = Vector3(1.12, 1.12, 1.12)
		_ensure_showcase_contact_shadow()


func _ensure_showcase_contact_shadow() -> void:
	if not _showcase_char_holder or _showcase_char_holder.has_node("ContactShadow"):
		return
	var shadow_mesh := MeshInstance3D.new()
	shadow_mesh.name = "ContactShadow"
	var disc := CylinderMesh.new()
	disc.top_radius = 0.56
	disc.bottom_radius = 0.56
	disc.height = 0.02
	disc.radial_segments = 24
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.04, 0.08, 0.16, 0.38)
	disc.material = mat
	shadow_mesh.mesh = disc
	shadow_mesh.position = Vector3(0.0, 0.02, 0.0)
	_showcase_char_holder.add_child(shadow_mesh)


func _make_striped_tube(col_a: Color, col_b: Color, outer_r: float) -> Node3D:
	var root := Node3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = outer_r * 0.48
	torus.outer_radius = outer_r
	torus.rings = 28
	torus.ring_segments = 16
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform vec3 c1 : source_color = vec3(1.0, 0.8, 0.2);
uniform vec3 c2 : source_color = vec3(1.0, 0.45, 0.1);
varying vec3 v_pos;
void vertex() { v_pos = VERTEX; }
void fragment() {
	float ang = atan(v_pos.z, v_pos.x);
	float stripe = step(0.0, sin(ang * 8.0));
	ALBEDO = mix(c1, c2, stripe);
	ROUGHNESS = 0.22;
	SPECULAR = 0.65;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("c1", col_a)
	mat.set_shader_parameter("c2", col_b)
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.mesh = torus
	mesh_inst.material_override = mat
	root.add_child(mesh_inst)

	# Subtle foam ring around the floatie on the water
	var foam := MeshInstance3D.new()
	var f_torus := TorusMesh.new()
	f_torus.inner_radius = outer_r * 0.96
	f_torus.outer_radius = outer_r * 1.18
	f_torus.rings = 24
	f_torus.ring_segments = 8
	var f_mat := StandardMaterial3D.new()
	f_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	f_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f_mat.albedo_color = Color(0.95, 0.99, 1.0, 0.50)
	f_torus.material = f_mat
	foam.mesh = f_torus
	foam.scale = Vector3(1.0, 0.15, 1.0)
	foam.position.y = -0.06
	root.add_child(foam)
	return root


func _make_beach_ball(radius: float) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 24
	sphere.rings = 16
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
varying vec3 v_pos;
void vertex() { v_pos = normalize(VERTEX); }
void fragment() {
	float ang = atan(v_pos.z, v_pos.x) + 3.14159265;
	int seg = int(floor(ang / 1.04719755)) % 6;
	vec3 col = vec3(1.0, 0.98, 0.96);
	if (abs(v_pos.y) > 0.84) {
		col = vec3(1.0, 0.98, 0.96);
	} else if (seg == 0) {
		col = vec3(0.96, 0.24, 0.28);
	} else if (seg == 2) {
		col = vec3(1.0, 0.82, 0.18);
	} else if (seg == 4) {
		col = vec3(0.14, 0.68, 0.98);
	}
	ALBEDO = col;
	ROUGHNESS = 0.20;
	SPECULAR = 0.70;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var inst := MeshInstance3D.new()
	inst.mesh = sphere
	inst.material_override = mat
	return inst


func _setup_studio_stage() -> void:
	if not _studio_viewport:
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.68, 0.90, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.98, 1.0)
	env.ambient_light_energy = 1.08
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_studio_viewport.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 145.0, 0.0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.98, 0.93)
	_studio_viewport.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20.0, -35.0, 0.0)
	fill.light_energy = 0.55
	fill.light_color = Color(0.82, 0.93, 1.0)
	_studio_viewport.add_child(fill)

	var cam := Camera3D.new()
	cam.fov = 36.0
	cam.current = true
	_studio_viewport.add_child(cam)
	cam.look_at_from_position(Vector3(1.85, 1.34, -3.55), Vector3(0.0, 0.70, 0.0), Vector3.UP)

	_studio_turntable = Node3D.new()
	_studio_turntable.rotation_degrees = Vector3(0.0, -22.0, 0.0)
	_studio_viewport.add_child(_studio_turntable)

	# Small Tropical Island Pedestal Platform
	var platform := Node3D.new()
	_studio_turntable.add_child(platform)

	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.10, 0.71, 1.0, 0.78)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.18
	var water_disc := MeshInstance3D.new()
	var w_cyl := CylinderMesh.new()
	w_cyl.top_radius = 1.55
	w_cyl.bottom_radius = 1.62
	w_cyl.height = 0.06
	w_cyl.material = water_mat
	water_disc.mesh = w_cyl
	water_disc.position = Vector3(0.0, -0.05, 0.0)
	platform.add_child(water_disc)

	var sand_mat := StandardMaterial3D.new()
	sand_mat.albedo_color = Color("#F7DA8C")
	sand_mat.roughness = 0.85
	var sand_disc := MeshInstance3D.new()
	var s_cyl := CylinderMesh.new()
	s_cyl.top_radius = 1.24
	s_cyl.bottom_radius = 1.34
	s_cyl.height = 0.16
	s_cyl.material = sand_mat
	sand_disc.mesh = s_cyl
	sand_disc.position = Vector3(0.0, 0.04, 0.0)
	platform.add_child(sand_disc)

	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_color = Color("#C98548")
	deck_mat.roughness = 0.72
	var deck_disc := MeshInstance3D.new()
	var d_cyl := CylinderMesh.new()
	d_cyl.top_radius = 0.90
	d_cyl.bottom_radius = 0.96
	d_cyl.height = 0.08
	d_cyl.material = deck_mat
	deck_disc.mesh = d_cyl
	deck_disc.position = Vector3(0.0, 0.13, 0.0)
	platform.add_child(deck_disc)

	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color("#39D98A")
	leaf_mat.roughness = 0.55
	for i: int in range(3):
		var leaf := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.28, 0.04, 0.14)
		box.material = leaf_mat
		leaf.mesh = box
		var ang: float = deg_to_rad(35.0 + float(i) * 115.0)
		leaf.position = Vector3(cos(ang) * 1.06, 0.14, sin(ang) * 1.06)
		leaf.rotation_degrees = Vector3(8.0, -rad_to_deg(ang), 12.0)
		platform.add_child(leaf)

	_studio_char_holder = Node3D.new()
	_studio_char_holder.position = Vector3(0.0, 0.16, 0.0)
	_studio_turntable.add_child(_studio_char_holder)

	# Stylized real-time 3D toot puff cloud preview right behind the character
	_studio_puff_mat = StandardMaterial3D.new()
	_studio_puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_studio_puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_studio_puff_mat.vertex_color_use_as_albedo = true
	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.20
	puff_mesh.height = 0.38
	puff_mesh.radial_segments = 12
	puff_mesh.rings = 8
	puff_mesh.material = _studio_puff_mat

	_studio_puff_cpu = CPUParticles3D.new()
	_studio_puff_cpu.name = "StudioPuffPreview"
	_studio_puff_cpu.position = Vector3(0.0, 0.48, 0.32)
	_studio_puff_cpu.amount = 14
	_studio_puff_cpu.lifetime = 0.95
	_studio_puff_cpu.local_coords = true
	_studio_puff_cpu.mesh = puff_mesh
	_studio_puff_cpu.direction = Vector3(0.45, 0.65, 0.95)
	_studio_puff_cpu.spread = 32.0
	_studio_puff_cpu.gravity = Vector3(0.0, 0.8, 0.0)
	_studio_puff_cpu.initial_velocity_min = 1.2
	_studio_puff_cpu.initial_velocity_max = 2.2
	_studio_puff_cpu.damping_min = 1.1
	_studio_puff_cpu.damping_max = 1.8
	_studio_puff_cpu.scale_amount_min = 0.45
	_studio_puff_cpu.scale_amount_max = 1.25
	var sc_curve := Curve.new()
	sc_curve.add_point(Vector2(0.0, 0.35))
	sc_curve.add_point(Vector2(0.25, 1.0))
	sc_curve.add_point(Vector2(1.0, 0.15))
	_studio_puff_cpu.scale_amount_curve = sc_curve
	_studio_turntable.add_child(_studio_puff_cpu)
	_update_studio_puff_color()

	if _studio_stage_box:
		_studio_stage_box.gui_input.connect(_on_studio_stage_gui_input)


func _on_studio_stage_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_studio_dragging = mb.pressed
			_studio_last_drag_x = mb.position.x
	elif event is InputEventMouseMotion and _studio_dragging:
		var mm := event as InputEventMouseMotion
		if _studio_turntable:
			_studio_turntable.rotation.y += (mm.position.x - _studio_last_drag_x) * 0.014
		_studio_last_drag_x = mm.position.x


func _spawn_preview_character(holder: Node3D, face_camera_neg_z: bool = false) -> Node3D:
	if not holder:
		return null
	for c: Node in holder.get_children():
		c.queue_free()
	var cid: String = SessionState.selected_character_id
	var path: String = CHARACTER_SCENES.get(cid, CHARACTER_SCENES["penguin"])
	var packed: PackedScene = load(path)
	if not packed:
		return null
	var inst: Node = packed.instantiate()
	if inst is PlayerController:
		(inst as PlayerController).set_physics_process(false)
	var visual_root := inst.get_node_or_null(^"VisualRoot") as Node3D
	var cos: CharacterCosmetics = null
	if visual_root:
		cos = CharacterCosmetics.new()
		cos.name = "CharacterCosmetics"
		visual_root.add_child(cos)
		cos.apply_cosmetics(SessionState.selected_hat_id, SessionState.selected_glasses_id)
	if cid == "panda":
		if inst is Node3D:
			var sc: float = 0.48 if face_camera_neg_z else 0.62
			var y_off: float = -1.02 if face_camera_neg_z else -0.56
			var z_off: float = (1.14 * sc) if face_camera_neg_z else -(1.14 * sc)
			(inst as Node3D).scale = Vector3.ONE * sc
			(inst as Node3D).position = Vector3(0.0, y_off, z_off)
		if cos:
			cos.position = Vector3(0.0, 2.02, 1.14)
	var fart := inst.get_node_or_null(^"FartPropulsion") as FartPropulsion
	if face_camera_neg_z and PreviewThumbnailBaker.GLB_PLUS_Z_CHARS.has(cid) and inst is Node3D:
		(inst as Node3D).rotation_degrees.y = 180.0
		if fart:
			# Keep nozzle behind the rotated character (+Z in turntable space)
			fart.rotation_degrees.y = 180.0
			fart.position.z = -absf(fart.position.z)
	if fart:
		fart.set_custom_fart_color(SessionState.get_selected_fart_color())
	holder.add_child(inst)
	return inst as Node3D


func _refresh_showcase_character() -> void:
	_showcase_char_inst = _spawn_preview_character(_showcase_char_holder, false)
	_studio_char_inst = _spawn_preview_character(_studio_char_holder, true)
	if _studio_char_inst:
		_update_studio_puff_color.call_deferred()
	_align_showcase_character_feet()


func _align_showcase_character_feet() -> void:
	if not is_inside_tree():
		return
	_bounce_offset_y = 0.0
	for _f: int in range(3):
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree() or not _showcase_char_holder or not is_instance_valid(_showcase_char_inst):
		return
	var min_world_y: float = INF
	for m: Node in _showcase_char_inst.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi or not mi.visible or not mi.mesh:
			continue
		var aabb: AABB = mi.global_transform * mi.get_aabb()
		min_world_y = minf(min_world_y, aabb.position.y)
	if min_world_y == INF:
		return
	var foot_offset_world: float = min_world_y - _showcase_char_holder.global_position.y
	var raft_scale_y: float = _showcase_raft.scale.y if _showcase_raft else 1.0
	var rid: String = SessionState.selected_raft_id
	var target_deck_local_y: float = 1.96 if rid == "wooden" else (float(RaftController.RAFT_MODEL_CONFIGS.get(rid, {}).get("seat_y", 0.36)) + 0.08)
	_holder_base_pos.y = target_deck_local_y - (foot_offset_world / maxf(raft_scale_y, 0.1))
	_showcase_char_holder.position.y = _holder_base_pos.y
	var shadow := _showcase_char_holder.get_node_or_null(^"ContactShadow") as Node3D
	if shadow:
		var holder_sy: float = maxf(_showcase_char_holder.scale.y * raft_scale_y, 0.1)
		shadow.position.y = (foot_offset_world / holder_sy) + 0.02
	_bounce_showcase_character()


func _update_studio_puff_color() -> void:
	if not _studio_puff_cpu:
		return
	var fcol: Color = SessionState.get_selected_fart_color()
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	grad.colors = PackedColorArray([
		Color(fcol.r, fcol.g, fcol.b, 0.0),
		Color(fcol.lightened(0.22).r, fcol.lightened(0.22).g, fcol.lightened(0.22).b, 0.92),
		Color(fcol.r, fcol.g, fcol.b, 0.72),
		Color(fcol.r, fcol.g, fcol.b, 0.0),
	])
	_studio_puff_cpu.color_ramp = grad
	_studio_puff_cpu.emitting = true


func _enable_studio_ambient_fart(_char_node: Node3D) -> void:
	_update_studio_puff_color()


func _bounce_showcase_character() -> void:
	if not _showcase_char_inst or not is_inside_tree():
		return
	_bounce_offset_y = 0.0
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_bounce_offset_y", 0.34, 0.16)
	tw.tween_property(self, "_bounce_offset_y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE)


func _trigger_stage_toot() -> void:
	_bounce_showcase_character()
	_set_showcase_puff_emitting(true)
	_preview_puff_timer = 1.15


func _set_showcase_puff_emitting(active: bool) -> void:
	if _showcase_char_inst and is_instance_valid(_showcase_char_inst):
		var fart := _showcase_char_inst.get_node_or_null(^"FartPropulsion") as FartPropulsion
		var particles := _showcase_char_inst.get_node_or_null(^"FartPropulsion/FartCloudParticles") as GPUParticles3D
		if fart:
			fart.set_custom_fart_color(SessionState.get_selected_fart_color())
		if particles:
			if active:
				particles.amount_ratio = 1.0
				particles.restart()
			particles.emitting = active
	if _studio_puff_cpu:
		_update_studio_puff_color()
		_studio_puff_cpu.scale_amount_max = 1.65 if active else 1.15
		if active:
			_studio_puff_cpu.restart()


func _on_stage_toot_pressed() -> void:
	_trigger_stage_toot()


func _on_play_now_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")


func _on_lobby_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/LobbyScreen.tscn")


func _on_modes_pressed() -> void:
	_populate_track_list()
	_show_panel(_mode_panel)


func _on_characters_pressed() -> void:
	_show_panel(_char_panel)


func _on_studio_tab_pressed(tab_idx: int) -> void:
	_studio_tab = tab_idx
	if not _studio_scroll:
		return
	var sections: Array[Control] = [_char_section, _fart_section, _raft_section]
	if tab_idx >= 0 and tab_idx < sections.size() and sections[tab_idx]:
		_studio_scroll.ensure_control_visible(sections[tab_idx])


func _on_studio_done_pressed() -> void:
	SessionState.save_data()
	_refresh_labels()
	_show_panel(_home_panel)


func _on_shop_pressed() -> void:
	_refresh_shop_buttons()
	_show_panel(_shop_panel)


func _setup_shop_chrome() -> void:
	var bal_row := get_node_or_null(^"SafeMargin/RootVBox/CenterArea/LeftDock/ShopPanel/VBox/Header/BalancePill/BalRow") as HBoxContainer
	if bal_row and not bal_row.has_node("CoinBadge"):
		var coin := PartyIcon.new()
		coin.name = "CoinBadge"
		coin.icon_name = "coin"
		coin.icon_color = PartyUI.COL_ORANGE
		coin.accent_color = PartyUI.COL_YELLOW
		coin.custom_minimum_size = Vector2(15, 15)
		bal_row.add_child(coin)
		bal_row.move_child(coin, 0)
	if _shop_toast_row and not _shop_toast_row.has_node("ToastIcon"):
		_shop_toast_icon = PartyIcon.new()
		_shop_toast_icon.name = "ToastIcon"
		_shop_toast_icon.icon_name = "star"
		_shop_toast_icon.icon_color = PartyUI.COL_BLUE
		_shop_toast_icon.custom_minimum_size = Vector2(15, 15)
		_shop_toast_row.add_child(_shop_toast_icon)
		_shop_toast_row.move_child(_shop_toast_icon, 0)


func _on_shop_category_pressed(cat_key: String) -> void:
	_shop_category = cat_key
	var tab_map := {
		"all": [_shop_cat_all_btn, "orange"],
		"hat": [_shop_cat_hats_btn, "purple"],
		"glasses": [_shop_cat_glasses_btn, "blue"],
		"raft": [_shop_cat_rafts_btn, "green"],
	}
	for k: String in tab_map:
		var arr: Array = tab_map[k]
		var btn := arr[0] as Button
		var variant: String = str(arr[1])
		PartyUI.set_chip_selected(btn, k == _shop_category, variant)
	for entry: Dictionary in _shop_cards:
		var card_btn := entry["btn"] as Button
		var cat: String = str(entry["cat"])
		if card_btn:
			card_btn.visible = (_shop_category == "all" or cat == _shop_category)


func _show_shop_toast(msg: String, variant: String = "green") -> void:
	if _shop_status_label:
		_shop_status_label.text = msg
	var bg_col := Color("#E9FBF2") if variant == "green" else (Color("#EAF6FF") if variant == "blue" else Color("#F3F7FF"))
	var border_col := PartyUI.COL_GREEN if variant == "green" else (PartyUI.COL_BLUE if variant == "blue" else PartyUI.COL_BORDER)
	var text_col := PartyUI.COL_GREEN.darkened(0.32) if variant == "green" else (PartyUI.COL_BLUE.darkened(0.32) if variant == "blue" else PartyUI.COL_TEXT)
	if _shop_status_box:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg_col
		sb.border_color = border_col
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(999)
		sb.content_margin_left = 14.0
		sb.content_margin_right = 14.0
		sb.content_margin_top = 7.0
		sb.content_margin_bottom = 7.0
		sb.shadow_color = Color(border_col.r, border_col.g, border_col.b, 0.22)
		sb.shadow_size = 10
		sb.shadow_offset = Vector2(0, 3)
		_shop_status_box.add_theme_stylebox_override("panel", sb)
		_animate_card_pop(_shop_status_box)
	if _shop_status_label:
		_shop_status_label.add_theme_color_override("font_color", text_col)
	if _shop_toast_icon:
		_shop_toast_icon.icon_name = "check" if variant == "green" else "back"
		_shop_toast_icon.icon_color = text_col


func _on_buy_shop_item(category: String, item_id: String, _cost: int) -> void:
	var pretty: String = item_id.capitalize()
	for entry: Array in SHOP_CATALOG_ITEMS:
		if str(entry[1]) == item_id:
			pretty = str(entry[2])
			break

	if category == "hat" and SessionState.selected_hat_id == item_id:
		SessionState.selected_hat_id = "none"
		SessionState.save_data()
		_show_shop_toast("Unequipped %s!" % pretty, "blue")
		_refresh_showcase_character()
		_refresh_shop_buttons()
		_refresh_labels()
		_animate_shop_card_by_id(item_id)
		return
	if category == "glasses" and SessionState.selected_glasses_id == item_id:
		SessionState.selected_glasses_id = "none"
		SessionState.save_data()
		_show_shop_toast("Unequipped %s!" % pretty, "blue")
		_refresh_showcase_character()
		_refresh_shop_buttons()
		_refresh_labels()
		_animate_shop_card_by_id(item_id)
		return

	var ok: bool = SessionState.unlock_or_equip_shop_item(category, item_id, 0)
	_show_shop_toast("Equipped %s!" % pretty, "green")
	if ok and category == "raft":
		_refresh_showcase_raft()
		_bounce_showcase_character()
	elif ok:
		_refresh_showcase_character()
	_refresh_shop_buttons()
	_refresh_selection_highlights()
	_refresh_labels()
	_animate_shop_card_by_id(item_id)


func _animate_shop_card_by_id(item_id: String) -> void:
	for entry: Dictionary in _shop_cards:
		if str(entry["id"]) == item_id:
			_animate_card_pop(entry["btn"] as Control)
			break


func _on_settings_pressed() -> void:
	_show_panel(_settings_panel)


func _on_back_home_pressed() -> void:
	_show_panel(_home_panel)


func _on_select_track_only(track_idx: int) -> void:
	if not SessionState.is_track_unlocked(track_idx):
		return
	SessionState.selected_track_index = track_idx
	SessionState.save_data()
	_populate_track_list()
	_refresh_labels()
	if track_idx >= 0 and track_idx < _track_card_btns.size():
		_animate_card_pop(_track_card_btns[track_idx])


func _on_select_mode_only(mode_id: String) -> void:
	SessionState.selected_mode_id = mode_id
	SessionState.save_data()
	_refresh_selection_highlights()
	_refresh_labels()
	var ref: Dictionary = _mode_card_refs.get(mode_id, {})
	if ref.has("btn"):
		_animate_card_pop(ref["btn"] as Control)


func _on_select_track(track_idx: int, mode_id: String) -> void:
	SessionState.selected_track_index = track_idx
	SessionState.selected_mode_id = mode_id
	SessionState.save_data()
	_refresh_selection_highlights()
	_populate_track_list()
	_refresh_labels()
	_show_panel(_home_panel)


func _on_select_character(char_id: String) -> void:
	SessionState.select_character(char_id)
	_refresh_showcase_character()
	_refresh_selection_highlights()
	_refresh_labels()
	if _char_cards.has(char_id):
		_animate_card_pop(_char_cards[char_id] as Control)


func _on_select_raft(raft_id: String) -> void:
	SessionState.select_raft(raft_id)
	_refresh_showcase_raft()
	_bounce_showcase_character()
	_refresh_shop_buttons()
	_refresh_selection_highlights()
	_refresh_labels()
	if _raft_cards.has(raft_id):
		_animate_card_pop(_raft_cards[raft_id] as Control)


func _on_select_fart_color(color_id: String) -> void:
	SessionState.selected_fart_color_id = color_id
	SessionState.save_data()
	_refresh_selection_highlights()
	_refresh_labels()
	_trigger_stage_toot()
	if _color_cards.has(color_id):
		_animate_card_pop(_color_cards[color_id] as Control)


func _on_sfx_toggled(toggled: bool) -> void:
	SessionState.sfx_enabled = toggled
	SessionState.save_data()


func _on_mobile_toggled(toggled: bool) -> void:
	SessionState.show_mobile_controls = toggled
	SessionState.save_data()


func _on_auto_cam_toggled(toggled: bool) -> void:
	SessionState.auto_follow_camera = toggled
	SessionState.save_data()


func _on_select_difficulty(diff_id: String) -> void:
	SessionState.difficulty_id = diff_id
	SessionState.save_data()
	_refresh_selection_highlights()
	_refresh_labels()
	var ref: Dictionary = _diff_card_refs.get(diff_id, {})
	if ref.has("btn"):
		_animate_card_pop(ref["btn"] as Control)


func _on_select_graphics(quality: String) -> void:
	SessionState.graphics_quality = quality
	SessionState.save_data()
	_apply_graphics_quality()
	_refresh_selection_highlights()
	if _gfx_card_refs.has(quality):
		_animate_card_pop(_gfx_card_refs[quality]["btn"] as Control)


func _build_graphics_cards() -> void:
	_gfx_card_refs.clear()
	var presets: Array = [
		["low", "LOW", "Fast FPS", Color("#39D98A"), 1, "75% Scale • No Shadows"],
		["medium", "MEDIUM", "Balanced", Color("#19B5FE"), 2, "90% Scale • Crisp Shadows"],
		["high", "HIGH", "Max Quality", Color("#9B6DFF"), 3, "100% Scale • Full Shadows"],
	]
	var btn_map := {
		"low": get_node_or_null(^"SafeMargin/RootVBox/CenterArea/LeftDock/SettingsPanel/VBox/SettingsScroll/SettingsBody/GraphicsSection/GraphicsVBox/GraphicsRow/LowBtn") as Button,
		"medium": get_node_or_null(^"SafeMargin/RootVBox/CenterArea/LeftDock/SettingsPanel/VBox/SettingsScroll/SettingsBody/GraphicsSection/GraphicsVBox/GraphicsRow/MedBtn") as Button,
		"high": get_node_or_null(^"SafeMargin/RootVBox/CenterArea/LeftDock/SettingsPanel/VBox/SettingsScroll/SettingsBody/GraphicsSection/GraphicsVBox/GraphicsRow/HighBtn") as Button,
	}
	for entry: Array in presets:
		var qid: String = str(entry[0])
		var title: String = str(entry[1])
		var sub: String = str(entry[2])
		var accent: Color = entry[3]
		var bars: int = int(entry[4])
		var tip: String = str(entry[5])
		var btn: Button = btn_map.get(qid) as Button
		if not btn:
			continue
		for c: Node in btn.get_children():
			c.queue_free()

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 8)
		margin.add_theme_constant_override("margin_right", 8)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_bottom", 8)
		btn.add_child(margin)

		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 4)
		margin.add_child(col)

		var bar_row := HBoxContainer.new()
		bar_row.alignment = BoxContainer.ALIGNMENT_CENTER
		bar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_row.add_theme_constant_override("separation", 4)
		for b_i: int in range(3):
			var pip := PanelContainer.new()
			pip.custom_minimum_size = Vector2(18, 6)
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var p_sb := StyleBoxFlat.new()
			p_sb.bg_color = accent if b_i < bars else Color("#DCE5F2")
			p_sb.set_corner_radius_all(999)
			pip.add_theme_stylebox_override("panel", p_sb)
			bar_row.add_child(pip)
		col.add_child(bar_row)

		var t_lbl := Label.new()
		t_lbl.text = title
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.add_theme_font_size_override("font_size", 13)
		t_lbl.add_theme_color_override("font_color", PartyUI.COL_TEXT)
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(t_lbl)

		var badge := Label.new()
		badge.text = sub
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		badge.add_theme_font_size_override("font_size", 10)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(badge)

		_gfx_card_refs[qid] = {"btn": btn, "badge": badge, "accent": accent, "sub": sub, "tip": tip}


func _build_character_cards() -> void:
	if not _char_grid:
		return
	for c: Node in _char_grid.get_children():
		c.queue_free()
	_char_cards.clear()
	for cid: String in CHARACTER_ORDER:
		var card := CARD_SCENE.instantiate() as PartySelectionCard
		card.custom_minimum_size = Vector2(92, 98)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_char_grid.add_child(card)
		card.set_preview_icon_size(52)
		var tex: Texture2D = PreviewThumbnailBaker.get_cached("char:" + cid)
		card.setup(
			CHARACTER_LABELS.get(cid, cid.capitalize()),
			"",
			PartyUI.COL_ORANGE,
			Color("#F0F6FF"),
			tex,
			Color.TRANSPARENT,
			"character"
		)
		card.pressed.connect(_on_select_character.bind(cid))
		_char_cards[cid] = card


func _build_fart_color_cards() -> void:
	if not _color_grid:
		return
	for c: Node in _color_grid.get_children():
		c.queue_free()
	_color_cards.clear()
	for entry: Array in FART_STYLES:
		var cid: String = str(entry[0])
		var title: String = str(entry[1])
		var col: Color = entry[3]
		var card := CARD_SCENE.instantiate() as PartySelectionCard
		card.custom_minimum_size = Vector2(104, 88)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_color_grid.add_child(card)
		card.set_preview_icon_size(44)
		card.setup(title, "", col, Color(col.r, col.g, col.b, 0.10), null, col)
		card.pressed.connect(_on_select_fart_color.bind(cid))
		_color_cards[cid] = card


func _build_raft_cards() -> void:
	if not _raft_grid:
		return
	for c: Node in _raft_grid.get_children():
		c.queue_free()
	_raft_cards.clear()
	for entry: Array in RAFT_STYLES:
		var rid: String = str(entry[0])
		var title: String = str(entry[1])
		var col: Color = entry[3]
		var card := CARD_SCENE.instantiate() as PartySelectionCard
		card.custom_minimum_size = Vector2(104, 98)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_raft_grid.add_child(card)
		card.set_preview_icon_size(52)
		var tex: Texture2D = PreviewThumbnailBaker.get_cached("raft:" + rid)
		card.setup(title, "", col, Color(col.r, col.g, col.b, 0.10), tex, Color.TRANSPARENT, "flag")
		card.pressed.connect(_on_select_raft.bind(rid))
		_raft_cards[rid] = card


func _build_shop_cards() -> void:
	_shop_cards.clear()
	if not _shop_grid:
		return
	for c: Node in _shop_grid.get_children():
		c.queue_free()
	for entry: Array in SHOP_CATALOG_ITEMS:
		var cat: String = str(entry[0])
		var id: String = str(entry[1])
		var title: String = str(entry[2])
		var cat_lbl: String = str(entry[3])
		var col: Color = entry[4]
		var thumb_key: String = str(entry[5])
		var fallback_id: String = str(entry[6])

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(130, 178)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = ""

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 8)
		margin.add_theme_constant_override("margin_right", 8)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_bottom", 9)
		btn.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 5)
		margin.add_child(vbox)

		var preview_bg := Panel.new()
		preview_bg.custom_minimum_size = Vector2(0, 82)
		preview_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
		preview_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pv_sb := StyleBoxFlat.new()
		pv_sb.bg_color = Color(col.r, col.g, col.b, 0.12)
		pv_sb.set_corner_radius_all(12)
		preview_bg.add_theme_stylebox_override("panel", pv_sb)
		vbox.add_child(preview_bg)

		var center := CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview_bg.add_child(center)

		var tex: Texture2D = PreviewThumbnailBaker.get_cached(thumb_key)
		var thumb_rect := TextureRect.new()
		thumb_rect.custom_minimum_size = Vector2(62, 62)
		thumb_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_rect.texture = tex
		thumb_rect.visible = (tex != null)
		center.add_child(thumb_rect)

		var fallback_ic := PartyIcon.new()
		fallback_ic.icon_name = fallback_id
		fallback_ic.icon_color = col
		fallback_ic.custom_minimum_size = Vector2(36, 36)
		fallback_ic.visible = (tex == null)
		center.add_child(fallback_ic)

		# Ownership pill top-left
		var owned_pill := Label.new()
		owned_pill.set_anchors_preset(Control.PRESET_TOP_LEFT)
		owned_pill.position = Vector2(6, 6)
		owned_pill.add_theme_font_size_override("font_size", 9)
		owned_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview_bg.add_child(owned_pill)

		# Equipped pill top-right
		var eq_pill := Label.new()
		eq_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		eq_pill.offset_left = -70
		eq_pill.offset_top = 6
		eq_pill.offset_right = -6
		eq_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		eq_pill.add_theme_font_size_override("font_size", 9)
		eq_pill.text = "EQUIPPED"
		eq_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var eq_sb := StyleBoxFlat.new()
		eq_sb.bg_color = PartyUI.COL_GREEN
		eq_sb.set_corner_radius_all(999)
		eq_sb.content_margin_left = 7.0
		eq_sb.content_margin_right = 7.0
		eq_sb.content_margin_top = 2.0
		eq_sb.content_margin_bottom = 2.0
		eq_pill.add_theme_stylebox_override("normal", eq_sb)
		eq_pill.add_theme_color_override("font_color", Color("#FFFFFF"))
		preview_bg.add_child(eq_pill)

		var name_lbl := Label.new()
		name_lbl.text = title
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", PartyUI.COL_TEXT)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(name_lbl)

		var type_lbl := Label.new()
		type_lbl.text = cat_lbl
		type_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		type_lbl.add_theme_font_size_override("font_size", 10)
		type_lbl.add_theme_color_override("font_color", PartyUI.COL_TEXT_MUTED)
		type_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(type_lbl)

		var action_pill := PanelContainer.new()
		action_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(action_pill)

		var action_lbl := Label.new()
		action_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		action_lbl.add_theme_font_size_override("font_size", 11)
		action_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		action_pill.add_child(action_lbl)

		btn.pressed.connect(_on_buy_shop_item.bind(cat, id, 0))
		_shop_grid.add_child(btn)
		_shop_cards.append({
			"btn": btn,
			"cat": cat,
			"id": id,
			"thumb_key": thumb_key,
			"thumb_rect": thumb_rect,
			"fallback_icon": fallback_ic,
			"accent": col,
			"owned_pill": owned_pill,
			"eq_pill": eq_pill,
			"action_pill": action_pill,
			"action_lbl": action_lbl,
		})


func _refresh_shop_buttons() -> void:
	if _shop_coins_label:
		_shop_coins_label.text = "%d Coins" % SessionState.total_coins

	for entry: Dictionary in _shop_cards:
		var btn := entry["btn"] as Button
		var cat: String = str(entry["cat"])
		var id: String = str(entry["id"])
		var accent: Color = entry["accent"]
		var owned_pill := entry["owned_pill"] as Label
		var eq_pill := entry["eq_pill"] as Label
		var action_pill := entry["action_pill"] as PanelContainer
		var action_lbl := entry["action_lbl"] as Label

		var equipped: bool = (cat == "hat" and SessionState.selected_hat_id == id) \
			or (cat == "glasses" and SessionState.selected_glasses_id == id) \
			or (cat == "raft" and SessionState.selected_raft_id == id)
		var owned: bool = SessionState.unlocked_cosmetics.has(id) or equipped

		_style_adventure_card_button(btn, equipped, accent, true)

		if owned_pill:
			owned_pill.text = "OWNED" if owned else "UNLOCKED"
			var ow_sb := StyleBoxFlat.new()
			ow_sb.bg_color = Color("#E8FBF2") if owned else Color("#EFF5FF")
			ow_sb.set_corner_radius_all(999)
			ow_sb.content_margin_left = 7.0
			ow_sb.content_margin_right = 7.0
			ow_sb.content_margin_top = 2.0
			ow_sb.content_margin_bottom = 2.0
			owned_pill.add_theme_stylebox_override("normal", ow_sb)
			owned_pill.add_theme_color_override("font_color", Color("#0E8F52") if owned else Color("#0B7BB5"))

		if eq_pill:
			eq_pill.visible = equipped

		if action_pill and action_lbl:
			var ap_sb := StyleBoxFlat.new()
			ap_sb.set_corner_radius_all(999)
			ap_sb.content_margin_left = 10.0
			ap_sb.content_margin_right = 10.0
			ap_sb.content_margin_top = 4.0
			ap_sb.content_margin_bottom = 4.0
			if not equipped:
				ap_sb.bg_color = PartyUI.COL_BLUE
				action_lbl.text = "EQUIP"
				action_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
			elif cat == "hat" or cat == "glasses":
				ap_sb.bg_color = Color("#FFE8EC")
				ap_sb.border_color = PartyUI.COL_CORAL
				ap_sb.set_border_width_all(1)
				action_lbl.text = "UNEQUIP"
				action_lbl.add_theme_color_override("font_color", PartyUI.COL_CORAL)
			else:
				ap_sb.bg_color = PartyUI.COL_GREEN
				action_lbl.text = "EQUIPPED"
				action_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
			action_pill.add_theme_stylebox_override("panel", ap_sb)


func _apply_graphics_quality() -> void:
	var sun := get_node_or_null(^"BackgroundViewportContainer/SubViewport/ShowcaseScene/TropicalOcean/SunLight") as DirectionalLight3D
	if sun:
		sun.shadow_enabled = SessionState.graphics_quality != "low"
	if _showcase_viewport:
		match SessionState.graphics_quality:
			"low": _showcase_viewport.scaling_3d_scale = 0.75
			"high": _showcase_viewport.scaling_3d_scale = 1.0
			_: _showcase_viewport.scaling_3d_scale = 0.9


func _refresh_selection_highlights() -> void:
	for k: String in _mode_card_refs:
		var ref: Dictionary = _mode_card_refs[k]
		var btn: Button = ref["btn"]
		var sel_pill: Control = ref["sel_pill"]
		var accent: Color = ref["accent"]
		var is_sel: bool = (k == SessionState.selected_mode_id)
		_style_adventure_card_button(btn, is_sel, accent, true)
		if sel_pill:
			sel_pill.visible = is_sel

	for k: String in _diff_card_refs:
		var ref: Dictionary = _diff_card_refs[k]
		var btn: Button = ref["btn"]
		var badge: Label = ref["badge"]
		var accent: Color = ref["accent"]
		var is_sel: bool = (k == SessionState.difficulty_id)
		_style_adventure_card_button(btn, is_sel, accent, true)
		if badge:
			badge.text = "SELECTED" if is_sel else str(ref.get("tag", ""))
			var b_sb := badge.get_theme_stylebox("normal") as StyleBoxFlat
			if b_sb:
				var dup := b_sb.duplicate() as StyleBoxFlat
				dup.bg_color = accent if is_sel else Color(accent.r, accent.g, accent.b, 0.16)
				badge.add_theme_stylebox_override("normal", dup)
			var sel_fg: Color = PartyUI.COL_TEXT if (is_sel and k == "normal") else (Color("#FFFFFF") if is_sel else accent.darkened(0.32))
			badge.add_theme_color_override("font_color", sel_fg)
		if is_sel and _diff_effect_pill:
			_diff_effect_pill.text = str(ref.get("tip", ""))

	for cid: String in _char_cards:
		var card: PartySelectionCard = _char_cards[cid]
		var sel: bool = (cid == SessionState.selected_character_id)
		card.set_selected_state(sel, "PICKED" if sel else "")

	for cid: String in _color_cards:
		var card: PartySelectionCard = _color_cards[cid]
		var sel: bool = (cid == SessionState.selected_fart_color_id)
		card.set_selected_state(sel, "ACTIVE" if sel else "")

	for rid: String in _raft_cards:
		var card: PartySelectionCard = _raft_cards[rid]
		var sel: bool = (rid == SessionState.selected_raft_id)
		card.set_selected_state(sel, "ACTIVE" if sel else "")

	for k: String in _gfx_card_refs:
		var ref: Dictionary = _gfx_card_refs[k]
		var btn := ref["btn"] as Button
		var badge := ref["badge"] as Label
		var accent: Color = ref["accent"]
		var is_sel: bool = (k == SessionState.graphics_quality)
		_style_adventure_card_button(btn, is_sel, accent, true)
		if badge:
			badge.text = "ACTIVE" if is_sel else str(ref.get("sub", ""))
			var b_sb := StyleBoxFlat.new()
			b_sb.bg_color = accent if is_sel else Color(accent.r, accent.g, accent.b, 0.14)
			b_sb.set_corner_radius_all(999)
			b_sb.content_margin_left = 8.0
			b_sb.content_margin_right = 8.0
			b_sb.content_margin_top = 2.0
			b_sb.content_margin_bottom = 2.0
			badge.add_theme_stylebox_override("normal", b_sb)
			badge.add_theme_color_override("font_color", Color("#FFFFFF") if is_sel else accent.darkened(0.28))
		if is_sel and _gfx_status_label:
			_gfx_status_label.text = str(ref.get("tip", ""))


func _on_select_cosmetic(item_id: String, cost: int, is_hat: bool) -> void:
	SessionState.unlock_or_equip_cosmetic(item_id, cost, is_hat)
	_refresh_labels()


# ==============================================================================
# ARCADE PARTY UI CHROME (FALL GUYS / POOL PARTY / KART / SETTINGS REDESIGN)
# ==============================================================================

func _setup_arcade_hub_chrome() -> void:
	# 1. Top-Left Cyan Profile Nameplate + Top-Center Dark Pill Nav + Top-Right Coins & Settings
	var top_bar := get_node_or_null(^"SafeMargin/RootVBox/TopBar") as HBoxContainer
	var brand_box := get_node_or_null(^"SafeMargin/RootVBox/TopBar/BrandBox") as HBoxContainer
	var right_nav := get_node_or_null(^"SafeMargin/RootVBox/TopBar/RightNav") as HBoxContainer
	var logo_badge := get_node_or_null(^"SafeMargin/RootVBox/TopBar/BrandBox/LogoBadge") as PanelContainer
	if logo_badge:
		logo_badge.visible = false
	if brand_box:
		brand_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if right_nav:
		right_nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right_nav.alignment = BoxContainer.ALIGNMENT_END

	var profile_pill := get_node_or_null(^"SafeMargin/RootVBox/TopBar/RightNav/ProfilePill") as PanelContainer
	if profile_pill and brand_box and profile_pill.get_parent() != brand_box:
		profile_pill.get_parent().remove_child(profile_pill)
		brand_box.add_child(profile_pill)
	if profile_pill:
		var prof_sb := PartyUI.make_ribbon_style(Color("#1EC2F4"), Color("#0776B8"), 24)
		prof_sb.border_color = Color.WHITE
		prof_sb.set_border_width_all(3)
		prof_sb.border_width_bottom = 6
		prof_sb.content_margin_left = 12.0
		prof_sb.content_margin_right = 12.0
		prof_sb.content_margin_top = 7.0
		prof_sb.content_margin_bottom = 7.0
		profile_pill.add_theme_stylebox_override("panel", prof_sb)
		profile_pill.custom_minimum_size = Vector2(236, 56)
		var p_margin := profile_pill.get_node_or_null(^"Margin") as HBoxContainer
		var av_frame := profile_pill.get_node_or_null(^"Margin/AvatarFrame") as PanelContainer
		var xp_col := profile_pill.get_node_or_null(^"Margin/XpCol") as Control
		if p_margin and _lv_badge and xp_col and av_frame:
			p_margin.move_child(_lv_badge, 0)
			p_margin.move_child(xp_col, 1)
			p_margin.move_child(av_frame, 2)
		if av_frame:
			av_frame.custom_minimum_size = Vector2(42, 42)
			var av_sb := StyleBoxFlat.new()
			av_sb.bg_color = Color("#E8F6FF")
			av_sb.border_color = Color.WHITE
			av_sb.set_border_width_all(2)
			av_sb.set_corner_radius_all(999)
			av_frame.add_theme_stylebox_override("panel", av_sb)
		if _lv_badge:
			_lv_badge.add_theme_stylebox_override("normal", PartyUI.make_ribbon_style(PartyUI.COL_GOLD, Color("#B56F00"), 12))
			PartyUI.style_outlined_label(_lv_badge, 17, Color.WHITE, Color(0.32, 0.14, 0.0, 0.92), 4)
		if _profile_label:
			PartyUI.style_outlined_label(_profile_label, 17, Color.WHITE, Color(0.03, 0.16, 0.34, 0.92), 4)
		if _xp_bar:
			_xp_bar.visible = true
			_xp_bar.custom_minimum_size = Vector2(96, 8)
			_xp_bar.add_theme_stylebox_override("background", PartyUI.make_progress_bg(Color(0.04, 0.18, 0.36, 0.85), Color(1, 1, 1, 0.6)))
			_xp_bar.add_theme_stylebox_override("fill", PartyUI.make_progress_fill(PartyUI.COL_GREEN))
		if _tracks_badge:
			_tracks_badge.visible = false

	if _top_settings_btn:
		_top_settings_btn.custom_minimum_size = Vector2(52, 52)
		PartyUI.apply_button_variant(_top_settings_btn, "purple", 16, 8.0, 8.0, 6)
		for child: Node in _top_settings_btn.get_children():
			if child is PartyIcon:
				(child as PartyIcon).icon_color = Color.WHITE
				(child as PartyIcon).offset_left = -13
				(child as PartyIcon).offset_top = -13
				(child as PartyIcon).offset_right = 13
				(child as PartyIcon).offset_bottom = 13

	if top_bar and not top_bar.has_node("TopNavPill"):
		_top_nav_pill = PanelContainer.new()
		_top_nav_pill.name = "TopNavPill"
		_top_nav_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var nav_sb := StyleBoxFlat.new()
		nav_sb.bg_color = Color(0.09, 0.16, 0.34, 0.88)
		nav_sb.border_color = Color(1.0, 1.0, 1.0, 0.45)
		nav_sb.set_border_width_all(3)
		nav_sb.border_width_bottom = 5
		nav_sb.set_corner_radius_all(999)
		nav_sb.content_margin_left = 12.0
		nav_sb.content_margin_right = 12.0
		nav_sb.content_margin_top = 6.0
		nav_sb.content_margin_bottom = 6.0
		nav_sb.shadow_color = Color(0.04, 0.08, 0.22, 0.28)
		nav_sb.shadow_size = 14
		nav_sb.shadow_offset = Vector2(0, 5)
		_top_nav_pill.add_theme_stylebox_override("panel", nav_sb)
		top_bar.add_child(_top_nav_pill)
		if right_nav:
			top_bar.move_child(_top_nav_pill, right_nav.get_index())

		var nav_row := HBoxContainer.new()
		nav_row.add_theme_constant_override("separation", 10)
		_top_nav_pill.add_child(nav_row)

		var nav_defs: Array = [
			["home", "Home", "home", "pink", Callable(self, "_on_back_home_pressed")],
			["char", "Characters", "character", "aqua", Callable(self, "_on_characters_pressed")],
			["mode", "Tracks", "flag", "blue", Callable(self, "_on_modes_pressed")],
			["shop", "Shop", "shop", "purple", Callable(self, "_on_shop_pressed")],
			["settings", "Settings", "settings", "navy", Callable(self, "_on_settings_pressed")],
		]
		for entry: Array in nav_defs:
			var key: String = str(entry[0])
			var tip: String = str(entry[1])
			var ic_name: String = str(entry[2])
			var variant: String = str(entry[3])
			var cb: Callable = entry[4]
			var tab_btn := Button.new()
			tab_btn.custom_minimum_size = Vector2(54, 50)
			tab_btn.tooltip_text = tip
			tab_btn.text = ""
			PartyUI.apply_button_variant(tab_btn, variant, 15, 6.0, 6.0, 5)
			var ic := PartyIcon.new()
			ic.icon_name = ic_name
			ic.icon_color = Color.WHITE
			ic.set_anchors_preset(Control.PRESET_CENTER)
			ic.offset_left = -13
			ic.offset_top = -13
			ic.offset_right = 13
			ic.offset_bottom = 13
			tab_btn.add_child(ic)
			tab_btn.pressed.connect(cb)
			nav_row.add_child(tab_btn)
			_top_nav_btns[key] = tab_btn

	if right_nav and not right_nav.has_node("TopCoinPill"):
		var coin_pill := PanelContainer.new()
		coin_pill.name = "TopCoinPill"
		coin_pill.custom_minimum_size = Vector2(128, 50)
		coin_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var cp_sb := StyleBoxFlat.new()
		cp_sb.bg_color = Color(0.09, 0.16, 0.34, 0.90)
		cp_sb.border_color = PartyUI.COL_GOLD
		cp_sb.set_border_width_all(3)
		cp_sb.border_width_bottom = 5
		cp_sb.set_corner_radius_all(999)
		cp_sb.content_margin_left = 12.0
		cp_sb.content_margin_right = 10.0
		cp_sb.content_margin_top = 6.0
		cp_sb.content_margin_bottom = 6.0
		coin_pill.add_theme_stylebox_override("panel", cp_sb)
		right_nav.add_child(coin_pill)
		if _top_settings_btn:
			right_nav.move_child(coin_pill, _top_settings_btn.get_index())

		var cp_row := HBoxContainer.new()
		cp_row.add_theme_constant_override("separation", 8)
		coin_pill.add_child(cp_row)
		var coin_ic := PartyIcon.new()
		coin_ic.icon_name = "coin"
		coin_ic.icon_color = PartyUI.COL_GOLD
		coin_ic.accent_color = PartyUI.COL_YELLOW
		coin_ic.custom_minimum_size = Vector2(24, 24)
		cp_row.add_child(coin_ic)
		_top_coins_label = Label.new()
		_top_coins_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_top_coins_label.text = str(SessionState.total_coins)
		PartyUI.style_outlined_label(_top_coins_label, 18, Color.WHITE, Color(0.05, 0.09, 0.20, 0.92), 4)
		cp_row.add_child(_top_coins_label)
		var plus_btn := Button.new()
		plus_btn.custom_minimum_size = Vector2(30, 30)
		plus_btn.text = "+"
		plus_btn.tooltip_text = "Open Shop"
		PartyUI.apply_button_variant(plus_btn, "green", 999, 4.0, 2.0, 4)
		plus_btn.pressed.connect(_on_shop_pressed)
		cp_row.add_child(plus_btn)

	# 1b. Floating Illustrated FART RAFT Logo above the 3D Penguin/Raft
	if _center_area and not _center_area.has_node("HubLogo"):
		var logo_tex := load("res://assets/ui/fart_raft_logo.png") as Texture2D
		if logo_tex:
			_hub_logo_rect = TextureRect.new()
			_hub_logo_rect.name = "HubLogo"
			_hub_logo_rect.texture = logo_tex
			_hub_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_hub_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_hub_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_hub_logo_rect.anchor_left = 0.5
			_hub_logo_rect.anchor_right = 0.5
			_hub_logo_rect.anchor_top = 0.0
			_hub_logo_rect.anchor_bottom = 0.0
			_hub_logo_rect.offset_left = -155.0
			_hub_logo_rect.offset_right = 155.0
			_hub_logo_rect.offset_top = -6.0
			_hub_logo_rect.offset_bottom = 178.0
			_center_area.add_child(_hub_logo_rect)

	# 2. Make HomePanel transparent & compact on bottom-left (SEASON PASS Card only)
	if _home_panel:
		_home_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var home_scroll := _home_panel.get_node_or_null(^"Scroll") as ScrollContainer
		if home_scroll:
			home_scroll.clip_contents = false
			home_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var loadout_card := _home_panel.get_node_or_null(^"Scroll/VBox/LoadoutCard") as PanelContainer
		if loadout_card:
			var pass_sb := PartyUI.make_arcade_panel_style(Color(0.16, 0.24, 0.56, 0.94), Color.WHITE, 20, 14, 12)
			pass_sb.shadow_size = 8
			pass_sb.shadow_offset = Vector2(0, 4)
			loadout_card.add_theme_stylebox_override("panel", pass_sb)
			var ready_tag := loadout_card.get_node_or_null(^"LoadoutVBox/TopLoadoutRow/ReadyTag") as Label
			if ready_tag:
				ready_tag.text = "SEASON PASS"
				PartyUI.style_outlined_label(ready_tag, 16, Color.WHITE, Color(0.05, 0.12, 0.30, 0.95), 4)
			var top_row_pass := loadout_card.get_node_or_null(^"LoadoutVBox/TopLoadoutRow") as HBoxContainer
			if top_row_pass and not top_row_pass.has_node("PassCrown"):
				var pass_ic := PartyIcon.new()
				pass_ic.name = "PassCrown"
				pass_ic.icon_name = "crown"
				pass_ic.icon_color = PartyUI.COL_GOLD
				pass_ic.custom_minimum_size = Vector2(22, 22)
				top_row_pass.add_child(pass_ic)
				top_row_pass.move_child(pass_ic, 0)
				var r_star := PartyIcon.new()
				r_star.icon_name = "star"
				r_star.icon_color = PartyUI.COL_YELLOW
				r_star.custom_minimum_size = Vector2(18, 18)
				top_row_pass.add_child(r_star)
				var r_trophy := PartyIcon.new()
				r_trophy.icon_name = "trophy"
				r_trophy.icon_color = PartyUI.COL_AQUA
				r_trophy.custom_minimum_size = Vector2(18, 18)
				top_row_pass.add_child(r_trophy)
			if _best_record_pill:
				_best_record_pill.visible = false
			if _selected_summary:
				_selected_summary.visible = false
			if _loadout_chips:
				_loadout_chips.visible = false
			var lv_box := loadout_card.get_node_or_null(^"LoadoutVBox") as VBoxContainer
			if lv_box and not lv_box.has_node("PassProgressRow"):
				var pass_row := VBoxContainer.new()
				pass_row.name = "PassProgressRow"
				pass_row.add_theme_constant_override("separation", 4)
				lv_box.add_child(pass_row)
				_hub_pass_lbl = Label.new()
				_hub_pass_lbl.text = "TIER 1  •  0 / 200 XP"
				_hub_pass_lbl.add_theme_font_size_override("font_size", 11)
				_hub_pass_lbl.add_theme_color_override("font_color", PartyUI.COL_YELLOW)
				pass_row.add_child(_hub_pass_lbl)
				_hub_pass_bar = ProgressBar.new()
				_hub_pass_bar.custom_minimum_size = Vector2(0, 12)
				_hub_pass_bar.show_percentage = false
				_hub_pass_bar.add_theme_stylebox_override("background", PartyUI.make_progress_bg(Color(0.05, 0.09, 0.20, 0.9), Color(0.45, 0.78, 1.0, 0.8)))
				_hub_pass_bar.add_theme_stylebox_override("fill", PartyUI.make_progress_fill(PartyUI.COL_GREEN))
				pass_row.add_child(_hub_pass_bar)

		var home_vbox := _home_panel.get_node_or_null(^"Scroll/VBox") as VBoxContainer
		if home_vbox and not home_vbox.has_node("SquadLobbyPillBtn"):
			_hub_lobby_pill_btn = Button.new()
			_hub_lobby_pill_btn.name = "SquadLobbyPillBtn"
			_hub_lobby_pill_btn.custom_minimum_size = Vector2(0, 42)
			_hub_lobby_pill_btn.text = "SQUAD LOBBY"
			_hub_lobby_pill_btn.add_theme_font_size_override("font_size", 14)
			PartyUI.apply_button_variant(_hub_lobby_pill_btn, "purple", 16, 16.0, 6.0, 5)
			_attach_btn_icon(_hub_lobby_pill_btn, "lobby", Color.WHITE, 18)
			_hub_lobby_pill_btn.pressed.connect(_on_lobby_pressed)
			home_vbox.add_child(_hub_lobby_pill_btn)
			home_vbox.move_child(_hub_lobby_pill_btn, 0)

		for hide_path: NodePath in [
			^"Scroll/VBox/PlayNowBtn",
			^"Scroll/VBox/GridRow1",
			^"Scroll/VBox/GridRow2",
			^"Scroll/VBox/SettingsBtn",
		]:
			var n := _home_panel.get_node_or_null(hide_path) as Control
			if n:
				n.visible = false

	# 3. Right Hub Dock: Challenges Card + Change Track Card + Giant Yellow PLAY! CTA
	if _center_area and not _center_area.has_node("RightHubDock"):
		_right_hub_dock = VBoxContainer.new()
		_right_hub_dock.name = "RightHubDock"
		_right_hub_dock.anchor_left = 1.0
		_right_hub_dock.anchor_top = 1.0
		_right_hub_dock.anchor_right = 1.0
		_right_hub_dock.anchor_bottom = 1.0
		_right_hub_dock.offset_left = -296.0
		_right_hub_dock.offset_top = -384.0
		_right_hub_dock.offset_right = 0.0
		_right_hub_dock.offset_bottom = -4.0
		_right_hub_dock.add_theme_constant_override("separation", 10)
		_center_area.add_child(_right_hub_dock)

		# Challenges Card (Cyan Header Bar + Dark Navy Body)
		var chal_card := PanelContainer.new()
		chal_card.clip_contents = true
		chal_card.add_theme_stylebox_override("panel", PartyUI.make_arcade_panel_style(Color(0.08, 0.14, 0.30, 0.94), Color.WHITE, 20, 0.0, 0.0))
		_right_hub_dock.add_child(chal_card)
		var chal_outer := VBoxContainer.new()
		chal_outer.add_theme_constant_override("separation", 0)
		chal_card.add_child(chal_outer)

		var chal_hdr_box := PanelContainer.new()
		var ch_sb := StyleBoxFlat.new()
		ch_sb.bg_color = Color("#24C2EE")
		ch_sb.content_margin_left = 12.0
		ch_sb.content_margin_right = 12.0
		ch_sb.content_margin_top = 6.0
		ch_sb.content_margin_bottom = 6.0
		chal_hdr_box.add_theme_stylebox_override("panel", ch_sb)
		chal_outer.add_child(chal_hdr_box)

		var chal_hdr := Label.new()
		chal_hdr.text = "CHALLENGES"
		chal_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		PartyUI.style_outlined_label(chal_hdr, 15, Color.WHITE, Color(0.03, 0.14, 0.32, 0.95), 4)
		chal_hdr_box.add_child(chal_hdr)

		var chal_pad := MarginContainer.new()
		chal_pad.add_theme_constant_override("margin_left", 14)
		chal_pad.add_theme_constant_override("margin_right", 14)
		chal_pad.add_theme_constant_override("margin_top", 8)
		chal_pad.add_theme_constant_override("margin_bottom", 12)
		chal_outer.add_child(chal_pad)

		var chal_vbox := VBoxContainer.new()
		chal_vbox.add_theme_constant_override("separation", 6)
		chal_pad.add_child(chal_vbox)

		for idx: int in range(2):
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			chal_vbox.add_child(row)
			var ach_ic := PartyIcon.new()
			ach_ic.icon_name = "trophy" if idx == 0 else "coin"
			ach_ic.icon_color = PartyUI.COL_AQUA if idx == 0 else PartyUI.COL_GOLD
			ach_ic.accent_color = PartyUI.COL_YELLOW
			ach_ic.custom_minimum_size = Vector2(16, 16)
			row.add_child(ach_ic)
			var t_lbl := Label.new()
			t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t_lbl.text = "Win 3 Matches" if idx == 0 else "Collect 50 Coins"
			PartyUI.style_outlined_label(t_lbl, 12, Color.WHITE, Color(0.03, 0.08, 0.20, 0.9), 3)
			row.add_child(t_lbl)
			var p_lbl := Label.new()
			p_lbl.text = "0/3" if idx == 0 else "0/50"
			PartyUI.style_outlined_label(p_lbl, 12, PartyUI.COL_YELLOW, Color(0.03, 0.08, 0.20, 0.9), 3)
			row.add_child(p_lbl)
			var bar := ProgressBar.new()
			bar.custom_minimum_size = Vector2(0, 9)
			bar.show_percentage = false
			bar.add_theme_stylebox_override("background", PartyUI.make_progress_bg(Color(0.05, 0.08, 0.18, 0.9), Color(0.32, 0.56, 0.88, 0.8)))
			bar.add_theme_stylebox_override("fill", PartyUI.make_progress_fill(PartyUI.COL_YELLOW if idx == 1 else PartyUI.COL_AQUA))
			chal_vbox.add_child(bar)
			if idx == 0:
				_hub_challenge_1_lbl = p_lbl
				_hub_challenge_1_bar = bar
			else:
				_hub_challenge_2_lbl = p_lbl
				_hub_challenge_2_bar = bar

		# Change Track Preview Card Button (Bright Crystal-Clear Track Preview + Bottom Banner)
		var track_btn := Button.new()
		track_btn.custom_minimum_size = Vector2(0, 126)
		track_btn.clip_contents = true
		track_btn.text = ""
		var trk_norm := PartyUI.make_button_style(Color(0.10, 0.18, 0.38, 1.0), Color.WHITE, 20, 0.0, 0.0, 6)
		trk_norm.set_border_width_all(3)
		trk_norm.border_width_bottom = 6
		var trk_hov := PartyUI.make_button_style(Color(0.14, 0.24, 0.48, 1.0), PartyUI.COL_AQUA, 20, 0.0, 0.0, 6)
		trk_hov.set_border_width_all(3)
		trk_hov.border_width_bottom = 6
		track_btn.add_theme_stylebox_override("normal", trk_norm)
		track_btn.add_theme_stylebox_override("hover", trk_hov)
		track_btn.add_theme_stylebox_override("pressed", trk_norm)
		track_btn.add_theme_stylebox_override("focus", trk_hov)
		track_btn.pressed.connect(_on_modes_pressed)
		_right_hub_dock.add_child(track_btn)

		_hub_track_thumb = TextureRect.new()
		_hub_track_thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
		_hub_track_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_hub_track_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_hub_track_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track_btn.add_child(_hub_track_thumb)

		var track_bot_bar := PanelContainer.new()
		track_bot_bar.anchor_left = 0.0
		track_bot_bar.anchor_top = 1.0
		track_bot_bar.anchor_right = 1.0
		track_bot_bar.anchor_bottom = 1.0
		track_bot_bar.offset_top = -46.0
		track_bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tbb_sb := StyleBoxFlat.new()
		tbb_sb.bg_color = Color(0.06, 0.12, 0.28, 0.84)
		tbb_sb.content_margin_left = 10.0
		tbb_sb.content_margin_right = 10.0
		tbb_sb.content_margin_top = 4.0
		tbb_sb.content_margin_bottom = 6.0
		track_bot_bar.add_theme_stylebox_override("panel", tbb_sb)
		track_btn.add_child(track_bot_bar)

		var trk_vbox := VBoxContainer.new()
		trk_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		trk_vbox.add_theme_constant_override("separation", 1)
		trk_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track_bot_bar.add_child(trk_vbox)

		var chg_row := HBoxContainer.new()
		chg_row.alignment = BoxContainer.ALIGNMENT_CENTER
		chg_row.add_theme_constant_override("separation", 5)
		chg_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trk_vbox.add_child(chg_row)

		var chg_ic := PartyIcon.new()
		chg_ic.icon_name = "flag"
		chg_ic.icon_color = PartyUI.COL_AQUA
		chg_ic.custom_minimum_size = Vector2(14, 14)
		chg_row.add_child(chg_ic)

		var chg_lbl := Label.new()
		chg_lbl.text = "CHANGE TRACK"
		PartyUI.style_outlined_label(chg_lbl, 14, Color.WHITE, Color(0.04, 0.08, 0.22, 0.95), 4)
		chg_row.add_child(chg_lbl)

		_hub_track_name_lbl = Label.new()
		_hub_track_name_lbl.text = "Tropical Waterfall"
		_hub_track_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hub_track_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		PartyUI.style_outlined_label(_hub_track_name_lbl, 11, PartyUI.COL_YELLOW, Color(0.04, 0.08, 0.22, 0.95), 3)
		trk_vbox.add_child(_hub_track_name_lbl)

		# Giant Yellow PLAY! CTA Button
		_hub_play_btn = Button.new()
		_hub_play_btn.custom_minimum_size = Vector2(0, 82)
		_hub_play_btn.text = "PLAY!"
		_hub_play_btn.add_theme_font_size_override("font_size", 34)
		PartyUI.apply_button_variant(_hub_play_btn, "yellow_cta", 24, 20.0, 12.0, 8)
		_hub_play_btn.pressed.connect(_on_play_now_pressed)
		_right_hub_dock.add_child(_hub_play_btn)

	# 4. Purple Ribbon Settings Modal Styling
	if _settings_panel:
		_settings_panel.add_theme_stylebox_override("panel", PartyUI.make_arcade_panel_style(PartyUI.COL_PURPLE_CARD, PartyUI.COL_PURPLE_DARK, 28, 22, 20))
		var s_title := _settings_panel.get_node_or_null(^"VBox/Header/TitleCol/Title") as Label
		if s_title:
			s_title.add_theme_stylebox_override("normal", PartyUI.make_ribbon_style(PartyUI.COL_BLUE, Color("#087CB5"), 16))
			PartyUI.style_outlined_label(s_title, 20, Color.WHITE, Color(0.04, 0.16, 0.38, 0.9), 4)
		var s_sub := _settings_panel.get_node_or_null(^"VBox/Header/TitleCol/Subtitle") as Label
		if s_sub:
			s_sub.add_theme_color_override("font_color", Color(0.88, 0.85, 1.0, 0.95))
		var s_back := _settings_panel.get_node_or_null(^"VBox/Header/BackBtn") as Button
		if s_back:
			s_back.text = "SAVE"
			PartyUI.apply_button_variant(s_back, "green", 16, 16.0, 8.0, 5)
		for sec_path: NodePath in [
			^"VBox/SettingsScroll/SettingsBody/AudioSection",
			^"VBox/SettingsScroll/SettingsBody/GameplaySection",
			^"VBox/SettingsScroll/SettingsBody/GraphicsSection",
		]:
			var sec := _settings_panel.get_node_or_null(sec_path) as PanelContainer
			if sec:
				sec.add_theme_stylebox_override("panel", PartyUI.make_card_style(Color(0.28, 0.17, 0.66, 0.88), Color(0.56, 0.44, 0.98, 0.85), 18, 2, 14.0, 12.0, 10))
		for hdr_path: NodePath in [
			^"VBox/SettingsScroll/SettingsBody/AudioSection/AudioVBox/AudioHeader",
			^"VBox/SettingsScroll/SettingsBody/GameplaySection/GameplayVBox/GameplayHeader",
			^"VBox/SettingsScroll/SettingsBody/GraphicsSection/GraphicsVBox/GfxHeaderRow/GfxHeader",
		]:
			var hdr := _settings_panel.get_node_or_null(hdr_path) as Label
			if hdr:
				hdr.add_theme_color_override("font_color", PartyUI.COL_YELLOW)

	# 5. Track Selection Dark Arcade Styling (ModePanel)
	if _mode_panel:
		_mode_panel.clip_contents = true
		_mode_panel.add_theme_stylebox_override("panel", PartyUI.make_arcade_panel_style(Color(0.05, 0.11, 0.24, 0.96), PartyUI.COL_AQUA, 26, 20, 16))
		var m_title := _mode_panel.get_node_or_null(^"VBox/Header/Title") as Label
		if m_title:
			m_title.text = "TRACK SELECTION"
			PartyUI.style_outlined_label(m_title, 24, Color.WHITE, Color(0.03, 0.08, 0.22, 0.95), 5)
		if _adventure_summary_pill:
			_adventure_summary_pill.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0, 1.0))
		for mh_path: NodePath in [
			^"VBox/ContentScroll/AdventureColumns/LeftCol/ModeHeaderRow/ModeHeader",
			^"VBox/ContentScroll/AdventureColumns/LeftCol/DiffHeaderRow/DiffHeader",
			^"VBox/ContentScroll/AdventureColumns/RightCol/TrackHeaderRow/TrackHeader",
		]:
			var mh := _mode_panel.get_node_or_null(mh_path) as Label
			if mh:
				mh.add_theme_color_override("font_color", PartyUI.COL_YELLOW)
		if _diff_effect_pill:
			_diff_effect_pill.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0, 1.0))


func _update_top_nav_highlight(active_panel: Control) -> void:
	if _top_nav_btns.is_empty():
		return
	var active_key: String = "home"
	if active_panel == _char_panel:
		active_key = "char"
	elif active_panel == _mode_panel:
		active_key = "mode"
	elif active_panel == _shop_panel:
		active_key = "shop"
	elif active_panel == _settings_panel:
		active_key = "settings"
	for k: String in _top_nav_btns:
		var btn := _top_nav_btns[k] as Button
		if btn:
			var is_act: bool = (k == active_key)
			btn.modulate = Color(1.12, 1.12, 1.12, 1.0) if is_act else Color(0.84, 0.88, 0.96, 0.85)
			btn.pivot_offset = btn.size * 0.5
			var tw := btn.create_tween()
			tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(btn, "scale", Vector2(1.10, 1.10) if is_act else Vector2.ONE, 0.16)


func _refresh_hub_track_preview() -> void:
	if _all_tracks.is_empty():
		return
	var idx: int = clampi(SessionState.selected_track_index, 0, _all_tracks.size() - 1)
	var t: TrackDefinition = _all_tracks[idx]
	if _hub_track_name_lbl:
		_hub_track_name_lbl.text = t.track_name
	if _hub_track_thumb:
		var tex: Texture2D = PreviewThumbnailBaker.get_cached("track:" + t.track_id)
		if tex:
			_hub_track_thumb.texture = tex
