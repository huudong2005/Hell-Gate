extends SceneTree

## Headless unit & integration tests for GĐ3 Gameplay:
## - MapGenerator Biome 3 (>= 5 templates, EmberGrates, LoreTablets, Elite + Boss) & Brazier rules (B1 3/3, B2/B3 no 2 consecutive missing + brazier before Elite/Boss)
## - AzraelPhaseMachine (950 HP, 70%/35% thresholds, patterns, 2-brazier armor break, poise & light counter stun)
## - SpriteSheetLoader & JuiceEffects + Player Art Pass (12 animations, VisualPivot collider isolation, squash/stretch)
## - All 12 GĐ3 scenes load & instantiate cleanly
## - EmberGrate 3.2s cycle & damage, LoreTablet [E] -> SaveManager
## - Biome 3 enemies (CinderKnight shield, WickLeechImp torch restore, ObsidianGoliath poise 2, ObsidianGatekeeper, AzraelBoss + breakable ShadowOrb)
## - Biome 2 -> Biome 3 ExitGate transition, Biome 3 ambient (#422026 -> #1c0b10), ExitGate VICTORY
## - DebugManager warp_room + camera limits + clear_room integration across Biome 1/2/3

const _MapGenerator := preload("res://scripts/map/map_generator.gd")
const _AzraelMachine := preload("res://scripts/enemies/azrael_phase_machine.gd")
const _SpriteSheetLoader := preload("res://scripts/art/sprite_sheet_loader.gd")
const _JuiceEffects := preload("res://scripts/art/juice_effects.gd")
const _GameData := preload("res://scripts/run/game_data.gd")
const _PlayerStateMachine := preload("res://scripts/player_state_machine.gd")

const GD3_SCENES := [
	"res://scenes/Biome3.tscn",
	"res://scenes/props/EmberGrate.tscn",
	"res://scenes/props/LoreTablet.tscn",
	"res://scenes/enemies/EnemyProjectile.tscn",
	"res://scenes/enemies/BloodSigil.tscn",
	"res://scenes/enemies/InfernalPillar.tscn",
	"res://scenes/enemies/CinderKnight.tscn",
	"res://scenes/enemies/WickLeechImp.tscn",
	"res://scenes/enemies/BloodSigilAcolyte.tscn",
	"res://scenes/enemies/ObsidianGoliath.tscn",
	"res://scenes/enemies/ObsidianGatekeeper.tscn",
	"res://scenes/enemies/AzraelBoss.tscn",
]

const TEST_SAVE_PATH := "user://test_gd3_gameplay_save.json"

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

	_test_map_generator_biome3_and_braziers(logs)
	_test_azrael_phase_machine(logs)
	_test_art_pass_loader_and_juice(logs)
	_test_gd3_scenes_load(logs)
	await _test_player_artpass_and_visual_pivot(logs)
	await _test_warden_blade_6_combo_and_slash_fx(logs)
	await _test_ember_grate_and_lore_tablet(logs)
	await _test_biome3_enemies_and_azrael(logs)
	await _test_god_mode_full_immunity(logs)
	await _test_biome2_to_biome3_and_debug_warp(logs)

	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))

	var dm := root.get_node_or_null("DebugManager")
	if dm != null and dm.has_method("set_test_override_mode"):
		dm.call("set_test_override_mode", -1)

	for line in logs:
		print(line)

	if _failures.size() > 0:
		push_error("GD3 gameplay tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD3 gameplay tests PASSED: %d/%d assertions" % [_passed, _passed])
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


func _add_test_floor(parent: Node2D, y_top: float = 256.0, width: float = 2400.0) -> void:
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


func _room_has_brazier(room: Dictionary, braziers: Array) -> bool:
	var rect: Rect2i = room.get("tile_rect", Rect2i())
	var x0 := float(rect.position.x * 16)
	var x1 := float((rect.position.x + rect.size.x) * 16)
	for b in braziers:
		var pos: Vector2 = b.get("pos", Vector2(-999, 0))
		if pos.x >= x0 and pos.x <= x1:
			return true
	return false


