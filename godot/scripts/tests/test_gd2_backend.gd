extends SceneTree

## Headless unit tests for GĐ2 backend seams:
## - InputMap (weapon_prev, pause + 11 GD0/GD1 actions) & AudioBusLayout (Master, SFX)
## - SaveDataCodec (Seam 9 pure JSON encode/decode/sanitize/best_run)
## - SaveManager (disk round-trip, auto-save, AudioServer/DisplayServer apply)
## - GameData GĐ2 tables (Malakor, Biome 2 enemies/elite, Shop 5 items, Blueprint #1, 3 Mutations, Cells drops)
## - RunManager GĐ2 flow (Biome 1 -> Biome 2 -> Victory, cycle_weapon_prev, shop, mutations, death resets run but keeps meta)
##
## Run with:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path D:\Job\web-factory\projects\Hell_Gate\godot --script res://scripts/tests/test_gd2_backend.gd

const _GameData := preload("res://scripts/run/game_data.gd")
const _RunManager := preload("res://scripts/run/run_manager.gd")
const _SaveCodec := preload("res://scripts/save/save_data_codec.gd")
const _SaveManager := preload("res://scripts/save/save_manager.gd")

const TEST_SAVE_PATH := "user://test_gd2_backend_save.json"

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var logs: Array[String] = []

	_cleanup_test_save()
	_test_input_map_and_audio_buses(logs)
	_test_save_data_codec(logs)
	_test_save_manager_round_trip(logs)
	_test_game_data_gd2(logs)
	_test_run_manager_gd2_progression_and_death_meta(logs)
	_cleanup_test_save()

	for line in logs:
		print(line)

	if _failures.size() > 0:
		push_error("GD2 backend tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD2 backend tests PASSED: %d/%d assertions" % [_passed, _passed])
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


func _test_input_map_and_audio_buses(logs: Array[String]) -> void:
	var required_actions := [
		"move_left", "move_right", "jump", "dodge", "attack",
		"weapon_1", "weapon_2", "weapon_3", "weapon_4", "weapon_5", "weapon_next", "interact",
		"weapon_prev", "pause",
	]
	for action in required_actions:
		_assert_true(InputMap.has_action(action), "InputMap has action '%s'" % action, logs)
		_assert_true(InputMap.action_get_events(action).size() > 0, "InputMap '%s' has events" % action, logs)

	var w5_events := InputMap.action_get_events("weapon_5")
	var w5_ev := w5_events[0] as InputEventKey if w5_events.size() > 0 else null
	_assert_true(w5_ev != null and w5_ev.physical_keycode == KEY_5, "weapon_5 bound to 5", logs)

	var prev_ev := InputMap.action_get_events("weapon_prev")[0] as InputEventKey
	_assert_true(prev_ev != null and prev_ev.physical_keycode == KEY_R, "weapon_prev bound to R", logs)

	var pause_ev := InputMap.action_get_events("pause")[0] as InputEventKey
	_assert_true(pause_ev != null and pause_ev.physical_keycode == KEY_ESCAPE, "pause bound to Esc", logs)

	var master_idx := AudioServer.get_bus_index("Master")
	var sfx_idx := AudioServer.get_bus_index("SFX")
	_assert_eq(master_idx, 0, "AudioServer has Master bus at index 0", logs)
	_assert_true(sfx_idx >= 1, "AudioServer has SFX bus", logs)
	if sfx_idx >= 0:
		_assert_eq(AudioServer.get_bus_send(sfx_idx), &"Master", "SFX bus sends to Master", logs)

	_assert_true(root.get_node_or_null("SaveManager") != null, "SaveManager autoload registered", logs)
	logs.append("[PASS] InputMap (GD0+GD1+GD2), AudioBusLayout (Master/SFX) & SaveManager autoload")


