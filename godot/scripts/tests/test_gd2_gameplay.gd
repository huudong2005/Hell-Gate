extends SceneTree

## Headless unit & integration tests for GĐ2 Gameplay:
## - Seam 5: MapGenerator (deterministic, distinct seeds, prev_signature avoidance, all room types, doors, secret)
## - Seam 6: BossPhaseMachine (3 phases, torch 0% -> Phase 3, patterns, braziers extinguish, poise)
## - Seam 7: ShopLogic (Biome 1/2 inventory, limits, effects, partial Blueprint #1 contribution)
## - Seam 8: MutationSystem (3 mutations, max 3 slots, compute_stat_modifiers)
## - Integration: BUG-GD1-06 FacelessWarden, RuneDoor/RuneSwitch, SecretWall, CellPickup magnet,
##   MalakorBoss 3 phases + brazier extinguish, Biome2.tscn + 4 Biome 2 enemies, Hellfire Greatsword & Mutations.

const _MapGenerator := preload("res://scripts/map/map_generator.gd")
const _BossMachine := preload("res://scripts/enemies/boss_phase_machine.gd")
const _ShopLogic := preload("res://scripts/systems/shop_logic.gd")
const _MutationSystem := preload("res://scripts/systems/mutation_system.gd")
const _GameData := preload("res://scripts/run/game_data.gd")

const GD2_SCENES := [
	"res://scenes/Biome2.tscn",
	"res://scenes/enemies/MalakorBoss.tscn",
	"res://scenes/enemies/EmberTrail.tscn",
	"res://scenes/enemies/BoneSpearman.tscn",
	"res://scenes/enemies/LanternWraith.tscn",
	"res://scenes/enemies/BellCursed.tscn",
	"res://scenes/enemies/AshenJudge.tscn",
	"res://scenes/items/CellPickup.tscn",
	"res://scenes/props/RuneDoor.tscn",
	"res://scenes/props/RuneSwitch.tscn",
	"res://scenes/props/SecretWall.tscn",
	"res://scenes/props/RewardChest.tscn",
	"res://scenes/props/ShopAltar.tscn",
	"res://scenes/props/MutationAltar.tscn",
]

const TEST_SAVE_PATH := "user://test_gd2_gameplay_save.json"

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run_deferred")


func _run_deferred() -> void:
	var logs: Array[String] = []
	var sm := root.get_node_or_null("SaveManager")
	if sm != null and sm.has_method("set_save_path"):
		sm.call("set_save_path", TEST_SAVE_PATH)
		sm.call("reset_to_defaults", false)

	_test_map_generator(logs)
	_test_boss_phase_machine(logs)
	_test_shop_logic(logs)
	_test_mutation_system(logs)
	_test_gd2_scenes_load(logs)
	await _test_bug_gd1_06_warden_arena_bounds(logs)
	await _test_props_cells_and_boss_integration(logs)
	await _test_biome1_procedural_and_biome2_flow(logs)
	await _test_gd2_integration_fixes(logs)
	await _test_room_lock_containment_and_rune_door_heights(logs)

	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))

	for line in logs:
		print(line)

	if _failures.size() > 0:
		push_error("GD2 gameplay tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD2 gameplay tests PASSED: %d/%d assertions" % [_passed, _passed])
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


func _assert_approx(actual: float, expected: float, eps: float, label: String, logs: Array[String]) -> void:
	if absf(actual - expected) <= eps:
		_passed += 1
	else:
		var msg := "%s (expected=%.4f, actual=%.4f)" % [label, expected, actual]
		_failures.append(msg)
		logs.append("[FAIL] %s" % msg)


func _test_map_generator(logs: Array[String]) -> void:
	var l1_a := _MapGenerator.generate_biome_layout(1, 1001)
	var l1_b := _MapGenerator.generate_biome_layout(1, 1001)
	_assert_eq(l1_a["layout_signature"], l1_b["layout_signature"], "MapGenerator deterministic for same seed", logs)

	var l2 := _MapGenerator.generate_biome_layout(1, 2002)
	_assert_true(l1_a["layout_signature"] != l2["layout_signature"], "Different seeds produce different layout_signature", logs)

	var forced_diff := _MapGenerator.generate_biome_layout(1, 1001, str(l1_a["layout_signature"]))
	_assert_true(forced_diff["layout_signature"] != l1_a["layout_signature"], "prev_signature forces distinct consecutive layout", logs)

	for biome_id in [1, 2]:
		var layout := _MapGenerator.generate_biome_layout(biome_id, 4242 + biome_id)
		var types_seen := {}
		for r in layout["rooms"]:
			types_seen[str(r["room_type_name"])] = true
		_assert_true(types_seen.has("START"), "Biome %d has START room" % biome_id, logs)
		_assert_true(types_seen.has("COMBAT"), "Biome %d has COMBAT room" % biome_id, logs)
		_assert_true(types_seen.has("RUNE_LOCK"), "Biome %d has RUNE_LOCK room" % biome_id, logs)
		_assert_true(types_seen.has("SHOP"), "Biome %d has SHOP room" % biome_id, logs)
		_assert_true(types_seen.has("SECRET"), "Biome %d has SECRET room" % biome_id, logs)
		_assert_true(types_seen.has("EXIT"), "Biome %d has EXIT room" % biome_id, logs)
		var expected_boss := "BOSS" if biome_id == 1 else "ELITE"
		_assert_true(types_seen.has(expected_boss), "Biome %d has %s room" % [biome_id, expected_boss], logs)

		var spawns: Dictionary = layout["spawns"]
		_assert_true((spawns["rune_switches"] as Array).size() >= 1, "Biome %d has RuneSwitch" % biome_id, logs)
		_assert_true((spawns["secret_walls"] as Array).size() >= 1, "Biome %d has SecretWall" % biome_id, logs)
		_assert_true((spawns["chests"] as Array).size() >= 1, "Biome %d has RewardChest" % biome_id, logs)

		var has_combat_lock := false
		var has_rune_lock := false
		for d in spawns["doors"]:
			if str(d["lock_mode"]) == "COMBAT_LOCK":
				has_combat_lock = true
			elif str(d["lock_mode"]) == "RUNE_LOCK":
				has_rune_lock = true
		_assert_true(has_combat_lock and has_rune_lock, "Biome %d has both COMBAT_LOCK and RUNE_LOCK doors" % biome_id, logs)

	logs.append("[PASS] Seam 5: MapGenerator Biome 1 & 2")


