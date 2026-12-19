extends Control
## Tropical Multiplayer Party Lobby: Host room, Join by room code/IP, 4 player slots, Ready up, Pick character, seat & track.

const CHAR_LIST: Array = [
	["shiba", "Shiba"], ["monkey", "Monkey"], ["penguin", "Penguin"], ["frog", "Frog"],
	["pig", "Pig"], ["cat", "Cat"], ["panda", "Panda"], ["red_panda", "Red Panda"],
]

const COLOR_LIST: Array = [
	["toxic_green", "Green", Color("#39D98A")],
	["bubblegum_pink", "Pink", Color("#FF4D8D")],
	["sunny_gold", "Gold", Color("#FFD166")],
	["ocean_cyan", "Cyan", Color("#19B5FE")],
]

const SEAT_LABELS: PackedStringArray = [
	"Seat 1 – Back",
	"Seat 2 – Front",
	"Seat 3 – Left",
	"Seat 4 – Right",
]

@onready var _status_dot: Panel = $SafeMargin/RootVBox/TopBar/StatusPill/StatusRow/StatusDot
@onready var _status_label: Label = $SafeMargin/RootVBox/TopBar/StatusPill/StatusRow/StatusLabel
@onready var _lan_pill: PanelContainer = $SafeMargin/RootVBox/TopBar/LanPill
@onready var _lan_ip_label: Label = $SafeMargin/RootVBox/TopBar/LanPill/LanIpLabel
@onready var _room_code_label: Label = $SafeMargin/RootVBox/TopBar/RoomCodePill/RoomRow/RoomCodeLabel
@onready var _copy_btn: Button = $SafeMargin/RootVBox/TopBar/RoomCodePill/RoomRow/CopyBtn
@onready var _back_btn: Button = $SafeMargin/RootVBox/BottomBar/BackBtn
@onready var _main_columns: GridContainer = $SafeMargin/RootVBox/BodyScroll/MainColumns

@onready var _host_btn: Button = $SafeMargin/RootVBox/BodyScroll/MainColumns/LeftCard/VBox/ConnectRow/HostBtn
@onready var _join_input: LineEdit = $SafeMargin/RootVBox/BodyScroll/MainColumns/LeftCard/VBox/ConnectRow/JoinInput
@onready var _join_btn: Button = $SafeMargin/RootVBox/BodyScroll/MainColumns/LeftCard/VBox/ConnectRow/JoinBtn
@onready var _prev_track_btn: Button = $SafeMargin/RootVBox/BodyScroll/MainColumns/LeftCard/VBox/TrackRow/PrevTrackBtn
@onready var _next_track_btn: Button = $SafeMargin/RootVBox/BodyScroll/MainColumns/LeftCard/VBox/TrackRow/NextTrackBtn
@onready var _track_label: Label = $SafeMargin/RootVBox/BodyScroll/MainColumns/LeftCard/VBox/TrackRow/TrackBox/TrackLabel
@onready var _pick_container: VBoxContainer = $SafeMargin/RootVBox/BodyScroll/MainColumns/LeftCard/VBox/PickRow

@onready var _slots_grid: GridContainer = $SafeMargin/RootVBox/BodyScroll/MainColumns/RightCard/VBox/SlotsGrid
@onready var _crew_count_pill: Label = $SafeMargin/RootVBox/BodyScroll/MainColumns/RightCard/VBox/CrewHeaderRow/CrewCountPill
@onready var _ready_btn: Button = $SafeMargin/RootVBox/BottomBar/ReadyBtn
@onready var _start_btn: Button = $SafeMargin/RootVBox/BottomBar/StartBtn
@onready var _seat_buttons: Array[Button] = [
	$SafeMargin/RootVBox/BodyScroll/MainColumns/RightCard/VBox/SeatMap/SeatGrid/Seat0Btn,
	$SafeMargin/RootVBox/BodyScroll/MainColumns/RightCard/VBox/SeatMap/SeatGrid/Seat1Btn,
	$SafeMargin/RootVBox/BodyScroll/MainColumns/RightCard/VBox/SeatMap/SeatGrid/MidRow/Seat2Btn,
	$SafeMargin/RootVBox/BodyScroll/MainColumns/RightCard/VBox/SeatMap/SeatGrid/MidRow/Seat3Btn,
]

