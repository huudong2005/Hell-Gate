extends SceneTree

## Headless unit tests for GĐ1 backend seams (GameData, RunManager, InputMap).
## Run with:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path D:\Job\web-factory\projects\Hell_Gate\godot --script res://scripts/tests/test_gd1_seams.gd

const _GameData := preload("res://scripts/run/game_data.gd")
const _RunManager := preload("res://scripts/run/run_manager.gd")

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	var summary := run_all()
	for line in summary["logs"]:
		print(line)
	if summary["failed"] > 0:
		push_error("GD1 seam tests FAILED: %d passed, %d failed" % [summary["passed"], summary["failed"]])
		quit(1)
	else:
		print("GD1 seam tests PASSED: %d/%d assertions" % [summary["passed"], summary["passed"]])
		quit(0)


func run_all() -> Dictionary:
	_failures.clear()
	_passed = 0
	var logs: Array[String] = []

	_test_input_map_actions(logs)
	_test_game_data_weapons(logs)
	_test_game_data_enemies(logs)
	_test_run_manager_lifecycle_and_death(logs)
	_test_run_manager_victory_and_reset(logs)
	_test_run_manager_torch_and_braziers(logs)
	_test_run_manager_weapon_switching(logs)

	return {
		"passed": _passed,
		"failed": _failures.size(),
		"failures": _failures.duplicate(),
		"logs": logs,
	}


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


func _test_input_map_actions(logs: Array[String]) -> void:
	var required_actions := [
		"move_left", "move_right", "jump", "dodge", "attack",
		"weapon_1", "weapon_2", "weapon_3", "weapon_4", "weapon_next", "interact",
	]
	for action in required_actions:
		_assert_true(InputMap.has_action(action), "InputMap has action '%s'" % action, logs)
		_assert_true(InputMap.action_get_events(action).size() > 0, "InputMap '%s' has events" % action, logs)
	_assert_eq(InputMap.action_get_events("weapon_next").size(), 2, "weapon_next bound to Q and Tab", logs)
	logs.append("[PASS] InputMap GD0 + GD1 actions")


func _test_game_data_weapons(logs: Array[String]) -> void:
	_assert_eq(_GameData.get_weapon_count(), 4, "GameData has 4 weapons", logs)

	var w0 := _GameData.get_weapon(0)
	_assert_eq(w0.get("id", ""), "warden_blade", "slot 0 id == warden_blade", logs)
	_assert_eq(w0.get("name_vi", ""), "Kiếm Gác Ngục", "slot 0 name_vi == Kiếm Gác Ngục", logs)
	_assert_eq(int(w0.get("combo_count", 0)), 6, "Kiếm Gác Ngục combo_count == 6", logs)
	_assert_eq(w0.get("damages", []), [14, 15, 17, 19, 22, 28], "Kiếm Gác Ngục damages [14, 15, 17, 19, 22, 28]", logs)

	var w1 := _GameData.get_weapon(1)
	_assert_eq(w1.get("id", ""), "blackbone_crossbow", "slot 1 id == blackbone_crossbow", logs)
	_assert_eq(w1.get("name_vi", ""), "Nỏ Xương Đen", "slot 1 name_vi == Nỏ Xương Đen", logs)
	_assert_eq(w1.get("damages", []), [22], "Nỏ Xương Đen damage [22]", logs)
	_assert_approx(float(w1.get("projectile_speed", 0.0)), 380.0, 0.01, "Nỏ projectile_speed == 380", logs)
	_assert_approx(float(w1.get("projectile_range", 0.0)), 360.0, 0.01, "Nỏ projectile_range == 360", logs)

	var w2 := _GameData.get_weapon(2)
	_assert_eq(w2.get("id", ""), "twin_shadowfangs", "slot 2 id == twin_shadowfangs", logs)
	_assert_eq(w2.get("name_vi", ""), "Song Đao Bóng Tối", "slot 2 name_vi == Song Đao Bóng Tối", logs)
	_assert_eq(w2.get("damages", []), [8, 8, 10, 18], "Song Đao damages [8, 8, 10, 18]", logs)
	_assert_approx(float(w2.get("crit_multiplier", 0.0)), 1.75, 0.001, "Song Đao crit == 1.75", logs)

	var w3 := _GameData.get_weapon(3)
	_assert_eq(w3.get("id", ""), "executioner_cleaver", "slot 3 id == executioner_cleaver", logs)
	_assert_eq(w3.get("name_vi", ""), "Rìu Phán Xử", "slot 3 name_vi == Rìu Phán Xử", logs)
	_assert_eq(w3.get("damages", []), [28, 44], "Rìu Phán Xử damages [28, 44]", logs)
	_assert_eq(w3.get("interrupts_windup", false), true, "Rìu Phán Xử interrupts_windup", logs)

	_assert_eq(_GameData.get_weapon(-1), {}, "get_weapon(-1) returns empty dict", logs)
	_assert_eq(_GameData.get_weapon(4), {}, "get_weapon(4) returns empty dict", logs)
	logs.append("[PASS] GameData 4 weapons")