func _test_boss_phase_machine(logs: Array[String]) -> void:
	_assert_eq(_BossMachine.compute_target_phase(650, 650, 2), 1, "100% HP is Phase 1", logs)
	_assert_eq(_BossMachine.compute_target_phase(420, 650, 2), 2, "<= 65% HP is Phase 2", logs)
	_assert_eq(_BossMachine.compute_target_phase(190, 650, 2), 3, "< 30% HP is Phase 3", logs)
	_assert_eq(_BossMachine.compute_target_phase(650, 650, 0), 3, "Torch 0% forces Phase 3", logs)

	var st := _BossMachine.StateSnapshot.new()
	# Activate boss
	var res := _BossMachine.step(_BossMachine.InputSnapshot.create(650, 650, 2, -80.0, 0.0, true), st, 0.016)
	st = res.next_snapshot
	_assert_eq(st.is_active, true, "Boss activates when player enters arena", logs)
	_assert_eq(res.next_phase, 1, "Boss starts in Phase 1", logs)

	# Drop HP to 60% -> triggers Phase 2 transition + extinguish braziers
	res = _BossMachine.step(_BossMachine.InputSnapshot.create(390, 650, 2, -80.0, 0.0, true), st, 0.016)
	st = res.next_snapshot
	_assert_eq(res.next_phase, 2, "Boss transitions to Phase 2 at 60% HP", logs)
	_assert_true("phase_changed" in res.events, "Emits phase_changed", logs)
	_assert_true("extinguish_arena_braziers" in res.events, "Emits extinguish_arena_braziers", logs)
	_assert_eq(res.is_invulnerable, true, "Boss invulnerable during phase transition", logs)

	# Finish Phase 2 transition (1.0s)
	res = _BossMachine.step(_BossMachine.InputSnapshot.create(390, 650, 2, -140.0, 0.0, true), st, 1.05)
	st = res.next_snapshot
	_assert_eq(res.is_invulnerable, false, "Invulnerability ends after transition", logs)

	# Trigger FIERY_DASH at 140px range in Phase 2
	st.attack_cooldown = 0.0
	st.dash_cooldown = 0.0
	res = _BossMachine.step(_BossMachine.InputSnapshot.create(390, 650, 2, -140.0, 0.0, true), st, 0.016)
	st = res.next_snapshot
	_assert_eq(res.active_pattern, _BossMachine.Pattern.FIERY_DASH, "Phase 2 selects FIERY_DASH at 140px", logs)

	# Advance past windup (0.55s) -> ACTIVE -> hit wall -> RECOVERY (0.75s wall stun)
	res = _BossMachine.step(_BossMachine.InputSnapshot.create(390, 650, 2, -140.0, 0.0, true, false), st, 0.56)
	st = res.next_snapshot
	_assert_eq(res.next_ai_state, _BossMachine.AIState.PATTERN_ACTIVE, "FIERY_DASH enters ACTIVE", logs)
	res = _BossMachine.step(_BossMachine.InputSnapshot.create(390, 650, 2, -140.0, 0.0, true, true), st, 0.16)
	st = res.next_snapshot
	_assert_true("dash_wall_stun" in res.events, "FIERY_DASH hitting wall emits dash_wall_stun", logs)

	# Drop to <30% -> Phase 3 + DOUBLE_WAVE
	res = _BossMachine.step(_BossMachine.InputSnapshot.create(150, 650, 2, -80.0, 0.0, true), st, 0.016)
	st = res.next_snapshot
	_assert_eq(res.next_phase, 3, "Boss transitions to Phase 3 at <30% HP", logs)
	res = _BossMachine.step(_BossMachine.InputSnapshot.create(150, 650, 2, -80.0, 0.0, true), st, 1.25)
	st = res.next_snapshot
	st.attack_cooldown = 0.0
	st.double_wave_cooldown = 0.0
	res = _BossMachine.step(_BossMachine.InputSnapshot.create(150, 650, 2, -80.0, 0.0, true), st, 0.016)
	st = res.next_snapshot
	_assert_eq(res.active_pattern, _BossMachine.Pattern.DOUBLE_WAVE, "Phase 3 triggers DOUBLE_WAVE", logs)

	# Poise stun at 3 poise hits
	st.ai_state = _BossMachine.AIState.STALK
	_assert_eq(_BossMachine.apply_poise_hit(st, 1), false, "Poise 1/3 does not stun", logs)
	_assert_eq(_BossMachine.apply_poise_hit(st, 2), true, "Poise 3/3 triggers POISE_STUN", logs)
	_assert_eq(st.ai_state, _BossMachine.AIState.POISE_STUN, "State is POISE_STUN", logs)

	logs.append("[PASS] Seam 6: BossPhaseMachine (3 phases, patterns, braziers, poise)")