func _test_map_generator_biome3_and_braziers(logs: Array[String]) -> void:
	var b3_pool := _MapGenerator.get_combat_template_pool(3)
	_assert_true(b3_pool.size() >= 5, "Biome 3 has >= 5 combat templates (%d)" % b3_pool.size(), logs)

	for s_i in range(10):
		var seed_val := 5000 + s_i * 137

		# Biome 1: 3/3 COMBAT rooms MUST have a Brazier
		var l1 := _MapGenerator.generate_biome_layout(1, seed_val)
		var b1_braziers: Array = l1["spawns"]["braziers"]
		var b1_combat_count := 0
		var b1_combat_with_brazier := 0
		for r in l1["rooms"]:
			if str(r["room_type_name"]) == "COMBAT":
				b1_combat_count += 1
				if _room_has_brazier(r, b1_braziers):
					b1_combat_with_brazier += 1
		_assert_eq(b1_combat_with_brazier, b1_combat_count, "Biome 1 seed %d has Brazier in all %d COMBAT rooms" % [seed_val, b1_combat_count], logs)

		# Biome 2 & 3: No 2 consecutive main-path rooms missing Brazier; always Brazier before ELITE/BOSS
		for bid in [2, 3]:
			var l := _MapGenerator.generate_biome_layout(bid, seed_val)
			var braziers: Array = l["spawns"]["braziers"]
			var main_rooms: Array = []
			for r in l["rooms"]:
				var rt := str(r["room_type_name"])
				if rt != "SECRET" and rt != "EXIT":
					main_rooms.append(r)

			var two_missing := false
			var missing_before_arena := false
			for i in range(main_rooms.size()):
				var cur_has := _room_has_brazier(main_rooms[i], braziers)
				if i > 0:
					var prev_has := _room_has_brazier(main_rooms[i - 1], braziers)
					if not cur_has and not prev_has:
						two_missing = true
					var rt_cur := str(main_rooms[i]["room_type_name"])
					if (rt_cur == "ELITE" or rt_cur == "BOSS") and str(main_rooms[i - 1]["room_type_name"]) != "ELITE":
						if not prev_has:
							missing_before_arena = true
			_assert_eq(two_missing, false, "Biome %d seed %d has no 2 consecutive rooms without Brazier" % [bid, seed_val], logs)
			_assert_eq(missing_before_arena, false, "Biome %d seed %d always has Brazier before ELITE/BOSS" % [bid, seed_val], logs)

	# Full Biome 3 structure check
	var l3 := _MapGenerator.generate_biome_layout(3, 98765)
	var types3 := {}
	for r in l3["rooms"]:
		types3[str(r["room_type_name"])] = true
	for req in ["START", "COMBAT", "RUNE_LOCK", "SHOP", "SECRET", "ELITE", "BOSS", "EXIT"]:
		_assert_true(types3.has(req), "Biome 3 layout contains %s room" % req, logs)
	var sp3: Dictionary = l3["spawns"]
	_assert_eq(bool(sp3.get("has_mutation_altar", false)), true, "Biome 3 START has MutationAltar", logs)
	_assert_true((sp3.get("ember_grates", []) as Array).size() >= 1, "Biome 3 spawns EmberGrates", logs)
	_assert_eq((sp3.get("lore_tablets", []) as Array).size(), 3, "Biome 3 spawns all 3 LoreTablets", logs)
	_assert_eq(str(sp3["boss"].get("enemy_id", "")), "azrael", "Biome 3 BOSS is Azrael", logs)
	var b3_arena_braziers := 0
	for b in sp3["braziers"]:
		if bool(b.get("is_boss_arena", false)) and bool(b.get("starts_lit", false)):
			b3_arena_braziers += 1
	_assert_eq(b3_arena_braziers, 2, "Azrael arena has 2 lit Braziers at start", logs)
	logs.append("[PASS] MapGenerator Biome 3 (>=5 templates, EmberGrates, Lore, Azrael) & Brazier rules")


func _test_azrael_phase_machine(logs: Array[String]) -> void:
	_assert_eq(_AzraelMachine.compute_target_phase(950, 950, 2), 1, "Azrael 100% HP is Phase 1", logs)
	_assert_eq(_AzraelMachine.compute_target_phase(665, 950, 2), 2, "Azrael <= 70% HP is Phase 2", logs)
	_assert_eq(_AzraelMachine.compute_target_phase(332, 950, 2), 3, "Azrael <= 35% HP is Phase 3", logs)
	_assert_eq(_AzraelMachine.compute_target_phase(950, 950, 0), 3, "Torch 0% forces Azrael Phase 3", logs)

	var mods_2b := _AzraelMachine.get_torch_combat_modifiers(2, 80.0, 2)
	_assert_approx(float(mods_2b["incoming_damage_mult"]), 1.265, 0.005, "Strong Torch + 2 lit braziers = 1.15 * 1.10 dmg", logs)
	_assert_approx(float(mods_2b["windup_mult"]), 1.15, 0.001, "2 lit braziers slows shadow windups by 1.15x", logs)

	var st := _AzraelMachine.StateSnapshot.new()
	var res := _AzraelMachine.step(_AzraelMachine.InputSnapshot.create(950, 950, 2, -70.0, 0.0, true), st, 0.016)
	st = res.next_snapshot
	_assert_eq(st.is_active, true, "Azrael activates in arena", logs)

	# Drop to 70% -> Phase 2 + extinguish braziers
	res = _AzraelMachine.step(_AzraelMachine.InputSnapshot.create(660, 950, 2, -70.0, 0.0, true), st, 0.016)
	st = res.next_snapshot
	_assert_eq(res.next_phase, 2, "Azrael transitions to Phase 2 at <= 70% HP", logs)
	_assert_true("extinguish_arena_braziers" in res.events, "Azrael Phase 2 extinguishes braziers", logs)
	_assert_eq(res.is_invulnerable, true, "Azrael invulnerable during transition", logs)

	# Finish transition -> Phase 3 at <= 35%
	res = _AzraelMachine.step(_AzraelMachine.InputSnapshot.create(660, 950, 2, -140.0, 0.0, true), st, 1.15)
	st = res.next_snapshot
	res = _AzraelMachine.step(_AzraelMachine.InputSnapshot.create(320, 950, 2, -140.0, 0.0, true), st, 0.016)
	st = res.next_snapshot
	_assert_eq(res.next_phase, 3, "Azrael transitions to Phase 3 at <= 35% HP", logs)

	# Light Counter Stun (Phản Quang Choáng) on ECLIPSE_BEAM windup
	st.ai_state = _AzraelMachine.AIState.PATTERN_WINDUP
	st.active_pattern = _AzraelMachine.Pattern.ECLIPSE_BEAM
	var stunned := _AzraelMachine.apply_poise_hit(st, 1, 2, 60.0)
	_assert_eq(stunned, true, "Strong Torch <= 80px heavy hit triggers Phản Quang Choáng on ECLIPSE_BEAM", logs)
	_assert_eq(st.ai_state, _AzraelMachine.AIState.POISE_STUN, "Azrael enters POISE_STUN", logs)
	_assert_approx(st.stun_duration, 0.65, 0.001, "Counter stun lasts 0.65s", logs)
	logs.append("[PASS] AzraelPhaseMachine (3 phases 70%/35%, braziers, armor break, light counter stun)")


