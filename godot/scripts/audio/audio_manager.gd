extends Node

## Lightweight AudioManager Autoload for Hell Gate.
## Plays procedural SFX (pooled AudioStreamPlayers -> "SFX" bus) and looping
## background Music ("MainMenu", "Biome 1/2/3", "Boss" -> "Music" bus).
## Uses 100% in-engine procedural AudioStreamWAV (no external copyrighted assets).
## Missing/unknown cues or missing optional file paths safely no-op without crashing.

const _ProceduralAudio := preload("res://scripts/audio/procedural_audio.gd")

const SFX_BUS_NAME := "SFX"
const MUSIC_BUS_NAME := "Music"
const SFX_POOL_SIZE := 8
const DEFAULT_MUSIC_DB := -6.0
const DEFAULT_SFX_DB := -2.0

signal sfx_played(sfx_id: String)
signal music_changed(track_id: String)

var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_pool_cursor: int = 0
var _music_player: AudioStreamPlayer = null

var _sfx_cache: Dictionary = {} # sfx_id -> AudioStream
var _music_cache: Dictionary = {} # track_id -> AudioStream
var _current_music_id: String = ""
var _last_sfx_id: String = ""
var _sfx_play_count: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_ensure_players()


func _ensure_players() -> void:
	if _music_player == null or not is_instance_valid(_music_player):
		_music_player = AudioStreamPlayer.new()
		_music_player.name = "MusicPlayer"
		_music_player.bus = resolve_bus(MUSIC_BUS_NAME)
		_music_player.volume_db = DEFAULT_MUSIC_DB
		add_child(_music_player)

	if _sfx_players.is_empty():
		var sfx_bus := resolve_bus(SFX_BUS_NAME)
		for i in range(SFX_POOL_SIZE):
			var p := AudioStreamPlayer.new()
			p.name = "SfxPlayer_%d" % i
			p.bus = sfx_bus
			p.volume_db = DEFAULT_SFX_DB
			add_child(p)
			_sfx_players.append(p)


func resolve_bus(preferred_bus: String) -> StringName:
	if AudioServer.get_bus_index(preferred_bus) >= 0:
		return StringName(preferred_bus)
	return &"Master"


func prewarm_sfx() -> void:
	for sfx_id in _ProceduralAudio.get_sfx_ids():
		_get_or_build_sfx(sfx_id)


func has_sfx(sfx_id: String) -> bool:
	return _ProceduralAudio.has_sfx_id(sfx_id)


func has_music(track_id: String) -> bool:
	return _ProceduralAudio.has_music_id(track_id)


func get_supported_sfx_ids() -> Array[String]:
	return _ProceduralAudio.get_sfx_ids()


func get_supported_music_ids() -> Array[String]:
	return _ProceduralAudio.get_music_ids()


func get_current_music_id() -> String:
	return _current_music_id


func get_last_sfx_id() -> String:
	return _last_sfx_id


func get_sfx_play_count() -> int:
	return _sfx_play_count


func get_music_player() -> AudioStreamPlayer:
	_ensure_players()
	return _music_player


func get_sfx_player_pool() -> Array[AudioStreamPlayer]:
	_ensure_players()
	return _sfx_players.duplicate()


func play_sfx(sfx_id: String, pitch_jitter: float = 0.06, volume_db: float = 0.0) -> bool:
	var clean_id := sfx_id.strip_edges()
	if clean_id.is_empty():
		return false
	var stream := _get_or_build_sfx(clean_id)
	if stream == null:
		return false

	_ensure_players()
	var player := _acquire_sfx_player()
	if player == null:
		return false

	player.bus = resolve_bus(SFX_BUS_NAME)
	player.stream = stream
	player.volume_db = DEFAULT_SFX_DB + volume_db
	if pitch_jitter > 0.0:
		player.pitch_scale = _rng.randf_range(maxf(0.5, 1.0 - pitch_jitter), 1.0 + pitch_jitter)
	else:
		player.pitch_scale = 1.0
	player.play()

	_last_sfx_id = clean_id
	_sfx_play_count += 1
	sfx_played.emit(clean_id)
	return true