func _test_game_data_enemies(logs: Array[String]) -> void:
	var all_enemies := _GameData.get_all_enemies()
	_assert_eq(all_enemies.size(), 4, "GameData has 4 enemies (3 regular + 1 Elite)", logs)

	var e0 := _GameData.get_enemy("shackled_husk")
	_assert_eq(e0.get("name_vi", ""), "Tù Nhân Xiềng Sắt", "shackled_husk name_vi", logs)
	_assert_eq(e0.get("max_hp", 0), 45, "shackled_husk max_hp == 45", logs)
	_assert_eq(e0.get("damage", 0), 15, "shackled_husk damage == 15", logs)
	_assert_eq(e0.get("is_elite", true), false, "shackled_husk is_elite == false", logs)

	var e1 := _GameData.get_enemy("nightblood_bat")
	_assert_eq(e1.get("name_vi", ""), "Dơi Huyết Đêm", "nightblood_bat name_vi", logs)
	_assert_eq(e1.get("max_hp", 0), 28, "nightblood_bat max_hp == 28", logs)
	_assert_eq(e1.get("damage", 0), 12, "nightblood_bat damage == 12", logs)

	var e2 := _GameData.get_enemy("ashen_cultist")
	_assert_eq(e2.get("name_vi", ""), "Phù Thủy Tro Tàn", "ashen_cultist name_vi", logs)
	_assert_eq(e2.get("max_hp", 0), 38, "ashen_cultist max_hp == 38", logs)
	_assert_eq(e2.get("damage", 0), 18, "ashen_cultist damage == 18", logs)

	var e3 := _GameData.get_enemy("faceless_warden")
	_assert_eq(e3.get("name_vi", ""), "Cai Ngục Vô Diện", "faceless_warden name_vi", logs)
	_assert_eq(e3.get("max_hp", 0), 260, "faceless_warden max_hp == 260", logs)
	_assert_eq(e3.get("cleave_damage", 0), 24, "faceless_warden cleave == 24", logs)
	_assert_eq(e3.get("charge_damage", 0), 20, "faceless_warden charge == 20", logs)
	_assert_eq(e3.get("shockwave_damage", 0), 18, "faceless_warden shockwave == 18", logs)
	_assert_eq(e3.get("is_elite", false), true, "faceless_warden is_elite == true", logs)

	_assert_eq(_GameData.get_enemy("missing_enemy"), {}, "unknown enemy returns empty dict", logs)
	logs.append("[PASS] GameData 4 enemies")