func _test_art_pass_loader_and_juice(logs: Array[String]) -> void:
	var loaded := _SpriteSheetLoader.build_sprite_frames_from_json("res://art/player_sheet_artpass.json")
	_assert_eq(bool(loaded.get("ok", false)), true, "SpriteSheetLoader loads player_sheet_artpass.json", logs)
	var frames: SpriteFrames = loaded.get("frames", null)
	_assert_true(frames != null, "player_sheet_artpass SpriteFrames valid", logs)
	if frames != null:
		for anim in ["idle", "run", "jump_anticipation", "jump_up", "fall", "land", "dodge", "attack_windup", "attack_strike", "attack_recovery", "hurt", "death"]:
			_assert_true(frames.has_animation(anim), "player_sheet_artpass has '%s' animation" % anim, logs)

	for json_path in [
		"res://art/enemy_shackled_husk.json",
		"res://art/enemy_nightblood_bat.json",
		"res://art/enemy_ashen_cultist.json",
		"res://art/enemy_faceless_warden.json",
		"res://art/bone_spearman_sheet.json",
		"res://art/lantern_wraith_sheet.json",
		"res://art/bell_cursed_sheet.json",
		"res://art/ashen_judge_sheet.json",
		"res://art/boss_malakor_sheet.json",
	]:
		var res := _SpriteSheetLoader.build_sprite_frames_from_json(json_path)
		_assert_eq(bool(res.get("ok", false)), true, "ArtPass JSON valid: %s" % json_path, logs)

	var knight_loaded := _SpriteSheetLoader.build_sprite_frames_from_json("res://art/knight/knight_red_cape.json")
	_assert_eq(bool(knight_loaded.get("ok", false)), true, "SpriteSheetLoader loads knight_red_cape.json (per-anim image)", logs)
	var k_frames: SpriteFrames = knight_loaded.get("frames", null)
	_assert_true(k_frames != null, "knight_red_cape SpriteFrames valid", logs)
	if k_frames != null:
		for anim in ["idle", "walk", "run", "jump", "fall", "dash", "dodge", "combo1", "combo2", "combo3", "combo4", "combo5", "combo6", "air_attack", "hurt", "die", "death", "interact", "injured_recover", "jump_anticipation", "jump_up", "land", "attack_windup", "attack_strike", "attack_recovery"]:
			_assert_true(k_frames.has_animation(anim), "knight_red_cape has '%s' animation" % anim, logs)

	var sq_jump := _JuiceEffects.compute_squash_target("jumped")
	_assert_true(sq_jump.x < 1.0 and sq_jump.y > 1.0, "Jump stretches vertically", logs)
	var sq_land := _JuiceEffects.compute_squash_target("landed", 360.0)
	_assert_true(sq_land.x > 1.0 and sq_land.y < 1.0, "Land squashes horizontally", logs)
	var cape_pts := _JuiceEffects.compute_cape_points(1, Vector2(135.0, 0.0), 0.5)
	_assert_eq(cape_pts.size(), 5, "CapeTrail computes 5 points", logs)
	logs.append("[PASS] SpriteSheetLoader (12 player anims + GD1/GD2 enemy JSONs) & JuiceEffects")


func _test_gd3_scenes_load(logs: Array[String]) -> void:
	var holder := Node2D.new()
	root.add_child(holder)
	for path in GD3_SCENES:
		var packed := load(path) as PackedScene
		_assert_true(packed != null, "Loaded PackedScene: %s" % path, logs)
		if packed != null:
			var inst := packed.instantiate()
			_assert_true(inst != null, "Instantiated: %s" % path, logs)
			if inst != null:
				holder.add_child(inst)
	holder.free()
	logs.append("[PASS] All 12 GĐ3 scenes load and instantiate cleanly")