func _test_shop_logic(logs: Array[String]) -> void:
	var b1_inv := _ShopLogic.get_shop_inventory(1)
	var b2_inv := _ShopLogic.get_shop_inventory(2)
	_assert_eq(b1_inv.size(), 4, "ShopLogic Biome 1 has 4 items", logs)
	_assert_eq(b2_inv.size(), 5, "ShopLogic Biome 2 has 5 items", logs)

	var charm := _ShopLogic.get_item_by_id("vitality_charm")
	var blocked := _ShopLogic.apply_purchase(10, charm, {"biome_id": 1})
	_assert_eq(blocked["ok"], false, "Insufficient cells blocked", logs)
	_assert_eq(blocked["reason"], "INSUFFICIENT_CELLS", "Reason is INSUFFICIENT_CELLS", logs)

	var bought := _ShopLogic.apply_purchase(50, charm, {"biome_id": 1})
	_assert_eq(bought["ok"], true, "vitality_charm purchase succeeds", logs)
	_assert_eq(bought["next_cells"], 20, "Cells reduced 50 -> 20", logs)
	_assert_eq(bought["max_hp_bonus"], 25, "max_hp_bonus == 25", logs)

	# Limit per shop enforced
	var bought_again := _ShopLogic.apply_purchase(50, charm, {
		"biome_id": 1,
		"shop_counts": bought["shop_counts"],
		"run_counts": bought["run_counts"],
	})
	_assert_eq(bought_again["ok"], false, "Second purchase in same shop blocked", logs)

	# Blueprint #1 partial contribution (60 Cells)
	var bp1 := _ShopLogic.contribute_blueprint(35, {"contributed": 0, "cost": 60, "unlocked": false}, 35)
	_assert_eq(bp1["ok"], true, "Partial blueprint contribution 35/60 ok", logs)
	_assert_eq(bp1["unlocked"], false, "Not unlocked at 35/60", logs)
	_assert_eq(bp1["remaining"], 25, "Remaining 25 Cells", logs)

	var bp2 := _ShopLogic.contribute_blueprint(40, bp1, 40)
	_assert_eq(bp2["ok"], true, "Second blueprint contribution ok", logs)
	_assert_eq(bp2["spent"], 25, "Only spent remaining 25 Cells", logs)
	_assert_eq(bp2["next_cells"], 15, "40 - 25 == 15 Cells left", logs)
	_assert_eq(bp2["unlocked"], true, "Blueprint unlocked at 60/60", logs)

	logs.append("[PASS] Seam 7: ShopLogic & Blueprint #1 contribution")


func _test_mutation_system(logs: Array[String]) -> void:
	_assert_eq(_MutationSystem.get_all_mutations().size(), 3, "MutationSystem has 3 mutations", logs)

	var eq: Array[String] = []
	for m_id in ["ember_heart", "blood_ignite", "shadow_step"]:
		var r := _MutationSystem.equip_mutation(eq, m_id, 3)
		_assert_eq(r["ok"], true, "Equip %s succeeds" % m_id, logs)
		eq = r["active_mutations"]
	_assert_eq(eq.size(), 3, "3 mutations equipped", logs)

	var dup := _MutationSystem.equip_mutation(eq, "ember_heart", 3)
	_assert_eq(dup["ok"], false, "Duplicate mutation blocked", logs)

	var over := _MutationSystem.equip_mutation(["ember_heart", "blood_ignite"], "shadow_step", 2)
	_assert_eq(over["ok"], false, "Max slots enforced", logs)

	var mods := _MutationSystem.compute_stat_modifiers(eq)
	_assert_approx(float(mods["torch_drain_mult"]), 0.70, 0.001, "ember_heart torch_drain_mult == 0.70", logs)
	_assert_approx(float(mods["kill_torch_restore"]), 4.0, 0.001, "ember_heart kill_torch_restore == 4.0", logs)
	_assert_eq(int(mods["heal_on_crit_or_post_dodge_kill"]), 4, "blood_ignite heal == 4", logs)
	_assert_approx(float(mods["move_speed_mult"]), 1.15, 0.001, "blood_ignite move_speed_mult == 1.15", logs)
	_assert_eq(int(mods["nova_damage"]), 18, "shadow_step nova_damage == 18", logs)
	_assert_approx(float(mods["retaliation_dmg_mult"]), 1.35, 0.001, "shadow_step retaliation_dmg_mult == 1.35", logs)

	logs.append("[PASS] Seam 8: MutationSystem")


func _test_gd2_scenes_load(logs: Array[String]) -> void:
	var holder := Node2D.new()
	root.add_child(holder)
	for path in GD2_SCENES:
		var packed := load(path) as PackedScene
		_assert_true(packed != null, "Loaded PackedScene: %s" % path, logs)
		if packed != null:
			var inst := packed.instantiate()
			_assert_true(inst != null, "Instantiated: %s" % path, logs)
			if inst != null:
				holder.add_child(inst)
	holder.free()
	logs.append("[PASS] All 14 GD2 scenes load and instantiate cleanly")


func _add_test_floor(parent: Node2D, y_top: float = 256.0, width: float = 4000.0) -> void:
	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(width * 0.5, y_top + 16.0)
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 32.0)
	cs.shape = rect
	floor_body.add_child(cs)
	parent.add_child(floor_body)