func _test_save_data_codec(logs: Array[String]) -> void:
	var def := _SaveCodec.create_default()
	_assert_eq(def.get("schema_version", 0), 1, "default schema_version == 1", logs)
	_assert_eq(def.get("cells", -1), 0, "default cells == 0", logs)
	_assert_eq(def.get("unlocked_blueprints", ["x"]), [], "default unlocked_blueprints == []", logs)
	_assert_eq(def.get("unlocked_mutations", ["x"]), [], "default unlocked_mutations == []", logs)
	_assert_eq(def.get("last_layout_signature", "x"), "", "default last_layout_signature == ''", logs)

	var def_settings: Dictionary = def.get("settings", {})
	_assert_approx(float(def_settings.get("master_volume", 0.0)), 0.85, 0.001, "default master_volume == 0.85", logs)
	_assert_approx(float(def_settings.get("sfx_volume", 0.0)), 0.90, 0.001, "default sfx_volume == 0.90", logs)
	_assert_eq(def_settings.get("fullscreen", true), false, "default fullscreen == false", logs)

	var def_best: Dictionary = def.get("best_run", {})
	_assert_approx(float(def_best.get("best_time", -1.0)), 0.0, 0.001, "default best_time == 0.0", logs)
	_assert_eq(def_best.get("best_kills", -1), 0, "default best_kills == 0", logs)
	_assert_eq(def_best.get("biomes_cleared", -1), 0, "default biomes_cleared == 0", logs)

	# Round-trip encode/decode + sanitization
	var custom := {
		"schema_version": 1,
		"cells": 42,
		"unlocked_blueprints": ["hellfire_greatsword", "hellfire_greatsword", ""],
		"unlocked_mutations": ["ember_heart", "blood_ignite"],
		"settings": {
			"master_volume": 0.60,
			"sfx_volume": 1.50, # clamped to 1.0
			"fullscreen": true,
		},
		"best_run": {
			"best_time": 185.5,
			"best_kills": 27,
			"biomes_cleared": 2,
		},
		"last_layout_signature": "b1_s0_c1_c2_shop_boss",
	}
	var encoded := _SaveCodec.encode(custom)
	var decoded := _SaveCodec.decode(encoded)
	_assert_eq(decoded.get("ok", false), true, "SaveDataCodec.decode valid JSON returns ok=true", logs)
	var d: Dictionary = decoded.get("data", {})
	_assert_eq(d.get("cells", 0), 42, "round-trip cells == 42", logs)
	_assert_eq(d.get("unlocked_blueprints", []), ["hellfire_greatsword"], "round-trip deduplicates & drops empty blueprints", logs)
	_assert_eq(d.get("unlocked_mutations", []), ["ember_heart", "blood_ignite"], "round-trip preserves unlocked_mutations", logs)
	_assert_approx(float(d["settings"]["master_volume"]), 0.60, 0.001, "round-trip master_volume == 0.60", logs)
	_assert_approx(float(d["settings"]["sfx_volume"]), 1.0, 0.001, "round-trip clamps sfx_volume to 1.0", logs)
	_assert_eq(d["settings"]["fullscreen"], true, "round-trip fullscreen == true", logs)
	_assert_approx(float(d["best_run"]["best_time"]), 185.5, 0.001, "round-trip best_time == 185.5", logs)
	_assert_eq(d["best_run"]["best_kills"], 27, "round-trip best_kills == 27", logs)
	_assert_eq(d["best_run"]["biomes_cleared"], 2, "round-trip biomes_cleared == 2", logs)
	_assert_eq(d.get("last_layout_signature", ""), "b1_s0_c1_c2_shop_boss", "round-trip last_layout_signature", logs)

	# Corrupt & partial JSON fallback
	var corrupt := _SaveCodec.decode("{invalid_json!!!")
	_assert_eq(corrupt.get("ok", true), false, "corrupt JSON returns ok=false", logs)
	_assert_eq(corrupt["data"]["cells"], 0, "corrupt JSON falls back to default cells=0", logs)

	var empty_dec := _SaveCodec.decode("   ")
	_assert_eq(empty_dec.get("ok", true), false, "empty JSON returns ok=false", logs)

	var partial := _SaveCodec.decode("{\"cells\": -15, \"settings\": {\"master_volume\": -0.5}}")
	_assert_eq(partial.get("ok", false), true, "partial JSON decodes ok=true", logs)
	_assert_eq(partial["data"]["cells"], 0, "negative cells clamped to 0", logs)
	_assert_approx(float(partial["data"]["settings"]["master_volume"]), 0.0, 0.001, "negative volume clamped to 0.0", logs)
	_assert_approx(float(partial["data"]["settings"]["sfx_volume"]), 0.90, 0.001, "missing sfx_volume falls back to 0.90", logs)

	# update_best_run rules
	var b1 := _SaveCodec.update_best_run(def, {"victory": false, "run_time": 40.0, "enemies_killed": 12, "biomes_cleared": 1})
	_assert_approx(float(b1["best_run"]["best_time"]), 0.0, 0.001, "defeat does not set best_time", logs)
	_assert_eq(b1["best_run"]["best_kills"], 12, "defeat updates best_kills", logs)
	_assert_eq(b1["best_run"]["biomes_cleared"], 1, "defeat updates biomes_cleared", logs)

	var b2 := _SaveCodec.update_best_run(b1, {"victory": true, "run_time": 210.0, "enemies_killed": 25, "biomes_cleared": 2})
	_assert_approx(float(b2["best_run"]["best_time"]), 210.0, 0.001, "first victory sets best_time=210.0", logs)
	var b3 := _SaveCodec.update_best_run(b2, {"victory": true, "run_time": 260.0, "enemies_killed": 20, "biomes_cleared": 2})
	_assert_approx(float(b3["best_run"]["best_time"]), 210.0, 0.001, "slower victory preserves faster best_time=210.0", logs)
	_assert_eq(b3["best_run"]["best_kills"], 25, "lower kills preserves best_kills=25", logs)
	var b4 := _SaveCodec.update_best_run(b3, {"victory": true, "run_time": 175.0, "enemies_killed": 30, "biomes_cleared": 2, "layout_signature": "sig_v4"})
	_assert_approx(float(b4["best_run"]["best_time"]), 175.0, 0.001, "faster victory updates best_time=175.0", logs)
	_assert_eq(b4["last_layout_signature"], "sig_v4", "update_best_run updates last_layout_signature", logs)

	logs.append("[PASS] SaveDataCodec round-trip, validation & best_run")


