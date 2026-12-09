extends SceneTree

## Headless unit tests for GĐ5 backend (Blasphemous 1-Sword + Skills, Fervour,
## Prayers, Rosary Beads, Sword Hearts, Bile Flasks, GĐ5 Shop & Save Migration).
## Run with:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path D:\Job\web-factory\projects\Hell_Gate\godot --script res://scripts/tests/test_gd5_backend.gd

const _GameData := preload("res://scripts/run/game_data.gd")
const _RunManager := preload("res://scripts/run/run_manager.gd")
const _SaveCodec := preload("res://scripts/save/save_data_codec.gd")
const _SaveManager := preload("res://scripts/save/save_manager.gd")

const TEST_SAVE_PATH := "user://test_gd5_backend_save.json"

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var logs: Array[String] = []

	_cleanup_test_save()
	_test_single_weapon_and_copy(logs)
	_test_sword_skills(logs)
	_test_fervour_and_prayers(logs)
	_test_rosary_beads_and_modifiers(logs)
	_test_sword_hearts_and_max_hp(logs)
	_test_bile_flasks_and_brazier_refill(logs)
	_test_gd5_shop_no_weapons(logs)
	_test_execution_rewards(logs)
	_test_save_migration_and_robustness(logs)
	_cleanup_test_save()

	for line in logs:
		print(line)

	if _failures.size() > 0:
		push_error("GD5 backend tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD5 backend tests PASSED: %d/%d assertions" % [_passed, _passed])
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


func _test_single_weapon_and_copy(logs: Array[String]) -> void:
	_assert_eq(_GameData.WEAPON_COUNT, 1, "WEAPON_COUNT == 1", logs)
	_assert_eq(_GameData.get_weapon_count(), 1, "get_weapon_count() == 1", logs)
	_assert_eq(_GameData.WEAPONS.size(), 1, "WEAPONS has exactly 1 entry", logs)
	_assert_eq(_GameData.BLUEPRINTS.size(), 0, "BLUEPRINTS is empty", logs)
	_assert_eq(_GameData.MUTATIONS.size(), 0, "MUTATIONS is empty", logs)
	_assert_eq(_GameData.get_weapon_by_id("blackbone_crossbow"), {}, "blackbone_crossbow removed", logs)
	_assert_eq(_GameData.get_weapon_by_id("twin_shadowfangs"), {}, "twin_shadowfangs removed", logs)
	_assert_eq(_GameData.get_weapon_by_id("executioner_cleaver"), {}, "executioner_cleaver removed", logs)

	var blade := _GameData.get_weapon(0)
	_assert_eq(blade.get("id", ""), "warden_blade", "only weapon is warden_blade", logs)
	_assert_eq(blade.get("name_vi", ""), "Kiếm Gác Ngục", "warden_blade name_vi", logs)
	_assert_eq(blade.get("damages", []), [14, 15, 17, 19, 22, 28], "6-hit combo damages intact", logs)

	# RunManager locks weapon to 0
	var rm := _RunManager.new()
	rm.start_run(101)
	_assert_eq(rm.current_weapon_index, 0, "starts on weapon 0", logs)
	_assert_eq(rm.get_available_weapon_count(), 1, "available weapon count == 1", logs)
	_assert_eq(rm.equip_weapon(2), false, "equip_weapon(2) rejected", logs)
	_assert_eq(rm.current_weapon_index, 0, "weapon index remains 0", logs)
	_assert_eq(rm.next_weapon(), 0, "next_weapon() returns 0", logs)
	_assert_eq(rm.prev_weapon(), 0, "prev_weapon() returns 0", logs)
	_assert_eq(rm.get_current_weapon().get("id", ""), "warden_blade", "get_current_weapon() == warden_blade", logs)
	rm.free()

	# GĐ5 Copy strings present
	_assert_eq(_GameData.get_copy("callout_parry"), "PHẢN ĐÒN!", "COPY callout_parry", logs)
	_assert_eq(_GameData.get_copy("callout_execution"), "KẾT LIỄU!", "COPY callout_execution", logs)
	_assert_eq(_GameData.get_copy("callout_flask_refilled"), "ĐÃ NẠP BÌNH MÁU", "COPY callout_flask_refilled", logs)
	_assert_eq(_GameData.get_copy("blueprint_refund_title"), "HOÀN TRẢ BẢN VẼ CŨ", "COPY blueprint_refund_title", logs)
	_assert_eq(_GameData.get_copy("skill_shrine_title"), "ĐỀN RÈN KIẾM GÁC NGỤC", "COPY skill_shrine_title", logs)
	_assert_eq(_GameData.get_copy("bead_altar_title"), "CHUỖI KINH CẦU NGUYỆN", "COPY bead_altar_title", logs)

	# Torch drain rule unchanged
	_assert_approx(_GameData.TORCH_DRAIN_PER_SEC, 1.8, 0.001, "TORCH_DRAIN_PER_SEC == 1.8 unchanged", logs)
	_assert_eq(_GameData.MAX_BIOME, 3, "MAX_BIOME == 3 unchanged", logs)
	logs.append("[PASS] GĐ5 single weapon (warden_blade) & Vietnamese copy")


