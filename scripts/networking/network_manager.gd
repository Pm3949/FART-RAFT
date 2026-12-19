extends Node
## Host-authoritative ENet multiplayer manager for lobby, input RPCs, and raft snapshot sync.

signal lobby_updated()
signal connection_succeeded()
signal connection_failed(reason: String)
signal match_started(track_index: int, mode_id: String)
signal client_input_received(peer_id: int, seat: int, aim: Vector2, fart_pressed: bool, power: float, slap: bool)
signal raft_snapshot_received(snapshot: Dictionary)
signal match_event_received(event_type: String, data: Dictionary)
signal peer_left_match(peer_id: int, seat_index: int)

const DEFAULT_PORT: int = 7777
const MAX_CLIENTS: int = 15

var is_multiplayer_active: bool = false
var is_host: bool = false
var is_dedicated_server: bool = false
var current_port: int = DEFAULT_PORT
var peers: Dictionary = {} # peer_id (int) -> Dictionary


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	_check_dedicated_server_args()


func _check_dedicated_server_args() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.has("--server"):
		return
	var port: int = DEFAULT_PORT
	for a: String in args:
		if a.begins_with("--port="):
			port = int(a.split("=", false, 1)[1])
	is_dedicated_server = true
	call_deferred("_start_dedicated_server", port)


func _start_dedicated_server(port: int) -> void:
	var err: Error = host_game(port, MAX_CLIENTS)
	if err == OK:
		peers.erase(1) # Dedicated server does not occupy a raft seat
		print("[DedicatedServer] Listening on UDP port %d (Room Code: %s)" % [port, get_local_room_code()])


func host_game(port: int = DEFAULT_PORT, max_peers: int = MAX_CLIENTS) -> Error:
	leave_game()
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, max_peers)
	if err != OK:
		connection_failed.emit("Could not host on port %d (err %d)" % [port, err])
		return err
	multiplayer.multiplayer_peer = peer
	is_multiplayer_active = true
	is_host = true
	current_port = port
	_register_peer(1, SessionState.selected_character_id, SessionState.selected_fart_color_id, true)
	lobby_updated.emit()
	return OK


func join_by_code(code_or_ip: String, default_port: int = DEFAULT_PORT) -> Error:
	var decoded: Dictionary = decode_room_code(code_or_ip, default_port)
	var ip: String = decoded.get("ip", "127.0.0.1")
	var port: int = int(decoded.get("port", default_port))
	return join_game(ip, port)


func join_game(address: String, port: int = DEFAULT_PORT) -> Error:
	leave_game()
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(address, port)
	if err != OK:
		connection_failed.emit("Could not connect to %s:%d (err %d)" % [address, port, err])
		return err
	multiplayer.multiplayer_peer = peer
	is_multiplayer_active = true
	is_host = false
	current_port = port
	return OK


func leave_game() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_multiplayer_active = false
	is_host = false
	peers.clear()
	lobby_updated.emit()


func get_local_room_code() -> String:
	var ip: String = _get_best_local_ip()
	return encode_room_code(ip, current_port)


func get_local_ip() -> String:
	return _get_best_local_ip()


static func encode_room_code(ip: String, port: int) -> String:
	var parts: PackedStringArray = ip.split(".")
	if parts.size() != 4:
		return "%s:%d" % [ip, port]
	var hex_ip: String = ""
	for p: String in parts:
		hex_ip += "%02X" % clampi(int(p), 0, 255)
	return "%s-%X" % [hex_ip, port]


static func decode_room_code(code: String, fallback_port: int = DEFAULT_PORT) -> Dictionary:
	var clean: String = code.strip_edges().to_upper()
	if clean.contains("."):
		var split_addr: PackedStringArray = clean.split(":")
		var p: int = int(split_addr[1]) if split_addr.size() > 1 else fallback_port
		return {"ip": split_addr[0], "port": p}
	var segs: PackedStringArray = clean.split("-")
	if segs.size() >= 1 and segs[0].length() == 8:
		var h: String = segs[0]
		var ip_str: String = "%d.%d.%d.%d" % [
			h.substr(0, 2).hex_to_int(),
			h.substr(2, 2).hex_to_int(),
			h.substr(4, 2).hex_to_int(),
			h.substr(6, 2).hex_to_int(),
		]
		var p: int = segs[1].hex_to_int() if segs.size() > 1 else fallback_port
		return {"ip": ip_str, "port": p}
	return {"ip": "127.0.0.1", "port": fallback_port}


func set_local_ready(ready: bool) -> void:
	if not is_multiplayer_active:
		return
	_rpc_update_peer_profile.rpc_id(
		1,
		SessionState.selected_character_id,
		SessionState.selected_fart_color_id,
		ready
	)


func request_seat_change(seat_index: int) -> void:
	if is_multiplayer_active:
		_rpc_request_seat_change.rpc_id(1, clampi(seat_index, 0, 15))