func _test_save_manager_round_trip(logs: Array[String]) -> void:
	# Preserve live AudioServer bus state to restore after test
	var master_idx := AudioServer.get_bus_index("Master")
	var sfx_idx := AudioServer.get_bus_index("SFX")
	var orig_master_db := AudioServer.get_bus_volume_db(master_idx)
	var orig_sfx_db := AudioServer.get_bus_volume_db(sfx_idx)

	var sm1 := _SaveManager.new()
	sm1.set_save_path(TEST_SAVE_PATH)
	sm1.load_from_disk()
	_assert_eq(sm1.get_cells(), 0, "fresh SaveManager starts with 0 cells", logs)

	# Auto-save on settings change + AudioServer apply
	sm1.set_settings({"master_volume": 0.50, "sfx_volume": 0.25, "fullscreen": true})
	_assert_true(FileAccess.file_exists(TEST_SAVE_PATH), "set_settings auto-saves to disk", logs)
	_assert_approx(db_to_linear(AudioServer.get_bus_volume_db(master_idx)), 0.50, 0.02, "AudioServer Master bus applied 0.50", logs)
	_assert_approx(db_to_linear(AudioServer.get_bus_volume_db(sfx_idx)), 0.25, 0.02, "AudioServer SFX bus applied 0.25", logs)
	_assert_eq(sm1.is_fullscreen_applied(), true, "DisplayServer fullscreen flag tracked", logs)

	# Partial blueprint contribution (60 Cells) + mutation unlock auto-save
	sm1.add_cells(100)
	var c1: Dictionary = sm1.contribute_blueprint("hellfire_greatsword", 35, 60)
	_assert_eq(c1.get("ok", false), true, "partial blueprint contribution 35/60 succeeds", logs)
	_assert_eq(c1.get("unlocked", true), false, "not unlocked yet at 35/60", logs)
	_assert_eq(sm1.get_cells(), 65, "cells reduced 100 -> 65", logs)

	var c2: Dictionary = sm1.contribute_blueprint("hellfire_greatsword", 40, 60)
	_assert_eq(c2.get("ok", false), true, "completing blueprint contribution succeeds", logs)
	_assert_eq(c2.get("unlocked", false), true, "unlocked at 60/60", logs)
	_assert_eq(c2.get("spent", 0), 25, "only spent remaining 25 cells", logs)
	_assert_eq(sm1.get_cells(), 40, "cells reduced 65 -> 40", logs)

	_assert_eq(sm1.purchase_mutation("ember_heart", 35), true, "purchase ember_heart for 35 cells succeeds", logs)
	_assert_eq(sm1.get_cells(), 5, "cells reduced 40 -> 5", logs)
	_assert_eq(sm1.purchase_mutation("blood_ignite", 40), false, "purchase blood_ignite rejected when cells < 40", logs)

	sm1.record_run_end({
		"victory": true,
		"run_time": 199.2,
		"enemies_killed": 33,
		"biomes_cleared": 2,
		"layout_signature": "b1_a_b_c|b2_d_e",
		"bank_cells": 10,
	})

	# Reload from disk into brand new SaveManager instance
	var sm2 := _SaveManager.new()
	sm2.set_save_path(TEST_SAVE_PATH)
	sm2.load_from_disk()
	sm2.apply_settings()

	_assert_eq(sm2.get_cells(), 15, "reloaded cells == 15 (5 + 10 banked)", logs)
	_assert_true(sm2.has_blueprint("hellfire_greatsword"), "reloaded blueprint hellfire_greatsword unlocked", logs)
	_assert_true(sm2.has_mutation("ember_heart"), "reloaded mutation ember_heart unlocked", logs)
	_assert_true(not sm2.has_mutation("blood_ignite"), "unpurchased mutation stays locked", logs)
	_assert_approx(float(sm2.get_settings().get("master_volume", 0.0)), 0.50, 0.001, "reloaded master_volume == 0.50", logs)
	_assert_eq(sm2.get_settings().get("fullscreen", false), true, "reloaded fullscreen == true", logs)
	_assert_approx(float(sm2.get_best_run().get("best_time", 0.0)), 199.2, 0.01, "reloaded best_time == 199.2", logs)
	_assert_eq(sm2.get_best_run().get("best_kills", 0), 33, "reloaded best_kills == 33", logs)
	_assert_eq(sm2.get_best_run().get("biomes_cleared", 0), 2, "reloaded biomes_cleared == 2", logs)
	_assert_eq(sm2.get_last_layout_signature(), "b1_a_b_c|b2_d_e", "reloaded last_layout_signature", logs)

	sm1.free()
	sm2.free()

	# Restore live audio bus dB
	AudioServer.set_bus_volume_db(master_idx, orig_master_db)
	AudioServer.set_bus_volume_db(sfx_idx, orig_sfx_db)
	logs.append("[PASS] SaveManager disk round-trip, partial blueprint, auto-save & AudioServer")