func _test_bug_gd1_06_warden_arena_bounds(logs: Array[String]) -> void:
	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 5000.0)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate()
	player.position = Vector2(1800.0, 256.0) # OUTSIDE arena_x_min (1904)
	arena.add_child(player)

	var warden := (load("res://scenes/enemies/FacelessWarden.tscn") as PackedScene).instantiate()
	warden.position = Vector2(2050.0, 256.0)
	arena.add_child(warden)

	await physics_frame
	await physics_frame
	_assert_eq(bool(warden.get("is_active")), false, "BUG-GD1-06: Warden stays IDLE when player x < 1904", logs)

	# Move player inside arena -> activates
	player.position = Vector2(1930.0, 256.0)
	await physics_frame
	await physics_frame
	_assert_eq(bool(warden.get("is_active")), true, "BUG-GD1-06: Warden activates when player x >= 1904", logs)

	# Even if Warden is pushed left or player retreats < 1904, Warden stays >= 1904
	warden.position = Vector2(1880.0, 256.0)
	player.position = Vector2(1820.0, 256.0)
	await physics_frame
	_assert_true(warden.global_position.x >= 1904.0, "BUG-GD1-06: Warden clamped >= arena_x_min (1904) during combat", logs)

	arena.free()
	logs.append("[PASS] BUG-GD1-06: FacelessWarden arena_x_min guard")


func _test_props_cells_and_boss_integration(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	var sm := root.get_node_or_null("SaveManager")
	rm.call("start_run", 777)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 2000.0)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate()
	player.position = Vector2(100.0, 256.0)
	arena.add_child(player)

	# 1. RuneDoor + RuneSwitch (hit and interact)
	var door := (load("res://scenes/props/RuneDoor.tscn") as PackedScene).instantiate()
	door.position = Vector2(260.0, 256.0)
	arena.add_child(door)
	door.call("configure", "d1", "RUNE_LOCK", "r_test", true, 1, 160.0)
	_assert_eq(bool(door.get("is_locked")), true, "RuneDoor starts locked", logs)

	var sw := (load("res://scenes/props/RuneSwitch.tscn") as PackedScene).instantiate()
	sw.position = Vector2(180.0, 220.0)
	arena.add_child(sw)
	sw.call("configure", "sw1", "r_test")
	sw.call("take_hit", {"damage": 10})
	_assert_eq(bool(sw.get("is_activated")), true, "RuneSwitch activates on take_hit", logs)
	_assert_eq(bool(door.get("is_locked")), false, "RuneDoor unlocks when RuneSwitch activated", logs)

	# 2. SecretWall reveal when torch >= 50% and break on take_hit
	var wall := (load("res://scenes/props/SecretWall.tscn") as PackedScene).instantiate()
	wall.position = Vector2(120.0, 256.0)
	arena.add_child(wall)
	await process_frame
	_assert_eq(bool(wall.call("should_reveal_cracks")), true, "SecretWall cracks reveal at >= 50% torch within 64px", logs)
	rm.set("torch_fuel", 20.0)
	_assert_eq(bool(wall.call("should_reveal_cracks")), false, "SecretWall cracks hidden below 50% torch", logs)
	wall.call("take_hit", {"damage": 32, "interrupts_windup": true})
	_assert_eq(bool(wall.get("is_broken")), true, "SecretWall breaks on heavy hit", logs)

	# 3. CellPickup magnet within 48px
	rm.set("torch_fuel", 100.0)
	var cell := (load("res://scenes/items/CellPickup.tscn") as PackedScene).instantiate()
	cell.position = Vector2(130.0, 244.0) # ~30px from player
	arena.add_child(cell)
	cell.call("configure", 7, Vector2.ZERO, 256.0)
	for _i in range(25):
		await physics_frame
		if not is_instance_valid(cell):
			break
	_assert_eq(int(rm.get("run_cells")), 7, "CellPickup magnetized within 48px and added 7 run_cells", logs)

	# 4. MalakorBoss + 2 Arena Braziers extinguish on phase transition + defeat signals
	var b_left := (load("res://scenes/props/Brazier.tscn") as PackedScene).instantiate()
	b_left.set("brazier_id", "arena_b_l")
	b_left.set("starts_lit", true)
	b_left.set("is_boss_arena", true)
	b_left.position = Vector2(50.0, 256.0)
	arena.add_child(b_left)

	var boss := (load("res://scenes/enemies/MalakorBoss.tscn") as PackedScene).instantiate()
	boss.position = Vector2(200.0, 256.0)
	boss.set("arena_x_min", 20.0)
	boss.set("arena_x_max", 500.0)
	arena.add_child(boss)

	var phase_events := []
	boss.connect("boss_phase_changed", func(np: int, _mx: int) -> void: phase_events.append(np))
	await physics_frame # Boss activates in arena

	# Hit Boss down below 65% (<422) -> Phase 2 extinguishes arena braziers
	boss.call("take_hit", {"damage": 260, "source_pos": player.global_position, "hit_stop": 0.02})
	for _f in range(6):
		await physics_frame
	_assert_true(2 in phase_events, "Malakor emits boss_phase_changed(2)", logs)
	_assert_eq(bool(b_left.get("is_lit")), false, "Malakor phase transition extinguishes arena braziers", logs)

	# Finish Boss after invuln ends (simulate state invuln off for test speed)
	var ms: Variant = boss.get("_machine_state")
	ms.is_invulnerable = false
	boss.call("take_hit", {"damage": 500, "source_pos": player.global_position})
	_assert_eq(bool(rm.get("boss_defeated")), true, "Malakor death sets RunManager.boss_defeated = true", logs)

	# 5. Hellfire Greatsword burn + illuminated & Mutations
	if sm != null and sm.has_method("unlock_blueprint"):
		sm.call("unlock_blueprint", "hellfire_greatsword")
	_assert_eq(bool(rm.call("select_weapon", 4)), true, "Hellfire Greatsword selectable once unlocked", logs)
	rm.set("torch_fuel", 30.0) # DIM torch
	var dummy := (load("res://scenes/enemies/BoneSpearman.tscn") as PackedScene).instantiate()
	dummy.position = Vector2(140.0, 256.0)
	arena.add_child(dummy)
	dummy.call("take_hit", {
		"damage": 20,
		"source_pos": player.global_position,
		"applies_burn": true,
		"burn_dps": 4.0,
		"burn_duration": 3.0,
		"burn_lit_duration": 2.0,
		"burn_lit_dmg_mult": 1.25,
	})
	var second_hit: Dictionary = dummy.call("take_hit", {"damage": 20, "source_pos": player.global_position})
	_assert_eq(int(second_hit.get("damage", 0)), 25, "Hellfire Greatsword Chói Sáng grants +25% dmg even at DIM torch", logs)

	arena.free()
	logs.append("[PASS] Integration: RuneDoor/Switch, SecretWall, CellPickup, MalakorBoss, Hellfire Greatsword")


