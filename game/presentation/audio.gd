class_name GameAudio
extends Node

## Sound options, two buses (Music, Effects), a pool of effect players, and the music loop.
## Presentation only. Nothing here is stored in the match dictionary.

const Synth = preload("res://presentation/synth.gd")

const DEFAULT_CONFIG := "user://sound.cfg"
const MUSIC_BUS := "Music"
const EFFECTS_BUS := "Effects"
const POOL_SIZE := 4
const MAX_LEVEL := 10

signal sound_played(sound: String)

var config_path: String = DEFAULT_CONFIG
var music_on: bool = true
var effects_on: bool = true
var music_level: int = 4
var effects_level: int = 7
var mute_all: bool = false

var _streams: Dictionary = {}
var _music_stream: AudioStreamWAV = null
var _worker: int = -1
var _box: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _fight: AudioStreamPlayer
var _music: AudioStreamPlayer
var _music_wanted: bool = false


func _ready() -> void:
	load_options()
	_ensure_bus(MUSIC_BUS)
	_ensure_bus(EFFECTS_BUS)
	apply_options()
	for i in POOL_SIZE:
		_pool.append(_make_player(EFFECTS_BUS))
	_fight = _make_player(EFFECTS_BUS)
	_music = _make_player(MUSIC_BUS)
	_begin_build()


func _exit_tree() -> void:
	if _worker >= 0:
		WorkerThreadPool.wait_for_task_completion(_worker)
		_worker = -1
	for player in _pool:
		player.stop()
		player.stream = null
	for player in [_fight, _music]:
		if player != null:
			player.stop()
			player.stream = null


func _process(_delta: float) -> void:
	_poll_build()


# --- Options --------------------------------------------------------------

func set_music_on(on: bool) -> void:
	music_on = on
	_changed()


func set_effects_on(on: bool) -> void:
	effects_on = on
	_changed()


func set_music_level(level: int) -> void:
	music_level = clampi(level, 0, MAX_LEVEL)
	_changed()


func set_effects_level(level: int) -> void:
	effects_level = clampi(level, 0, MAX_LEVEL)
	_changed()


func set_mute_all(on: bool) -> void:
	mute_all = on
	_changed()


## Step 0 is silence. Effects sit above Music at every step.
static func volume_db(bus: String, level: int) -> float:
	var step := clampi(level, 0, MAX_LEVEL)
	if step == 0:
		return -80.0
	var top := -2.0 if bus == EFFECTS_BUS else -4.0
	var span := 3.0
	return top - float(MAX_LEVEL - step) * span


func load_options() -> void:
	music_on = true
	effects_on = true
	music_level = 4
	effects_level = 7
	mute_all = false
	var cfg := ConfigFile.new()
	if cfg.load(config_path) != OK:
		return
	music_on = _bool(cfg.get_value("sound", "music_on", true), true)
	effects_on = _bool(cfg.get_value("sound", "effects_on", true), true)
	mute_all = _bool(cfg.get_value("sound", "mute_all", false), false)
	music_level = _level(cfg.get_value("sound", "music_level", 4), 4)
	effects_level = _level(cfg.get_value("sound", "effects_level", 7), 7)


func save_options() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("sound", "music_on", music_on)
	cfg.set_value("sound", "effects_on", effects_on)
	cfg.set_value("sound", "music_level", music_level)
	cfg.set_value("sound", "effects_level", effects_level)
	cfg.set_value("sound", "mute_all", mute_all)
	cfg.save(config_path)


func apply_options() -> void:
	_apply_bus(MUSIC_BUS, music_on, music_level)
	_apply_bus(EFFECTS_BUS, effects_on, effects_level)


# --- Playing --------------------------------------------------------------

## Play an effect by name. Returns false when it is not ready or unknown. Never raises.
func play(sound: String) -> bool:
	sound_played.emit(sound)
	var stream = _streams.get(sound)
	if stream == null:
		return false
	var player: AudioStreamPlayer
	if sound == "fight":
		player = _fight
	else:
		if _pool.is_empty():
			return false
		player = _pool[_next]
		_next = (_next + 1) % _pool.size()
	if player == null:
		return false
	player.stream = stream
	player.play()
	return true


func stop_fight() -> void:
	if _fight != null and _fight.playing:
		_fight.stop()


## Ask for the music. It starts once its buffer is ready and is never restarted.
func start_music() -> void:
	_music_wanted = true
	_try_start_music()


func music_playing() -> bool:
	return _music != null and _music.playing


func is_ready() -> bool:
	return _music_stream != null


func has_sound(sound: String) -> bool:
	return _streams.has(sound)


func music_stream() -> AudioStreamWAV:
	return _music_stream


## Block until the worker is done. For tests.
func finish_build() -> void:
	if _worker >= 0:
		WorkerThreadPool.wait_for_task_completion(_worker)
		_worker = -1
		_install()
	elif _music_stream == null and _worker < 0 and _box.is_empty():
		_begin_build()
		finish_build()


# --- Internals ------------------------------------------------------------

func _changed() -> void:
	apply_options()
	save_options()


func _begin_build() -> void:
	var box := {}
	_box = box
	_worker = WorkerThreadPool.add_task(func() -> void:
		var made := {}
		for sound in Synth.EFFECT_NAMES:
			made[sound] = Synth.effect(sound)
		box["effects"] = made
		box["music"] = Synth.music()
	)


func _poll_build() -> void:
	if _worker < 0 or not WorkerThreadPool.is_task_completed(_worker):
		return
	WorkerThreadPool.wait_for_task_completion(_worker)
	_worker = -1
	_install()


func _install() -> void:
	var made = _box.get("effects")
	if typeof(made) == TYPE_DICTIONARY:
		_streams = made
	var tune = _box.get("music")
	if tune is AudioStreamWAV:
		_music_stream = tune
	_try_start_music()


func _try_start_music() -> void:
	if not _music_wanted or _music == null or _music_stream == null or _music.playing:
		return
	_music.stream = _music_stream
	_music.play()


func _make_player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _ensure_bus(bus: String) -> void:
	if AudioServer.get_bus_index(bus) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, "Master")


func _apply_bus(bus: String, on: bool, level: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, volume_db(bus, level))
	AudioServer.set_bus_mute(index, mute_all or not on or level == 0)


static func _bool(value: Variant, fallback: bool) -> bool:
	return value if typeof(value) == TYPE_BOOL else fallback


static func _level(value: Variant, fallback: int) -> int:
	if typeof(value) != TYPE_INT:
		return fallback
	return clampi(int(value), 0, MAX_LEVEL)