func _test_sword_skills(logs: Array[String]) -> void:
	var all_skills := _GameData.get_all_skills()
	_assert_eq(all_skills.size(), 8, "get_all_skills() returns 8 tiers (4 branches × 2)", logs)

	var cs_branch := _GameData.get_skill_branch("charged_slash")
	_assert_eq(cs_branch.get("id", ""), "charged_slash", "get_skill_branch('charged_slash')", logs)
	var cs_t1 := _GameData.get_skill_tier("charged_slash", 1)
	var cs_t2 := _GameData.get_skill_tier("charged_slash", 2)
	_assert_eq(cs_t1.get("id", ""), "charged_slash_t1", "charged_slash T1 id", logs)
	_assert_eq(cs_t1.get("cost", 0), 40, "charged_slash T1 cost == 40", logs)
	_assert_approx(float(cs_t1.get("charge_time", 0.0)), 0.55, 0.001, "charged_slash T1 charge_time == 0.55", logs)
	_assert_eq(cs_t2.get("id", ""), "charged_slash_t2", "charged_slash T2 id", logs)
	_assert_eq(cs_t2.get("cost", 0), 80, "charged_slash T2 cost == 80", logs)
	_assert_approx(float(cs_t2.get("charge_time", 0.0)), 0.35, 0.001, "charged_slash T2 charge_time == 0.35", logs)

	_assert_eq(_GameData.get_skill_tier("plunge_attack", 1).get("id", ""), "plunge_attack_t1", "plunge T1 id", logs)
	_assert_eq(_GameData.get_skill_tier("plunge_attack", 2).get("id", ""), "plunge_attack_t2", "plunge T2 id", logs)
	_assert_eq(_GameData.get_skill_tier("dash_strike", 1).get("id", ""), "dash_strike_t1", "dash T1 id", logs)
	_assert_eq(_GameData.get_skill_tier("dash_strike", 2).get("id", ""), "dash_strike_t2", "dash T2 id", logs)
	_assert_eq(_GameData.get_skill_tier("blood_projectile", 1).get("id", ""), "blood_proj_t1", "blood_proj T1 id", logs)
	_assert_eq(_GameData.get_skill_tier("blood_projectile", 2).get("id", ""), "blood_proj_t2", "blood_proj T2 id", logs)

	var sm := _SaveManager.new()
	sm.set_save_path(TEST_SAVE_PATH)
	sm.load_from_disk()
	var rm := _RunManager.new()
	rm.set_save_manager(sm)
	var skill_signals: Array[int] = [0]
	rm.skills_changed.connect(func() -> void: skill_signals[0] += 1)

	rm.start_run(202)
	rm.add_run_cells(130)

	# T2 requires T1 first
	var t2_early := rm.buy_skill("charged_slash", 2)
	_assert_eq(t2_early.get("ok", true), false, "buy T2 before T1 rejected", logs)
	_assert_eq(t2_early.get("reason", ""), "requires_tier_1", "reason == requires_tier_1", logs)

	# Buy T1 (40 Cells)
	var t1_res := rm.buy_skill("charged_slash", 1)
	_assert_eq(t1_res.get("ok", false), true, "buy charged_slash T1 succeeds", logs)
	_assert_eq(rm.run_cells, 90, "run_cells reduced 130 -> 90", logs)
	_assert_eq(rm.get_skill_tier("charged_slash"), 1, "get_skill_tier == 1", logs)
	_assert_eq(rm.has_skill("charged_slash", 1), true, "has_skill(T1) == true", logs)
	_assert_eq(rm.has_skill("charged_slash", 2), false, "has_skill(T2) == false", logs)
	_assert_true(sm.has_skill_in_pool("charged_slash"), "meta unlocked_skill_pool includes charged_slash", logs)

	# Buy T2 (80 Cells)
	var t2_res := rm.buy_skill("charged_slash", 2)
	_assert_eq(t2_res.get("ok", false), true, "buy charged_slash T2 succeeds", logs)
	_assert_eq(rm.run_cells, 10, "run_cells reduced 90 -> 10", logs)
	_assert_eq(rm.get_skill_tier("charged_slash"), 2, "get_skill_tier == 2", logs)
	_assert_eq(rm.has_skill("charged_slash", 2), true, "has_skill(T2) == true", logs)
	_assert_true(skill_signals[0] >= 2, "skills_changed signal emitted", logs)

	# Insufficient cells for another T1
	var no_cells := rm.buy_skill("dash_strike", 1)
	_assert_eq(no_cells.get("ok", true), false, "insufficient cells rejected", logs)
	_assert_eq(no_cells.get("reason", ""), "insufficient_cells", "reason == insufficient_cells", logs)

	rm.free()
	sm.free()
	logs.append("[PASS] GĐ5 4-branch / 8-tier Sword Skills")