func _test_run_manager_lifecycle_and_death(logs: Array[String]) -> void:
	var rm := _RunManager.new()
	var events: Dictionary = {
		"states": [],
		"hp": [],
		"banners": [],
	}
	rm.run_state_changed.connect(func(new_s: int, prev_s: int) -> void:
		(events["states"] as Array).append([prev_s, new_s])
	)
	rm.hp_changed.connect(func(cur: int, mx: int) -> void:
		(events["hp"] as Array).append([cur, mx])
	)
	rm.banner_requested.connect(func(title: String, _body: String, _dur: float, btype: String) -> void:
		(events["banners"] as Array).append([title, btype])
	)

	_assert_eq(rm.run_state, _RunManager.RunState.TITLE, "initial state is TITLE", logs)
	_assert_eq(rm.player_hp, 100, "initial player_hp == 100", logs)
	_assert_approx(rm.torch_fuel, 100.0, 0.001, "initial torch_fuel == 100", logs)

	rm.start_run()
	_assert_eq(rm.run_state, _RunManager.RunState.PLAYING, "start_run enters PLAYING", logs)
	_assert_eq((events["states"] as Array).back(), [_RunManager.RunState.TITLE, _RunManager.RunState.PLAYING], "TITLE -> PLAYING emitted", logs)
	_assert_true((events["banners"] as Array).size() >= 1, "start_run emits biome intro banner", logs)

	rm.step(2.5)
	_assert_approx(rm.run_time, 2.5, 0.001, "run_time advances during PLAYING", logs)

	rm.apply_damage(35)
	_assert_eq(rm.player_hp, 65, "damage 35 leaves 65 HP", logs)
	_assert_eq(rm.run_state, _RunManager.RunState.PLAYING, "still PLAYING at 65 HP", logs)

	rm.apply_damage(80)
	_assert_eq(rm.player_hp, 0, "lethal damage clamps HP to 0", logs)
	_assert_eq(rm.run_state, _RunManager.RunState.GAME_OVER, "HP <= 0 enters GAME_OVER", logs)
	_assert_eq((events["states"] as Array).back(), [_RunManager.RunState.PLAYING, _RunManager.RunState.GAME_OVER], "PLAYING -> GAME_OVER emitted", logs)

	# Should ignore step/damage after GAME_OVER
	var time_at_death: float = rm.run_time
	rm.step(5.0)
	_assert_approx(rm.run_time, time_at_death, 0.001, "run_time frozen in GAME_OVER", logs)

	rm.free()
	logs.append("[PASS] RunManager TITLE -> PLAYING -> GAME_OVER")


func _test_run_manager_victory_and_reset(logs: Array[String]) -> void:
	var rm := _RunManager.new()
	var elite_signals: Array = []
	rm.elite_defeated_changed.connect(func(defeated: bool) -> void:
		elite_signals.append(defeated)
	)

	rm.start_run()
	_assert_eq(rm.reach_exit_gate(), false, "cannot win before defeating Elite", logs)
	_assert_eq(rm.run_state, _RunManager.RunState.PLAYING, "remains PLAYING when exit blocked", logs)

	rm.register_enemy_killed("shackled_husk")
	_assert_eq(rm.enemies_killed, 1, "regular kill increments enemies_killed", logs)
	_assert_eq(rm.elite_defeated, false, "regular kill does not set elite_defeated", logs)

	rm.register_enemy_killed("faceless_warden", true)
	_assert_eq(rm.enemies_killed, 2, "elite kill increments enemies_killed", logs)
	_assert_eq(rm.elite_defeated, true, "elite kill sets elite_defeated == true", logs)
	_assert_true(true in elite_signals, "elite_defeated_changed(true) emitted", logs)

	_assert_eq(rm.reach_exit_gate(), true, "reach_exit_gate succeeds after elite_defeated", logs)
	_assert_eq(rm.run_state, _RunManager.RunState.VICTORY, "enters VICTORY", logs)

	rm.select_weapon(3)
	rm.apply_damage(10)
	rm.reset_run()
	_assert_eq(rm.run_state, _RunManager.RunState.PLAYING, "reset_run starts fresh PLAYING run", logs)
	_assert_eq(rm.player_hp, 100, "reset_run restores HP to 100", logs)
	_assert_approx(rm.torch_fuel, 100.0, 0.001, "reset_run restores torch_fuel to 100", logs)
	_assert_eq(rm.elite_defeated, false, "reset_run clears elite_defeated", logs)
	_assert_eq(rm.enemies_killed, 0, "reset_run clears enemies_killed", logs)
	_assert_approx(rm.run_time, 0.0, 0.001, "reset_run clears run_time", logs)

	rm.reset_run(false)
	_assert_eq(rm.run_state, _RunManager.RunState.TITLE, "reset_run(false) returns to TITLE", logs)

	rm.free()
	logs.append("[PASS] RunManager VICTORY & reset_run")


