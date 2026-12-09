extends SceneTree

## Headless unit tests for GĐ3 backend seams:
## - AudioBusLayout (Master, SFX, Music) & DebugManager autoload
## - SaveDataCodec & SaveManager GĐ2 -> GĐ3 backward-compatibility (best_biome=3, runs_won, runs_played, discovered_lore, music_volume)
## - GameData GĐ3 (MAX_BIOME=3, TORCH_DRAIN_PER_SEC=1.8, Biome 3, 4 enemies + Elite, Boss Azrael, Lore, Shop biomes=[1,2,3], 4 GĐ1 weapons intact)
## - RunManager GĐ3 (1.8%/s drain, 3-biome progression 1->2->3->Victory, best_biome/best_run persistence)
## - DebugManager & DebugCommands API (debug/release guard, god_mode, torch_frozen, jump_to_biome, request_warp_room, torch/HP/cells)
##
## Run with:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path D:\Job\web-factory\projects\Hell_Gate\godot --script res://scripts/tests/test_gd3_backend.gd

const _GameData := preload("res://scripts/run/game_data.gd")
const _RunManager := preload("res://scripts/run/run_manager.gd")
const _SaveCodec := preload("res://scripts/save/save_data_codec.gd")
const _SaveManager := preload("res://scripts/save/save_manager.gd")
const _DebugManager := preload("res://scripts/debug/debug_manager.gd")
const _DebugCommands := preload("res://scripts/debug/debug_commands.gd")
const _MapGenerator := preload("res://scripts/map/map_generator.gd")

const TEST_SAVE_PATH := "user://test_gd3_backend_save.json"

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var logs: Array[String] = []

	_cleanup_test_save()
	_test_autoloads_and_audio_buses(logs)
	_test_save_backward_compat_gd2_to_gd3(logs)
	_test_save_manager_gd3_features(logs)
	_test_game_data_gd3(logs)
	_test_run_manager_gd3_torch_and_3biome_flow(logs)
	_test_debug_manager_and_commands(logs)
	_cleanup_test_save()
	_DebugManager.set_test_override_mode(-1)

	for line in logs:
		print(line)

	if _failures.size() > 0:
		push_error("GD3 backend tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD3 backend tests PASSED: %d/%d assertions" % [_passed, _passed])
		quit(0)


func _cleanup_test_save() -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))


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


func _assert_approx(actual: float, expected: float, eps: float, label: String, logs: Array[String]) -> void:
	if absf(actual - expected) <= eps:
		_passed += 1
	else:
		var msg := "%s (expected=%.4f, actual=%.4f)" % [label, expected, actual]
		_failures.append(msg)
		logs.append("[FAIL] %s" % msg)


func _test_autoloads_and_audio_buses(logs: Array[String]) -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	var sfx_idx := AudioServer.get_bus_index("SFX")
	var music_idx := AudioServer.get_bus_index("Music")
	_assert_eq(master_idx, 0, "AudioServer has Master bus at index 0", logs)
	_assert_true(sfx_idx >= 1, "AudioServer has SFX bus", logs)
	_assert_true(music_idx >= 1, "AudioServer has Music bus", logs)
	if music_idx >= 0:
		_assert_eq(AudioServer.get_bus_send(music_idx), &"Master", "Music bus sends to Master", logs)

	_assert_true(root.get_node_or_null("SaveManager") != null, "SaveManager autoload registered", logs)
	_assert_true(root.get_node_or_null("RunManager") != null, "RunManager autoload registered", logs)
	_assert_true(root.get_node_or_null("DebugManager") != null, "DebugManager autoload registered", logs)
	logs.append("[PASS] GĐ3 AudioBusLayout (Master/SFX/Music) & DebugManager autoload")