func _test_fervour_and_prayers(logs: Array[String]) -> void:
	_assert_approx(_GameData.MAX_FERVOUR, 100.0, 0.001, "MAX_FERVOUR == 100", logs)
	_assert_approx(_GameData.FERVOUR_ON_HIT, 8.0, 0.001, "FERVOUR_ON_HIT == 8", logs)
	_assert_approx(_GameData.FERVOUR_ON_EXECUTION, 25.0, 0.001, "FERVOUR_ON_EXECUTION == 25", logs)
	_assert_approx(_GameData.BLOOD_PROJ_FERVOUR_COST, 20.0, 0.001, "BLOOD_PROJ_FERVOUR_COST == 20", logs)
	_assert_eq(_GameData.get_all_prayers().size(), 3, "GameData has 3 Prayers", logs)
	_assert_eq(_GameData.get_prayer("prayer_light_pillar").get("cost", 0), 120, "light_pillar cost == 120", logs)
	_assert_eq(_GameData.get_prayer("prayer_twin_lightning").get("cost", 0), 150, "twin_lightning cost == 150", logs)
	_assert_eq(_GameData.get_prayer("prayer_aegis").get("cost", 0), 180, "aegis cost == 180", logs)
	_assert_approx(float(_GameData.get_prayer("prayer_aegis").get("duration", 0.0)), 3.0, 0.001, "aegis duration == 3.0", logs)

	var rm := _RunManager.new()
	var fervour_events: Array = []
	var prayer_events: Array[String] = []
	rm.fervour_changed.connect(func(c: float, m: float) -> void: fervour_events.append([c, m]))
	rm.prayer_changed.connect(func(pid: String) -> void: prayer_events.append(pid))

	rm.start_run(303)
	_assert_approx(rm.fervour, 0.0, 0.001, "run starts with 0 Fervour", logs)

	# Basic hit +8, execution +25, cap at 100
	rm.add_fervour(_GameData.FERVOUR_ON_HIT)
	_assert_approx(rm.fervour, 8.0, 0.001, "add_fervour(+8) -> 8", logs)
	rm.add_fervour(_GameData.FERVOUR_ON_EXECUTION)
	_assert_approx(rm.fervour, 33.0, 0.001, "add_fervour(+25) -> 33", logs)
	_assert_eq(rm.can_spend_fervour(20.0), true, "can_spend_fervour(20) true", logs)
	_assert_eq(rm.spend_fervour(20.0), true, "spend_fervour(20) succeeds", logs)
	_assert_approx(rm.fervour, 13.0, 0.001, "fervour reduced 33 -> 13", logs)
	_assert_eq(rm.spend_fervour(20.0), false, "spend_fervour(20) rejected when only 13", logs)

	# Cap at 100
	rm.add_fervour(200.0)
	_assert_approx(rm.fervour, 100.0, 0.001, "fervour capped at 100", logs)

	# Buy & cast Prayers (only 1 equipped at a time)
	rm.add_run_cells(500)
	_assert_eq(rm.buy_prayer("prayer_light_pillar").get("ok", false), true, "buy prayer_light_pillar (120C)", logs)
	_assert_eq(rm.run_cells, 380, "cells 500 -> 380", logs)
	_assert_eq(rm.equipped_prayer, "prayer_light_pillar", "equipped prayer_light_pillar", logs)

	var cast1 := rm.try_cast_prayer()
	_assert_eq(cast1.get("ok", false), true, "cast prayer_light_pillar succeeds (50F)", logs)
	_assert_approx(rm.fervour, 50.0, 0.001, "fervour 100 -> 50", logs)

	# Buy twin_lightning (150C, 60F) -> auto-equips, replaces active slot
	_assert_eq(rm.buy_prayer("prayer_twin_lightning").get("ok", false), true, "buy prayer_twin_lightning (150C)", logs)
	_assert_eq(rm.equipped_prayer, "prayer_twin_lightning", "auto-equipped twin_lightning (1 slot)", logs)
	var cast_fail := rm.try_cast_prayer()
	_assert_eq(cast_fail.get("ok", true), false, "twin_lightning fails at 50F (needs 60F)", logs)
	_assert_eq(cast_fail.get("reason", ""), "insufficient_fervour", "reason == insufficient_fervour", logs)

	# Buy aegis (180C, 80F)
	_assert_eq(rm.buy_prayer("prayer_aegis").get("ok", false), true, "buy prayer_aegis (180C)", logs)
	_assert_eq(rm.run_cells, 50, "cells 380 - 150 - 180 = 50", logs)
	rm.add_fervour(40.0) # 50 -> 90
	var cast_aegis := rm.try_cast_prayer()
	_assert_eq(cast_aegis.get("ok", false), true, "cast prayer_aegis succeeds (80F)", logs)
	_assert_approx(rm.fervour, 10.0, 0.001, "fervour 90 -> 10", logs)
	_assert_eq(cast_aegis.get("prayer", {}).get("invulnerable", false), true, "aegis spec has invulnerable=true", logs)

	# Switch back to owned prayer
	_assert_eq(rm.equip_prayer("prayer_light_pillar"), true, "switch to owned prayer_light_pillar", logs)
	_assert_eq(rm.equipped_prayer, "prayer_light_pillar", "equipped_prayer updated", logs)
	_assert_true(fervour_events.size() >= 4, "fervour_changed emitted", logs)
	_assert_true("prayer_aegis" in prayer_events, "prayer_changed emitted", logs)

	rm.free()
	logs.append("[PASS] GĐ5 Fervour & 3 Prayers")