func _test_run_manager_torch_and_braziers(logs: Array[String]) -> void:
	var rm := _RunManager.new()
	var banner_types: Array[String] = []
	rm.banner_requested.connect(func(_t: String, _b: String, _d: float, btype: String) -> void:
		banner_types.append(btype)
	)

	rm.start_run()
	rm.torch_drain_override = 2.5
	_assert_eq(rm.get_torch_tier(), _RunManager.TorchTier.STRONG, "100% fuel is STRONG tier", logs)
	var mods_strong := rm.get_torch_light_modifiers()
	_assert_approx(float(mods_strong.get("player_damage_mult", 0.0)), 1.25, 0.001, "STRONG player_damage_mult == 1.25", logs)

	# Drain 22s -> 100 - 55 = 45% (DIM)
	rm.step(22.0)
	_assert_approx(rm.torch_fuel, 45.0, 0.01, "22s drains torch to 45%", logs)
	_assert_eq(rm.get_torch_tier(), _RunManager.TorchTier.DIM, "45% fuel is DIM tier", logs)
	_assert_true(not ("torch_low" in banner_types), "no torch_low warning at 45%", logs)

	# Drain 8s -> 45 - 20 = 25% (< 30% triggers torch_low)
	rm.step(8.0)
	_assert_approx(rm.torch_fuel, 25.0, 0.01, "30s total drains torch to 25%", logs)
	_assert_true("torch_low" in banner_types, "torch_low warning emitted below 30%", logs)

	# Drain remaining 10s -> 0% (EXTINGUISHED)
	rm.step(10.0)
	_assert_approx(rm.torch_fuel, 0.0, 0.01, "40s total extinguishes torch to 0%", logs)
	_assert_eq(rm.get_torch_tier(), _RunManager.TorchTier.EXTINGUISHED, "0% fuel is EXTINGUISHED", logs)
	_assert_true("torch_out" in banner_types, "torch_out warning emitted at 0%", logs)

	var mods_out := rm.get_torch_light_modifiers()
	_assert_eq(mods_out.get("force_frenzy", false), true, "EXTINGUISHED triggers force_frenzy", logs)
	_assert_approx(float(mods_out.get("enemy_damage_mult", 0.0)), 1.25, 0.001, "EXTINGUISHED enemy_damage_mult == 1.25", logs)

	# Standing in lit brazier aura refills at 25%/s
	rm.set_near_lit_brazier(true)
	rm.step(2.0)
	_assert_approx(rm.torch_fuel, 50.0, 0.01, "brazier aura refills +50% in 2s", logs)
	rm.set_near_lit_brazier(false)

	# Refill via [E] at brazier heals +20 HP once per brazier
	rm.apply_damage(40) # HP = 60
	rm.refill_torch("brazier_1")
	_assert_approx(rm.torch_fuel, 100.0, 0.001, "refill_torch sets fuel to 100%", logs)
	_assert_eq(rm.player_hp, 80, "first brazier light heals +20 HP (60 -> 80)", logs)
	_assert_true(rm.is_brazier_lit("brazier_1"), "brazier_1 marked lit", logs)

	rm.refill_torch("brazier_1")
	_assert_eq(rm.player_hp, 80, "second interaction on same brazier does not double-heal", logs)

	rm.free()
	logs.append("[PASS] RunManager torch drain, warnings & brazier refill")


func _test_run_manager_weapon_switching(logs: Array[String]) -> void:
	var rm := _RunManager.new()
	var weapon_changes: Array = []
	rm.weapon_changed.connect(func(idx: int, data: Dictionary) -> void:
		weapon_changes.append([idx, data.get("id", "")])
	)

	rm.start_run()
	_assert_eq(rm.current_weapon_index, 0, "starts on weapon 0", logs)
	_assert_eq(rm.get_current_weapon().get("name_vi", ""), "Kiếm Gác Ngục", "weapon 0 is Kiếm Gác Ngục", logs)

	_assert_eq(rm.select_weapon(2), true, "select_weapon(2) succeeds", logs)
	_assert_eq(rm.current_weapon_index, 2, "weapon index == 2", logs)
	_assert_eq(rm.get_current_weapon().get("name_vi", ""), "Song Đao Bóng Tối", "weapon 2 is Song Đao Bóng Tối", logs)

	_assert_eq(rm.select_weapon(-1), false, "select_weapon(-1) rejected", logs)
	_assert_eq(rm.select_weapon(4), false, "select_weapon(4) rejected", logs)
	_assert_eq(rm.current_weapon_index, 2, "invalid select preserves index 2", logs)

	_assert_eq(rm.cycle_weapon_next(), 3, "cycle_weapon_next 2 -> 3", logs)
	_assert_eq(rm.cycle_weapon_next(), 0, "cycle_weapon_next 3 -> 0 wraps", logs)
	_assert_true(weapon_changes.size() >= 3, "weapon_changed emitted on switches", logs)

	rm.free()
	logs.append("[PASS] RunManager weapon switching")