func _test_save_backward_compat_gd2_to_gd3(logs: Array[String]) -> void:
	# Exact GĐ2 save JSON (schema_version 1, missing best_biome, runs_won, runs_played, discovered_lore, music_volume)
	var gd2_json := JSON.stringify({
		"schema_version": 1,
		"cells": 120,
		"unlocked_blueprints": ["hellfire_greatsword"],
		"found_blueprints": ["hellfire_greatsword"],
		"blueprint_contributions": {"hellfire_greatsword": 60},
		"unlocked_mutations": ["ember_heart", "shadow_step"],
		"mutation_contributions": {"ember_heart": 35},
		"settings": {
			"master_volume": 0.70,
			"sfx_volume": 0.80,
			"fullscreen": true,
		},
		"best_run": {
			"best_time": 215.4,
			"best_kills": 31,
			"biomes_cleared": 2,
		},
		"last_layout_signature": "b2_old_sig",
	})

	var decoded := _SaveCodec.decode(gd2_json)
	_assert_eq(decoded.get("ok", false), true, "GĐ2 save JSON decodes cleanly in GĐ3", logs)
	var d: Dictionary = decoded.get("data", {})
	_assert_eq(d.get("cells", 0), 120, "GĐ2 cells preserved (120)", logs)
	_assert_eq(d.get("unlocked_blueprints", []), ["hellfire_greatsword"], "GĐ2 unlocked_blueprints preserved", logs)
	_assert_eq(d.get("unlocked_mutations", []), ["ember_heart", "shadow_step"], "GĐ2 unlocked_mutations preserved", logs)
	_assert_eq(d.get("discovered_lore", ["x"]), [], "missing discovered_lore defaults to []", logs)

	var settings: Dictionary = d.get("settings", {})
	_assert_approx(float(settings.get("master_volume", 0.0)), 0.70, 0.001, "GĐ2 master_volume preserved", logs)
	_assert_approx(float(settings.get("sfx_volume", 0.0)), 0.80, 0.001, "GĐ2 sfx_volume preserved", logs)
	_assert_approx(float(settings.get("music_volume", 0.0)), 0.75, 0.001, "missing music_volume defaults to 0.75", logs)
	_assert_eq(settings.get("fullscreen", false), true, "GĐ2 fullscreen preserved", logs)

	var best: Dictionary = d.get("best_run", {})
	_assert_approx(float(best.get("best_time", 0.0)), 215.4, 0.001, "GĐ2 best_time preserved", logs)
	_assert_eq(best.get("best_kills", 0), 31, "GĐ2 best_kills preserved", logs)
	_assert_eq(best.get("biomes_cleared", 0), 2, "GĐ2 biomes_cleared == 2 preserved", logs)
	_assert_eq(best.get("best_biome", 0), 2, "missing best_biome inherits GĐ2 biomes_cleared == 2", logs)
	_assert_eq(best.get("runs_won", -1), 0, "missing runs_won defaults to 0", logs)
	_assert_eq(best.get("runs_played", -1), 0, "missing runs_played defaults to 0", logs)

	# Biome 3 clamp (up to 3, not capped at 2)
	var b3_sanitized := _SaveCodec.sanitize({
		"discovered_lore": ["lore_b3_sanctum", "lore_b3_sanctum", ""],
		"settings": {"music_volume": 1.8},
		"best_run": {"biomes_cleared": 5, "best_biome": 9, "runs_won": 2, "runs_played": 4},
	})
	_assert_eq(b3_sanitized["discovered_lore"], ["lore_b3_sanctum"], "discovered_lore deduplicated & trimmed", logs)
	_assert_approx(float(b3_sanitized["settings"]["music_volume"]), 1.0, 0.001, "music_volume clamped to 1.0", logs)
	_assert_eq(b3_sanitized["best_run"]["biomes_cleared"], 3, "biomes_cleared clamped to MAX_BIOME=3", logs)
	_assert_eq(b3_sanitized["best_run"]["best_biome"], 3, "best_biome clamped to MAX_BIOME=3", logs)

	# update_best_run on Biome 3 death vs Biome 3 victory
	var after_b3_death := _SaveCodec.update_best_run(d, {
		"victory": false,
		"run_time": 310.0,
		"enemies_killed": 42,
		"biomes_cleared": 2,
		"biome_reached": 3,
	})
	_assert_eq(after_b3_death["best_run"]["best_biome"], 3, "death in Biome 3 updates best_biome to 3", logs)
	_assert_eq(after_b3_death["best_run"]["biomes_cleared"], 2, "death in Biome 3 keeps biomes_cleared == 2", logs)
	_assert_eq(after_b3_death["best_run"]["runs_played"], 1, "runs_played incremented to 1", logs)
	_assert_eq(after_b3_death["best_run"]["runs_won"], 0, "runs_won stays 0 on death", logs)

	var after_b3_win := _SaveCodec.update_best_run(after_b3_death, {
		"victory": true,
		"run_time": 180.0,
		"enemies_killed": 55,
		"biomes_cleared": 3,
		"biome_reached": 3,
	})
	_assert_eq(after_b3_win["best_run"]["biomes_cleared"], 3, "victory in Biome 3 sets biomes_cleared == 3", logs)
	_assert_eq(after_b3_win["best_run"]["best_biome"], 3, "victory in Biome 3 keeps best_biome == 3", logs)
	_assert_eq(after_b3_win["best_run"]["runs_played"], 2, "runs_played incremented to 2", logs)
	_assert_eq(after_b3_win["best_run"]["runs_won"], 1, "runs_won incremented to 1", logs)
	_assert_approx(float(after_b3_win["best_run"]["best_time"]), 180.0, 0.001, "victory updates faster best_time == 180.0", logs)
	logs.append("[PASS] SaveDataCodec GĐ2->GĐ3 backward compatibility & Biome 3 stats")