func _test_player_artpass_and_visual_pivot(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 301)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 800.0)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(200.0, 256.0)
	arena.add_child(player)
	await physics_frame
	await physics_frame

	var vp := player.get_node_or_null("VisualPivot") as Node2D
	var col := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var hurt := player.get_node_or_null("PlayerHurtbox") as Area2D
	var cape := player.get_node_or_null("VisualPivot/CapeTrail") as Line2D
	var spr := player.get_node_or_null("VisualPivot/AnimatedSprite2D") as AnimatedSprite2D
	_assert_true(vp != null, "Player has VisualPivot", logs)
	_assert_true(cape != null, "VisualPivot has CapeTrail", logs)
	_assert_true(spr != null and spr.sprite_frames != null and spr.sprite_frames.has_animation("jump_anticipation"), "Player uses 12-row artpass sheet", logs)
	_assert_true(spr != null and spr.sprite_frames != null and spr.sprite_frames.has_animation("combo1") and spr.sprite_frames.has_animation("combo2") and spr.sprite_frames.has_animation("combo3") and spr.sprite_frames.has_animation("combo4") and spr.sprite_frames.has_animation("combo5") and spr.sprite_frames.has_animation("combo6") and spr.sprite_frames.has_animation("air_attack"), "Player knight sheet has combo1..6 & air_attack", logs)
	_assert_true(spr != null and spr.sprite_frames != null and spr.sprite_frames.has_animation("walk") and spr.sprite_frames.has_animation("interact") and spr.sprite_frames.has_animation("injured_recover"), "Player knight sheet has walk, interact, injured_recover", logs)
	_assert_eq(spr.offset, Vector2(0, -27), "Player AnimatedSprite2D offset matches knight_red_cape.json (0,-27)", logs)

	# Attack step anim mapping: combo1..6 on ground, air_attack in air
	for s_i in range(6):
		_assert_eq(str(player.call("_resolve_attack_anim_name", s_i)), "combo%d" % (s_i + 1), "Ground step %d resolves to combo%d" % [s_i, s_i + 1], logs)

	# Airborne attack resolves to air_attack
	player.position = Vector2(200.0, 180.0)
	await physics_frame
	await physics_frame
	_assert_eq(str(player.call("_resolve_attack_anim_name", 0)), "air_attack", "Airborne attack resolves to air_attack", logs)
	player.position = Vector2(200.0, 256.0)
	await physics_frame
	await physics_frame

	# Brazier [E] triggers interact animation without locking state
	var brazier := (load("res://scenes/props/Brazier.tscn") as PackedScene).instantiate()
	brazier.set("brazier_id", "knight_test_brazier")
	brazier.position = Vector2(210.0, 256.0)
	arena.add_child(brazier)
	brazier.call("interact")
	_assert_eq(str(spr.animation), "interact", "Brazier interact triggers player interact animation", logs)

	# First heal in run triggers injured_recover once per run, resets on start_run
	rm.call("apply_damage", 25)
	rm.call("heal_player", 10)
	_assert_eq(str(spr.animation), "injured_recover", "First heal in run triggers injured_recover animation", logs)
	_assert_eq(bool(player.get("_played_first_heal_recover")), true, "_played_first_heal_recover set after first heal", logs)
	player.call("play_interact_anim")
	rm.call("heal_player", 10)
	_assert_eq(str(spr.animation), "interact", "Second heal in same run does not replay injured_recover", logs)
	rm.call("start_run", 305)
	_assert_eq(bool(player.get("_played_first_heal_recover")), false, "_played_first_heal_recover resets on new run", logs)

	# Simulate squash on VisualPivot & ensure colliders stay unscaled
	vp.scale = _JuiceEffects.compute_squash_target("landed", 360.0)
	_assert_eq(col.scale, Vector2.ONE, "CollisionShape2D stays unscaled (1,1)", logs)
	_assert_eq(hurt.scale, Vector2.ONE, "PlayerHurtbox stays unscaled (1,1)", logs)

	arena.free()
	logs.append("[PASS] Player VisualPivot isolation & Art Pass animations")


