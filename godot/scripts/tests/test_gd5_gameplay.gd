extends SceneTree

## Headless verification & integration tests for GĐ5 Gameplay (Blasphemous Combat & Movement):
## - InputMap GĐ5 actions (no weapon_1..5/weapon_next/weapon_prev; has move_up/down/dodge/parry/prayer/blood_projectile/heal_flask)
## - 1 Sword (warden_blade, 6-hit combo) & 33 animation keys (including 8 new GĐ5 moveset anims)
## - 4 Sword Skill branches (T1 & T2: charged_slash, plunge_attack, dash_strike, blood_projectile boomerang)
## - Fervour gain on melee hit (capped at 16/swing) & 3 Prayers (Light Pillar, Twin Lightning, Aegis 3s invuln)
## - Bile Flask (+30 HP) & Brazier automatic refill + Beads/Hearts stat modifiers in player.gd
## - Parry -> Riposte Stun (red flash) -> Execution (+25 Fervour, bonus Cells, bead_exec_heal +5 HP, Boss/Elite burst)
## - Blasphemous heavy physics, Slide low hitbox (16px), Ledge Grab & Climb, Marked Climbable Walls

const _GameData := preload("res://scripts/run/game_data.gd")
const _PlayerStateMachine := preload("res://scripts/player_state_machine.gd")
const _SpriteSheetLoader := preload("res://scripts/art/sprite_sheet_loader.gd")

const TEST_SAVE_PATH := "user://test_gd5_gameplay_save.json"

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

	_test_input_map_and_single_sword_and_33_anims(logs)
	_test_blasphemous_physics_config(logs)
	await _test_four_sword_skills_t1_and_t2(logs)
	await _test_fervour_and_three_prayers(logs)
	await _test_bile_flask_brazier_and_beads_hearts(logs)
	await _test_parry_riposte_execution(logs)
	await _test_slide_hitbox_ledge_grab_and_wall_climb(logs)
	await _test_gd5_moveset_fix_25_12(logs)

	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))

	var rm := root.get_node_or_null("RunManager")
	if rm != null:
		rm.call("reset_run", false)

	for line in logs:
		print(line)

	if _failures.size() > 0:
		push_error("GD5 gameplay tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD5 gameplay tests PASSED: %d/%d assertions" % [_passed, _passed])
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


func _add_test_floor(parent: Node2D, y_top: float = 256.0, width: float = 1600.0) -> void:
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


func _test_input_map_and_single_sword_and_33_anims(logs: Array[String]) -> void:
	for removed in ["weapon_1", "weapon_2", "weapon_3", "weapon_4", "weapon_5", "weapon_next", "weapon_prev"]:
		_assert_eq(InputMap.has_action(removed), false, "Removed InputMap action absent: %s" % removed, logs)
	for required in ["move_left", "move_right", "move_up", "move_down", "jump", "dodge", "attack", "parry", "prayer", "blood_projectile", "heal_flask", "interact", "pause"]:
		_assert_eq(InputMap.has_action(required), true, "Required GĐ5 InputMap action present: %s" % required, logs)

	_assert_eq(_GameData.WEAPON_COUNT, 1, "Single sword: WEAPON_COUNT == 1", logs)
	var wb := _GameData.get_weapon(0)
	_assert_eq(str(wb.get("id", "")), "warden_blade", "Sole weapon id == warden_blade", logs)
	_assert_eq(wb.get("damages", []), [14, 15, 17, 19, 22, 28], "warden_blade 6-hit combo damages intact", logs)

	var loaded := _SpriteSheetLoader.build_sprite_frames_from_json("res://art/knight/knight_red_cape.json")
	_assert_eq(bool(loaded.get("ok", false)), true, "knight_red_cape.json loads cleanly with 8 new PNGs", logs)
	var frames: SpriteFrames = loaded.get("frames", null)
	_assert_true(frames != null, "knight_red_cape SpriteFrames valid", logs)
	if frames != null:
		var anim_names := frames.get_animation_names()
		_assert_true(anim_names.size() >= 36, "knight_red_cape has >= 36 animation keys (33 + ledge_hang/ledge_climb/wall_jump [+ air_dash])", logs)
		for anim in ["slide", "plunge", "parry", "execution", "charge", "ledge_grab", "wall_climb", "prayer_cast"]:
			_assert_true(frames.has_animation(anim), "New GĐ5 moveset anim present: %s" % anim, logs)
			if frames.has_animation(anim):
				_assert_true(frames.get_frame_count(anim) >= 3, "Anim '%s' has >= 3 frames" % anim, logs)
		for anim in ["ledge_hang", "ledge_climb", "wall_jump", "air_dash"]:
			_assert_true(frames.has_animation(anim), "GĐ5 moveset fix anim present: %s" % anim, logs)
		if frames.has_animation("air_dash"):
			_assert_eq(frames.get_frame_count("air_dash"), 6, "air_dash has 6 frames", logs)
			_assert_approx(frames.get_animation_speed("air_dash"), 24.0, 0.01, "air_dash fps == 24 (6/24 = 0.25s)", logs)

	logs.append("[PASS] GĐ5 InputMap, Single Sword & 36 Knight Animations")