@rpc("any_peer", "call_local", "reliable")
func _rpc_request_seat_change(seat_index: int) -> void:
	if not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = 1
	if not peers.has(sender_id):
		return
	for pid: Variant in peers:
		if int(pid) != sender_id and int(peers[pid]["seat_index"]) == seat_index:
			return
	peers[sender_id]["seat_index"] = seat_index
	peers[sender_id]["team_index"] = seat_index / 4
	_rpc_sync_lobby.rpc(peers)


func request_start_match(track_index: int, mode_id: String) -> void:
	if is_host and is_multiplayer_active:
		_rpc_start_match.rpc(track_index, mode_id)


func send_client_input(seat: int, aim: Vector2, fart_pressed: bool, power: float, slap: bool) -> void:
	if not is_multiplayer_active or is_host:
		return
	_rpc_receive_client_input.rpc_id(1, seat, aim, fart_pressed, power, slap)


func broadcast_raft_snapshot(snapshot: Dictionary) -> void:
	if is_host and is_multiplayer_active:
		_rpc_receive_raft_snapshot.rpc(snapshot)


func broadcast_match_event(event_type: String, data: Dictionary = {}) -> void:
	if is_host and is_multiplayer_active:
		_rpc_match_event.rpc(event_type, data)


@rpc("any_peer", "call_local", "reliable")
func _rpc_update_peer_profile(char_id: String, fart_color_id: String, ready: bool) -> void:
	if not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = 1
	_register_peer(sender_id, char_id, fart_color_id, ready)
	_rpc_sync_lobby.rpc(peers)
	if is_dedicated_server and not peers.is_empty():
		var all_ready: bool = true
		for pid: Variant in peers:
			if not bool(peers[pid].get("ready", false)):
				all_ready = false
				break
		if all_ready:
			request_start_match(SessionState.selected_track_index, SessionState.selected_mode_id)


@rpc("authority", "call_local", "reliable")
func _rpc_sync_lobby(new_peers: Dictionary) -> void:
	peers = new_peers.duplicate(true)
	lobby_updated.emit()


@rpc("authority", "call_local", "reliable")
func _rpc_start_match(track_index: int, mode_id: String) -> void:
	SessionState.selected_track_index = track_index
	SessionState.selected_mode_id = mode_id
	match_started.emit(track_index, mode_id)
	if is_dedicated_server:
		get_tree().change_scene_to_file("res://scenes/main/Main.tscn")


@rpc("any_peer", "unreliable_ordered")
func _rpc_receive_client_input(seat: int, aim: Vector2, fart_pressed: bool, power: float, slap: bool) -> void:
	if not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	client_input_received.emit(sender_id, seat, aim, fart_pressed, power, slap)


@rpc("authority", "unreliable_ordered")
func _rpc_receive_raft_snapshot(snapshot: Dictionary) -> void:
	if multiplayer.is_server():
		return
	raft_snapshot_received.emit(snapshot)


@rpc("authority", "call_remote", "reliable")
func _rpc_match_event(event_type: String, data: Dictionary) -> void:
	if multiplayer.is_server():
		return
	match_event_received.emit(event_type, data)


func _register_peer(peer_id: int, char_id: String, color_id: String, ready: bool) -> void:
	var seat_idx: int = peers[peer_id]["seat_index"] if peers.has(peer_id) else _next_free_seat()
	peers[peer_id] = {
		"peer_id": peer_id,
		"character_id": char_id,
		"fart_color_id": color_id,
		"ready": ready,
		"seat_index": seat_idx,
		"team_index": seat_idx / 4,
	}


func _next_free_seat() -> int:
	var used: Dictionary = {}
	for pid: Variant in peers:
		used[int(peers[pid]["seat_index"])] = true
	for i: int in range(16):
		if not used.has(i):
			return i
	return 0


func _get_best_local_ip() -> String:
	for addr: String in IP.get_local_addresses():
		if addr.begins_with("192.168.") or addr.begins_with("10.") or addr.begins_with("172."):
			return addr
	return "127.0.0.1"


func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		_register_peer(id, "penguin", "toxic_green", false)
		_rpc_sync_lobby.rpc(peers)


func _on_peer_disconnected(id: int) -> void:
	if peers.has(id):
		var seat_idx: int = int(peers[id].get("seat_index", -1))
		peers.erase(id)
		peer_left_match.emit(id, seat_idx)
		if multiplayer.is_server():
			_rpc_sync_lobby.rpc(peers)
	lobby_updated.emit()


func _on_connected_to_server() -> void:
	connection_succeeded.emit()
	_rpc_update_peer_profile.rpc_id(
		1,
		SessionState.selected_character_id,
		SessionState.selected_fart_color_id,
		false
	)


func _on_connection_failed() -> void:
	is_multiplayer_active = false
	connection_failed.emit("Connection failed. Check Room Code / IP.")


func _on_server_disconnected() -> void:
	leave_game()
	connection_failed.emit("Host disconnected.")