func _test_save_manager_gd3_features(logs: Array[String]) -> void:
	_cleanup_test_save()
	var master_idx := AudioServer.get_bus_index("Master")
	var sfx_idx := AudioServer.get_bus_index("SFX")
	var music_idx := AudioServer.get_bus_index("Music")
	var orig_master_db := AudioServer.get_bus_volume_db(master_idx)
	var orig_sfx_db := AudioServer.get_bus_volume_db(sfx_idx)
	var orig_music_db := AudioServer.get_bus_volume_db(music_idx)

	# Write raw GĐ2 JSON directly to disk and load via SaveManager
	var f := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	f.store_string("{\"schema_version\":1,\"cells\":77,\"best_run\":{\"best_kills\":14,\"biomes_cleared\":1}}")
	f.close()

	var sm := _SaveManager.new()
	sm.set_save_path(TEST_SAVE_PATH)
	sm.load_from_disk()
	_assert_eq(sm.get_cells(), 77, "SaveManager loads GĐ2 cells == 77", logs)
	_assert_eq(sm.get_best_run().get("best_biome", 0), 1, "SaveManager inherits best_biome == 1 from GĐ2 save", logs)

	sm.set_settings({"music_volume": 0.40})
	_assert_approx(db_to_linear(AudioServer.get_bus_volume_db(music_idx)), 0.40, 0.02, "SaveManager applies music_volume 0.40 to Music bus", logs)

	_assert_eq(sm.mark_lore_discovered("lore_b3_sanctum"), true, "mark_lore_discovered succeeds first time", logs)
	_assert_eq(sm.mark_lore_discovered("lore_b3_sanctum"), false, "mark_lore_discovered deduplicates", logs)
	_assert_true(sm.has_discovered_lore("lore_b3_sanctum"), "has_discovered_lore returns true", logs)

	_assert_eq(sm.record_biome_reached(3), 3, "record_biome_reached(3) sets best_biome == 3", logs)

	var sm_reload := _SaveManager.new()
	sm_reload.set_save_path(TEST_SAVE_PATH)
	sm_reload.load_from_disk()
	_assert_true(sm_reload.has_discovered_lore("lore_b3_sanctum"), "discovered_lore persists across reload", logs)
	_assert_approx(float(sm_reload.get_settings().get("music_volume", 0.0)), 0.40, 0.001, "music_volume persists across reload", logs)
	_assert_eq(sm_reload.get_best_run().get("best_biome", 0), 3, "best_biome == 3 persists across reload", logs)

	sm.free()
	sm_reload.free()
	AudioServer.set_bus_volume_db(master_idx, orig_master_db)
	AudioServer.set_bus_volume_db(sfx_idx, orig_sfx_db)
	AudioServer.set_bus_volume_db(music_idx, orig_music_db)
	logs.append("[PASS] SaveManager GĐ3 music_volume, lore discovery & best_biome persistence")