func _test_biome1_procedural_and_biome2_flow(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 9901)

	var b1 := (load("res://scenes/Biome1.tscn") as PackedScene).instantiate()
	root.add_child(b1)
	await process_frame
	_assert_eq(bool(b1.get_meta("procedural_active", false)), true, "Biome1 enters procedural mode when RunState.PLAYING", logs)
	var b1_layout: Dictionary = b1.call("get_generated_layout")
	var b1_expected_right := int(b1_layout.get("total_width_tiles", 0)) * 16
	var b1_player := b1.get_node("Player")
	var b1_cam := b1_player.get_node("Camera2D") as Camera2D
	_assert_true(int(b1_player.get("camera_limit_right")) > 2560, "Procedural Biome1 player.camera_limit_right > 2560", logs)
	_assert_eq(int(b1_player.get("camera_limit_right")), b1_expected_right, "Procedural Biome1 camera_limit_right matches total_width_tiles * 16", logs)
	_assert_eq(b1_cam.limit_right, int(b1_player.get("camera_limit_right")), "Procedural Biome1 Camera2D.limit_right matches player.camera_limit_right", logs)
	_assert_eq(b1_cam.enabled, true, "Procedural Biome1 Camera2D is enabled", logs)

	# Simulate opening & closing ShopOverlay and MutationOverlay, then moving player past x > 2560
	var b1_hud := b1.get_node("HUD")
	b1_hud.call("open_shop")
	_assert_eq(paused, true, "Biome1 ShopOverlay pauses SceneTree while open", logs)
	b1_hud.call("close_shop")
	_assert_eq(paused, false, "Biome1 ShopOverlay unpauses SceneTree on close", logs)
	b1_hud.call("open_mutations")
	_assert_eq(paused, true, "Biome1 MutationOverlay pauses SceneTree while open", logs)
	b1_hud.call("close_mutations")
	_assert_eq(paused, false, "Biome1 MutationOverlay unpauses SceneTree on close", logs)
	_assert_eq(bool(rm.get("is_paused")), false, "RunManager.is_paused == false after closing Shop/Mutation overlays", logs)

	var target_x_b1 := maxf(2800.0, float(b1_expected_right) - 320.0)
	_assert_true(b1_cam.get_screen_center_position().x < 2560.0, "Procedural Biome1 Camera2D starts near player spawn (< 2560)", logs)
	(b1_player as Node2D).global_position = Vector2(target_x_b1, 256.0)
	for _cf in range(30):
		await process_frame
	_assert_eq(b1_cam.limit_right, b1_expected_right, "Procedural Biome1 Camera2D.limit_right stays total_width_tiles * 16 after overlays", logs)
	_assert_true(b1_cam.get_screen_center_position().x > 2560.0, "Procedural Biome1 Camera2D follows player past x > 2560 after closing Shop/Mutation", logs)
	_assert_true(get_nodes_in_group("bosses").size() >= 1, "Procedural Biome1 spawns MalakorBoss", logs)
	_assert_true(get_nodes_in_group("shop_altars").size() >= 1, "Procedural Biome1 spawns ShopAltar", logs)
	_assert_true(get_nodes_in_group("secret_walls").size() >= 1, "Procedural Biome1 spawns SecretWall", logs)
	_assert_true(get_nodes_in_group("rune_switches").size() >= 1, "Procedural Biome1 spawns RuneSwitch", logs)
	b1.free()

	_assert_eq(bool(rm.call("advance_to_next_biome") == false), true, "Cannot advance before Boss defeated", logs)
	rm.call("register_enemy_killed", "malakor", true)
	_assert_eq(bool(rm.call("reach_exit_gate", "NEXT_BIOME")), true, "ExitGate NEXT_BIOME advances to Biome 2", logs)

	var b2 := (load("res://scenes/Biome2.tscn") as PackedScene).instantiate()
	root.add_child(b2)
	await process_frame
	_assert_eq(int(rm.get("current_biome")), 2, "Biome2 sets current_biome == 2", logs)
	var b2_layout: Dictionary = b2.call("get_generated_layout")
	var b2_expected_right := int(b2_layout.get("total_width_tiles", 0)) * 16
	var b2_player := b2.get_node("Player")
	var b2_cam := b2_player.get_node("Camera2D") as Camera2D
	_assert_true(int(b2_player.get("camera_limit_right")) > 2560, "Biome2 player.camera_limit_right > 2560", logs)
	_assert_eq(int(b2_player.get("camera_limit_right")), b2_expected_right, "Biome2 camera_limit_right matches total_width_tiles * 16", logs)
	_assert_eq(b2_cam.limit_right, int(b2_player.get("camera_limit_right")), "Biome2 Camera2D.limit_right matches player.camera_limit_right", logs)
	_assert_eq(b2_cam.enabled, true, "Biome2 Camera2D is enabled", logs)

	var b2_hud := b2.get_node("HUD")
	b2_hud.call("open_shop")
	b2_hud.call("close_shop")
	b2_hud.call("open_mutations")
	b2_hud.call("close_mutations")
	_assert_eq(paused, false, "Biome2 SceneTree unpaused after closing Shop/Mutation overlays", logs)
	var target_x_b2 := maxf(2800.0, float(b2_expected_right) - 320.0)
	(b2_player as Node2D).global_position = Vector2(target_x_b2, 256.0)
	for _cf in range(30):
		await process_frame
	_assert_true(b2_cam.get_screen_center_position().x > 2560.0, "Biome2 Camera2D follows player past x > 2560 after closing Shop/Mutation", logs)
	_assert_true(get_nodes_in_group("elite").size() >= 1, "Biome2 spawns AshenJudge Elite", logs)
	_assert_true(get_nodes_in_group("exit_gates").size() >= 1, "Biome2 spawns ExitGate", logs)
	b2.free()

	rm.call("reset_run", false)
	logs.append("[PASS] Procedural Biome1 -> Biome2 level generation & progression")