func _test_warden_blade_6_combo_and_slash_fx(logs: Array[String]) -> void:
	# 1. GameData warden_blade 6-hit combo spec verification
	var wb := _GameData.get_weapon(0)
	_assert_eq(str(wb.get("id", "")), "warden_blade", "warden_blade is slot 0", logs)
	_assert_eq(int(wb.get("combo_count", 0)), 6, "warden_blade combo_count == 6", logs)
	var dmgs: Array = wb.get("damages", [])
	_assert_eq(dmgs, [14, 15, 17, 19, 22, 28], "warden_blade damages == [14, 15, 17, 19, 22, 28]", logs)
	for i in range(dmgs.size() - 1):
		_assert_true(int(dmgs[i]) < int(dmgs[i + 1]), "warden_blade dmg[%d] < dmg[%d]" % [i, i + 1], logs)
	_assert_eq(int(dmgs[5]), int(dmgs[0]) * 2, "warden_blade combo6 damage == 2.0x combo1", logs)

	var steps: Array = wb.get("steps", [])
	_assert_eq(steps.size(), 6, "warden_blade has 6 steps (combo1..combo6)", logs)
	var s5: Dictionary = steps[5]
	_assert_approx(float(s5.get("hit_stop", 0.0)), 0.14, 0.001, "combo6 hit_stop == 0.14", logs)
	_assert_approx(float(s5.get("shake_amp", 0.0)), 3.0, 0.001, "combo6 shake_amp == 3.0", logs)
	_assert_approx(float(s5.get("shake_duration", 0.0)), 0.22, 0.001, "combo6 shake_duration == 0.22", logs)
	_assert_approx(float(s5.get("combo_window", -1.0)), 0.0, 0.001, "combo6 combo_window == 0.0", logs)
	for i in range(5):
		var si: Dictionary = steps[i]
		_assert_true(float(s5.get("hit_stop", 0.0)) > float(si.get("hit_stop", 0.0)), "combo6 hit_stop > combo%d" % (i + 1), logs)
		_assert_true(float(s5.get("shake_amp", 0.0)) > float(si.get("shake_amp", 0.0)), "combo6 shake_amp > combo%d" % (i + 1), logs)

	# 2. PlayerStateMachine chains all 6 steps (0 -> 1 -> 2 -> 3 -> 4 -> 5 -> reset 0)
	var cfg := _PlayerStateMachine.Config.new()
	cfg.apply_weapon(wb)
	var st := _PlayerStateMachine.StateSnapshot.new()
	var res := _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, true),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st, 0.016, cfg
	)
	st = res.next_snapshot
	for step_i in range(6):
		_assert_eq(res.attack_step_index, step_i, "StateMachine reaches warden_blade step %d" % step_i, logs)
		var sc: Dictionary = steps[step_i]
		var w_dur := float(sc.get("windup", 0.10))
		var a_dur := float(sc.get("active", 0.08))
		var r_dur := float(sc.get("recovery", 0.14))
		# Press attack during windup/active to queue next combo step
		res = _PlayerStateMachine.step(
			_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, step_i < 5),
			_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
			st, w_dur + 0.005, cfg
		)
		st = res.next_snapshot
		if step_i < 5:
			res = _PlayerStateMachine.step(
				_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
				_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
				st, a_dur + 0.005, cfg
			)
			st = res.next_snapshot
		else:
			res = _PlayerStateMachine.step(
				_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
				_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
				st, a_dur + r_dur + 0.02, cfg
			)
			st = res.next_snapshot
			_assert_eq(st.combo_step, 0, "StateMachine resets combo_step to 0 after combo6", logs)

	# 3. SlashFxSprite alignment (position + offset stays at sword height, never y < -35)
	var rm := root.get_node_or_null("RunManager")
	var sm := root.get_node_or_null("SaveManager")
	if sm != null and sm.has_method("unlock_blueprint"):
		sm.call("unlock_blueprint", "hellfire_greatsword")
	rm.call("start_run", 306)
	rm.call("select_weapon", 0)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 800.0)
	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(200.0, 256.0)
	arena.add_child(player)
	await physics_frame

	var sfx := player.get_node("SlashFxSprite") as AnimatedSprite2D
	for facing in [1, -1]:
		for step_i in range(6):
			player.call("_trigger_weapon_slash_fx", facing, step_i)
			var eff := sfx.position + sfx.offset
			_assert_true(eff.y >= -35.0 and eff.y <= 0.0, "warden_blade step %d facing %d SlashFx y=%.1f in [-35..0]" % [step_i, facing, eff.y], logs)
			_assert_true(eff.x * float(facing) > 0.0, "warden_blade step %d facing %d SlashFx x=%.1f in front of player" % [step_i, facing, eff.x], logs)
			if step_i == 5:
				_assert_eq(sfx.scale, Vector2(1.22, 1.22), "combo6 SlashFx scale == (1.22, 1.22)", logs)
				_assert_true(sfx.modulate.is_equal_approx(Color("#ffcf86")), "combo6 SlashFx modulate == #ffcf86", logs)

	# Also verify other melee weapons (dagger_slash, axe_cleave, heavy_cleave) do not float above head
	for w_info in [[2, 4], [3, 2], [4, 2]]:
		var w_idx: int = w_info[0]
		var w_steps: int = w_info[1]
		rm.call("select_weapon", w_idx)
		for facing in [1, -1]:
			for step_i in range(w_steps):
				player.call("_trigger_weapon_slash_fx", facing, step_i)
				var eff := sfx.position + sfx.offset
				_assert_true(eff.y >= -35.0 and eff.y <= 0.0, "weapon %d step %d facing %d SlashFx y=%.1f in [-35..0]" % [w_idx, step_i, facing, eff.y], logs)

	arena.free()
	rm.call("reset_run", false)
	logs.append("[PASS] warden_blade 6-hit combo (14..28) & SlashFxSprite sword alignment")


func _test_ember_grate_and_lore_tablet(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	var sm := root.get_node_or_null("SaveManager")
	rm.call("start_run", 302)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 800.0)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(200.0, 256.0)
	arena.add_child(player)

	var grate := (load("res://scenes/props/EmberGrate.tscn") as PackedScene).instantiate()
	grate.position = Vector2(200.0, 256.0)
	arena.add_child(grate)
	grate.call("configure", "test_grate", 3, 0.0)
	_assert_eq(int(grate.get("current_phase")), 0, "EmberGrate starts in IDLE", logs)
	_assert_eq(int(grate.call("step_cycle", 1.85)), 1, "EmberGrate enters WARNING at 1.85s", logs)
	_assert_eq(int(grate.call("step_cycle", 0.85)), 2, "EmberGrate enters ERUPT at 2.70s", logs)

	var dummy := (load("res://scenes/enemies/CinderKnight.tscn") as PackedScene).instantiate()
	dummy.position = Vector2(204.0, 256.0)
	arena.add_child(dummy)
	await physics_frame
	await physics_frame
	_assert_true(int(rm.get("player_hp")) < 100, "EmberGrate ERUPT damages Player (14 HP)", logs)
	_assert_true(int(dummy.get("hp")) < 105, "EmberGrate ERUPT damages enemy on grate", logs)

	var tablet := (load("res://scenes/props/LoreTablet.tscn") as PackedScene).instantiate()
	tablet.position = Vector2(300.0, 256.0)
	arena.add_child(tablet)
	tablet.call("configure", "lore_b3_sanctum")
	var entry: Dictionary = tablet.call("interact")
	_assert_eq(str(entry.get("id", "")), "lore_b3_sanctum", "LoreTablet interact returns entry", logs)
	_assert_eq(bool(sm.call("has_discovered_lore", "lore_b3_sanctum")), true, "LoreTablet persists read lore to SaveManager", logs)

	arena.free()
	logs.append("[PASS] EmberGrate (3.2s cycle + Player/enemy dmg) & LoreTablet ([E] -> SaveManager)")


