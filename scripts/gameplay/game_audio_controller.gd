class_name GameAudioController
extends Node
## SFX player driven by gameplay signals.
## Uses a small pool of players so sounds overlap instead of cutting each other off.

const SFX_DIR: String = "res://assets/audio/"
const SFX_FILES: Dictionary = {
	&"fart_long": "fart_long.mp3",
	&"splash": "splash.wav",
	&"bonk": "bonk.wav",
	&"coin": "coin.wav",
	&"checkpoint": "checkpoint.wav",
	&"fail": "fail.wav",
	&"victory": "victory.wav",
}

const POOL_SIZE: int = 10
const VOLUME_DB: float = -4.0
const FART_COOLDOWN_MSEC: int = 280
const BOOST_COOLDOWN_MSEC: int = 340
const COLLISION_COOLDOWN_MSEC: int = 120
const LONG_FART_FADE_SEC: float = 0.14

@export var audio_bus: StringName = &"Master"

var _streams: Dictionary = {}          # StringName -> AudioStream
var _pool: Array[AudioStreamPlayer] = []
var _long_fart_player: AudioStreamPlayer = null
var _long_fart_tween: Tween = null
var _next_steal: int = 0
var _fart_ready_at: int = 0
var _collision_ready_at: int = 0
var _accident_lock_until: int = 0


func _ready() -> void:
	for key: StringName in SFX_FILES:
		_load_sfx(key, SFX_DIR + str(SFX_FILES[key]))

	_long_fart_player = AudioStreamPlayer.new()
	_long_fart_player.bus = audio_bus
	_long_fart_player.volume_db = VOLUME_DB
	add_child(_long_fart_player)

	for i: int in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = audio_bus
		player.volume_db = VOLUME_DB
		add_child(player)
		_pool.append(player)


func _process(_delta: float) -> void:
	if _long_fart_player and _long_fart_player.playing and not SessionState.sfx_enabled:
		stop_long_fart(true)


func play_fart(is_boosting: bool, is_accident: bool = false) -> void:
	var now: int = Time.get_ticks_msec()
	if not SessionState.sfx_enabled or not _streams.has(&"fart_long"):
		return
	if is_accident:
		_accident_lock_until = now + 1000
		_fart_ready_at = now + BOOST_COOLDOWN_MSEC
		_play_long_fart(randf_range(0.95, 1.06))
		# Overheat does not emit a matching stop signal later, so auto-fade after the burst.
		_long_fart_tween = create_tween()
		_long_fart_tween.tween_interval(0.75)
		_long_fart_tween.tween_property(_long_fart_player, "volume_db", -36.0, 0.25)
		_long_fart_tween.tween_callback(func() -> void:
			if _long_fart_player:
				_long_fart_player.stop()
				_long_fart_player.volume_db = VOLUME_DB
		)
		return

	# If already propelling seamlessly between normal and boost, just adjust pitch without cutting off.
	if _long_fart_player and _long_fart_player.playing and (_long_fart_tween == null or not _long_fart_tween.is_running()):
		_long_fart_player.pitch_scale = randf_range(1.02, 1.1) if is_boosting else randf_range(0.92, 1.02)
		return

	if now < _fart_ready_at:
		return
	_fart_ready_at = now + (BOOST_COOLDOWN_MSEC if is_boosting else FART_COOLDOWN_MSEC)
	var pitch: float = randf_range(1.0, 1.08) if is_boosting else randf_range(0.92, 1.02)
	_play_long_fart(pitch)


func stop_long_fart(force: bool = false) -> void:
	if not force and Time.get_ticks_msec() < _accident_lock_until:
		return
	if not _long_fart_player or not _long_fart_player.playing:
		return
	_kill_long_fart_tween()
	if force:
		_long_fart_player.stop()
		_long_fart_player.volume_db = VOLUME_DB
		return
	_long_fart_tween = create_tween()
	_long_fart_tween.tween_property(_long_fart_player, "volume_db", -36.0, LONG_FART_FADE_SEC)
	_long_fart_tween.tween_callback(func() -> void:
		if _long_fart_player:
			_long_fart_player.stop()
			_long_fart_player.volume_db = VOLUME_DB
	)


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
	stop_long_fart(true)
	_play(&"fail")


func play_victory() -> void:
	stop_long_fart(true)
	_play(&"victory")


func play_jump() -> void:
	_play(&"splash", randf_range(1.12, 1.28))


func play_slap() -> void:
	_play(&"bonk", randf_range(1.1, 1.26))


func _play_long_fart(pitch: float = 1.0) -> void:
	if not _long_fart_player or not SessionState.sfx_enabled:
		return
	var stream := _streams.get(&"fart_long") as AudioStream
	if not stream:
		return
	_kill_long_fart_tween()
	_long_fart_player.stream = stream
	_long_fart_player.volume_db = VOLUME_DB
	_long_fart_player.pitch_scale = pitch
	_long_fart_player.play()


func _kill_long_fart_tween() -> void:
	if _long_fart_tween and _long_fart_tween.is_running():
		_long_fart_tween.kill()
	_long_fart_tween = null


func _load_sfx(key: StringName, path: String) -> void:
	if not ResourceLoader.exists(path):
		push_warning("GameAudioController: missing sound '%s'." % path)
		return
	var stream := load(path) as AudioStream
	if stream:
		if key == &"fart_long" and stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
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