func _test_gd2_integration_fixes(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 8802)

	# 1. Procedural Biome1: MalakorBoss wired to HUD.BossBarBox (not EliteBarBox) + BarredWindow occluders & shadows
	var b1 := (load("res://scenes/Biome1.tscn") as PackedScene).instantiate()
	root.add_child(b1)
	await process_frame

	var b1_hud := b1.get_node("HUD")
	var b1_boss_box := b1_hud.get_node("RootControl/BossBarBox") as Control
	var b1_elite_box := b1_hud.get_node("RootControl/EliteBarBox") as Control
	var b1_ctrl := b1.get_node("RoomRuntimeController")
	b1_ctrl.call("_lock_room", "room_boss")
	_assert_eq(b1_boss_box.visible, true, "RoomRuntimeController._lock_room('room_boss') shows HUD.BossBarBox", logs)
	_assert_eq(b1_elite_box.visible, false, "RoomRuntimeController._lock_room('room_boss') keeps HUD.EliteBarBox hidden", logs)

	var malakor: Node = null
	for node in get_nodes_in_group("bosses"):
		if b1.is_ancestor_of(node):
			malakor = node
			break
	_assert_true(malakor != null, "MalakorBoss spawned inside Biome1", logs)
	if malakor != null:
		malakor.emit_signal("boss_hp_changed", 390, 650, 2)
		_assert_eq(str((b1_hud.get_node("RootControl/BossBarBox/BossHeaderRow/BossPhaseLabel") as Label).text), "PHA II", "boss_hp_changed updates BossBarBox phase", logs)
		malakor.emit_signal("boss_phase_changed", 3, 3)
		_assert_eq(str((b1_hud.get_node("RootControl/BossBarBox/BossHeaderRow/BossPhaseLabel") as Label).text), "PHA III", "boss_phase_changed updates BossBarBox to PHA III", logs)
		malakor.emit_signal("boss_defeated", "malakor")
		_assert_eq(b1_boss_box.visible, false, "boss_defeated hides HUD.BossBarBox", logs)

	# BarredWindow occluders & GodRayLight shadow_enabled
	var b1_win := b1.get_node_or_null("BarredWindows/BarredWindow1")
	_assert_true(b1_win != null and b1_win.find_children("", "LightOccluder2D", false, false).size() >= 6, "Procedural BarredWindow has 6 LightOccluder2D children", logs)
	var b1_ray := b1.get_node_or_null("Lighting/GodRayLight1") as PointLight2D
	_assert_true(b1_ray != null and b1_ray.shadow_enabled, "Procedural GodRayLight has shadow_enabled = true", logs)

	# 2. ExitGate NEXT_BIOME does NOT enable BiomeTransition on Biome1, and queues Biome2 transition
	rm.call("register_enemy_killed", "malakor", true)
	var gate: Node = null
	for g in get_nodes_in_group("exit_gates"):
		if b1.is_ancestor_of(g):
			gate = g
			break
	_assert_true(gate != null, "Biome1 procedural ExitGate present", logs)
	if gate != null:
		# Point next_biome_scene empty only if testing without scene switch; here keep Biome2.tscn & clean up current_scene
		gate.call("_trigger_exit")
		var b1_trans := b1_hud.get_node("RootControl/BiomeTransition") as Control
		_assert_eq(b1_trans.visible, false, "ExitGate NEXT_BIOME does NOT flash BiomeTransition on Biome1", logs)
		_assert_eq(int(rm.get("current_biome")), 2, "ExitGate advances RunManager to Biome 2", logs)
		_assert_eq(rm.has_meta("pending_biome_transition"), true, "ExitGate sets pending_biome_transition for Biome2 HUD", logs)
	b1.free()

	# Wait 1 frame for deferred change_scene_to_file("res://scenes/Biome2.tscn") to execute
	await process_frame
	var b2 := current_scene
	if b2 == null:
		b2 = (load("res://scenes/Biome2.tscn") as PackedScene).instantiate()
		root.add_child(b2)
		await process_frame

	# 3. Biome2 HUD plays BiomeTransition, camera limits match Biome2 layout, torch_flicker preserves #38314d -> #1c1218, SecretWall uses catacombs_tileset
	var b2_player := b2.get_node("Player")
	var b2_cam := b2_player.get_node("Camera2D") as Camera2D
	var b2_layout: Dictionary = b2.call("get_generated_layout")
	_assert_true(int(b2_player.get("camera_limit_right")) > 2560, "Biome2 after transition preserves player.camera_limit_right > 2560", logs)
	_assert_eq(b2_cam.limit_right, int(b2_layout.get("total_width_tiles", 0)) * 16, "Biome2 after transition Camera2D.limit_right matches total_width_tiles * 16", logs)
	var b2_hud := b2.get_node("HUD")
	var b2_trans := b2_hud.get_node("RootControl/BiomeTransition") as Control
	_assert_eq(b2_trans.visible, true, "Biome2 HUD plays BiomeTransition after ExitGate", logs)
	_assert_eq(rm.has_meta("pending_biome_transition"), false, "Biome2 clears pending_biome_transition", logs)

	# Verify AshenJudge -> EliteBarBox with THẨM PHÁN TRO TÀN
	var b2_ctrl := b2.get_node("RoomRuntimeController")
	b2_ctrl.call("_lock_room", "room_elite")
	var b2_elite_lbl := b2_hud.get_node("RootControl/EliteBarBox/EliteNameLabel") as Label
	_assert_eq(b2_elite_lbl.text, "THẨM PHÁN TRO TÀN", "Biome2 EliteBarBox displays THẨM PHÁN TRO TÀN", logs)

	# Verify torch_flicker preserves Biome2 CanvasModulate color (#38314d at 100% -> #1c1218 at 0%)
	var b2_cm := b2.get_node("Lighting/CanvasModulate") as CanvasModulate
	var b2_torch := b2.get_node("Player/TorchLight") as PointLight2D
	_assert_true(b2_cm.color.is_equal_approx(Color(0.219608, 0.192157, 0.301961, 1.0)), "Biome2 CanvasModulate stays #38314d at 100% torch", logs)
	b2_torch.call("set_torch_percent", 0.0)
	b2_torch.call("_refresh_target_profile", true)
	_assert_true(b2_cm.color.is_equal_approx(Color(0.109804, 0.0705882, 0.0941176, 1.0)), "Biome2 CanvasModulate transitions to #1c1218 at 0% torch", logs)

	# Verify SecretWall uses catacombs_tileset.png in Biome 2
	var sw_node: Node = null
	for sw in get_nodes_in_group("secret_walls"):
		if b2.is_ancestor_of(sw):
			sw_node = sw
			break
	_assert_true(sw_node != null, "Biome2 spawns SecretWall", logs)
	if sw_node != null:
		var holder := sw_node.get_node("BlocksHolder")
		var used_catacombs := false
		for ch in holder.get_children():
			if ch is Sprite2D and ch.texture is AtlasTexture:
				var atlas := ch.texture as AtlasTexture
				if atlas.atlas != null and atlas.atlas.resource_path.ends_with("catacombs_tileset.png"):
					used_catacombs = true
					break
		_assert_eq(used_catacombs, true, "SecretWall uses catacombs_tileset.png in Biome 2", logs)

	b2.free()
	rm.call("reset_run", false)
	logs.append("[PASS] GD2 integration fixes (BossBarBox, ExitGate->Biome2 transition, Biome2 ambient, occluders, SecretWall)")