func _test_rosary_beads_and_modifiers(logs: Array[String]) -> void:
	_assert_eq(_GameData.MAX_ROSARY_BEADS, 4, "MAX_ROSARY_BEADS == 4", logs)
	_assert_eq(_GameData.get_all_rosary_beads().size(), 8, "GameData has 8 Rosary Beads", logs)

	var rm := _RunManager.new()
	rm.start_run(404)

	# Choices return 3 distinct beads
	var choices := rm.get_available_bead_choices(3)
	_assert_eq(choices.size(), 3, "get_available_bead_choices(3) returns 3", logs)

	# Equip up to 4, reject duplicate & 5th
	_assert_eq(rm.equip_bead("bead_damage_up"), true, "equip bead_damage_up", logs)
	_assert_eq(rm.equip_bead("bead_damage_up"), false, "duplicate bead rejected", logs)
	_assert_eq(rm.equip_bead("bead_max_hp"), true, "equip bead_max_hp", logs)
	_assert_eq(rm.max_hp, 120, "bead_max_hp raises max_hp 100 -> 120", logs)
	_assert_eq(rm.player_hp, 120, "bead_max_hp heals +20 on first equip", logs)
	_assert_eq(rm.equip_bead("bead_fervour_gain"), true, "equip bead_fervour_gain", logs)
	_assert_eq(rm.equip_bead("bead_cells_bonus"), true, "equip bead_cells_bonus", logs)
	_assert_eq(rm.equip_bead("bead_move_speed"), false, "5th bead rejected at max 4", logs)
	_assert_eq(rm.equipped_beads.size(), 4, "4 beads equipped", logs)

	# Check multipliers
	_assert_approx(rm.get_damage_multiplier(), 1.10, 0.001, "bead_damage_up +10% damage", logs)
	_assert_approx(rm.get_cells_multiplier(), 1.20, 0.001, "bead_cells_bonus +20% cells", logs)
	rm.add_fervour(8.0)
	_assert_approx(rm.fervour, 10.0, 0.001, "bead_fervour_gain: 8 * 1.25 = 10 Fervour", logs)

	# Unequip & test resist + speed beads
	_assert_eq(rm.unequip_bead("bead_max_hp"), true, "unequip bead_max_hp", logs)
	_assert_eq(rm.max_hp, 100, "unequip bead_max_hp lowers max_hp 120 -> 100", logs)
	_assert_eq(rm.player_hp, 100, "player_hp clamped to 100", logs)
	_assert_eq(rm.unequip_bead("bead_damage_up"), true, "unequip bead_damage_up", logs)
	_assert_eq(rm.unequip_bead("bead_cells_bonus"), true, "unequip bead_cells_bonus", logs)

	_assert_eq(rm.equip_bead("bead_fire_resist"), true, "equip bead_fire_resist", logs)
	_assert_eq(rm.equip_bead("bead_dark_resist"), true, "equip bead_dark_resist", logs)
	_assert_eq(rm.equip_bead("bead_move_speed"), true, "equip bead_move_speed", logs)
	_assert_approx(rm.get_damage_taken_multiplier("fire"), 0.75, 0.001, "bead_fire_resist 25% fire resist", logs)
	_assert_approx(rm.get_damage_taken_multiplier("dark"), 0.75, 0.001, "bead_dark_resist 25% dark resist", logs)
	_assert_approx(rm.get_damage_taken_multiplier("physical"), 1.0, 0.001, "physical damage unaffected by elemental resist", logs)
	_assert_approx(rm.get_move_speed_multiplier(), 1.10, 0.001, "bead_move_speed +10%", logs)

	rm.free()
	logs.append("[PASS] GĐ5 8 Rosary Beads (max 4 slots + all modifiers)")