func _test_blasphemous_physics_config(logs: Array[String]) -> void:
	var cfg := _PlayerStateMachine.Config.new()
	_assert_approx(cfg.max_run_speed, 118.0, 0.01, "Blasphemous §25.12 max_run_speed == 118.0", logs)
	_assert_approx(cfg.ground_accel, 1200.0, 0.01, "Blasphemous §25.12 ground_accel == 1200.0", logs)
	_assert_approx(cfg.ground_decel, 1600.0, 0.01, "Blasphemous §25.12 ground_decel == 1600.0", logs)
	_assert_approx(cfg.air_accel, 720.0, 0.01, "Blasphemous §25.12 air_accel == 720.0", logs)
	_assert_approx(cfg.air_decel, 420.0, 0.01, "Blasphemous §25.12 air_decel == 420.0", logs)
	_assert_approx(cfg.gravity_up, 1020.0, 0.01, "Blasphemous §25.12 gravity_up == 1020.0", logs)
	_assert_approx(cfg.gravity_fall, 1550.0, 0.01, "Blasphemous §25.12 gravity_fall == 1550.0", logs)
	_assert_approx(cfg.jump_velocity, -318.0, 0.01, "Blasphemous §25.12 jump_velocity == -318.0", logs)
	_assert_approx(cfg.double_jump_velocity, -286.0, 0.01, "Blasphemous §25.12 double_jump_velocity == -286.0", logs)
	_assert_approx(cfg.max_fall_speed, 480.0, 0.01, "Blasphemous §25.12 max_fall_speed == 480.0", logs)
	_assert_approx(cfg.jump_cut_gravity_multiplier, 2.6, 0.01, "Blasphemous §25.12 jump_cut_gravity_multiplier == 2.6", logs)
	_assert_eq(cfg.air_jumps_max, 1, "Blasphemous §25.12 air_jumps_max == 1", logs)
	_assert_approx(cfg.coyote_time, 0.10, 0.001, "Blasphemous §25.12 coyote_time == 0.10", logs)
	_assert_approx(cfg.jump_buffer_time, 0.10, 0.001, "Blasphemous §25.12 jump_buffer_time == 0.10", logs)
	_assert_approx(cfg.dodge_speed, 265.0, 0.01, "Blasphemous §25.12 dodge_speed == 265.0", logs)
	_assert_approx(cfg.dodge_duration, 0.30, 0.001, "Blasphemous §25.12 dodge_duration == 0.30", logs)
	_assert_approx(cfg.dodge_recovery, 0.06, 0.001, "Blasphemous §25.12 dodge_recovery == 0.06", logs)
	_assert_approx(cfg.dodge_iframes, 0.22, 0.001, "Blasphemous §25.12 dodge_iframes == 0.22", logs)
	_assert_approx(cfg.dodge_cooldown, 0.45, 0.001, "Blasphemous §25.12 dodge_cooldown == 0.45", logs)
	_assert_approx(cfg.air_dash_speed, 265.0, 0.01, "Air-Dash air_dash_speed == 265.0", logs)
	_assert_approx(cfg.air_dash_duration, 0.25, 0.001, "Air-Dash air_dash_duration == 0.25", logs)
	_assert_approx(cfg.air_dash_iframes, 0.20, 0.001, "Air-Dash air_dash_iframes == 0.20", logs)
	_assert_eq(_PlayerStateMachine.state_name(_PlayerStateMachine.State.AIR_DASH), "AIR_DASH", "state_name(AIR_DASH) == AIR_DASH", logs)
	logs.append("[PASS] Blasphemous heavy/crisp movement physics config (§25.12 + Air-Dash)")


func _test_four_sword_skills_t1_and_t2(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 5001)
	rm.call("add_run_cells", 1000)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 1600.0)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(200.0, 256.0)
	arena.add_child(player)
	await physics_frame

	# 1. Charged Slash T1 & T2 (beam)
	rm.call("buy_skill", "charged_slash", 1)
	var husk1 := (load("res://scenes/enemies/ShackledHusk.tscn") as PackedScene).instantiate()
	husk1.position = Vector2(236.0, 256.0)
	arena.add_child(husk1)
	var cs_ok := bool(player.call("release_charged_slash", true))
	_assert_eq(cs_ok, true, "Charged Slash T1 executes", logs)
	_assert_true(bool(husk1.get("is_dead")) or int(husk1.get("hp")) < 45, "Charged Slash T1 damages nearby enemy", logs)

	rm.call("buy_skill", "charged_slash", 2)
	var before_children := arena.get_child_count()
	player.call("release_charged_slash", true)
	var spawned_beam := false
	for ch in arena.get_children():
		if ch.get("projectile_kind") == "sword_beam":
			spawned_beam = true
			break
	_assert_true(spawned_beam and arena.get_child_count() > before_children, "Charged Slash T2 fires sword_beam projectile", logs)

	# 2. Plunge Attack T1 (height scaling) & T2 (landing shockwave)
	_assert_eq(int(player.call("compute_plunge_damage", 20.0)), 18, "Plunge dmg at <=32px == 18", logs)
	_assert_eq(int(player.call("compute_plunge_damage", 160.0)), 42, "Plunge dmg at >=128px == 42", logs)
	rm.call("buy_skill", "plunge_attack", 1)
	rm.call("buy_skill", "plunge_attack", 2)
	player.global_position = Vector2(400.0, 180.0)
	await physics_frame
	var plunge_started := bool(player.call("start_plunge_attack"))
	_assert_eq(plunge_started, true, "Plunge Attack starts in midair", logs)
	_assert_eq(bool(player.get("is_plunging")), true, "Player enters plunging state", logs)

	var husk_sw := (load("res://scenes/enemies/ShackledHusk.tscn") as PackedScene).instantiate()
	husk_sw.position = Vector2(442.0, 256.0) # within 56px shockwave radius
	arena.add_child(husk_sw)
	var sw_hp_before := int(husk_sw.get("hp"))
	for _i in range(25):
		await physics_frame
		if not bool(player.get("is_plunging")):
			break
	_assert_eq(bool(player.get("is_plunging")), false, "Plunge Attack lands on floor", logs)
	_assert_true(int(husk_sw.get("hp")) < sw_hp_before, "Plunge Attack T2 shockwave damages nearby enemy on landing", logs)
	player.set("_plunge_recovery_timer", 0.0)

	# 3. Dash Strike T1 & T2
	rm.call("buy_skill", "dash_strike", 1)
	rm.call("buy_skill", "dash_strike", 2)
	player.global_position = Vector2(600.0, 256.0)
	var husk_ds := (load("res://scenes/enemies/ShackledHusk.tscn") as PackedScene).instantiate()
	husk_ds.position = Vector2(636.0, 256.0)
	arena.add_child(husk_ds)
	var ds_hp_before := int(husk_ds.get("hp"))
	var ds_ok := bool(player.call("trigger_dash_strike"))
	_assert_eq(ds_ok, true, "Dash Strike T2 triggers from slide", logs)
	await physics_frame
	await physics_frame
	_assert_true(bool(husk_ds.get("is_dead")) or int(husk_ds.get("hp")) < ds_hp_before, "Dash Strike T2 lunges and damages enemy", logs)
	player.set("is_dash_striking", false)

	# 4. Blood Projectile T1 & T2 Boomerang
	rm.call("buy_skill", "blood_projectile", 1)
	rm.set("fervour", 10.0)
	_assert_eq(bool(player.call("cast_blood_projectile")), false, "Blood Projectile blocked when Fervour < 20", logs)
	rm.set("fervour", 60.0)
	_assert_eq(bool(player.call("cast_blood_projectile")), true, "Blood Projectile T1 casts when Fervour >= 20", logs)
	_assert_approx(float(rm.get("fervour")), 40.0, 0.01, "Blood Projectile spends 20 Fervour (60 -> 40)", logs)

	rm.call("buy_skill", "blood_projectile", 2)
	player.set("_blood_proj_cooldown", 0.0)
	_assert_eq(bool(player.call("cast_blood_projectile")), true, "Blood Projectile T2 casts", logs)
	var boomerang_node: Node = null
	for ch in arena.get_children():
		if ch.get("projectile_kind") == "blood" and bool(ch.get("is_boomerang")):
			boomerang_node = ch
			break
	_assert_true(boomerang_node != null, "Blood Projectile T2 spawns boomerang projectile", logs)
	if boomerang_node != null:
		# Advance past max_range so it reverses into returning mode
		for _f in range(60):
			if not is_instance_valid(boomerang_node):
				break
			if bool(boomerang_node.get("is_returning")):
				break
			await physics_frame
		_assert_true(is_instance_valid(boomerang_node) and bool(boomerang_node.get("is_returning")), "Blood Projectile T2 reverses as boomerang", logs)

	arena.free()
	logs.append("[PASS] All 4 Sword Skill branches (8 tiers: Charged Slash, Plunge, Dash Strike, Blood Projectile)")