var _net: Node
var _local_ready: bool = false
var _tracks: Array[TrackDefinition] = []
var _char_buttons: Dictionary = {}
var _color_buttons: Dictionary = {}


func _ready() -> void:
	_tracks = TrackCatalog.build_all()
	_style_static_controls()
	_build_pick_options()
	_net = get_node_or_null("/root/NetworkManager")
	if _net:
		_net.lobby_updated.connect(_refresh_lobby)
		_net.connection_succeeded.connect(_on_connected)
		_net.connection_failed.connect(_on_conn_failed)
		_net.match_started.connect(_on_match_started)
	_refresh_track_label()
	_refresh_pick_highlights()
	_refresh_ready_button(false)
	_refresh_lobby()
	PartyUI.wire_button_juice(self)
	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized.call_deferred()
	_ensure_thumbnails_baked()


func _ensure_thumbnails_baked() -> void:
	if PreviewThumbnailBaker.has_cached("char:shiba"):
		return
	var scenes: Dictionary = {
		"shiba": "res://scenes/characters/ShibaCharacter.tscn",
		"monkey": "res://scenes/characters/MonkeyCharacter.tscn",
		"penguin": "res://scenes/characters/PenguinCharacter.tscn",
		"frog": "res://scenes/characters/FrogCharacter.tscn",
		"pig": "res://scenes/characters/PigCharacter.tscn",
		"cat": "res://scenes/characters/CatCharacter.tscn",
		"panda": "res://scenes/characters/PandaCharacter.tscn",
		"red_panda": "res://scenes/characters/RedPandaCharacter.tscn",
	}
	var baker := PreviewThumbnailBaker.new()
	add_child(baker)
	await baker.bake_all_async(scenes, {})
	baker.queue_free()
	for cid: String in _char_buttons:
		var btn: Button = _char_buttons[cid] as Button
		var tex: Texture2D = PreviewThumbnailBaker.get_cached("char:" + cid)
		if btn and tex:
			btn.icon = tex
			btn.expand_icon = true
	_refresh_lobby()


func _style_static_controls() -> void:
	PartyUI.apply_button_variant(_back_btn, "coral", 18, 18.0, 10.0, 5)
	if _back_btn:
		_back_btn.text = "LEAVE"
		for st: String in ["normal", "hover", "pressed", "focus"]:
			var sb := _back_btn.get_theme_stylebox(st)
			if sb:
				var dup := sb.duplicate() as StyleBox
				dup.content_margin_left = 34.0
				_back_btn.add_theme_stylebox_override(st, dup)
		_add_icon(_back_btn, "back", Color.WHITE, 16)

	var bottom_bar := get_node_or_null(^"SafeMargin/RootVBox/BottomBar") as HBoxContainer
	if bottom_bar and not bottom_bar.has_node("SquadBanner"):
		var banner := PanelContainer.new()
		banner.name = "SquadBanner"
		banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		banner.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		banner.add_theme_stylebox_override("panel", PartyUI.make_ribbon_style(PartyUI.COL_BLUE, Color("#087CB5"), 18))
		var b_lbl := Label.new()
		b_lbl.text = "TEAM UP WITH FRIENDS"
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		PartyUI.style_outlined_label(b_lbl, 17, Color.WHITE, Color(0.03, 0.14, 0.34, 0.90), 4)
		banner.add_child(b_lbl)
		bottom_bar.add_child(banner)
		bottom_bar.move_child(banner, 0)

	var right_card := get_node_or_null(^"SafeMargin/RootVBox/BodyScroll/MainColumns/RightCard") as PanelContainer
	if right_card:
		right_card.add_theme_stylebox_override("panel", PartyUI.make_arcade_panel_style(Color(0.08, 0.16, 0.34, 0.94), PartyUI.COL_AQUA, 24, 16, 14))
		var crew_title := right_card.get_node_or_null(^"VBox/CrewHeaderRow/Title") as Label
		if crew_title:
			PartyUI.style_outlined_label(crew_title, 18, Color.WHITE, Color(0.03, 0.08, 0.22, 0.9), 4)

	if _copy_btn:
		PartyUI.apply_button_variant(_copy_btn, "yellow", 999, 6.0, 4.0, 3)
		var ic := PartyIcon.new()
		ic.icon_name = "copy"
		ic.icon_color = PartyUI.COL_TEXT
		ic.set_anchors_preset(Control.PRESET_CENTER)
		ic.offset_left = -8
		ic.offset_top = -8
		ic.offset_right = 8
		ic.offset_bottom = 8
		_copy_btn.add_child(ic)

	PartyUI.apply_button_variant(_host_btn, "green", 16, 14.0, 8.0, 4)
	PartyUI.apply_button_variant(_join_btn, "blue", 16, 14.0, 8.0, 4)
	PartyUI.apply_button_variant(_prev_track_btn, "ghost", 14, 10.0, 6.0, 3)
	PartyUI.apply_button_variant(_next_track_btn, "ghost", 14, 10.0, 6.0, 3)
	PartyUI.apply_button_variant(_ready_btn, "green", 18, 18.0, 10.0, 6)
	PartyUI.apply_button_variant(_start_btn, "yellow_cta", 18, 18.0, 10.0, 6)
	_set_status_indicator(Color("#93A3BF"), "Ready to host or join a party room!")