func _test_sword_hearts_and_max_hp(logs: Array[String]) -> void:
	_assert_eq(_GameData.MAX_SWORD_HEARTS, 1, "MAX_SWORD_HEARTS == 1", logs)
	_assert_eq(_GameData.get_all_sword_hearts().size(), 3, "GameData has 3 Sword Hearts", logs)

	var rm := _RunManager.new()
	rm.start_run(505)

	# 1. heart_hellfire: +25% dmg, -20% max HP
	_assert_eq(rm.equip_heart("heart_hellfire"), true, "equip heart_hellfire", logs)
	_assert_eq(rm.max_hp, 80, "heart_hellfire: 100 -> 80 max_hp", logs)
	_assert_eq(rm.player_hp, 80, "player_hp clamped to 80", logs)
	_assert_approx(rm.get_damage_multiplier(), 1.25, 0.001, "heart_hellfire +25% dmg", logs)

	# Combine with bead_max_hp: (100 + 20) * 0.80 = 96
	rm.equip_bead("bead_max_hp")
	_assert_eq(rm.max_hp, 96, "heart_hellfire + bead_max_hp = 96 max_hp", logs)

	# 2. Replace with heart_blood: +50% fervour, -10% dmg (replaces hellfire, max_hp returns to 120)
	_assert_eq(rm.equip_heart("heart_blood"), true, "equip heart_blood replaces hellfire", logs)
	_assert_eq(rm.equipped_heart, "heart_blood", "only 1 heart equipped", logs)
	_assert_eq(rm.max_hp, 120, "removing hellfire restores max_hp to 120 (with bead_max_hp)", logs)
	_assert_approx(rm.get_damage_multiplier(), 0.90, 0.001, "heart_blood -10% dmg", logs)

	# Combine heart_blood (+50%) + bead_fervour_gain (+25%) = x1.75 -> 8 * 1.75 = 14
	rm.equip_bead("bead_fervour_gain")
	rm.add_fervour(8.0)
	_assert_approx(rm.fervour, 14.0, 0.001, "heart_blood + bead_fervour_gain: 8 * 1.75 = 14", logs)

	# 3. Replace with heart_stone: +20% defense (0.80 taken), -10% move speed
	_assert_eq(rm.equip_heart("heart_stone"), true, "equip heart_stone", logs)
	_assert_approx(rm.get_damage_taken_multiplier("physical"), 0.80, 0.001, "heart_stone -20% physical damage taken", logs)
	_assert_approx(rm.get_move_speed_multiplier(), 0.90, 0.001, "heart_stone -10% move speed", logs)

	# Combine heart_stone + bead_fire_resist -> 0.80 * 0.75 = 0.60
	rm.equip_bead("bead_fire_resist")
	_assert_approx(rm.get_damage_taken_multiplier("fire"), 0.60, 0.001, "heart_stone + bead_fire_resist = 0.60 fire dmg taken", logs)

	# Unequip heart
	_assert_eq(rm.equip_heart(""), true, "unequip heart via empty string", logs)
	_assert_eq(rm.equipped_heart, "", "equipped_heart cleared", logs)

	rm.free()
	logs.append("[PASS] GĐ5 3 Sword Hearts (max 1 slot + buff/debuff + max_hp recalc)")