func _test_game_data_gd3(logs: Array[String]) -> void:
	_assert_eq(_GameData.MAX_BIOME, 3, "GameData.MAX_BIOME == 3", logs)
	_assert_approx(_GameData.TORCH_DRAIN_PER_SEC, 1.8, 0.001, "GameData.TORCH_DRAIN_PER_SEC == 1.8", logs)
	_assert_approx(_GameData.get_torch_drain_per_sec(3), 1.8, 0.001, "get_torch_drain_per_sec(3) == 1.8", logs)
	_assert_eq(_GameData.get_weapon_count(), 4, "GameData.WEAPONS keeps 4 original GĐ1 weapons", logs)

	var b3 := _GameData.get_biome_info(3)
	_assert_eq(b3.get("name_vi", ""), "Thánh Điện Lò Ngục", "Biome 3 name_vi == Thánh Điện Lò Ngục", logs)
	_assert_eq(b3.get("scene_path", ""), "res://scenes/Biome3.tscn", "Biome 3 scene_path == Biome3.tscn", logs)

	var b3_enemies := _GameData.get_enemies_for_biome(3)
	_assert_eq(b3_enemies.size(), 5, "Biome 3 has 5 enemies (4 regular + 1 Elite)", logs)
	_assert_eq(_GameData.get_enemy("cinder_knight").get("max_hp", 0), 105, "cinder_knight 105 HP", logs)
	_assert_eq(_GameData.get_enemy("wick_leech_imp").get("max_hp", 0), 54, "wick_leech_imp 54 HP", logs)
	_assert_eq(_GameData.get_enemy("blood_sigil_acolyte").get("max_hp", 0), 64, "blood_sigil_acolyte 64 HP", logs)
	_assert_eq(_GameData.get_enemy("obsidian_goliath").get("max_hp", 0), 135, "obsidian_goliath 135 HP", logs)
	var gatekeeper := _GameData.get_enemy("obsidian_gatekeeper")
	_assert_eq(gatekeeper.get("name_vi", ""), "Kẻ Gác Cổng Hắc Diện", "obsidian_gatekeeper name_vi", logs)
	_assert_eq(gatekeeper.get("max_hp", 0), 480, "obsidian_gatekeeper 480 HP", logs)
	_assert_eq(gatekeeper.get("is_elite", false), true, "obsidian_gatekeeper is_elite == true", logs)

	var azrael := _GameData.get_boss("azrael")
	_assert_eq(azrael.get("name_vi", ""), "Vua Nguyền Azrael", "Azrael name_vi == Vua Nguyền Azrael", logs)
	_assert_eq(azrael.get("max_hp", 0), 950, "Azrael max_hp == 950", logs)
	_assert_eq(azrael.get("phases", 0), 3, "Azrael has 3 phases", logs)
	_assert_eq(azrael.get("cells_drop", 0), 80, "Azrael drops 80 Cells", logs)
	_assert_eq(_GameData.get_cells_drop_for_enemy("azrael", 3).get("avg", 0), 80, "Azrael cells drop avg == 80", logs)
	_assert_eq(_GameData.get_cells_drop_for_enemy("obsidian_gatekeeper", 3).get("avg", 0), 34, "Obsidian Gatekeeper cells avg == 34", logs)

	_assert_eq(_GameData.get_shop_items_for_biome(3).size(), 5, "Biome 3 shop offers all 5 items", logs)
	_assert_eq(_GameData.get_all_lore_entries().size(), 3, "GameData has 3 Biome 3 lore entries", logs)
	_assert_eq(_GameData.get_copy("biome3_victory_title"), "PHÁ TAN CỔNG ĐỊA NGỤC", "biome3_victory_title copy present", logs)
	logs.append("[PASS] GameData GĐ3 (Biome 3, 4 regular + Elite, Azrael, Shop, Lore, 1.8%/s torch)")