func _test_biome3_enemies_and_azrael(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 303)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 1600.0)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(200.0, 256.0)
	arena.add_child(player)

	# 1. CinderKnight shield stance (DIM torch frontal -> 40% reduction vs STRONG torch -> breaks)
	rm.call("debug_set_torch", 30.0) # DIM
	var knight := (load("res://scenes/enemies/CinderKnight.tscn") as PackedScene).instantiate()
	knight.position = Vector2(240.0, 256.0)
	arena.add_child(knight)
	await physics_frame
	var h_shield: Dictionary = knight.call("take_hit", {"damage": 20, "source_pos": player.global_position})
	_assert_eq(int(h_shield.get("damage", 0)), 12, "CinderKnight shield reduces frontal hit by 40% (20 -> 12)", logs)
	rm.call("debug_set_torch", 100.0) # STRONG
	var h_lit: Dictionary = knight.call("take_hit", {"damage": 20, "source_pos": player.global_position})
	_assert_eq(int(h_lit.get("damage", 0)), 25, "Strong Torch breaks CinderKnight shield +25% dmg (20 -> 25)", logs)

	# 2. WickLeechImp kill within 112px restores +10% torch
	rm.call("debug_set_torch", 60.0)
	var imp := (load("res://scenes/enemies/WickLeechImp.tscn") as PackedScene).instantiate()
	imp.position = Vector2(240.0, 210.0)
	arena.add_child(imp)
	await physics_frame
	imp.call("take_hit", {"damage": 999, "source_pos": player.global_position})
	_assert_approx(float(rm.get("torch_fuel")), 70.0, 0.5, "Killing WickLeechImp in 112px restores +10% torch", logs)

	# 3. ObsidianGoliath Poise 2
	var goliath := (load("res://scenes/enemies/ObsidianGoliath.tscn") as PackedScene).instantiate()
	goliath.position = Vector2(360.0, 256.0)
	arena.add_child(goliath)
	await physics_frame
	goliath.call("take_hit", {"damage": 20, "source_pos": player.global_position, "poise_damage": 1})
	_assert_true(int(goliath.get("_ai_state")) != 7, "1 poise hit does not stun ObsidianGoliath", logs)
	goliath.call("take_hit", {"damage": 20, "source_pos": player.global_position, "poise_damage": 1})
	_assert_eq(int(goliath.get("_ai_state")), 7, "2nd poise hit stuns ObsidianGoliath", logs)

	# 4. ObsidianGatekeeper 480 HP -> elite_defeated
	var gk := (load("res://scenes/enemies/ObsidianGatekeeper.tscn") as PackedScene).instantiate()
	gk.position = Vector2(460.0, 256.0)
	arena.add_child(gk)
	await physics_frame
	_assert_eq(int(gk.get("max_hp")), 480, "ObsidianGatekeeper max_hp == 480", logs)
	gk.call("take_hit", {"damage": 999, "source_pos": player.global_position})
	_assert_eq(bool(rm.get("elite_defeated")), true, "ObsidianGatekeeper death sets elite_defeated", logs)

	# 5. AzraelBoss 950 HP + 2 arena braziers + breakable ShadowOrb + phase extinguish
	rm.call("start_run", 304)
	rm.call("debug_set_torch", 100.0)
	var b1 := (load("res://scenes/props/Brazier.tscn") as PackedScene).instantiate()
	b1.set("brazier_id", "az_b1")
	b1.set("starts_lit", true)
	b1.set("is_boss_arena", true)
	b1.position = Vector2(100.0, 256.0)
	arena.add_child(b1)
	var b2 := (load("res://scenes/props/Brazier.tscn") as PackedScene).instantiate()
	b2.set("brazier_id", "az_b2")
	b2.set("starts_lit", true)
	b2.set("is_boss_arena", true)
	b2.position = Vector2(540.0, 256.0)
	arena.add_child(b2)

	var azrael := (load("res://scenes/enemies/AzraelBoss.tscn") as PackedScene).instantiate()
	azrael.position = Vector2(260.0, 256.0)
	azrael.set("arena_x_min", 60.0)
	azrael.set("arena_x_max", 580.0)
	arena.add_child(azrael)
	await physics_frame
	_assert_eq(int(azrael.get("max_hp")), 950, "AzraelBoss max_hp == 950", logs)

	# Breakable ShadowOrb test
	var orb := (load("res://scenes/enemies/EnemyProjectile.tscn") as PackedScene).instantiate()
	orb.position = Vector2(220.0, 236.0)
	arena.add_child(orb)
	orb.call("configure", {"breakable_in_strong_torch": true, "json_path": "res://art/projectile_shadow_orb.json"})
	_assert_true(orb.is_in_group("breakable_in_strong_torch"), "ShadowOrb belongs to breakable_in_strong_torch", logs)
	orb.call("shatter_by_player")
	await process_frame
	_assert_true(not is_instance_valid(orb) or orb.is_queued_for_deletion(), "ShadowOrb shatters on player melee in Strong Torch", logs)

	# Drop Azrael <= 70% -> Phase 2 extinguishes both arena braziers
	azrael.call("take_hit", {"damage": 350, "source_pos": player.global_position, "hit_stop": 0.02})
	for _f in range(6):
		await physics_frame
	_assert_eq(bool(b1.get("is_lit")), false, "Azrael Phase 2 extinguishes arena brazier 1", logs)
	_assert_eq(bool(b2.get("is_lit")), false, "Azrael Phase 2 extinguishes arena brazier 2", logs)

	azrael.call("take_hit", {"damage": 9999, "source_pos": player.global_position, "ignore_invuln": true})
	_assert_eq(bool(rm.get("boss_defeated")), true, "Azrael death sets RunManager.boss_defeated = true", logs)

	arena.free()
	logs.append("[PASS] Biome 3 enemies (CinderKnight, WickLeechImp, ObsidianGoliath, Gatekeeper) & AzraelBoss")