func _test_fervour_and_three_prayers(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 5002)
	rm.call("add_run_cells", 1000)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 1600.0)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(300.0, 256.0)
	arena.add_child(player)
	await physics_frame

	# Fervour gain on melee hit (8 per hit, max 16 per swing)
	_assert_approx(float(rm.get("fervour")), 0.0, 0.01, "Run starts with 0 Fervour", logs)
	player.set("_fervour_gained_this_swing", 0.0)
	player.call("_award_melee_fervour")
	_assert_approx(float(rm.get("fervour")), 8.0, 0.01, "First melee hit grants +8 Fervour", logs)
	player.call("_award_melee_fervour")
	player.call("_award_melee_fervour") # 3rd hit in same swing capped at 16
	_assert_approx(float(rm.get("fervour")), 16.0, 0.01, "Per-swing Fervour capped at 16", logs)

	# 1. Prayer: Pillar of Light (50 Fervour)
	rm.call("buy_prayer", "prayer_light_pillar")
	rm.set("fervour", 60.0)
	var e_pillar := (load("res://scenes/enemies/ObsidianGoliath.tscn") as PackedScene).instantiate()
	e_pillar.position = Vector2(340.0, 256.0)
	arena.add_child(e_pillar)
	var hp_p0 := int(e_pillar.get("hp"))
	var res_p: Dictionary = player.call("cast_equipped_prayer")
	_assert_eq(bool(res_p.get("ok", false)), true, "Pillar of Light casts successfully", logs)
	_assert_approx(float(rm.get("fervour")), 10.0, 0.01, "Pillar of Light spends 50 Fervour (60 -> 10)", logs)
	_assert_true(int(e_pillar.get("hp")) < hp_p0, "Pillar of Light damages nearby enemy", logs)

	# 2. Prayer: Twin Lightning (60 Fervour) - hits BOTH left and right
	rm.call("buy_prayer", "prayer_twin_lightning")
	rm.set("fervour", 70.0)
	player.set("_prayer_cooldown", 0.0)
	var e_left := (load("res://scenes/enemies/ObsidianGoliath.tscn") as PackedScene).instantiate()
	e_left.position = Vector2(180.0, 256.0) # 120px left
	arena.add_child(e_left)
	var e_right := (load("res://scenes/enemies/ObsidianGoliath.tscn") as PackedScene).instantiate()
	e_right.position = Vector2(420.0, 256.0) # 120px right
	arena.add_child(e_right)
	var hp_l0 := int(e_left.get("hp"))
	var hp_r0 := int(e_right.get("hp"))
	var res_tl: Dictionary = player.call("cast_equipped_prayer")
	_assert_eq(bool(res_tl.get("ok", false)), true, "Twin Lightning casts successfully", logs)
	_assert_true(int(e_left.get("hp")) < hp_l0, "Twin Lightning damages enemy on LEFT", logs)
	_assert_true(int(e_right.get("hp")) < hp_r0, "Twin Lightning damages enemy on RIGHT", logs)

	# 3. Prayer: Aegis (80 Fervour) - 3.0s full invulnerability
	rm.call("buy_prayer", "prayer_aegis")
	rm.set("fervour", 90.0)
	player.set("_prayer_cooldown", 0.0)
	var res_ae: Dictionary = player.call("cast_equipped_prayer")
	_assert_eq(bool(res_ae.get("ok", false)), true, "Aegis Prayer casts successfully", logs)
	_assert_eq(bool(player.call("is_aegis_active")), true, "Aegis invulnerability active", logs)
	_assert_approx(float(player.get("_prayer_aegis_timer")), 3.0, 0.05, "Aegis lasts 3.0s", logs)
	var hp_before_aegis := int(rm.get("player_hp"))
	var hit_blocked := bool(player.call("receive_hit", 45, Vector2(340.0, 256.0)))
	_assert_eq(hit_blocked, false, "Aegis blocks 100% incoming hit", logs)
	_assert_eq(int(rm.get("player_hp")), hp_before_aegis, "Player HP unchanged during Aegis", logs)

	arena.free()
	logs.append("[PASS] Fervour accumulation & all 3 Prayers (Pillar of Light, Twin Lightning, Aegis 3s)")


