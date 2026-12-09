extends SceneTree

## Headless unit & integration tests for AudioManager & ProceduralAudio (GĐ3):
## - AudioManager autoload registration & SFX/Music bus routing
## - ProceduralAudio AudioStreamWAV synthesis for all SFX & Music tracks
## - Safe no-op on missing cues / missing external files (no crash headless)
## - Minimal gameplay hooks: MainMenu, Biome1/2/3 music, Player SFX, Brazier SFX, Boss hit & Boss music
##
## Run with:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path D:\Job\web-factory\projects\Hell_Gate\godot --script res://scripts/tests/test_gd3_audio.gd

const _ProceduralAudio := preload("res://scripts/audio/procedural_audio.gd")

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run_deferred")


func _run_deferred() -> void:
	var logs: Array[String] = []

	_test_procedural_audio_seam(logs)
	_test_audiomanager_autoload_and_noop(logs)
	await _test_scene_music_hooks(logs)
	await _test_gameplay_sfx_and_boss_hooks(logs)

	var am := root.get_node_or_null("AudioManager")
	if am != null:
		am.call("stop_music")
		am.call("stop_all_sfx")

	for line in logs:
		print(line)

	if _failures.size() > 0:
		push_error("GD3 audio tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD3 audio tests PASSED: %d/%d assertions" % [_passed, _passed])
		quit(0)


func _assert_true(cond: bool, label: String, logs: Array[String]) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(label)
		logs.append("[FAIL] %s" % label)


func _assert_eq(actual: Variant, expected: Variant, label: String, logs: Array[String]) -> void:
	if actual == expected:
		_passed += 1
	else:
		var msg := "%s (expected=%s, actual=%s)" % [label, str(expected), str(actual)]
		_failures.append(msg)
		logs.append("[FAIL] %s" % msg)


func _test_procedural_audio_seam(logs: Array[String]) -> void:
	var sfx_ids := _ProceduralAudio.get_sfx_ids()
	_assert_true(sfx_ids.size() >= 18, "ProceduralAudio defines >=18 SFX cues", logs)
	for req in ["attack_sword", "attack_ranged", "dodge", "hit_enemy", "hit_boss", "torch_relight", "torch_extinguish", "player_hurt", "boss_roar"]:
		_assert_true(_ProceduralAudio.has_sfx_id(req), "ProceduralAudio supports '%s'" % req, logs)
		var wav := _ProceduralAudio.build_sfx(req)
		_assert_true(wav != null, "build_sfx('%s') returns AudioStreamWAV" % req, logs)
		if wav != null:
			_assert_eq(wav.format, AudioStreamWAV.FORMAT_16_BITS, "SFX '%s' 16-bit PCM" % req, logs)
			_assert_eq(wav.loop_mode, AudioStreamWAV.LOOP_DISABLED, "SFX '%s' non-looping" % req, logs)
			_assert_true(wav.data.size() > 100, "SFX '%s' has non-empty PCM data" % req, logs)

	var music_ids := _ProceduralAudio.get_music_ids()
	_assert_eq(music_ids.size(), 5, "ProceduralAudio defines 5 Music tracks", logs)
	for track in ["main_menu", "biome_1", "biome_2", "biome_3", "boss"]:
		_assert_true(_ProceduralAudio.has_music_id(track), "ProceduralAudio supports music '%s'" % track, logs)
		var mwav := _ProceduralAudio.build_music(track)
		_assert_true(mwav != null, "build_music('%s') returns AudioStreamWAV" % track, logs)
		if mwav != null:
			_assert_eq(mwav.format, AudioStreamWAV.FORMAT_16_BITS, "Music '%s' 16-bit PCM" % track, logs)
			_assert_eq(mwav.loop_mode, AudioStreamWAV.LOOP_FORWARD, "Music '%s' LOOP_FORWARD" % track, logs)
			_assert_true(mwav.loop_end > 0, "Music '%s' loop_end > 0" % track, logs)
			_assert_true(mwav.data.size() > 1000, "Music '%s' has PCM data" % track, logs)

	_assert_true(_ProceduralAudio.build_sfx("nonexistent_sfx") == null, "Unknown SFX returns null", logs)
	_assert_true(_ProceduralAudio.build_music("nonexistent_track") == null, "Unknown Music returns null", logs)
	logs.append("[PASS] ProceduralAudio WAV synthesis seam (SFX + looping Music)")