func _set_status_indicator(dot_col: Color, msg: String) -> void:
	if _status_label:
		_status_label.text = msg
	if _status_dot:
		var d_sb := StyleBoxFlat.new()
		d_sb.bg_color = dot_col
		d_sb.set_corner_radius_all(999)
		_status_dot.add_theme_stylebox_override("panel", d_sb)


func _add_icon(btn: Button, icon_id: String, col: Color, px: int) -> void:
	if not btn or btn.has_node("LobbyBtnIcon"):
		return
	var ic := PartyIcon.new()
	ic.name = "LobbyBtnIcon"
	ic.icon_name = icon_id
	ic.icon_color = col
	ic.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	ic.offset_left = 14
	ic.offset_right = 14 + px
	ic.offset_top = -px * 0.5
	ic.offset_bottom = px * 0.5
	btn.add_child(ic)


func _animate_pop(ctrl: Control) -> void:
	if not ctrl or not is_inside_tree():
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2(1.04, 1.04), 0.11)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.16)


func _on_viewport_resized() -> void:
	var vp_w: float = get_viewport_rect().size.x
	if _main_columns:
		_main_columns.columns = 1 if vp_w < 820.0 else 2
	if _slots_grid:
		_slots_grid.columns = 1 if vp_w < 560.0 else 2