## Safe helper for optional external audio files: missing paths cleanly no-op without crash.
func play_sfx_file(res_path: String, volume_db: float = 0.0) -> bool:
	var clean_path := res_path.strip_edges()
	if clean_path.is_empty() or not ResourceLoader.exists(clean_path):
		return false
	var loaded := ResourceLoader.load(clean_path)
	if not (loaded is AudioStream):
		return false

	_ensure_players()
	var player := _acquire_sfx_player()
	if player == null:
		return false

	player.bus = resolve_bus(SFX_BUS_NAME)
	player.stream = loaded as AudioStream
	player.volume_db = DEFAULT_SFX_DB + volume_db
	player.pitch_scale = 1.0
	player.play()

	_last_sfx_id = clean_path
	_sfx_play_count += 1
	sfx_played.emit(clean_path)
	return true


func play_music(track_id: String, force_restart: bool = false) -> bool:
	var clean_id := track_id.strip_edges()
	if clean_id.is_empty():
		return false

	_ensure_players()
	if clean_id == _current_music_id and not force_restart and _music_player != null and _music_player.playing:
		return true

	var stream := _get_or_build_music(clean_id)
	if stream == null:
		return false

	_music_player.bus = resolve_bus(MUSIC_BUS_NAME)
	_music_player.stream = stream
	_music_player.volume_db = DEFAULT_MUSIC_DB
	_music_player.play()

	_current_music_id = clean_id
	music_changed.emit(clean_id)
	return true


func play_biome_music(biome_id: int) -> bool:
	var clamped := clampi(biome_id, 1, 3)
	return play_music("biome_%d" % clamped)


func stop_music() -> void:
	if _music_player != null and is_instance_valid(_music_player):
		_music_player.stop()
		_music_player.stream = null
	if not _current_music_id.is_empty():
		_current_music_id = ""
		music_changed.emit("")


func stop_all_sfx() -> void:
	for p in _sfx_players:
		if is_instance_valid(p):
			p.stop()


func _acquire_sfx_player() -> AudioStreamPlayer:
	for p in _sfx_players:
		if is_instance_valid(p) and not p.playing:
			return p
	if _sfx_players.is_empty():
		return null
	var stolen := _sfx_players[_sfx_pool_cursor % _sfx_players.size()]
	_sfx_pool_cursor = (_sfx_pool_cursor + 1) % _sfx_players.size()
	return stolen


func _get_or_build_sfx(sfx_id: String) -> AudioStream:
	if _sfx_cache.has(sfx_id):
		return _sfx_cache[sfx_id] as AudioStream
	var optional_stream := _try_load_optional_audio("res://audio/sfx_%s" % sfx_id)
	if optional_stream != null:
		_sfx_cache[sfx_id] = optional_stream
		return optional_stream
	var built := _ProceduralAudio.build_sfx(sfx_id)
	if built != null:
		_sfx_cache[sfx_id] = built
	return built


func _get_or_build_music(track_id: String) -> AudioStream:
	if _music_cache.has(track_id):
		return _music_cache[track_id] as AudioStream
	var optional_stream := _try_load_optional_audio("res://audio/music_%s" % track_id)
	if optional_stream != null:
		_music_cache[track_id] = optional_stream
		return optional_stream
	var built := _ProceduralAudio.build_music(track_id)
	if built != null:
		_music_cache[track_id] = built
	return built


func _try_load_optional_audio(base_path: String) -> AudioStream:
	for ext: String in [".ogg", ".wav"]:
		var full_path: String = base_path + ext
		if ResourceLoader.exists(full_path):
			var loaded := ResourceLoader.load(full_path)
			if loaded is AudioStream:
				return loaded as AudioStream
	return null