func _test_bile_flask_brazier_and_beads_hearts(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 5003)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 1200.0)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(200.0, 256.0)
	arena.add_child(player)
	await physics_frame

	# Bile Flask heals +30 HP & Brazier refills flasks
	_assert_eq(int(rm.get("flasks")), 2, "Start run with 2 Bile Flasks", logs)
	rm.call("apply_damage", 40)
	_assert_eq(int(rm.get("player_hp")), 60, "Player HP 100 -> 60", logs)
	_assert_eq(bool(player.call("use_bile_flask")), true, "use_bile_flask succeeds", logs)
	_assert_eq(int(rm.get("player_hp")), 90, "Bile Flask heals +30 HP (60 -> 90)", logs)
	_assert_eq(int(rm.get("flasks")), 1, "Bile Flasks decremented 2 -> 1", logs)

	var brazier := (load("res://scenes/props/Brazier.tscn") as PackedScene).instantiate()
	brazier.set("brazier_id", "gd5_test_brazier")
	brazier.position = Vector2(212.0, 256.0)
	arena.add_child(brazier)
	rm.set("torch_fuel", 40.0)
	brazier.call("interact")
	_assert_approx(float(rm.get("torch_fuel")), 100.0, 0.01, "Brazier refills torch to 100%", logs)
	_assert_eq(int(rm.get("flasks")), 2, "Brazier automatically refills Bile Flasks 1 -> 2", logs)

	# Beads & Hearts stat modifiers applied in player.gd
	rm.call("equip_bead", "bead_move_speed")
	await physics_frame
	var cfg: Variant = player.get("_config")
	_assert_approx(float(cfg.max_run_speed), 129.8, 0.5, "bead_move_speed boosts max_run_speed 118 -> 129.8", logs)

	rm.call("equip_heart", "heart_stone") # -20% dmg taken
	rm.set("player_hp", 100)
	player.call("receive_hit", 20, Vector2(240.0, 256.0))
	_assert_eq(int(rm.get("player_hp")), 84, "heart_stone reduces 20 dmg -> 16 dmg (HP 100 -> 84)", logs)

	arena.free()
	logs.append("[PASS] Bile Flask (+30 HP), Brazier flask refill, Beads & Hearts stat modifiers")


func _test_parry_riposte_execution(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 5004)
	rm.call("equip_bead", "bead_exec_heal")
	rm.call("apply_damage", 20) # HP = 80 so we can verify +5 HP exec heal

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 1200.0)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(200.0, 256.0)
	arena.add_child(player)
	await physics_frame

	var husk := (load("res://scenes/enemies/ShackledHusk.tscn") as PackedScene).instantiate()
	husk.position = Vector2(236.0, 256.0) # 36px away (<= 56px execution range)
	arena.add_child(husk)
	await physics_frame

	# 1. Parry blocks hit & triggers Riposte stun
	_assert_eq(bool(player.call("start_parry")), true, "Player enters Parry window on floor", logs)
	_assert_eq(bool(player.call("is_parrying")), true, "is_parrying() == true during 0.22s window", logs)
	var hp_pre := int(rm.get("player_hp"))
	var parried_dmg := bool(player.call("receive_hit", 25, husk.global_position, 110.0, husk))
	_assert_eq(parried_dmg, false, "Parry blocks 100% incoming damage", logs)
	_assert_eq(int(rm.get("player_hp")), hp_pre, "Player HP unchanged after Parry", logs)
	_assert_eq(bool(husk.call("is_execution_ready")), true, "Attacker enters Riposte Stun (is_execution_ready == true)", logs)
	_assert_approx(float(husk.get("riposte_stun_timer")), 2.5, 0.05, "Riposte stun lasts 2.5s", logs)

	# Step 1 physics frame so enemy flashes red in riposte stun
	await physics_frame
	var h_spr := husk.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if h_spr != null:
		_assert_true(h_spr.modulate.r >= 1.0 and h_spr.modulate.g < 0.6, "Riposte-stunned enemy flashes red", logs)

	# 2. Execution kills normal enemy, grants +25 Fervour, bonus Cells, and +5 HP via bead_exec_heal
	var cells_pre := int(rm.get("run_cells"))
	var exec_out: Dictionary = player.call("try_execute_nearby_enemy")
	_assert_eq(bool(exec_out.get("ok", false)), true, "Execution triggers on Riposte-stunned enemy", logs)
	_assert_eq(bool(husk.get("is_dead")), true, "Execution instantly kills normal enemy", logs)
	_assert_approx(float(rm.get("fervour")), 25.0, 0.01, "Execution grants +25 Fervour", logs)
	_assert_true(int(rm.get("run_cells")) > cells_pre, "Execution grants bonus Cells", logs)
	_assert_eq(int(rm.get("player_hp")), hp_pre + 5, "bead_exec_heal restores +5 HP on Execution (80 -> 85)", logs)

	# 3. Execution on Elite deals burst damage max(80, 18% max_hp) and ends stun
	var warden := (load("res://scenes/enemies/FacelessWarden.tscn") as PackedScene).instantiate()
	warden.position = Vector2(236.0, 256.0)
	arena.add_child(warden)
	await physics_frame
	warden.call("enter_riposte_stun", 2.5)
	var w_hp0 := int(warden.get("hp"))
	var exec_w: Dictionary = warden.call("execute_by_player", player)
	_assert_eq(bool(exec_w.get("ok", false)), true, "Elite execution succeeds", logs)
	_assert_true(int(warden.get("hp")) <= w_hp0 - 80, "Elite execution deals >= 80 burst damage", logs)
	_assert_eq(bool(warden.call("is_execution_ready")), false, "Elite stun cleared after execution", logs)

	arena.free()
	logs.append("[PASS] Parry -> Riposte Stun (red flash) -> Execution (+25 Fervour, Cells, Bead +5 HP)")