func _refresh_lobby() -> void:
	if not _slots_grid:
		return
	for c: Node in _slots_grid.get_children():
		c.queue_free()

	var can_pick_track: bool = not _net or not _net.is_multiplayer_active or _net.is_host
	if _prev_track_btn:
		_prev_track_btn.disabled = not can_pick_track or _tracks.size() <= 1
	if _next_track_btn:
		_next_track_btn.disabled = not can_pick_track or _tracks.size() <= 1

	var is_active: bool = _net != null and _net.is_multiplayer_active
	var is_hosting: bool = is_active and _net.is_host

	if not is_active:
		_set_status_indicator(Color("#93A3BF"), "Host a game or enter a Room Code / LAN IP to join.")
		_room_code_label.text = "Room Code: ---"
		if _lan_pill:
			_lan_pill.visible = false
		if _copy_btn:
			_copy_btn.visible = false
		_ready_btn.disabled = true
		_start_btn.disabled = true
		if _crew_count_pill:
			_crew_count_pill.text = "0 / 4 Players"
		_refresh_seat_highlights(0, {})
		for slot_i: int in range(4):
			_slots_grid.add_child(_build_empty_slot_card(slot_i, false))
		return

	if is_hosting:
		_set_status_indicator(PartyUI.COL_GREEN, "Hosting Party Room (%d / 4 connected)" % _net.peers.size())
		_room_code_label.text = "CODE: %s" % _net.get_local_room_code()
		if _lan_pill and _lan_ip_label:
			_lan_pill.visible = true
			_lan_ip_label.text = "LAN IP: %s" % _net.get_local_ip()
		if _copy_btn:
			_copy_btn.visible = true
	else:
		_set_status_indicator(PartyUI.COL_BLUE, "Connected to Party Host (%d / 4 players)" % _net.peers.size())
		_room_code_label.text = "Joined Room"
		if _lan_pill:
			_lan_pill.visible = false
		if _copy_btn:
			_copy_btn.visible = false

	_ready_btn.disabled = false
	_start_btn.disabled = not is_hosting

	var local_pid: int = multiplayer.get_unique_id() if multiplayer.multiplayer_peer else 1
	var local_seat: int = 0
	var seat_owners: Dictionary = {}
	var slot_entries: Array = [null, null, null, null]
	var ready_count: int = 0

	# Map real connected peers cleanly into the 4 visible slots by seat_index (or first free slot)
	var overflow: Array = []
	for pid: Variant in _net.peers:
		var info: Dictionary = _net.peers[pid]
		var seat_idx: int = clampi(int(info.get("seat_index", 0)), 0, 3)
		var is_you: bool = int(pid) == local_pid
		if is_you:
			local_seat = seat_idx
		if bool(info.get("ready", false)):
			ready_count += 1
		seat_owners[seat_idx] = "YOU" if is_you else ("P%s" % str(pid))
		var payload := {"pid": pid, "info": info, "is_you": is_you}
		if slot_entries[seat_idx] == null:
			slot_entries[seat_idx] = payload
		else:
			overflow.append(payload)

	for extra: Dictionary in overflow:
		for s_i: int in range(4):
			if slot_entries[s_i] == null:
				slot_entries[s_i] = extra
				break

	if _crew_count_pill:
		_crew_count_pill.text = "%d / 4 Connected  •  %d Ready" % [_net.peers.size(), ready_count]

	for slot_i: int in range(4):
		var item: Variant = slot_entries[slot_i]
		if item is Dictionary:
			_slots_grid.add_child(_build_occupied_slot_card(slot_i, item["pid"], item["info"], bool(item["is_you"])))
		else:
			_slots_grid.add_child(_build_empty_slot_card(slot_i, is_hosting))

	_refresh_seat_highlights(local_seat, seat_owners)