func _test_game_data_gd2(logs: Array[String]) -> void:
	# Malakor Boss
	var malakor := _GameData.get_boss("malakor")
	_assert_eq(malakor.get("name_vi", ""), "Đại Cai Ngục Malakor", "Malakor name_vi", logs)
	_assert_eq(malakor.get("max_hp", 0), 650, "Malakor max_hp == 650", logs)
	_assert_eq(malakor.get("phases", 0), 3, "Malakor has 3 phases", logs)
	_assert_eq(malakor.get("cells_drop", 0), 45, "Malakor drops 45 Cells", logs)
	_assert_eq(malakor.get("drops_blueprint", ""), "hellfire_greatsword", "Malakor drops hellfire_greatsword", logs)

	# Biome 2 enemies & elite
	var b2 := _GameData.get_biome2_enemies()
	_assert_eq(b2.size(), 4, "Biome 2 has 4 enemies (3 regular + 1 Elite)", logs)
	_assert_eq(_GameData.get_enemy("crypt_spearman").get("max_hp", 0), 60, "crypt_spearman 60 HP", logs)
	_assert_eq(_GameData.get_enemy("lantern_wraith").get("max_hp", 0), 42, "lantern_wraith 42 HP", logs)
	_assert_eq(_GameData.get_enemy("cursed_bell_bearer").get("max_hp", 0), 85, "cursed_bell_bearer 85 HP", logs)
	var inq := _GameData.get_enemy("ashen_inquisitor")
	_assert_eq(inq.get("max_hp", 0), 360, "ashen_inquisitor 360 HP", logs)
	_assert_eq(inq.get("is_elite", false), true, "ashen_inquisitor is_elite == true", logs)

	# Shop items (5 items)
	var shop_all := _GameData.get_all_shop_items()
	_assert_eq(shop_all.size(), 5, "Shop has 5 items", logs)
	_assert_eq(_GameData.get_shop_item("crimson_vial").get("cost", 0), 20, "crimson_vial == 20 Cells", logs)
	_assert_eq(_GameData.get_shop_item("sacred_oil").get("cost", 0), 25, "sacred_oil == 25 Cells", logs)
	_assert_eq(_GameData.get_shop_item("vitality_charm").get("cost", 0), 30, "vitality_charm == 30 Cells", logs)
	_assert_eq(_GameData.get_shop_item("soul_whetstone").get("cost", 0), 35, "soul_whetstone == 35 Cells", logs)
	_assert_eq(_GameData.get_shop_item("elixir_of_ember").get("cost", 0), 40, "elixir_of_ember == 40 Cells", logs)
	_assert_eq(_GameData.get_shop_items_for_biome(1).size(), 4, "Biome 1 shop offers 4 items", logs)
	_assert_eq(_GameData.get_shop_items_for_biome(2).size(), 5, "Biome 2 shop offers 5 items", logs)

	# Blueprint #1
	var bp := _GameData.get_blueprint("hellfire_greatsword")
	_assert_eq(bp.get("name_vi", ""), "Đại Kiếm Lửa Ngục", "Blueprint #1 name_vi", logs)
	_assert_eq(bp.get("unlock_cost", 0), 60, "Blueprint #1 cost == 60 Cells", logs)
	var bp_w := _GameData.get_blueprint_weapon("hellfire_greatsword")
	_assert_eq(bp_w.get("damages", []), [32, 48], "Hellfire Greatsword damages [32, 48]", logs)

	# 3 Mutations
	var muts := _GameData.get_all_mutations()
	_assert_eq(muts.size(), 3, "GameData has 3 Mutations", logs)
	_assert_eq(_GameData.get_mutation("ember_heart").get("unlock_cost", 0), 35, "ember_heart cost == 35", logs)
	_assert_eq(_GameData.get_mutation("blood_ignite").get("unlock_cost", 0), 40, "blood_ignite cost == 40", logs)
	_assert_eq(_GameData.get_mutation("shadow_step").get("unlock_cost", 0), 45, "shadow_step cost == 45", logs)

	# Cells drops
	_assert_eq(_GameData.get_cells_drop_range("biome1_boss").get("avg", 0), 45, "biome1_boss drops 45 Cells", logs)
	_assert_eq(_GameData.get_cells_drop_range("secret_chest").get("min", 0), 15, "secret_chest min == 15 Cells", logs)
	_assert_eq(_GameData.get_cells_drop_for_enemy("ashen_inquisitor", 2).get("max", 0), 28, "ashen_inquisitor max == 28 Cells", logs)

	logs.append("[PASS] GameData GĐ2 tables (Boss Malakor, Biome 2, Shop, Blueprint #1, 3 Mutations, Cells)")