func _test_run_manager_gd3_torch_and_3biome_flow(logs: Array[String]) -> void:
	_cleanup_test_save()
	var sm := _SaveManager.new()
	sm.set_save_path(TEST_SAVE_PATH)
	sm.load_from_disk()
	sm.unlock_mutation("ember_heart")

	var rm := _RunManager.new()
	rm.set_save_manager(sm)

	# 1. Torch rebalance: 1.8%/s default, 1.26%/s with ember_heart, 0.945%/s with sacred_oil + ember_heart
	rm.start_run(30303)
	rm.step(10.0)
	_assert_approx(rm.torch_fuel, 82.0, 0.01, "10s drains torch at 1.8%/s -> 82.0%", logs)

	rm.refill_torch("", false)
	rm.equip_mutation("ember_heart")
	rm.step(10.0)
	_assert_approx(rm.torch_fuel, 87.4, 0.01, "ember_heart drains at 1.26%/s -> 87.4% after 10s", logs)

	rm.add_run_cells(25)
	_assert_eq(rm.buy_shop_item("sacred_oil").get("ok", false), true, "sacred_oil purchased", logs)
	rm.step(10.0)
	_assert_approx(rm.torch_fuel, 90.55, 0.02, "sacred_oil + ember_heart drains at 0.945%/s -> 90.55% after 10s", logs)

	rm.drain_torch_direct(10.55)
	_assert_approx(rm.torch_fuel, 80.0, 0.02, "drain_torch_direct reduces torch directly", logs)

	# 2. Full 3-Biome run: Biome 1 -> Biome 2 -> Biome 3 -> Victory
	var banners: Array[Array] = []
	rm.banner_requested.connect(func(title: String, _body: String, _dur: float, btype: String) -> void:
		banners.append([title, btype])
	)

	rm.reset_run(true, 99901)
	rm.add_run_cells(40)
	_assert_eq(rm.reach_exit_gate("NEXT_BIOME"), false, "Biome 1 exit blocked before boss/elite defeated", logs)
	_assert_true([_GameData.get_copy("exit_locked"), "warning"] in banners, "Biome 1 exit_locked emits Cai Nguc Vo Dien warning", logs)

	rm.register_enemy_killed("malakor", true)
	_assert_eq(rm.reach_exit_gate("NEXT_BIOME"), true, "Biome 1 -> Biome 2 succeeds", logs)
	_assert_eq(rm.current_biome, 2, "current_biome == 2", logs)
	_assert_eq(sm.get_best_run().get("best_biome", 0), 2, "SaveManager best_biome updated to 2", logs)

	_assert_eq(rm.reach_exit_gate("NEXT_BIOME"), false, "Biome 2 exit blocked before Ashen Inquisitor defeated", logs)
	_assert_true([_GameData.get_copy("elite_biome2_exit_locked"), "warning"] in banners, "Biome 2 exit_locked emits Tham Phan Tro Tan warning", logs)

	rm.register_enemy_killed("ashen_inquisitor", true)
	rm.apply_damage(50) # HP = 50
	_assert_eq(rm.reach_exit_gate("NEXT_BIOME"), true, "Biome 2 -> Biome 3 succeeds", logs)
	_assert_eq(rm.current_biome, 3, "current_biome == 3", logs)
	_assert_eq(rm.biomes_cleared, 2, "biomes_cleared == 2 upon entering Biome 3", logs)
	_assert_eq(rm.player_hp, 90, "Biome 2 -> 3 transition heals +40% max HP (50 -> 90)", logs)
	_assert_approx(rm.torch_fuel, 100.0, 0.01, "Biome 2 -> 3 transition refills torch to 100%", logs)
	_assert_eq(sm.get_best_run().get("best_biome", 0), 3, "SaveManager best_biome updated to 3 on entering Biome 3", logs)
	_assert_true(["THÁNH ĐIỆN LÒ NGỤC", "biome_intro"] in banners, "Biome 3 transition emits biome3_title banner", logs)

	_assert_eq(rm.reach_exit_gate("VICTORY"), false, "Biome 3 exit blocked before Gatekeeper/Azrael defeated", logs)
	_assert_true([_GameData.get_copy("elite_biome3_exit_locked"), "warning"] in banners, "Biome 3 exit_locked emits elite_biome3_exit_locked warning", logs)

	# Cannot advance past MAX_BIOME == 3
	rm.register_enemy_killed("obsidian_gatekeeper", true)
	_assert_eq(rm.elite_defeated, true, "obsidian_gatekeeper sets elite_defeated", logs)
	_assert_true(["KẺ GÁC CỔNG HẮC DIỆN ĐÃ NGÃ XUỐNG", "elite_defeated"] in banners, "obsidian_gatekeeper emits Biome 3 Elite banner", logs)
	_assert_eq(rm.advance_to_next_biome(), false, "advance_to_next_biome blocked at MAX_BIOME == 3", logs)

	# Defeat Azrael & exit Biome 3 -> VICTORY
	rm.register_enemy_killed("azrael", true)
	_assert_eq(rm.boss_defeated, true, "Azrael sets boss_defeated", logs)
	_assert_true(["VUA NGUYỀN AZRAEL ĐÃ BỊ HẠ GỤC", "elite_defeated"] in banners, "Azrael emits boss_azrael_defeated banner", logs)
	_assert_eq(rm.reach_exit_gate("VICTORY"), true, "Biome 3 exit enters VICTORY", logs)
	_assert_eq(rm.run_state, _RunManager.RunState.VICTORY, "run_state == VICTORY", logs)
	_assert_eq(sm.get_cells(), 40, "40 run_cells banked on Biome 3 Victory", logs)
	_assert_eq(sm.get_best_run().get("biomes_cleared", 0), 3, "best_run biomes_cleared == 3", logs)
	_assert_eq(sm.get_best_run().get("best_biome", 0), 3, "best_run best_biome == 3", logs)
	_assert_eq(sm.get_best_run().get("runs_won", 0), 1, "best_run runs_won == 1", logs)
	_assert_eq(sm.get_best_run().get("runs_played", 0), 1, "best_run runs_played == 1", logs)

	rm.free()
	sm.free()
	logs.append("[PASS] RunManager GĐ3 torch rebalance (1.8%/s) & 3-Biome run flow (1->2->3->Victory)")