func _build_occupied_slot_card(slot_idx: int, pid: Variant, info: Dictionary, is_you: bool) -> PanelContainer:
	var is_ready: bool = bool(info.get("ready", false))
	var char_id: String = str(info.get("character_id", "penguin"))
	var color_id: String = str(info.get("fart_color_id", "toxic_green"))
	var seat_idx: int = clampi(int(info.get("seat_index", slot_idx)), 0, 3)
	var fart_col: Color = SessionState.FART_COLOR_PRESETS.get(color_id, PartyUI.COL_GREEN)

	var border_col: Color = PartyUI.COL_GREEN if is_ready else (PartyUI.COL_AQUA if is_you else Color(0.32, 0.45, 0.72, 0.9))
	var bg_col: Color = Color(0.10, 0.24, 0.42, 0.95) if is_ready else Color(0.12, 0.20, 0.38, 0.92)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(205, 132)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", PartyUI.make_arcade_panel_style(bg_col, border_col, 20, 10.0, 10.0))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	# Floating Overhead Nameplate + READY! Pill
	var plate := PanelContainer.new()
	var pl_sb := StyleBoxFlat.new()
	pl_sb.bg_color = Color("#1B2D54")
	pl_sb.border_color = PartyUI.COL_AQUA if is_you else Color(1, 1, 1, 0.35)
	pl_sb.set_border_width_all(2)
	pl_sb.set_corner_radius_all(999)
	pl_sb.content_margin_left = 10.0
	pl_sb.content_margin_right = 8.0
	pl_sb.content_margin_top = 3.0
	pl_sb.content_margin_bottom = 3.0
	plate.add_theme_stylebox_override("panel", pl_sb)
	vbox.add_child(plate)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	plate.add_child(top_row)

	var char_name: String = char_id.replace("_", " ").capitalize()
	var name_lbl := Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.text = ("%s (YOU)" % char_name) if is_you else ("P%s • %s" % [str(pid), char_name])
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	PartyUI.style_outlined_label(name_lbl, 12, Color.WHITE, Color(0.03, 0.08, 0.2, 0.9), 3)
	top_row.add_child(name_lbl)

	var ready_pill := Label.new()
	ready_pill.text = "✓ READY!" if is_ready else "WAITING"
	ready_pill.add_theme_font_size_override("font_size", 10)
	ready_pill.add_theme_color_override("font_color", Color("#FFFFFF") if is_ready else Color("#5C3D00"))
	var rp_sb := StyleBoxFlat.new()
	rp_sb.bg_color = PartyUI.COL_GREEN if is_ready else PartyUI.COL_YELLOW
	rp_sb.set_corner_radius_all(999)
	rp_sb.content_margin_left = 8.0
	rp_sb.content_margin_right = 8.0
	rp_sb.content_margin_top = 2.0
	rp_sb.content_margin_bottom = 2.0
	ready_pill.add_theme_stylebox_override("normal", rp_sb)
	top_row.add_child(ready_pill)

	# Mid Row: Character standing on pink/cyan pedestal + Seat/Color info
	var hbox := HBoxContainer.new()
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 10)
	vbox.add_child(hbox)

	var ped_col := VBoxContainer.new()
	ped_col.add_theme_constant_override("separation", 0)
	hbox.add_child(ped_col)

	var avatar_box := PanelContainer.new()
	avatar_box.custom_minimum_size = Vector2(58, 56)
	var av_sb := StyleBoxFlat.new()
	av_sb.bg_color = Color(fart_col.r, fart_col.g, fart_col.b, 0.20)
	av_sb.border_color = border_col
	av_sb.set_border_width_all(2)
	av_sb.set_corner_radius_all(14)
	avatar_box.add_theme_stylebox_override("panel", av_sb)
	ped_col.add_child(avatar_box)

	var thumb: Texture2D = PreviewThumbnailBaker.get_cached("char:" + char_id)
	if thumb:
		var trect := TextureRect.new()
		trect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		trect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		trect.texture = thumb
		avatar_box.add_child(trect)
	else:
		var cc := CenterContainer.new()
		avatar_box.add_child(cc)
		var ic := PartyIcon.new()
		ic.icon_name = "character"
		ic.icon_color = PartyUI.COL_AQUA if is_you else PartyUI.COL_YELLOW
		ic.custom_minimum_size = Vector2(26, 26)
		cc.add_child(ic)

	# Pink/Cyan Pedestal Bar
	var pedestal := Panel.new()
	pedestal.custom_minimum_size = Vector2(58, 10)
	var ped_sb := StyleBoxFlat.new()
	ped_sb.bg_color = Color("#FF47A3") if is_you else PartyUI.COL_AQUA
	ped_sb.border_color = Color("#00D4FF") if is_you else Color("#FF47A3")
	ped_sb.border_width_bottom = 3
	ped_sb.set_corner_radius_all(999)
	pedestal.add_theme_stylebox_override("panel", ped_sb)
	ped_col.add_child(pedestal)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 5)
	hbox.add_child(col)

	var seat_lbl := Label.new()
	seat_lbl.text = SEAT_LABELS[seat_idx]
	seat_lbl.add_theme_font_size_override("font_size", 11)
	seat_lbl.add_theme_color_override("font_color", Color(0.84, 0.93, 1.0, 1.0))
	col.add_child(seat_lbl)

	var color_pill := PanelContainer.new()
	color_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var cp_sb := StyleBoxFlat.new()
	cp_sb.bg_color = Color(fart_col.r, fart_col.g, fart_col.b, 0.25)
	cp_sb.set_corner_radius_all(999)
	cp_sb.content_margin_left = 8.0
	cp_sb.content_margin_right = 8.0
	cp_sb.content_margin_top = 3.0
	cp_sb.content_margin_bottom = 3.0
	color_pill.add_theme_stylebox_override("panel", cp_sb)
	col.add_child(color_pill)

	var cp_row := HBoxContainer.new()
	cp_row.add_theme_constant_override("separation", 5)
	color_pill.add_child(cp_row)

	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(9, 9)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var d_sb := StyleBoxFlat.new()
	d_sb.bg_color = fart_col
	d_sb.set_corner_radius_all(999)
	dot.add_theme_stylebox_override("panel", d_sb)
	cp_row.add_child(dot)

	var cname_lbl := Label.new()
	cname_lbl.text = color_id.capitalize().replace("_", " ").split(" ")[-1]
	cname_lbl.add_theme_font_size_override("font_size", 10)
	cname_lbl.add_theme_color_override("font_color", Color.WHITE)
	cp_row.add_child(cname_lbl)

	return card