func _test_run_manager_gd2_progression_and_death_meta(logs: Array[String]) -> void:
	_cleanup_test_save()
	var sm := _SaveManager.new()
	sm.set_save_path(TEST_SAVE_PATH)
	sm.load_from_disk()
	sm.unlock_mutation("ember_heart")
	sm.unlock_mutation("blood_ignite")
	sm.unlock_mutation("shadow_step")

	var rm := _RunManager.new()
	rm.set_save_manager(sm)

	# 1. Start run with seed, check cycle_weapon_prev before blueprint unlock
	rm.start_run(12345)
	_assert_eq(rm.run_seed, 12345, "run_seed == 12345", logs)
	_assert_eq(rm.current_biome, 1, "starts in Biome 1", logs)
	_assert_eq(rm.cycle_weapon_prev(), 3, "cycle_weapon_prev wraps 0 -> 3", logs)
	_assert_eq(rm.cycle_weapon_prev(), 2, "cycle_weapon_prev 3 -> 2", logs)
	_assert_eq(rm.select_weapon(4), false, "slot 4 locked before blueprint unlock", logs)

	# 2. Run cells, Shop, and Mutation equip
	rm.add_run_cells(100)
	_assert_eq(rm.run_cells, 100, "add_run_cells == 100", logs)
	_assert_eq(rm.buy_shop_item("elixir_of_ember").get("ok", true), false, "elixir_of_ember blocked in Biome 1", logs)
	_assert_eq(rm.buy_shop_item("vitality_charm").get("ok", false), true, "vitality_charm purchased in Biome 1", logs)
	_assert_eq(rm.max_hp, 125, "vitality_charm raises max_hp 100 -> 125", logs)
	_assert_eq(rm.run_cells, 70, "run_cells reduced 100 -> 70", logs)
	_assert_eq(rm.shop_purchases.get("vitality_charm", 0), 1, "shop_purchases tracks vitality_charm", logs)

	_assert_eq(rm.equip_mutation("ember_heart"), true, "equip ember_heart succeeds", logs)
	_assert_eq(rm.equip_mutation("blood_ignite"), true, "equip blood_ignite succeeds", logs)
	_assert_eq(rm.equip_mutation("ember_heart"), false, "duplicate mutation blocked", logs)
	_assert_eq(rm.active_mutations.size(), 2, "2 active mutations equipped", logs)

	# Ember Heart slows torch drain by 30% (2.5 * 0.7 = 1.75/s -> 4s = 7.0 drain)
	rm.torch_drain_override = 2.5
	rm.step(4.0)
	_assert_approx(rm.torch_fuel, 93.0, 0.01, "ember_heart slows torch drain to 1.75%/s", logs)
	rm.torch_drain_override = -1.0

	# 3. Death resets run state (loses run_cells, active_mutations, shop_purchases), keeps meta
	rm.apply_damage(999)
	_assert_eq(rm.run_state, _RunManager.RunState.GAME_OVER, "lethal damage enters GAME_OVER", logs)
	_assert_eq(rm.run_cells, 0, "death loses unsubmitted run_cells", logs)
	_assert_eq(rm.active_mutations.size(), 0, "death clears active_mutations", logs)
	_assert_eq(rm.shop_purchases.size(), 0, "death clears shop_purchases", logs)
	_assert_true(sm.has_mutation("ember_heart"), "meta unlocked_mutations preserved after death", logs)

	# 4. Run 2: Biome 1 -> Malakor -> Biome 2 -> Ashen Inquisitor -> Victory
	rm.reset_run(true, 67890)
	_assert_eq(rm.current_biome, 1, "new run resets to Biome 1", logs)
	_assert_eq(rm.max_hp, 100, "new run resets max_hp to 100", logs)
	rm.add_run_cells(50)
	rm.set_layout_signature("b1_sig_01")
	_assert_eq(sm.get_last_layout_signature(), "b1_sig_01", "set_layout_signature saves to SaveManager", logs)

	# Defeat Biome 1 Elite in a quick check (before Malakor) to confirm Biome 1 Elite banner stays distinct
	var b1_elite_banners: Array[String] = []
	rm.banner_requested.connect(func(title: String, _body: String, _dur: float, btype: String) -> void:
		if btype == "elite_defeated":
			b1_elite_banners.append(title)
	)
	rm.register_enemy_killed("faceless_warden", true)
	_assert_true("CAI NGỤC VÔ DIỆN ĐÃ NGÃ XUỐNG" in b1_elite_banners, "faceless_warden emits Biome 1 Elite banner", logs)

	# Defeat Malakor -> unlocks Biome 1 exit & marks hellfire_greatsword found
	rm.register_enemy_killed("malakor", true)
	_assert_eq(rm.boss_defeated, true, "Malakor kill sets boss_defeated", logs)
	_assert_true(sm.is_blueprint_found("hellfire_greatsword"), "Malakor marks hellfire_greatsword found", logs)

	# Advance Biome 1 -> Biome 2
	rm.apply_damage(50) # HP = 50/100
	rm.step(10.0) # Torch = 75%
	_assert_eq(rm.reach_exit_gate("NEXT_BIOME"), true, "NEXT_BIOME advances Biome 1 -> Biome 2", logs)
	_assert_eq(rm.run_state, _RunManager.RunState.PLAYING, "remains PLAYING in Biome 2", logs)
	_assert_eq(rm.current_biome, 2, "current_biome == 2", logs)
	_assert_eq(rm.boss_defeated, false, "biome transition resets boss_defeated", logs)
	_assert_eq(rm.elite_defeated, false, "biome transition resets elite_defeated", logs)
	_assert_eq(rm.player_hp, 90, "biome transition heals +40% max_hp (50 -> 90)", logs)
	_assert_approx(rm.torch_fuel, 100.0, 0.01, "biome transition refills torch to 100%", logs)

	# Unlock hellfire_greatsword at Soul Forge & test 5th weapon slot
	sm.add_cells(60)
	_assert_eq(sm.purchase_blueprint("hellfire_greatsword", 60), true, "unlock hellfire_greatsword with 60 Cells", logs)
	_assert_eq(rm.get_available_weapon_count(), 5, "available weapon count becomes 5", logs)
	_assert_eq(rm.select_weapon(4), true, "slot 4 selectable after blueprint unlock", logs)
	_assert_eq(rm.get_current_weapon().get("id", ""), "hellfire_greatsword", "slot 4 is hellfire_greatsword", logs)

	# Biome 2 Shop allows elixir_of_ember
	_assert_eq(rm.buy_shop_item("elixir_of_ember").get("ok", false), true, "elixir_of_ember allowed in Biome 2", logs)
	_assert_eq(rm.player_hp, 100, "elixir_of_ember full-heals to 100", logs)
	_assert_eq(rm.run_cells, 10, "run_cells reduced 50 -> 10", logs)

	# Defeat Biome 2 Elite & reach Victory (verify Biome 2 Elite banner title)
	var elite_banners: Array[String] = []
	rm.banner_requested.connect(func(title: String, _body: String, _dur: float, btype: String) -> void:
		if btype == "elite_defeated":
			elite_banners.append(title)
	)
	rm.register_enemy_killed("ashen_inquisitor", true)
	_assert_eq(rm.elite_defeated, true, "ashen_inquisitor sets elite_defeated", logs)
	_assert_true("THẨM PHÁN TRO TÀN ĐÃ NGÃ XUỐNG" in elite_banners, "ashen_inquisitor emits Biome 2 Elite banner", logs)
	_assert_eq(rm.reach_exit_gate(), true, "Biome 2 exit enters VICTORY", logs)
	_assert_eq(rm.run_state, _RunManager.RunState.VICTORY, "run_state == VICTORY", logs)
	_assert_eq(sm.get_cells(), 10, "remaining 10 run_cells banked into SaveManager on Victory", logs)
	_assert_eq(sm.get_best_run().get("biomes_cleared", 0), 2, "best_run records biomes_cleared == 2", logs)

	rm.free()
	sm.free()
	logs.append("[PASS] RunManager GĐ2 progression, shop, mutations, death reset vs meta & Biome 1 -> 2 -> Victory")
