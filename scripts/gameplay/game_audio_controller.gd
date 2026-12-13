class_name GameAudioController
extends Node
## SFX player driven by gameplay signals.
## Uses a small pool of players so sounds overlap instead of cutting each other off.

const SFX_DIR: String = "res://assets/audio/"
const SFX_FILES: Dictionary = {
	&"fart_1": "fart_1.wav",
	&"fart_2": "fart_2.wav",
	&"fart_boost": "fart_boost.wav",
	&"splash": "splash.wav",
	&"bonk": "bonk.wav",
	&"coin": "coin.wav",
	&"checkpoint": "checkpoint.wav",
	&"fail": "fail.wav",
	&"victory": "victory.wav",
}
const FART_KEYS: Array[StringName] = [&"fart_1", &"fart_2"]

const POOL_SIZE: int = 10
const VOLUME_DB: float = -4.0
const FART_COOLDOWN_MSEC: int = 280
const BOOST_COOLDOWN_MSEC: int = 340
const COLLISION_COOLDOWN_MSEC: int = 120

@export var audio_bus: StringName = &"Master"

var _streams: Dictionary = {}          # StringName -> AudioStream
var _fart_keys_loaded: Array[StringName] = []
var _pool: Array[AudioStreamPlayer] = []
var _next_steal: int = 0
var _last_fart_key: StringName = &""
var _fart_ready_at: int = 0
var _collision_ready_at: int = 0


func _ready() -> void:
	for key: StringName in SFX_FILES:
		_load_sfx(key, SFX_DIR + str(SFX_FILES[key]))
	for key: StringName in FART_KEYS:
		if _streams.has(key):
			_fart_keys_loaded.append(key)

	for i: int in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = audio_bus
		player.volume_db = VOLUME_DB
		add_child(player)
		_pool.append(player)


func play_fart(is_boosting: bool) -> void:
	var now: int = Time.get_ticks_msec()
	if not SessionState.sfx_enabled or now < _fart_ready_at:
		return

	if is_boosting and _streams.has(&"fart_boost"):
		_fart_ready_at = now + BOOST_COOLDOWN_MSEC
		_play(&"fart_boost", randf_range(0.95, 1.08))
	elif not _fart_keys_loaded.is_empty():
		_fart_ready_at = now + (BOOST_COOLDOWN_MSEC if is_boosting else FART_COOLDOWN_MSEC)
		_play(_pick_fart_key(), randf_range(0.9, 1.15))


func play_collision() -> void:
	var now: int = Time.get_ticks_msec()
	if now < _collision_ready_at:
		return # contact events can fire every frame while scraping
	_collision_ready_at = now + COLLISION_COOLDOWN_MSEC
	_play(&"bonk", randf_range(0.92, 1.08))
	_play(&"splash", randf_range(0.9, 1.1))


func play_coin() -> void:
	_play(&"coin", randf_range(0.96, 1.06))


func play_checkpoint() -> void:
	_play(&"checkpoint")


func play_fail() -> void:
	_play(&"fail")


func play_victory() -> void:
	_play(&"victory")


## Avoids playing the same fart sample twice in a row when there is a choice.
func _pick_fart_key() -> StringName:
	var choices: Array[StringName] = _fart_keys_loaded.duplicate()
	if choices.size() > 1:
		choices.erase(_last_fart_key)
	_last_fart_key = choices[randi() % choices.size()]
	return _last_fart_key


func _load_sfx(key: StringName, path: String) -> void:
	if not ResourceLoader.exists(path):
		push_warning("GameAudioController: missing sound '%s'." % path)
		return
	var stream := load(path) as AudioStream
	if stream:
		_streams[key] = stream


func _play(key: StringName, pitch: float = 1.0) -> void:
	if not SessionState.sfx_enabled:
		return
	var stream := _streams.get(key) as AudioStream
	if not stream:
		return
	var player: AudioStreamPlayer = _acquire_player()
	player.stream = stream
	player.pitch_scale = pitch
	player.play()


## Returns an idle player, or steals the next one round-robin if all are busy.
func _acquire_player() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _pool:
		if not player.playing:
			return player
	var stolen: AudioStreamPlayer = _pool[_next_steal]
	_next_steal = (_next_steal + 1) % _pool.size()
	return stolen