func _build_empty_slot_card(slot_idx: int, is_hosting: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(210, 108)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#F7FAFF")
	sb.border_color = Color("#DCE6F5")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	card.add_child(hbox)

	var avatar_box := PanelContainer.new()
	avatar_box.custom_minimum_size = Vector2(58, 58)
	avatar_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var av_sb := StyleBoxFlat.new()
	av_sb.bg_color = Color("#ECF2FC")
	av_sb.set_corner_radius_all(16)
	avatar_box.add_theme_stylebox_override("panel", av_sb)
	hbox.add_child(avatar_box)

	var cc := CenterContainer.new()
	avatar_box.add_child(cc)
	var ic := PartyIcon.new()
	ic.icon_name = "lobby"
	ic.icon_color = Color("#9BAAD0")
	ic.custom_minimum_size = Vector2(26, 26)
	cc.add_child(ic)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 3)
	hbox.add_child(col)

	var t_lbl := Label.new()
	t_lbl.text = "SLOT %d • OPEN" % (slot_idx + 1)
	t_lbl.add_theme_font_size_override("font_size", 13)
	t_lbl.add_theme_color_override("font_color", Color("#7384A4"))
	col.add_child(t_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Share Room Code to invite!" if is_hosting else ("Tap Host / Join to play" if slot_idx == 0 else "Waiting for crewmate...")
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.add_theme_color_override("font_color", Color("#94A4C2"))
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sub_lbl)

	return card


func _refresh_track_label() -> void:
	if not _track_label:
		return
	if _tracks.is_empty():
		_track_label.text = "Track 1"
		return
	var idx: int = clampi(SessionState.selected_track_index, 0, _tracks.size() - 1)
	SessionState.selected_track_index = idx
	_track_label.text = "Track %d/%d: %s" % [idx + 1, _tracks.size(), _tracks[idx].track_name]


func _on_copy_code_pressed() -> void:
	if _net and _net.is_multiplayer_active and _net.is_host:
		DisplayServer.clipboard_set(_net.get_local_room_code())
		_set_status_indicator(PartyUI.COL_GREEN, "Copied Room Code %s!" % _net.get_local_room_code())
		_animate_pop(_copy_btn)


func _on_prev_track_pressed() -> void:
	if _tracks.is_empty():
		return
	SessionState.selected_track_index = posmod(SessionState.selected_track_index - 1, _tracks.size())
	SessionState.save_data()
	_refresh_track_label()


func _on_next_track_pressed() -> void:
	if _tracks.is_empty():
		return
	SessionState.selected_track_index = (SessionState.selected_track_index + 1) % _tracks.size()
	SessionState.save_data()
	_refresh_track_label()


func _on_host_pressed() -> void:
	if _net:
		_net.host_game()


func _on_join_pressed() -> void:
	if not _net:
		return
	var code: String = _join_input.text.strip_edges()
	if code.is_empty():
		code = "127.0.0.1"
	_set_status_indicator(PartyUI.COL_YELLOW, "Connecting to %s..." % code)
	_net.join_by_code(code)


func _refresh_ready_button(animate: bool = false) -> void:
	if not _ready_btn:
		return
	_ready_btn.text = "UNREADY" if _local_ready else "READY UP!"
	PartyUI.apply_button_variant(_ready_btn, "yellow_cta" if _local_ready else "green", 18, 18.0, 10.0, 6)
	if animate:
		_animate_pop(_ready_btn)


func _on_ready_pressed() -> void:
	_local_ready = not _local_ready
	_refresh_ready_button(true)
	if _net:
		_net.set_local_ready(_local_ready)


func _on_start_pressed() -> void:
	if _net and _net.is_host:
		_net.request_start_match(SessionState.selected_track_index, SessionState.selected_mode_id)


func _on_select_char(char_id: String) -> void:
	SessionState.select_character(char_id)
	_refresh_pick_highlights()
	if _char_buttons.has(char_id):
		_animate_pop(_char_buttons[char_id] as Control)
	if _net and _net.is_multiplayer_active:
		_net.set_local_ready(_local_ready)


func _on_select_color(color_id: String) -> void:
	SessionState.selected_fart_color_id = color_id
	SessionState.save_data()
	_refresh_pick_highlights()
	if _color_buttons.has(color_id):
		_animate_pop(_color_buttons[color_id] as Control)
	if _net and _net.is_multiplayer_active:
		_net.set_local_ready(_local_ready)