func _test_god_mode_full_immunity(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	var dm := root.get_node_or_null("DebugManager")
	dm.call("set_test_override_mode", 1)
	rm.call("start_run", 309)
	rm.call("debug_set_torch", 80.0)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 1200.0)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(200.0, 256.0)
	arena.add_child(player)

	var azrael := (load("res://scenes/enemies/AzraelBoss.tscn") as PackedScene).instantiate()
	azrael.position = Vector2(260.0, 256.0)
	azrael.set("arena_x_min", 60.0)
	azrael.set("arena_x_max", 580.0)
	arena.add_child(azrael)

	# 1. Enable God Mode BEFORE hazard eruption -> complete immunity
	dm.call("set_god_mode", true)

	var grate := (load("res://scenes/props/EmberGrate.tscn") as PackedScene).instantiate()
	grate.position = Vector2(200.0, 256.0)
	arena.add_child(grate)
	grate.call("configure", "god_test_grate", 3, 2.65)

	await physics_frame
	await physics_frame

	_assert_eq(bool(rm.get("debug_god_mode")), true, "God Mode enabled on RunManager", logs)
	_assert_eq(bool(player.call("is_invulnerable")), true, "Player.is_invulnerable() true in God Mode", logs)

	var pos_before := player.global_position
	var hit_ok := bool(player.call("receive_hit", 35, azrael.global_position, 190.0))
	_assert_eq(hit_ok, false, "God Mode: Player.receive_hit() returns false immediately", logs)
	_assert_eq(int(rm.get("player_hp")), 100, "God Mode: Player HP unchanged after receive_hit", logs)
	_assert_true(int(player.get("_state").state) != 6, "God Mode: Player does not enter HURT state", logs)
	_assert_approx(float(player.get("_hurt_flash_timer")), 0.0, 0.001, "God Mode: no hurt red flash", logs)
	_assert_approx(float(player.get("_shake_time_left")), 0.0, 0.001, "God Mode: no camera shake", logs)
	_assert_approx(player.velocity.x, 0.0, 0.01, "God Mode: no knockback velocity", logs)

	# Azrael roar pushback ignored
	azrael.call("_push_player_from_roar")
	_assert_approx(player.global_position.x, pos_before.x, 0.01, "God Mode: Azrael._push_player_from_roar() does not push Player", logs)

	# Direct torch drain & step torch drain blocked
	rm.call("drain_torch_direct", 12.0)
	rm.call("step", 5.0)
	_assert_approx(float(rm.get("torch_fuel")), 80.0, 0.01, "God Mode: torch_fuel does not decrease from drain_torch_direct or step", logs)

	# EmberGrate ERUPT & EnemyProjectile (with torch_drain + pull_px) blocked
	await physics_frame
	_assert_eq(int(rm.get("player_hp")), 100, "God Mode: EmberGrate ERUPT does not damage Player", logs)

	var proj := (load("res://scenes/enemies/EnemyProjectile.tscn") as PackedScene).instantiate()
	proj.global_position = player.global_position + Vector2(0.0, -16.0)
	arena.add_child(proj)
	proj.call("configure", {
		"direction": Vector2.LEFT,
		"damage": 20,
		"torch_drain": 8.0,
		"pull_px": 48.0,
		"pull_origin_x": azrael.global_position.x,
		"json_path": "res://art/projectile_shadow_orb.json",
	})
	proj.call("_hit_player", player)
	_assert_eq(int(rm.get("player_hp")), 100, "God Mode: EnemyProjectile does not damage Player", logs)
	_assert_approx(float(rm.get("torch_fuel")), 80.0, 0.01, "God Mode: EnemyProjectile does not drain torch", logs)
	_assert_approx(player.global_position.x, pos_before.x, 0.01, "God Mode: EnemyProjectile does not pull Player", logs)
	if is_instance_valid(proj):
		proj.queue_free()
	if is_instance_valid(grate):
		grate.free()

	# 2. Disable God Mode -> normal damage, knockback, pushback, and torch drain restored
	dm.call("set_god_mode", false)
	_assert_eq(bool(rm.get("debug_god_mode")), false, "God Mode disabled on RunManager", logs)
	_assert_eq(bool(player.call("is_invulnerable")), false, "Player.is_invulnerable() false after disabling God Mode", logs)

	rm.call("drain_torch_direct", 10.0)
	_assert_approx(float(rm.get("torch_fuel")), 70.0, 0.01, "God Mode OFF: drain_torch_direct() reduces torch normally", logs)

	var pre_roar_x := player.global_position.x
	azrael.call("_push_player_from_roar")
	_assert_true(player.global_position.x < pre_roar_x - 10.0, "God Mode OFF: Azrael._push_player_from_roar() pushes Player normally", logs)

	var hurt_ok := bool(player.call("receive_hit", 25, azrael.global_position, 150.0))
	_assert_eq(hurt_ok, true, "God Mode OFF: Player.receive_hit() returns true", logs)
	_assert_eq(int(rm.get("player_hp")), 75, "God Mode OFF: Player HP reduced normally (100 -> 75)", logs)
	_assert_eq(int(player.get("_state").state), 6, "God Mode OFF: Player enters HURT state", logs)
	await physics_frame
	_assert_true(player.velocity.x < -50.0, "God Mode OFF: Player receives knockback velocity", logs)

	dm.call("reset_debug_flags")
	arena.free()
	rm.call("reset_run", false)
	logs.append("[PASS] God Mode full immunity (receive_hit, Azrael roar push, torch drain, hazards) & normal restore")


