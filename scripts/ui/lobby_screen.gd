extends Control
## Multiplayer LAN Lobby: Host room, Join by room code/IP, Ready up, Pick character & fart color.

@onready var _status_label: Label = $CenterCard/Margin/VBox/StatusLabel
@onready var _room_code_label: Label = $CenterCard/Margin/VBox/RoomCodeLabel
@onready var _join_input: LineEdit = $CenterCard/Margin/VBox/ConnectRow/JoinInput
@onready var _ready_btn: Button = $CenterCard/Margin/VBox/ActionRow/ReadyBtn
@onready var _start_btn: Button = $CenterCard/Margin/VBox/ActionRow/StartBtn
@onready var _peers_list: VBoxContainer = $CenterCard/Margin/VBox/PeersList

var _net: Node
var _local_ready: bool = false


func _ready() -> void:
	_net = get_node_or_null("/root/NetworkManager")
	if _net:
		_net.lobby_updated.connect(_refresh_lobby)
		_net.connection_succeeded.connect(_on_connected)
		_net.connection_failed.connect(_on_conn_failed)
		_net.match_started.connect(_on_match_started)
	_refresh_lobby()


func _refresh_lobby() -> void:
	for c: Node in _peers_list.get_children():
		c.queue_free()

	if not _net or not _net.is_multiplayer_active:
		_status_label.text = "Host a room or enter a Room Code / LAN IP to join."
		_room_code_label.text = "Room Code: ---"
		_ready_btn.disabled = true
		_start_btn.disabled = true
		return

	if _net.is_host:
		_status_label.text = "Hosting Room (%d connected)" % _net.peers.size()
		_room_code_label.text = "Room Code: %s  (IP: %s)" % [_net.get_local_room_code(), _net.get_local_ip()]
	else:
		_status_label.text = "Connected to Host (%d players)" % _net.peers.size()
		_room_code_label.text = "Joined Room"

	_ready_btn.disabled = false
	_start_btn.disabled = not _net.is_host

	for pid: Variant in _net.peers:
		var info: Dictionary = _net.peers[pid]
		var lbl := Label.new()
		var seat_txt: String = "Seat %d" % (int(info.get("seat_index", 0)) + 1)
		var ready_txt: String = "READY" if info.get("ready", false) else "Waiting"
		lbl.text = "%s  |  Peer %s  |  %s  |  %s  |  %s" % [
			seat_txt,
			str(pid),
			str(info.get("character_id", "penguin")).capitalize(),
			str(info.get("fart_color_id", "toxic_green")).replace("_", " ").capitalize(),
			ready_txt,
		]
		_peers_list.add_child(lbl)


func _on_host_pressed() -> void:
	if _net:
		_net.host_game()


func _on_join_pressed() -> void:
	if not _net:
		return
	var code: String = _join_input.text.strip_edges()
	if code.is_empty():
		code = "127.0.0.1"
	_status_label.text = "Connecting to %s..." % code
	_net.join_by_code(code)


func _on_ready_pressed() -> void:
	_local_ready = not _local_ready
	_ready_btn.text = "Unready" if _local_ready else "Ready Up"
	if _net:
		_net.set_local_ready(_local_ready)


func _on_start_pressed() -> void:
	if _net and _net.is_host:
		_net.request_start_match(SessionState.selected_track_index, SessionState.selected_mode_id)


func _on_select_char(char_id: String) -> void:
	SessionState.select_character(char_id)
	if _net and _net.is_multiplayer_active:
		_net.set_local_ready(_local_ready)


func _on_select_color(color_id: String) -> void:
	SessionState.selected_fart_color_id = color_id
	SessionState.save_data()
	if _net and _net.is_multiplayer_active:
		_net.set_local_ready(_local_ready)


func _on_back_pressed() -> void:
	if _net:
		_net.leave_game()
	get_tree().change_scene_to_file("res://scenes/ui/HomeScreen.tscn")


func _on_connected() -> void:
	_status_label.text = "Connected!"
	_refresh_lobby()


func _on_conn_failed(reason: String) -> void:
	_status_label.text = reason
	_refresh_lobby()


func _on_match_started(_track_index: int, _mode_id: String) -> void:
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