func _test_audiomanager_autoload_and_noop(logs: Array[String]) -> void:
	var am := root.get_node_or_null("AudioManager")
	_assert_true(am != null, "AudioManager autoload registered", logs)
	if am == null:
		return

	_assert_eq(am.call("resolve_bus", "SFX"), &"SFX", "AudioManager resolves SFX bus", logs)
	_assert_eq(am.call("resolve_bus", "Music"), &"Music", "AudioManager resolves Music bus", logs)
	_assert_eq(am.call("resolve_bus", "MissingBus"), &"Master", "Missing bus falls back to Master", logs)

	var pool: Array = am.call("get_sfx_player_pool")
	_assert_true(pool.size() >= 6, "AudioManager SFX pool created", logs)
	if not pool.is_empty():
		var p0 := pool[0] as AudioStreamPlayer
		_assert_eq(p0.bus, &"SFX", "SFX pool player routes to SFX bus", logs)

	var mp := am.call("get_music_player") as AudioStreamPlayer
	_assert_true(mp != null, "AudioManager Music player created", logs)
	if mp != null:
		_assert_eq(mp.bus, &"Music", "Music player routes to Music bus", logs)

	# Missing cues / files must no-op cleanly
	_assert_eq(am.call("play_sfx", ""), false, "Empty SFX cue no-ops safely", logs)
	_assert_eq(am.call("play_sfx", "missing_cue_xyz"), false, "Unknown SFX cue no-ops safely", logs)
	_assert_eq(am.call("play_sfx_file", "res://audio/missing_file_xyz.ogg"), false, "Missing audio file no-ops safely", logs)
	_assert_eq(am.call("play_music", "missing_track_xyz"), false, "Unknown music track no-ops safely", logs)

	# Valid SFX & Music playback
	var before_cnt := int(am.call("get_sfx_play_count"))
	_assert_eq(am.call("play_sfx", "attack_sword"), true, "play_sfx('attack_sword') succeeds", logs)
	_assert_eq(am.call("get_last_sfx_id"), "attack_sword", "last_sfx_id updated", logs)
	_assert_eq(int(am.call("get_sfx_play_count")), before_cnt + 1, "sfx_play_count incremented", logs)

	var music_changes: Array[String] = []
	var cb := func(tid: String) -> void: music_changes.append(tid)
	am.connect("music_changed", cb)

	_assert_eq(am.call("play_biome_music", 2), true, "play_biome_music(2) succeeds", logs)
	_assert_eq(am.call("get_current_music_id"), "biome_2", "current_music_id == biome_2", logs)
	_assert_eq(am.call("play_biome_music", 2), true, "Re-calling same biome music is idempotent", logs)
	_assert_eq(music_changes.size(), 1, "Idempotent play_music emits music_changed once", logs)
	am.call("stop_music")
	_assert_eq(am.call("get_current_music_id"), "", "stop_music clears current_music_id", logs)
	am.disconnect("music_changed", cb)

	logs.append("[PASS] AudioManager autoload, bus routing, pooling & safe no-op")