func _test_biome2_to_biome3_and_debug_warp(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	var dm := root.get_node_or_null("DebugManager")
	dm.call("set_test_override_mode", 1)
	rm.call("start_run", 7070)

	# 1. Biome 2 ExitGate -> Biome3.tscn
	rm.call("debug_set_biome", 2)
	var b2 := (load("res://scenes/Biome2.tscn") as PackedScene).instantiate()
	root.add_child(b2)
	await process_frame

	var b2_gate: Node = null
	for g in get_nodes_in_group("exit_gates"):
		if b2.is_ancestor_of(g):
			b2_gate = g
			break
	_assert_true(b2_gate != null, "Biome2 spawns ExitGate", logs)
	if b2_gate != null:
		_assert_eq(str(b2_gate.get("gate_mode")), "NEXT_BIOME", "Biome2 ExitGate gate_mode == NEXT_BIOME", logs)
		_assert_eq(str(b2_gate.get("next_biome_scene")), "res://scenes/Biome3.tscn", "Biome2 ExitGate targets Biome3.tscn", logs)
		rm.call("register_enemy_killed", "ashen_inquisitor", true)
		b2_gate.call("_trigger_exit")
		_assert_eq(int(rm.get("current_biome")), 3, "Biome2 ExitGate advances RunManager to Biome 3", logs)
	b2.free()

	await process_frame
	var b3 := current_scene
	if b3 == null or not str(b3.scene_file_path).ends_with("Biome3.tscn"):
		b3 = (load("res://scenes/Biome3.tscn") as PackedScene).instantiate()
		root.add_child(b3)
		await process_frame

	var b3_layout: Dictionary = b3.call("get_generated_layout")
	var b3_player := b3.get_node("Player") as CharacterBody2D
	var b3_cam := b3_player.get_node("Camera2D") as Camera2D
	var b3_cm := b3.get_node("Lighting/CanvasModulate") as CanvasModulate
	var b3_torch := b3_player.get_node("TorchLight") as PointLight2D

	_assert_true(b3_cm.color.is_equal_approx(Color(0.258824, 0.12549, 0.14902, 1.0)), "Biome3 CanvasModulate starts at #422026", logs)
	b3_torch.call("set_torch_percent", 0.0)
	b3_torch.call("_refresh_target_profile", true)
	_assert_true(b3_cm.color.is_equal_approx(Color(0.109804, 0.0431373, 0.0627451, 1.0)), "Biome3 CanvasModulate drops to #1c0b10 at 0% torch", logs)

	# Verify Biome 3 ExitGate requires Boss Azrael (not just Elite) and grants VICTORY
	var b3_gate: Node = null
	for g in get_nodes_in_group("exit_gates"):
		if b3.is_ancestor_of(g):
			b3_gate = g
			break
	_assert_true(b3_gate != null, "Biome3 spawns ExitGate", logs)
	if b3_gate != null:
		_assert_eq(str(b3_gate.get("gate_mode")), "VICTORY", "Biome3 ExitGate gate_mode == VICTORY", logs)
		_assert_eq(bool(b3_gate.get("use_final_gate_art")), true, "Biome3 ExitGate uses hell_gate_final_sheet", logs)
		_assert_eq(bool(b3_gate.get("requires_boss_defeated")), true, "Biome3 ExitGate requires Azrael defeat", logs)

	# DebugManager warp_room -> BOSS + camera limits + clear_room
	if current_scene == null:
		current_scene = b3
	var warp_res: Dictionary = dm.call("request_warp_room", "BOSS")
	_assert_eq(bool(warp_res.get("ok", false)), true, "DebugManager request_warp_room('BOSS') succeeds", logs)
	var expected_boss_pos: Vector2 = warp_res.get("pos", Vector2.ZERO)
	_assert_approx(b3_player.global_position.x, expected_boss_pos.x, 2.0, "Player warped to BOSS trigger_x + 8", logs)
	_assert_eq(b3_cam.limit_right, int(b3_layout["total_width_tiles"]) * 16, "Camera2D.limit_right updated on warp", logs)

	# Clear BOSS room via DebugManager.defeat_boss_or_room()
	_assert_eq(bool(dm.call("defeat_boss_or_room")), true, "DebugManager defeat_boss_or_room() runs without error", logs)
	_assert_eq(bool(rm.get("boss_defeated")), true, "defeat_boss_or_room() in BOSS room defeats Azrael", logs)

	# Warp to SECRET opens SecretWall
	dm.call("request_warp_room", "SECRET")
	await process_frame
	_assert_eq(get_nodes_in_group("secret_walls").size(), 0, "Warping to SECRET clears SecretWall", logs)

	# Trigger Biome 3 ExitGate -> VICTORY
	if b3_gate != null:
		b3_gate.call("_trigger_exit")
		_assert_eq(int(rm.get("run_state")), 2, "Biome3 ExitGate transitions RunManager to VICTORY (2)", logs)

	b3.free()
	rm.call("reset_run", false)
	logs.append("[PASS] Biome 2->3->Victory transitions, Biome3 ambient & DebugManager warp/clear")