func _test_room_lock_containment_and_rune_door_heights(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 7701)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 1400.0)

	# Test 4: Independent RuneDoor CollisionShape2D heights (320.0 vs 128.0, plus pre-add_child 192.0)
	var door_scene := load("res://scenes/props/RuneDoor.tscn") as PackedScene
	var door_tall := door_scene.instantiate()
	door_tall.position = Vector2(216.0, 256.0)
	arena.add_child(door_tall)
	door_tall.call("configure", "d_tall", "COMBAT_LOCK", "room_combat_0", false, 0, 320.0)

	var door_short := door_scene.instantiate()
	door_short.position = Vector2(584.0, 256.0)
	arena.add_child(door_short)
	door_short.call("configure", "d_short", "COMBAT_LOCK", "room_combat_0", false, 0, 128.0)

	var door_pre := door_scene.instantiate()
	door_pre.call("configure", "d_pre", "RUNE_LOCK", "r_pre", true, 1, 192.0)
	door_pre.position = Vector2(700.0, 256.0)
	arena.add_child(door_pre)

	var cs_tall := door_tall.get_node("CollisionShape2D") as CollisionShape2D
	var cs_short := door_short.get_node("CollisionShape2D") as CollisionShape2D
	var cs_pre := door_pre.get_node("CollisionShape2D") as CollisionShape2D
	var rect_tall := cs_tall.shape as RectangleShape2D
	var rect_short := cs_short.shape as RectangleShape2D
	var rect_pre := cs_pre.shape as RectangleShape2D

	_assert_true(rect_tall != null and rect_short != null and rect_tall != rect_short, "RuneDoor instances duplicate RectangleShape2D independently", logs)
	_assert_approx(rect_tall.size.y, 320.0, 0.01, "Tall RuneDoor keeps height 320.0 after short door configured", logs)
	_assert_approx(cs_tall.position.y, -160.0, 0.01, "Tall RuneDoor CollisionShape2D.position.y == -160.0", logs)
	_assert_approx(rect_short.size.y, 128.0, 0.01, "Short RuneDoor has height 128.0", logs)
	_assert_approx(cs_short.position.y, -64.0, 0.01, "Short RuneDoor CollisionShape2D.position.y == -64.0", logs)
	_assert_approx(rect_pre.size.y, 192.0, 0.01, "Pre-add_child configured RuneDoor has height 192.0", logs)
	_assert_approx(cs_pre.position.y, -96.0, 0.01, "Pre-add_child configured RuneDoor CollisionShape2D.position.y == -96.0", logs)

	# RoomRuntimeController setup: room_combat_0 spans x=[200..600] (cols 12..37, width 25 tiles -> 192..592)
	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(140.0, 256.0)
	arena.add_child(player)

	var ctrl: Node = (load("res://scripts/map/room_runtime_controller.gd") as GDScript).new()
	arena.add_child(ctrl)
	var room_def := {
		"room_id": "room_combat_0",
		"locked_on_enter": true,
		"tile_rect": Rect2i(12, 0, 25, 20), # x: 192..592, y: 0..320 (inner bounds x: 216..568)
		"trigger_x": 240.0,
	}
	ctrl.call("setup", [room_def], player, null)
	ctrl.call("register_door", "room_combat_0", door_tall)
	ctrl.call("register_door", "room_combat_0", door_short)

	# Test 1: Enemy registered (one spawned inside then wandered outside; one registered outside) -> pulled inside on _lock_room
	var husk := (load("res://scenes/enemies/ShackledHusk.tscn") as PackedScene).instantiate() as CharacterBody2D
	var home_pos := Vector2(360.0, 256.0)
	husk.position = home_pos
	arena.add_child(husk)
	ctrl.call("register_enemy", "room_combat_0", husk)

	# Simulate enemy chasing player outside room before room locks
	husk.global_position = Vector2(120.0, 256.0)
	husk.velocity = Vector2(-140.0, 0.0)

	var bat := (load("res://scenes/enemies/NightbloodBat.tscn") as PackedScene).instantiate() as CharacterBody2D
	bat.position = Vector2(680.0, 180.0) # registered outside right bound
	arena.add_child(bat)
	ctrl.call("register_enemy", "room_combat_0", bat)

	# Player enters trigger_x -> _process locks room and pulls outside enemies back inside
	player.global_position = Vector2(250.0, 256.0)
	ctrl.call("_process", 0.016)
	_assert_eq(bool(door_tall.get("is_locked")), true, "COMBAT_LOCK left door locks on room enter", logs)
	_assert_eq(bool(door_short.get("is_locked")), true, "COMBAT_LOCK right door locks on room enter", logs)
	_assert_approx(husk.global_position.x, home_pos.x, 0.1, "Enemy pulled back to registered home_pos.x on room lock", logs)
	_assert_eq(husk.velocity, Vector2.ZERO, "Enemy velocity reset to ZERO on room lock pullback", logs)
	_assert_true(bat.global_position.x >= 216.0 and bat.global_position.x <= 568.0, "Outside-registered bat clamped inside room x bounds on lock", logs)

	# Test 2: While locked, enemy gets knocked/flies outside tile_rect -> periodic _process check pulls back + velocity ZERO
	husk.global_position = Vector2(760.0, 256.0)
	husk.velocity = Vector2(280.0, -45.0)
	bat.global_position = Vector2(640.0, -40.0)
	bat.velocity = Vector2(180.0, -120.0)
	ctrl.call("_process", 0.26)
	_assert_approx(husk.global_position.x, home_pos.x, 0.1, "Locked room periodic check pulls escaped husk back to home_pos", logs)
	_assert_eq(husk.velocity, Vector2.ZERO, "Locked room periodic check resets husk velocity to ZERO", logs)
	_assert_true(bat.global_position.x >= 216.0 and bat.global_position.x <= 568.0, "Locked room periodic check pulls escaped bat back into x bounds", logs)
	_assert_true(bat.global_position.y >= 0.0 and bat.global_position.y <= 320.0, "Locked room periodic check pulls escaped bat back into y bounds", logs)
	_assert_eq(bat.velocity, Vector2.ZERO, "Locked room periodic check resets bat velocity to ZERO", logs)

	# Test 3: Killing all enemies unlocks doors and emits room_cleared
	var cleared_ids: Array[String] = []
	ctrl.connect("room_cleared", func(rid: String) -> void: cleared_ids.append(rid))
	husk.call("take_hit", {"damage": 9999, "source_pos": player.global_position})
	_assert_eq(bool(door_tall.get("is_locked")), true, "Door remains locked while 1 enemy alive", logs)
	bat.call("take_hit", {"damage": 9999, "source_pos": player.global_position})
	_assert_eq(bool(door_tall.get("is_locked")), false, "Left COMBAT_LOCK door unlocks when all enemies die", logs)
	_assert_eq(bool(door_short.get("is_locked")), false, "Right COMBAT_LOCK door unlocks when all enemies die", logs)
	_assert_true("room_combat_0" in cleared_ids, "room_cleared signal emitted for room_combat_0", logs)

	arena.free()
	rm.call("reset_run", false)
	logs.append("[PASS] COMBAT_LOCK enemy containment pullback & independent RuneDoor heights")