func _test_slide_hitbox_ledge_grab_and_wall_climb(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 5005)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 1600.0)

	# Build a solid ledge block: top at y = 200, left edge at x = 240, width = 64, height = 56
	var ledge := StaticBody2D.new()
	ledge.position = Vector2(272.0, 228.0)
	ledge.collision_layer = 1
	ledge.collision_mask = 0
	var lcs := CollisionShape2D.new()
	var lrect := RectangleShape2D.new()
	lrect.size = Vector2(64.0, 56.0)
	lcs.shape = lrect
	ledge.add_child(lcs)
	arena.add_child(ledge)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(120.0, 256.0)
	arena.add_child(player)
	await physics_frame

	# 1. Slide lowers hitbox & hurtbox to 16px height and restores on exit
	_assert_approx((player.call("get_body_collider_size") as Vector2).y, 30.0, 0.1, "Normal body collider height == 30px", logs)
	_assert_approx((player.call("get_hurtbox_size") as Vector2).y, 34.0, 0.1, "Normal hurtbox height == 34px", logs)
	player.call("_set_slide_hitbox", true)
	_assert_approx((player.call("get_body_collider_size") as Vector2).y, 16.0, 0.1, "Slide lowers body collider height to 16px", logs)
	_assert_approx((player.call("get_hurtbox_size") as Vector2).y, 16.0, 0.1, "Slide lowers hurtbox height to 16px", logs)
	player.call("_set_slide_hitbox", false)
	_assert_approx((player.call("get_body_collider_size") as Vector2).y, 30.0, 0.1, "Exiting slide restores body collider height to 30px", logs)

	# 2. Ledge Grab: position player right next to ledge top so chest ray hits wall & head ray is clear
	player.global_position = Vector2(232.0, 224.0) # chest ray at y=202 hits ledge (200..256), head ray at y=192 is clear
	player.velocity = Vector2(0.0, 10.0)
	var st: Variant = player.get("_state")
	st.facing = 1
	await physics_frame
	var grabbed := bool(player.call("_try_enter_ledge_grab"))
	_assert_eq(grabbed, true, "Player detects ledge and enters ledge_grab", logs)
	_assert_eq(bool(player.get("is_ledge_grabbing")), true, "is_ledge_grabbing == true", logs)
	var pre_climb_y := player.global_position.y
	player.call("climb_up_from_ledge")
	_assert_eq(bool(player.get("is_ledge_grabbing")), false, "climb_up_from_ledge exits ledge_grab", logs)
	_assert_true(player.global_position.y < pre_climb_y - 20.0, "climb_up_from_ledge moves player up onto ledge", logs)

	arena.free()

	# 3. Marked Climbable Walls in Biome 1 + Wall Climb entry
	rm.call("start_run", 5006)
	var b1 := (load("res://scenes/Biome1.tscn") as PackedScene).instantiate()
	root.add_child(b1)
	await process_frame
	var walls := get_nodes_in_group("climbable_walls")
	_assert_true(walls.size() >= 1, "Biome1 spawns marked climbable_walls (%d)" % walls.size(), logs)
	if not walls.is_empty():
		var w0 := walls[0] as Area2D
		var b1_player := b1.get_node("Player") as CharacterBody2D
		b1_player.global_position = w0.global_position + Vector2(6.0, 10.0)
		await physics_frame
		var entered_climb := bool(b1_player.call("try_enter_wall_climb"))
		_assert_eq(entered_climb, true, "Player enters wall_climb on marked climbable wall", logs)
		_assert_eq(bool(b1_player.get("is_wall_climbing")), true, "is_wall_climbing == true", logs)
		var spr := b1_player.get_node("VisualPivot/AnimatedSprite2D") as AnimatedSprite2D
		_assert_eq(str(spr.animation), "wall_climb", "wall_climb plays wall_climb animation", logs)
	b1.free()

	logs.append("[PASS] Slide low hitbox (16px), Ledge Grab & Climb, Marked Climbable Walls")