func _test_bile_flasks_and_brazier_refill(logs: Array[String]) -> void:
	_assert_eq(_GameData.BASE_MAX_FLASKS, 2, "BASE_MAX_FLASKS == 2", logs)
	_assert_eq(_GameData.HARD_MAX_FLASKS, 4, "HARD_MAX_FLASKS == 4", logs)
	_assert_eq(_GameData.FLASK_HEAL_HP, 30, "FLASK_HEAL_HP == 30", logs)

	var rm := _RunManager.new()
	var flask_signals: Array = []
	rm.flasks_changed.connect(func(c: int, m: int) -> void: flask_signals.append([c, m]))

	rm.start_run(606)
	_assert_eq(rm.max_flasks, 2, "starts with max_flasks == 2", logs)
	_assert_eq(rm.flasks, 2, "starts with flasks == 2", logs)

	# Cannot use flask at full HP
	_assert_eq(rm.use_flask(), false, "use_flask rejected at full HP", logs)
	_assert_eq(rm.flasks, 2, "flask count unchanged when rejected", logs)

	# Take 70 dmg (HP=30), drink 2 flasks -> 60 -> 90
	rm.apply_damage(70)
	_assert_eq(rm.use_flask(), true, "1st flask heals +30 HP", logs)
	_assert_eq(rm.player_hp, 60, "HP 30 -> 60", logs)
	_assert_eq(rm.flasks, 1, "flasks 2 -> 1", logs)

	_assert_eq(rm.use_flask(), true, "2nd flask heals +30 HP", logs)
	_assert_eq(rm.player_hp, 90, "HP 60 -> 90", logs)
	_assert_eq(rm.flasks, 0, "flasks 1 -> 0", logs)
	_assert_eq(rm.use_flask(), false, "3rd flask rejected when empty", logs)

	# Brazier refill_torch automatically refills flasks!
	rm.step(10.0)
	rm.refill_torch("brazier_test")
	_assert_approx(rm.torch_fuel, 100.0, 0.001, "brazier refills torch to 100%", logs)
	_assert_eq(rm.flasks, 2, "brazier refill_torch automatically refills flasks to max", logs)

	# Bonus max flasks cap at HARD_MAX_FLASKS = 4
	_assert_eq(rm.grant_bonus_max_flask(), true, "bonus flask 2 -> 3", logs)
	_assert_eq(rm.max_flasks, 3, "max_flasks == 3", logs)
	_assert_eq(rm.flasks, 3, "flasks == 3", logs)
	_assert_eq(rm.grant_bonus_max_flask(), true, "bonus flask 3 -> 4", logs)
	_assert_eq(rm.max_flasks, 4, "max_flasks == 4", logs)
	_assert_eq(rm.grant_bonus_max_flask(), false, "bonus flask rejected above 4", logs)
	_assert_true(flask_signals.size() >= 4, "flasks_changed emitted", logs)

	rm.free()
	logs.append("[PASS] GĐ5 Bile Flasks (2 base, 30 HP heal, brazier auto-refill, cap 4)")


func _test_gd5_shop_no_weapons(logs: Array[String]) -> void:
	var all_shop := _GameData.get_all_shop_items()
	_assert_true(all_shop.size() >= 14, "GĐ5 shop has skills, prayers, hearts, flasks, sacred_oil", logs)
	for item in all_shop:
		var cat := str(item.get("category", ""))
		_assert_true(cat != "weapon" and cat != "blueprint", "Shop item '%s' is not weapon/blueprint" % str(item.get("id", "")), logs)

	var rm := _RunManager.new()
	rm.start_run(707)
	rm.add_run_cells(400)

	# Buy T1 skill via Shop
	_assert_eq(rm.buy_shop_item("skill_dash_strike_t1").get("ok", false), true, "Shop buys dash_strike T1 (40C)", logs)
	_assert_eq(rm.has_skill("dash_strike", 1), true, "dash_strike T1 active after Shop buy", logs)

	# Buy Prayer via Shop
	_assert_eq(rm.buy_shop_item("prayer_light_pillar").get("ok", false), true, "Shop buys prayer_light_pillar (120C)", logs)
	_assert_eq(rm.equipped_prayer, "prayer_light_pillar", "prayer equipped via Shop", logs)

	# Buy Sword Heart via Shop
	_assert_eq(rm.buy_shop_item("heart_hellfire").get("ok", false), true, "Shop buys heart_hellfire (100C)", logs)
	_assert_eq(rm.equipped_heart, "heart_hellfire", "heart equipped via Shop", logs)

	# Buy Flask Upgrade via Shop (90C)
	_assert_eq(rm.buy_shop_item("flask_upgrade").get("ok", false), true, "Shop buys flask_upgrade (90C)", logs)
	_assert_eq(rm.max_flasks, 3, "flask_upgrade raises max_flasks 2 -> 3", logs)

	# Buy Sacred Oil via Shop (25C)
	_assert_eq(rm.buy_shop_item("sacred_oil").get("ok", false), true, "Shop buys sacred_oil (25C)", logs)
	_assert_eq(rm.run_cells, 25, "remaining cells 400 - 40 - 120 - 100 - 90 - 25 = 25", logs)

	rm.free()
	logs.append("[PASS] GĐ5 Shop (skills, prayers, hearts, flasks, sacred_oil; NO weapons)")