func _test_debug_manager_and_commands(logs: Array[String]) -> void:
	_cleanup_test_save()
	var sm := _SaveManager.new()
	sm.set_save_path(TEST_SAVE_PATH)
	sm.load_from_disk()
	var rm := _RunManager.new()
	rm.set_save_manager(sm)
	rm.start_run(555)

	var dm := _DebugManager.new()
	dm.set_run_manager(rm)
	dm.set_save_manager(sm)

	# 1. Release-mode guard test (override mode 0 = simulated release)
	_DebugManager.set_test_override_mode(0)
	_assert_eq(dm.is_debug_enabled(), false, "DebugManager disabled when release mode simulated", logs)
	_assert_eq(dm.set_god_mode(true), false, "set_god_mode blocked when disabled", logs)
	_assert_eq(dm.set_torch_frozen(true), false, "set_torch_frozen blocked when disabled", logs)
	_assert_eq(dm.jump_to_biome(3, false), false, "jump_to_biome blocked when disabled", logs)
	_assert_eq(dm.request_warp_room("BOSS").get("ok", true), false, "request_warp_room blocked when disabled", logs)
	_assert_eq(dm.set_torch(10.0), false, "set_torch blocked when disabled", logs)
	_assert_eq(dm.set_hp(10), false, "set_hp blocked when disabled", logs)
	_assert_eq(dm.add_run_cells(500), false, "add_run_cells blocked when disabled", logs)
	_assert_eq(rm.current_biome, 1, "RunManager biome untouched when debug disabled", logs)
	_assert_eq(rm.run_cells, 0, "RunManager cells untouched when debug disabled", logs)

	# 2. Enabled mode tests
	_DebugManager.set_test_override_mode(1)
	_assert_eq(dm.is_debug_enabled(), true, "DebugManager enabled when override == 1", logs)

	var jumped_biomes: Array[int] = []
	dm.biome_jump_requested.connect(func(b: int) -> void:
		jumped_biomes.append(b)
	)
	var warp_events: Array[String] = []
	dm.warp_room_requested.connect(func(rt: String, _p: Vector2, _info: Dictionary) -> void:
		warp_events.append(rt)
	)

	# God mode (method toggle + direct property setter)
	dm.god_mode = true
	_assert_eq(dm.god_mode, true, "direct dm.god_mode = true works", logs)
	dm.god_mode = false
	_assert_eq(dm.toggle_god_mode(), true, "toggle_god_mode -> true", logs)
	_assert_eq(dm.god_mode, true, "dm.god_mode == true", logs)
	_assert_eq(rm.debug_god_mode, true, "RunManager.debug_god_mode synced", logs)
	rm.apply_damage(999)
	_assert_eq(rm.player_hp, 100, "god_mode blocks all damage", logs)
	_assert_eq(rm.run_state, _RunManager.RunState.PLAYING, "god_mode prevents GAME_OVER", logs)
	rm.step(10.0)
	_assert_approx(rm.torch_fuel, 100.0, 0.01, "god_mode blocks torch drain during step()", logs)
	rm.drain_torch_direct(15.0)
	_assert_approx(rm.torch_fuel, 100.0, 0.01, "god_mode blocks drain_torch_direct()", logs)

	# Disabling God Mode restores normal damage + torch drain
	dm.set_god_mode(false)
	_assert_eq(rm.debug_god_mode, false, "set_god_mode(false) clears debug_god_mode", logs)
	rm.drain_torch_direct(10.0)
	_assert_approx(rm.torch_fuel, 90.0, 0.01, "disabling god_mode allows drain_torch_direct()", logs)
	rm.step(5.0)
	_assert_approx(rm.torch_fuel, 81.0, 0.01, "disabling god_mode allows torch drain during step()", logs)
	rm.apply_damage(20)
	_assert_eq(rm.player_hp, 80, "disabling god_mode allows apply_damage()", logs)
	dm.heal_full()
	dm.set_torch(100.0)
	dm.set_god_mode(true)

	# Torch frozen + set_torch
	_assert_eq(dm.set_torch(40.0), true, "set_torch(40.0) succeeds", logs)
	_assert_approx(rm.torch_fuel, 40.0, 0.01, "torch_fuel set to 40.0", logs)
	_assert_eq(dm.toggle_torch_frozen(), true, "toggle_torch_frozen -> true", logs)
	rm.step(15.0)
	_assert_approx(rm.torch_fuel, 40.0, 0.01, "torch_frozen prevents torch drain during step()", logs)
	rm.drain_torch_direct(10.0)
	_assert_approx(rm.torch_fuel, 40.0, 0.01, "torch_frozen prevents direct torch drain", logs)

	# HP & Cells
	_assert_eq(dm.set_hp(15), true, "set_hp(15) succeeds", logs)
	_assert_eq(rm.player_hp, 15, "player_hp == 15", logs)
	_assert_eq(dm.heal_full(), true, "heal_full() succeeds", logs)
	_assert_eq(rm.player_hp, 100, "heal_full restores player_hp to max_hp", logs)
	_assert_eq(dm.add_run_cells(150), true, "add_run_cells(150) succeeds", logs)
	_assert_eq(rm.run_cells, 150, "run_cells == 150", logs)
	_assert_eq(dm.set_run_cells(25), true, "set_run_cells(25) succeeds", logs)
	_assert_eq(rm.run_cells, 25, "run_cells == 25", logs)
	_assert_eq(dm.add_meta_cells(60), true, "add_meta_cells(60) succeeds", logs)
	_assert_eq(sm.get_cells(), 60, "SaveManager meta cells == 60", logs)

	# Jump Biome 1/2/3
	_assert_eq(dm.jump_to_biome(3, false), true, "jump_to_biome(3) succeeds", logs)
	_assert_eq(rm.current_biome, 3, "RunManager.current_biome == 3", logs)
	_assert_true(3 in jumped_biomes, "biome_jump_requested(3) emitted", logs)
	_assert_eq(dm.jump_to_biome(99, false), false, "jump_to_biome(99) rejected", logs)

	# Warp signal & DebugCommands layout math
	var warp_res := dm.request_warp_room("SHOP")
	_assert_eq(warp_res.get("ok", false), true, "request_warp_room('SHOP') succeeds", logs)
	_assert_true("SHOP" in warp_events, "warp_room_requested('SHOP') emitted", logs)

	var sample_layout := {
		"player_spawn": Vector2(80.0, 256.0),
		"exit_gate_pos": Vector2(2048.0, 256.0),
		"rooms": [
			{"room_id": "room_start", "room_type_name": "START", "tile_rect": Rect2i(1, 0, 22, 20)},
			{"room_id": "room_combat_0", "room_type_name": "COMBAT", "tile_rect": Rect2i(23, 0, 32, 20)},
			{"room_id": "room_rune_lock", "room_type_name": "RUNE_LOCK", "tile_rect": Rect2i(55, 0, 28, 20)},
			{"room_id": "room_shop", "room_type_name": "SHOP", "tile_rect": Rect2i(83, 0, 20, 20)},
			{"room_id": "room_secret", "room_type_name": "SECRET", "tile_rect": Rect2i(60, 0, 16, 20)},
			{"room_id": "room_boss", "room_type_name": "BOSS", "tile_rect": Rect2i(103, 0, 40, 20), "trigger_x": 1680.0},
			{"room_id": "room_exit", "room_type_name": "EXIT", "tile_rect": Rect2i(143, 0, 18, 20)},
		],
	}
	var w_start := _DebugCommands.compute_room_warp_position(sample_layout, "START")
	_assert_eq(w_start.get("pos", Vector2.ZERO), Vector2(80.0, 256.0), "DebugCommands START warp uses player_spawn", logs)
	var w_boss := _DebugCommands.compute_room_warp_position(sample_layout, "BOSS")
	_assert_eq(w_boss.get("pos", Vector2.ZERO), Vector2(1688.0, 256.0), "DebugCommands BOSS warp uses trigger_x + 8", logs)
	var w_rune := _DebugCommands.compute_room_warp_position(sample_layout, "RUNE")
	_assert_eq(w_rune.get("room_type", ""), "RUNE_LOCK", "DebugCommands normalizes RUNE -> RUNE_LOCK", logs)
	var w_exit := _DebugCommands.compute_room_warp_position(sample_layout, "EXIT")
	_assert_eq(w_exit.get("pos", Vector2.ZERO), Vector2(2024.0, 256.0), "DebugCommands EXIT warp places player before gate", logs)

	# Real MapGenerator layouts (BUG-GD3-02 & BUG-GD3-03): spawns dict + separate BOSS/ELITE + BOSS_OR_ELITE compat
	var real_b3 := _MapGenerator.generate_biome_layout(3, 12345)
	var b3_spawns: Dictionary = real_b3.get("spawns", {})
	var b3_start := _DebugCommands.compute_room_warp_position(real_b3, "START")
	_assert_eq(b3_start.get("pos", Vector2.ZERO), b3_spawns.get("player_spawn", Vector2.ZERO), "BUG-GD3-03: START warp reads layout['spawns']['player_spawn']", logs)
	var b3_exit := _DebugCommands.compute_room_warp_position(real_b3, "EXIT")
	var b3_gate_pos: Vector2 = b3_spawns.get("exit_gate", Vector2.ZERO)
	_assert_eq(b3_exit.get("pos", Vector2.ZERO), Vector2(b3_gate_pos.x - 24.0, 256.0), "BUG-GD3-03: EXIT warp reads layout['spawns']['exit_gate']", logs)

	var b3_boss := _DebugCommands.compute_room_warp_position(real_b3, "BOSS")
	_assert_eq(b3_boss.get("room_type", ""), "BOSS", "BUG-GD3-02: Biome 3 'BOSS' resolves directly to BOSS", logs)
	var b3_elite := _DebugCommands.compute_room_warp_position(real_b3, "ELITE")
	_assert_eq(b3_elite.get("room_type", ""), "ELITE", "BUG-GD3-02: Biome 3 'ELITE' resolves directly to ELITE", logs)
	var b3_compat := _DebugCommands.compute_room_warp_position(real_b3, "BOSS_OR_ELITE")
	_assert_eq(b3_compat.get("room_type", ""), "BOSS", "BUG-GD3-02: Biome 3 'BOSS_OR_ELITE' prefers BOSS over ELITE", logs)

	var real_b2 := _MapGenerator.generate_biome_layout(2, 12345)
	var b2_boss_fallback := _DebugCommands.compute_room_warp_position(real_b2, "BOSS")
	_assert_eq(b2_boss_fallback.get("room_type", ""), "ELITE", "BUG-GD3-02: Biome 2 'BOSS' falls back to ELITE", logs)
	var b2_compat := _DebugCommands.compute_room_warp_position(real_b2, "BOSS_OR_ELITE")
	_assert_eq(b2_compat.get("room_type", ""), "ELITE", "BUG-GD3-02: Biome 2 'BOSS_OR_ELITE' falls back to ELITE", logs)

	# Reset flags
	_assert_eq(dm.reset_debug_flags(), true, "reset_debug_flags succeeds", logs)
	_assert_eq(dm.god_mode, false, "reset_debug_flags clears god_mode", logs)
	_assert_eq(dm.torch_frozen, false, "reset_debug_flags clears torch_frozen", logs)
	_assert_eq(rm.debug_god_mode, false, "RunManager.debug_god_mode cleared", logs)
	_assert_eq(rm.debug_torch_frozen, false, "RunManager.debug_torch_frozen cleared", logs)

	_DebugManager.set_test_override_mode(-1)
	dm.free()
	rm.free()
	sm.free()
	logs.append("[PASS] DebugManager & DebugCommands API + release guard")