func _test_gd5_moveset_fix_25_12(logs: Array[String]) -> void:
	var cfg := _PlayerStateMachine.Config.new()
	var dt := 1.0 / 60.0

	# 1. Ground-only dodge: works on floor, enters DODGE with dodge_speed, slows in recovery
	var st := _PlayerStateMachine.StateSnapshot.new()
	var res := _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, true, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st, dt, cfg
	)
	st = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.DODGE, "§25.12 Ground dodge enters DODGE", logs)
	_assert_approx(res.next_velocity.x, 265.0, 0.01, "§25.12 Ground dodge active speed == 265.0", logs)
	_assert_approx(st.invuln_timer, 0.22, 0.001, "§25.12 Ground dodge grants 0.22s i-frames", logs)

	# Advance into recovery window (0.25s >= 0.24s active, < 0.30s total)
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
		st, 0.25, cfg
	)
	st = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.DODGE, "§25.12 Still in DODGE during 0.06s recovery", logs)
	_assert_approx(res.next_velocity.x, cfg.max_run_speed * 0.35, 0.1, "§25.12 Recovery decelerates to 0.35 * max_run_speed", logs)

	# 2. Air-Dash (in FALL & JUMP): enters AIR_DASH, vx == 265, preserves current vy (never zeros or boosts up), 1x per airborne until floor
	var st_air := _PlayerStateMachine.StateSnapshot.new()
	st_air.state = _PlayerStateMachine.State.FALL
	st_air.coyote_timer = 0.0
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, true, false),
		_PlayerStateMachine.PhysicsSensors.create(false, Vector2(60.0, 120.0)),
		st_air, dt, cfg
	)
	st_air = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.AIR_DASH, "Air-Dash in FALL enters AIR_DASH (not DODGE)", logs)
	_assert_true("air_dashed" in res.events, "Air-Dash emits air_dashed event", logs)
	_assert_true(not ("dodged" in res.events), "Air-Dash does NOT emit ground dodged event", logs)
	_assert_approx(res.next_velocity.x, 265.0, 0.01, "Air-Dash vx == air_dash_speed (265.0)", logs)
	_assert_approx(res.next_velocity.y, 120.0, 0.01, "Air-Dash in FALL preserves current vy (120.0, not 0)", logs)
	_assert_eq(st_air.air_dash_available, false, "Air-Dash consumes air_dash_available", logs)
	_assert_approx(st_air.invuln_timer, 0.20, 0.001, "Air-Dash grants 0.20s i-frames", logs)

	# Advance past air_dash_duration (0.25s) while still airborne -> exits to FALL with reduced vx
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(false, res.next_velocity),
		st_air, 0.26, cfg
	)
	st_air = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.FALL, "Air-Dash timeout exits to FALL", logs)
	_assert_true("air_dash_finished" in res.events, "Air-Dash timeout emits air_dash_finished", logs)
	_assert_approx(res.next_velocity.x, cfg.max_run_speed * 0.85, 0.1, "Air-Dash exit softens vx to 0.85 * max_run_speed", logs)
	_assert_eq(st_air.air_dash_available, false, "air_dash_available stays false until landing", logs)

	# Second dodge press while still airborne is blocked (max 1 air-dash per jump/airborne)
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, true, false),
		_PlayerStateMachine.PhysicsSensors.create(false, Vector2(80.0, 140.0)),
		st_air, dt, cfg
	)
	st_air = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.FALL, "Second dodge in air cannot re-enter AIR_DASH", logs)
	_assert_true(not ("air_dashed" in res.events), "Second dodge in air emits no air_dashed event", logs)

	# Touch floor -> restores air_dash_available = true; jumping again allows Air-Dash
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st_air, dt, cfg
	)
	st_air = res.next_snapshot
	_assert_eq(st_air.air_dash_available, true, "Touching floor restores air_dash_available = true", logs)

	# Air-Dash during JUMP with left input flips facing = -1 and preserves upward vy (-180.0, no upward boost)
	var st_jump := _PlayerStateMachine.StateSnapshot.new()
	st_jump.state = _PlayerStateMachine.State.JUMP
	st_jump.facing = 1
	st_jump.coyote_timer = 0.0
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(-1.0, false, true, true, false),
		_PlayerStateMachine.PhysicsSensors.create(false, Vector2(60.0, -180.0)),
		st_jump, dt, cfg
	)
	st_jump = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.AIR_DASH, "Air-Dash in JUMP enters AIR_DASH", logs)
	_assert_eq(res.next_facing, -1, "Air-Dash flips facing to match move_x", logs)
	_assert_approx(res.next_velocity.x, -265.0, 0.01, "Air-Dash left vx == -265.0", logs)
	_assert_approx(res.next_velocity.y, -180.0, 0.01, "Air-Dash in JUMP preserves upward vy (-180.0, no boost)", logs)

	# Landing mid-AIR_DASH exits immediately to RUN/IDLE with vy = 0 and air_dash_available = true
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2(-265.0, 90.0)),
		st_jump, 0.08, cfg
	)
	_assert_eq(res.next_state, _PlayerStateMachine.State.RUN, "Landing mid-AIR_DASH with move_x exits to RUN", logs)
	_assert_true("air_dash_finished" in res.events, "Landing mid-AIR_DASH emits air_dash_finished", logs)
	_assert_approx(res.next_velocity.y, 0.0, 0.01, "Landing mid-AIR_DASH resets vy to 0", logs)
	_assert_eq(res.next_snapshot.air_dash_available, true, "Landing mid-AIR_DASH restores air_dash_available", logs)

	var st_land_idle := _PlayerStateMachine.StateSnapshot.new()
	st_land_idle.state = _PlayerStateMachine.State.AIR_DASH
	st_land_idle.air_dash_available = false
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2(265.0, 60.0)),
		st_land_idle, 0.05, cfg
	)
	_assert_eq(res.next_state, _PlayerStateMachine.State.IDLE, "Landing mid-AIR_DASH without move_x exits to IDLE", logs)
	_assert_eq(res.next_snapshot.air_dash_available, true, "Landing mid-AIR_DASH to IDLE restores air_dash_available", logs)

	# 3. Air ATTACK dodge-cancel also blocked when not on floor
	var st_atk := _PlayerStateMachine.StateSnapshot.new()
	st_atk.state = _PlayerStateMachine.State.ATTACK
	st_atk.state_elapsed = 0.08
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, true, false),
		_PlayerStateMachine.PhysicsSensors.create(false, Vector2(20.0, 50.0)),
		st_atk, dt, cfg
	)
	_assert_eq(res.next_state, _PlayerStateMachine.State.ATTACK, "§25.12 Air ATTACK cannot dodge-cancel into DODGE", logs)
	_assert_true(not ("dodged" in res.events), "§25.12 Air ATTACK dodge-cancel emits no dodged event", logs)

	# 4. Sliding off a ledge (losing floor during DODGE) exits DODGE -> FALL immediately with vy > 0
	var st_slide_off := _PlayerStateMachine.StateSnapshot.new()
	st_slide_off.state = _PlayerStateMachine.State.DODGE
	st_slide_off.facing = 1
	st_slide_off.state_elapsed = 0.10
	st_slide_off.coyote_timer = 0.10
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(false, Vector2(265.0, 0.0)),
		st_slide_off, dt, cfg
	)
	_assert_eq(res.next_state, _PlayerStateMachine.State.FALL, "§25.12 Slide off ledge exits DODGE -> FALL", logs)
	_assert_true(res.next_velocity.y > 0.0, "§25.12 Slide off ledge applies gravity (vy > 0, not 0)", logs)
	_assert_approx(res.next_velocity.x, cfg.max_run_speed * 0.85, 0.1, "§25.12 Slide off ledge keeps 0.85 * max_run_speed", logs)
	_assert_approx(res.next_coyote_timer, 0.0, 0.001, "§25.12 Slide off ledge resets coyote_timer to 0", logs)

	# 7. Coyote time (0.10s): walk off ledge and jump within <= 0.10s -> ground jump (air_jumps_left preserved)
	var st_coy := _PlayerStateMachine.StateSnapshot.new()
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2(118.0, 0.0)),
		st_coy, dt, cfg
	)
	st_coy = res.next_snapshot
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(false, Vector2(118.0, 10.0)),
		st_coy, 0.08, cfg
	)
	st_coy = res.next_snapshot
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, true, true, false, false),
		_PlayerStateMachine.PhysicsSensors.create(false, res.next_velocity),
		st_coy, 0.01, cfg
	)
	_assert_true("jumped" in res.events, "§25.12 Coyote time <= 0.10s triggers ground jump", logs)
	_assert_eq(res.next_air_jumps_left, 1, "§25.12 Coyote jump does not consume double-jump", logs)

	# 5 & 6. Scene integration: Player slide anim/hitbox, Ledge Grab (hang / move_up / move_down / grab-cancel), Wall Climb (wall_jump -342, hurt does not lock out)
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 5007)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 1600.0)

	var ledge := StaticBody2D.new()
	ledge.position = Vector2(272.0, 228.0)
	ledge.collision_layer = 1
	ledge.collision_mask = 0
	var lcs := CollisionShape2D.new()
	var lrect := RectangleShape2D.new()
	lrect.size = Vector2(64.0, 56.0)
	lcs.shape = lrect
	ledge.add_child(lcs)
	arena.add_child(ledge)

	var climb_wall := Area2D.new()
	climb_wall.position = Vector2(420.0, 180.0)
	climb_wall.collision_layer = 64
	climb_wall.collision_mask = 0
	climb_wall.add_to_group("climbable_walls")
	climb_wall.set_meta("wall_dir", 1)
	var wcs := CollisionShape2D.new()
	var wrect := RectangleShape2D.new()
	wrect.size = Vector2(20.0, 120.0)
	wcs.shape = wrect
	climb_wall.add_child(wcs)
	arena.add_child(climb_wall)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(120.0, 256.0)
	arena.add_child(player)
	await physics_frame

	var spr := player.get_node("VisualPivot/AnimatedSprite2D") as AnimatedSprite2D

	# Verify Player ground slide animation & hitbox (14x16)
	var p_state: Variant = player.get("_state")
	p_state.state = _PlayerStateMachine.State.DODGE
	p_state.state_elapsed = 0.02
	player.call("_set_slide_hitbox", true)
	player.call("_update_visuals", _PlayerStateMachine.StepResult.new())
	_assert_eq(str(spr.animation), "slide", "§25.12 Ground DODGE plays slide animation", logs)
	_assert_eq(player.call("get_body_collider_size"), Vector2(14.0, 16.0), "§25.12 Ground DODGE uses 14x16 body hitbox", logs)
	player.call("_set_slide_hitbox", false)

	# Verify Player AIR_DASH animation ("air_dash", NOT "slide"/"dash") & normal standing collider (14x30 / 14x34)
	p_state.state = _PlayerStateMachine.State.AIR_DASH
	p_state.state_elapsed = 0.02
	player.call("_set_slide_hitbox", p_state.state == _PlayerStateMachine.State.DODGE)
	player.call("_update_visuals", _PlayerStateMachine.StepResult.new())
	_assert_eq(str(spr.animation), "air_dash", "Air-Dash plays air_dash animation (not slide/dash)", logs)
	_assert_eq(player.call("get_body_collider_size"), Vector2(14.0, 30.0), "Air-Dash keeps normal 14x30 body collider", logs)
	_assert_eq(player.call("get_hurtbox_size"), Vector2(14.0, 34.0), "Air-Dash keeps normal 14x34 hurtbox", logs)
	p_state.state = _PlayerStateMachine.State.IDLE

	# Ledge Grab: stays hanging (no auto-climb), plays ledge_hang
	player.global_position = Vector2(232.0, 224.0)
	player.velocity = Vector2(0.0, 10.0)
	player.get("_state").facing = 1
	await physics_frame
	_assert_eq(bool(player.call("_try_enter_ledge_grab")), true, "§25.12 Enters ledge grab", logs)
	_assert_eq(str(spr.animation), "ledge_hang", "§25.12 Ledge hang plays ledge_hang animation", logs)
	for _i in range(5):
		await physics_frame
	_assert_eq(bool(player.get("is_ledge_grabbing")), true, "§25.12 Ledge grab waits without auto-climbing", logs)

	# Ledge release (move_down) -> FALL + cooldown 0.22
	player.call("release_ledge_grab")
	_assert_eq(bool(player.get("is_ledge_grabbing")), false, "§25.12 release_ledge_grab exits ledge grab", logs)
	_assert_eq(int(player.get("_state").state), _PlayerStateMachine.State.FALL, "§25.12 release_ledge_grab enters FALL", logs)
	_assert_approx(float(player.get("_ledge_grab_cooldown")), 0.22, 0.01, "§25.12 release_ledge_grab cooldown == 0.22s", logs)

	# Ledge grab-cancel (jump neutral & jump away) -> JUMP, vy == -318, keeps air_jumps_left
	player.set("_ledge_grab_cooldown", 0.0)
	player.global_position = Vector2(232.0, 224.0)
	player.get("_state").facing = 1
	player.get("_state").air_jumps_left = 1
	_assert_eq(bool(player.call("_try_enter_ledge_grab")), true, "§25.12 Re-enters ledge grab for grab-cancel", logs)
	var pre_cancel_y := player.global_position.y
	player.call("grab_cancel_from_ledge", 0.0)
	_assert_eq(bool(player.get("is_ledge_grabbing")), false, "§25.12 Neutral grab-cancel exits ledge grab", logs)
	_assert_eq(int(player.get("_state").state), _PlayerStateMachine.State.JUMP, "§25.12 Neutral grab-cancel enters JUMP", logs)
	_assert_approx(player.velocity.y, -318.0, 0.01, "§25.12 Neutral grab-cancel vy == -318.0", logs)
	_assert_approx(player.velocity.x, -95.0, 0.01, "§25.12 Neutral grab-cancel vx == -wall_dir * 95.0", logs)
	_assert_eq(int(player.get("_state").air_jumps_left), 1, "§25.12 Grab-cancel preserves double-jump", logs)
	_assert_approx(player.global_position.y, pre_cancel_y, 0.01, "§25.12 Grab-cancel does NOT climb up onto ledge", logs)

	player.set("_ledge_grab_cooldown", 0.0)
	player.global_position = Vector2(232.0, 224.0)
	player.get("_state").facing = 1
	_assert_eq(bool(player.call("_try_enter_ledge_grab")), true, "§25.12 Re-enters ledge grab for away grab-cancel", logs)
	player.call("grab_cancel_from_ledge", -1.0)
	_assert_approx(player.velocity.x, -165.0, 0.01, "§25.12 Away grab-cancel vx == -wall_dir * 165.0", logs)
	_assert_approx(player.velocity.y, -318.0, 0.01, "§25.12 Away grab-cancel vy == -318.0", logs)

	# Ledge climb up (move_up) -> plays ledge_climb and moves (+12 * wall_dir, -28)
	player.set("_ledge_grab_cooldown", 0.0)
	player.global_position = Vector2(232.0, 224.0)
	player.get("_state").facing = 1
	_assert_eq(bool(player.call("_try_enter_ledge_grab")), true, "§25.12 Re-enters ledge grab for climb_up", logs)
	var pre_up_pos := player.global_position
	player.call("climb_up_from_ledge")
	_assert_approx(player.global_position.x, pre_up_pos.x + 12.0, 0.01, "§25.12 climb_up_from_ledge dx == +12 * wall_dir", logs)
	_assert_approx(player.global_position.y, pre_up_pos.y - 28.0, 0.01, "§25.12 climb_up_from_ledge dy == -28", logs)
	_assert_approx(float(player.get("_ledge_grab_cooldown")), 0.16, 0.01, "§25.12 climb_up_from_ledge cooldown == 0.16s", logs)
	_assert_eq(str(spr.animation), "ledge_climb", "§25.12 climb_up_from_ledge plays ledge_climb animation", logs)

	# Wall Climb: wall jump higher (-342.0, vx -205.0) & wall_jump anim
	player.global_position = Vector2(416.0, 190.0)
	player.set("_wall_climb_cooldown", 0.0)
	await physics_frame
	_assert_eq(bool(player.call("try_enter_wall_climb")), true, "§25.12 Enters wall climb on climbable_walls", logs)
	player.call("wall_jump_from_climb")
	_assert_eq(bool(player.get("is_wall_climbing")), false, "§25.12 Wall jump exits wall climb", logs)
	_assert_approx(player.velocity.y, -342.0, 0.01, "§25.12 Wall jump vy == -342.0 (higher than normal jump)", logs)
	_assert_approx(player.velocity.x, -205.0, 0.01, "§25.12 Wall jump vx == -wall_dir * 205.0", logs)
	_assert_approx(float(player.get("_wall_climb_cooldown")), 0.18, 0.01, "§25.12 Wall jump cooldown == 0.18s", logs)
	_assert_eq(str(spr.animation), "wall_jump", "§25.12 Wall jump plays wall_jump animation", logs)

	# Wall Climb: getting hit while climbing exits to HURT and does NOT lock out re-climbing (wall_climb_cooldown == 0.0)
	player.set("_wall_climb_cooldown", 0.0)
	player.get("_state").invuln_timer = 0.0
	player.global_position = Vector2(416.0, 190.0)
	_assert_eq(bool(player.call("try_enter_wall_climb")), true, "§25.12 Re-enters wall climb before hurt test", logs)
	var hit_ok := bool(player.call("receive_hit", 10, Vector2(390.0, 190.0)))
	_assert_eq(hit_ok, true, "§25.12 Player takes hit during wall climb", logs)
	_assert_eq(bool(player.get("is_wall_climbing")), false, "§25.12 Hit during wall climb exits wall climb", logs)
	_assert_eq(int(player.get("_state").state), _PlayerStateMachine.State.HURT, "§25.12 Hit during wall climb enters HURT", logs)
	_assert_approx(float(player.get("_wall_climb_cooldown")), 0.0, 0.001, "§25.12 Hit during wall climb keeps wall_climb_cooldown == 0.0", logs)

	arena.free()
	logs.append("[PASS] GĐ5 Moveset Fix (§25.12 + Air-Dash: ground slide, air dash 1x/jump, ledge hang/up/down/cancel, wall jump -342, hurt no lockout, coyote)")