func _build_pick_options() -> void:
	if not _pick_container:
		return
	for c: Node in _pick_container.get_children():
		c.queue_free()

	var char_grid := GridContainer.new()
	char_grid.columns = 4
	char_grid.add_theme_constant_override("h_separation", 8)
	char_grid.add_theme_constant_override("v_separation", 8)
	_pick_container.add_child(char_grid)

	for entry: Array in CHAR_LIST:
		var cid: String = str(entry[0])
		var cname: String = str(entry[1])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 44)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = cname
		btn.add_theme_font_size_override("font_size", 13)
		var thumb: Texture2D = PreviewThumbnailBaker.get_cached("char:" + cid)
		if thumb:
			btn.icon = thumb
			btn.expand_icon = true
		btn.pressed.connect(_on_select_char.bind(cid))
		char_grid.add_child(btn)
		_char_buttons[cid] = btn

	var color_row := HBoxContainer.new()
	color_row.add_theme_constant_override("separation", 8)
	_pick_container.add_child(color_row)

	for entry: Array in COLOR_LIST:
		var cid: String = str(entry[0])
		var cname: String = str(entry[1])
		var col: Color = entry[2]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 40)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = cname
		btn.add_theme_font_size_override("font_size", 13)
		var sw := Panel.new()
		sw.custom_minimum_size = Vector2(12, 12)
		sw.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		sw.offset_left = 10
		sw.offset_right = 22
		sw.offset_top = -6
		sw.offset_bottom = 6
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sw_sb := StyleBoxFlat.new()
		sw_sb.bg_color = col
		sw_sb.border_color = Color("#FFFFFF")
		sw_sb.set_border_width_all(2)
		sw_sb.set_corner_radius_all(999)
		sw.add_theme_stylebox_override("panel", sw_sb)
		btn.add_child(sw)
		btn.pressed.connect(_on_select_color.bind(cid))
		color_row.add_child(btn)
		_color_buttons[cid] = btn


func _refresh_pick_highlights() -> void:
	for k: Variant in _char_buttons:
		var b := _char_buttons[k] as Button
		PartyUI.set_chip_selected(b, str(k) == SessionState.selected_character_id, "orange")
	var col_variants := {"toxic_green": "green", "bubblegum_pink": "coral", "sunny_gold": "yellow", "ocean_cyan": "blue"}
	for k: Variant in _color_buttons:
		var b := _color_buttons[k] as Button
		var key := str(k)
		PartyUI.set_chip_selected(b, key == SessionState.selected_fart_color_id, col_variants.get(key, "green"))


func _refresh_seat_highlights(active_seat: int, seat_owners: Dictionary) -> void:
	for i: int in range(_seat_buttons.size()):
		var btn: Button = _seat_buttons[i]
		if not btn:
			continue
		var owner_tag: String = str(seat_owners.get(i, ""))
		btn.text = SEAT_LABELS[i] if owner_tag.is_empty() else ("%s (%s)" % [SEAT_LABELS[i], owner_tag])
		if i == active_seat:
			PartyUI.set_chip_selected(btn, true, "purple")
		elif not owner_tag.is_empty():
			PartyUI.set_chip_selected(btn, true, "blue")
		else:
			PartyUI.set_chip_selected(btn, false, "purple")


func _on_select_seat(seat_idx: int) -> void:
	_refresh_seat_highlights(seat_idx, {})
	if seat_idx >= 0 and seat_idx < _seat_buttons.size():
		_animate_pop(_seat_buttons[seat_idx])
	if _net and _net.is_multiplayer_active:
		_net.request_seat_change(seat_idx)


func _on_back_pressed() -> void:
	if _net:
		_net.leave_game()
	get_tree().change_scene_to_file("res://scenes/ui/HomeScreen.tscn")


func _on_connected() -> void:
	_set_status_indicator(PartyUI.COL_BLUE, "Connected!")
	_refresh_lobby()


func _on_conn_failed(reason: String) -> void:
	_set_status_indicator(PartyUI.COL_CORAL, reason)
	_refresh_lobby()


func _on_match_started(_track_index: int, _mode_id: String) -> void:
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