func _test_scene_music_hooks(logs: Array[String]) -> void:
	var am := root.get_node_or_null("AudioManager")
	var rm := root.get_node_or_null("RunManager")
	if am == null or rm == null:
		return

	# MainMenu -> main_menu music
	var menu_scene := load("res://scenes/MainMenu.tscn") as PackedScene
	var menu := menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	_assert_eq(am.call("get_current_music_id"), "main_menu", "MainMenu plays 'main_menu' music", logs)
	menu.queue_free()
	await process_frame

	# Start run & check Biome 1/2/3 music
	rm.call("start_run", 77777)
	var b1_scene := load("res://scenes/Biome1.tscn") as PackedScene
	var b1 := b1_scene.instantiate()
	root.add_child(b1)
	await process_frame
	_assert_eq(am.call("get_current_music_id"), "biome_1", "Biome1 plays 'biome_1' music", logs)
	b1.queue_free()
	await process_frame

	var b2_scene := load("res://scenes/Biome2.tscn") as PackedScene
	var b2 := b2_scene.instantiate()
	root.add_child(b2)
	await process_frame
	_assert_eq(am.call("get_current_music_id"), "biome_2", "Biome2 plays 'biome_2' music", logs)
	b2.queue_free()
	await process_frame

	var b3_scene := load("res://scenes/Biome3.tscn") as PackedScene
	var b3 := b3_scene.instantiate()
	root.add_child(b3)
	await process_frame
	_assert_eq(am.call("get_current_music_id"), "biome_3", "Biome3 plays 'biome_3' music", logs)
	b3.queue_free()
	await process_frame

	logs.append("[PASS] MainMenu & Biome1/2/3 music hooks")


func _test_gameplay_sfx_and_boss_hooks(logs: Array[String]) -> void:
	var am := root.get_node_or_null("AudioManager")
	var rm := root.get_node_or_null("RunManager")
	if am == null or rm == null:
		return

	rm.call("start_run", 88888)
	am.call("play_biome_music", 1)

	var arena := Node2D.new()
	root.add_child(arena)

	var played_sfx: Array[String] = []
	var sfx_cb := func(sid: String) -> void: played_sfx.append(sid)
	am.connect("sfx_played", sfx_cb)

	# Brazier hooks
	var brazier_scene := load("res://scenes/props/Brazier.tscn") as PackedScene
	var brazier := brazier_scene.instantiate()
	arena.add_child(brazier)
	await process_frame
	brazier.call("interact")
	_assert_true("torch_relight" in played_sfx, "Brazier.interact() triggers torch_relight SFX", logs)
	brazier.call("extinguish")
	_assert_true("torch_extinguish" in played_sfx, "Brazier.extinguish() triggers torch_extinguish SFX", logs)

	# Player hurt hook
	var player_scene := load("res://scenes/Player.tscn") as PackedScene
	var player := player_scene.instantiate()
	player.position = Vector2(100, 200)
	arena.add_child(player)
	await process_frame
	player.call("receive_hit", 5, Vector2(140, 200), 90.0)
	_assert_true("player_hurt" in played_sfx, "Player.receive_hit() triggers player_hurt SFX", logs)

	# Boss hit & music switch + defeat restore
	var malakor_scene := load("res://scenes/enemies/MalakorBoss.tscn") as PackedScene
	var malakor := malakor_scene.instantiate()
	malakor.position = Vector2(300, 200)
	arena.add_child(malakor)
	await process_frame
	malakor.call("take_hit", {"damage": 20, "source_pos": Vector2(260, 200), "poise_damage": 1})
	_assert_eq(am.call("get_current_music_id"), "boss", "Hitting Malakor activates 'boss' music", logs)
	malakor.call("take_hit", {"damage": 1000, "source_pos": Vector2(260, 200), "ignore_invuln": true})
	_assert_true("boss_defeat" in played_sfx, "Malakor defeat triggers boss_defeat SFX", logs)
	_assert_eq(am.call("get_current_music_id"), "biome_1", "Malakor defeat restores biome_1 music", logs)

	am.disconnect("sfx_played", sfx_cb)
	arena.queue_free()
	await process_frame

	logs.append("[PASS] Brazier, Player hurt & Boss hit/music hooks")