func _test_execution_rewards(logs: Array[String]) -> void:
	var rm := _RunManager.new()
	rm.start_run(808)
	rm.apply_damage(30) # HP = 70
	rm.equip_bead("bead_exec_heal")
	rm.equip_bead("bead_cells_bonus")

	var res := rm.on_enemy_executed(10)
	_assert_eq(res.get("ok", false), true, "on_enemy_executed succeeds", logs)
	_assert_approx(float(res.get("fervour_gained", 0.0)), 25.0, 0.001, "execution grants +25 Fervour", logs)
	_assert_eq(int(res.get("healed", 0)), 5, "bead_exec_heal restores +5 HP on execution", logs)
	_assert_eq(rm.player_hp, 75, "HP 70 -> 75", logs)
	_assert_true(int(res.get("bonus_cells", 0)) >= 3, "execution grants bonus cells", logs)

	rm.free()
	logs.append("[PASS] GĐ5 Execution rewards (+25 Fervour, bonus Cells, bead_exec_heal)")


func _test_save_migration_and_robustness(logs: Array[String]) -> void:
	_assert_eq(_SaveCodec.SAVE_VERSION, 3, "SAVE_VERSION == 3", logs)

	# 1. Legacy v2 save with unlocked hellfire_greatsword -> +60 Cells refund, clears blueprints & mutations
	var v2_unlocked := JSON.stringify({
		"schema_version": 2,
		"cells": 100,
		"meta_upgrades": {"torch_lvl": 1},
		"unlocked_blueprints": ["hellfire_greatsword"],
		"found_blueprints": ["hellfire_greatsword"],
		"blueprint_contributions": {"hellfire_greatsword": 60},
		"unlocked_mutations": ["ember_heart", "blood_ignite"],
		"mutations": ["ember_heart"],
		"settings": {"master_volume": 0.65, "sfx_volume": 0.70, "music_volume": 0.55, "fullscreen": true},
		"best_run": {"best_time": 200.0, "best_kills": 40, "biomes_cleared": 2, "best_biome": 3},
	})
	var dec1 := _SaveCodec.decode(v2_unlocked)
	_assert_eq(dec1.get("ok", false), true, "v2 save decodes cleanly", logs)
	var d1: Dictionary = dec1["data"]
	_assert_eq(d1.get("save_version", 0), 3, "migrated save_version == 3", logs)
	_assert_eq(d1.get("cells", 0), 160, "unlocked blueprint refunds +60 Cells (100 -> 160)", logs)
	_assert_eq(d1.get("migration_refund_cells", 0), 60, "migration_refund_cells == 60", logs)
	_assert_eq(d1.get("unlocked_blueprints", ["x"]), [], "unlocked_blueprints cleared", logs)
	_assert_eq(d1.get("blueprint_contributions", {"x": 1}), {}, "blueprint_contributions cleared", logs)
	_assert_eq(d1.get("unlocked_mutations", ["x"]), [], "unlocked_mutations cleared", logs)
	_assert_eq(int((d1.get("meta_upgrades", {}) as Dictionary).get("torch_lvl", 0)), 1, "meta_upgrades preserved", logs)
	_assert_eq(d1["best_run"]["best_biome"], 3, "best_biome preserved", logs)
	_assert_eq(d1["settings"]["fullscreen"], true, "settings preserved", logs)
	_assert_eq(d1.get("max_flasks", 0), 2, "default max_flasks == 2", logs)
	_assert_eq(d1.get("flasks", 0), 2, "default flasks == 2", logs)
	_assert_approx(float(d1.get("fervour", -1.0)), 0.0, 0.001, "default fervour == 0.0", logs)

	# Re-encoding and decoding migrated save must NOT double-refund!
	var re_dec := _SaveCodec.decode(_SaveCodec.encode(d1))
	_assert_eq(re_dec["data"]["cells"], 160, "re-loading migrated save does not double-refund", logs)

	# 2. Legacy v1 save with partial blueprint_progress = 35 -> +35 Cells refund
	var v1_partial := JSON.stringify({
		"schema_version": 1,
		"meta_cells": 20,
		"blueprint_progress": {"hellfire_greatsword": 35},
		"best_biome_cleared": 2,
	})
	var dec2 := _SaveCodec.decode(v1_partial)
	_assert_eq(dec2.get("ok", false), true, "v1 partial blueprint save decodes cleanly", logs)
	_assert_eq(dec2["data"]["cells"], 55, "partial blueprint refunds exact 35 Cells (20 -> 55)", logs)
	_assert_eq(dec2["data"]["migration_refund_cells"], 35, "migration_refund_cells == 35", logs)
	_assert_eq(dec2["data"]["best_run"]["biomes_cleared"], 2, "best_biome_cleared alias preserved", logs)

	# 3. Malformed / wrong-type fields must never crash
	var weird_json := JSON.stringify({
		"cells": "not_a_number",
		"unlocked_blueprints": 12345,
		"equipped_beads": ["bead_damage_up", "bead_max_hp", "bead_fervour_gain", "bead_cells_bonus", "bead_move_speed", "invalid_bead"],
		"equipped_heart": "nonexistent_heart",
		"equipped_prayer": "nonexistent_prayer",
		"run_skills": {"charged_slash": 99, "invalid_branch": 2},
		"max_flasks": 99,
		"flasks": -5,
		"fervour": 999.0,
		"settings": "corrupt_settings",
		"best_run": 42,
	})
	var dec3 := _SaveCodec.decode(weird_json)
	_assert_eq(dec3.get("ok", false), true, "wrong-type JSON sanitized without crash", logs)
	var d3: Dictionary = dec3["data"]
	_assert_eq(d3["equipped_beads"].size(), 4, "equipped_beads capped at 4 valid beads", logs)
	_assert_eq(d3["equipped_heart"], "", "invalid heart sanitized to ''", logs)
	_assert_eq(d3["equipped_prayer"], "", "invalid prayer sanitized to ''", logs)
	_assert_eq(d3["run_skills"].get("charged_slash", 0), 2, "skill tier clamped to 2", logs)
	_assert_true(not d3["run_skills"].has("invalid_branch"), "invalid skill branch dropped", logs)
	_assert_eq(d3["max_flasks"], 4, "max_flasks clamped to 4", logs)
	_assert_eq(d3["flasks"], 0, "negative flasks clamped to 0", logs)
	_assert_approx(float(d3["fervour"]), 100.0, 0.001, "fervour clamped to 100.0", logs)

	# 4. SaveManager disk migration + consume_migration_refund
	var f := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	f.store_string(v2_unlocked)
	f.close()

	var sm := _SaveManager.new()
	sm.set_save_path(TEST_SAVE_PATH)
	var refund_signal: Array[int] = [0]
	sm.migration_refund_ready.connect(func(r: int) -> void: refund_signal[0] = r)
	sm.load_from_disk()
	_assert_eq(sm.get_cells(), 160, "SaveManager disk migration refunds +60 Cells", logs)
	_assert_eq(refund_signal[0], 60, "migration_refund_ready(60) emitted", logs)
	_assert_eq(sm.consume_migration_refund(), 60, "consume_migration_refund returns 60 once", logs)
	_assert_eq(sm.get_migration_refund_cells(), 0, "migration_refund_cells cleared to 0", logs)

	# Reload from disk: stays 160, refund stays 0
	var sm2 := _SaveManager.new()
	sm2.set_save_path(TEST_SAVE_PATH)
	sm2.load_from_disk()
	_assert_eq(sm2.get_cells(), 160, "reloaded migrated save keeps 160 Cells", logs)
	_assert_eq(sm2.get_migration_refund_cells(), 0, "reloaded save does not re-trigger refund", logs)

	sm.free()
	sm2.free()
	logs.append("[PASS] GĐ5 Save Migration (v1/v2 -> v3, +60/+partial refund, wrong-type safety)")
