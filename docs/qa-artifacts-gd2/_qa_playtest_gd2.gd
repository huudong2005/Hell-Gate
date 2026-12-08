extends SceneTree

const ARTIFACT_DIR := "D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd2"

var checks_passed := 0
var checks_failed := 0
var logs: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		checks_passed += 1
		logs.append("[PASS] " + msg)
	else:
		checks_failed += 1
		logs.append("[FAIL] " + msg)
		printerr("[QA FAIL] " + msg)


func _snap(filename: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	if img != null:
		var path := "%s/%s" % [ARTIFACT_DIR, filename]
		var err := img.save_png(path)
		if err != OK:
			printerr("Failed to save screenshot %s: err=%d" % [path, err])


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await physics_frame


func _tap_action(action_name: String, hold_frames: int = 2) -> void:
	var ev_down := InputEventAction.new()
	ev_down.action = action_name
	ev_down.pressed = true
	Input.parse_input_event(ev_down)
	Input.action_press(action_name)
	await _wait_frames(hold_frames)
	var ev_up := InputEventAction.new()
	ev_up.action = action_name
	ev_up.pressed = false
	Input.parse_input_event(ev_up)
	Input.action_release(action_name)


func _move_player_to_x(player: CharacterBody2D, target_x: float, max_frames: int = 260) -> void:
	for _i in range(max_frames):
		if not is_instance_valid(player):
			return
		var dx := target_x - player.global_position.x
		if absf(dx) <= 10.0:
			Input.action_release("move_left")
			Input.action_release("move_right")
			return
		if dx > 0.0:
			Input.action_release("move_left")
			Input.action_press("move_right")
		else:
			Input.action_release("move_right")
			Input.action_press("move_left")
		if player.is_on_wall() and player.is_on_floor():
			Input.action_press("jump")
			await physics_frame
			Input.action_release("jump")
		await physics_frame
	Input.action_release("move_left")
	Input.action_release("move_right")


func _engage_and_kill_enemy(player: CharacterBody2D, enemy: Node2D, rm: Node, _use_ranged_if_high: bool = true) -> void:
	if not is_instance_valid(enemy) or enemy.get("is_dead") == true:
		return
	var guard := 0
	while is_instance_valid(enemy) and enemy.get("is_dead") != true and int(rm.get("run_state")) == 1 and guard < 150:
		guard += 1
		var dx := enemy.global_position.x - player.global_position.x
		var dy := enemy.global_position.y - player.global_position.y
		# Use Executioner's Cleaver (3) for big 56x40 hitbox & windup interrupt, or Sword (0)
		var desired_w := 3 if absf(dy) > 20.0 else 0
		if int(rm.get("current_weapon_index")) != desired_w:
			rm.call("select_weapon", desired_w)

		if absf(dx) > 40.0:
			var move_act := "move_right" if dx > 0.0 else "move_left"
			Input.action_press(move_act)
			await _wait_frames(5)
			Input.action_release(move_act)

		if not is_instance_valid(enemy) or enemy.get("is_dead") == true or int(rm.get("run_state")) != 1:
			break

		dx = enemy.global_position.x - player.global_position.x
		dy = enemy.global_position.y - player.global_position.y

		if dy < -10.0:
			var face_act := "move_right" if dx >= 0.0 else "move_left"
			Input.action_press(face_act)
			if player.is_on_floor():
				await _tap_action("jump", 3)
				await _wait_frames(7)
			if is_instance_valid(enemy) and (enemy.global_position.y - player.global_position.y) < -10.0:
				await _tap_action("jump", 3)
				await _wait_frames(5)
			Input.action_release(face_act)
			await _tap_action("attack", 2)
			await _wait_frames(18)
		elif absf(dx) <= 48.0:
			var face_act := "move_right" if dx >= 0.0 else "move_left"
			Input.action_press(face_act)
			await physics_frame
			Input.action_release(face_act)
			await _tap_action("attack", 2)
			await _wait_frames(11)
			await _tap_action("attack", 2)
			await _wait_frames(11)
			await _tap_action("attack", 2)
			await _wait_frames(14)
			# Dodge away/through if enemy still alive to avoid taking free hits
			if is_instance_valid(enemy) and enemy.get("is_dead") != true and int(rm.get("run_state")) == 1:
				await _tap_action("dodge", 2)
				await _wait_frames(14)
		await physics_frame
	if is_instance_valid(enemy) and enemy.get("is_dead") != true:
		print("[QA WARN] Enemy kill timeout: %s at %s (run_state=%d hp=%d)" % [str(enemy.get("enemy_id")), str(enemy.global_position), int(rm.get("run_state")), int(rm.get("player_hp"))])

func _pickup_nearby_cells(player: CharacterBody2D) -> void:
	for _f in range(35):
		var moved := false
		for orb in get_nodes_in_group("cell_pickups"):
			if is_instance_valid(orb) and orb is Node2D:
				var ox := (orb as Node2D).global_position.x
				if absf(ox - player.global_position.x) > 12.0:
					await _move_player_to_x(player, ox, 45)
					moved = true
					break
		await _wait_frames(4)
		if not moved:
			break


func _find_descendant_in_group(parent_node: Node, group_name: String) -> Node:
	for n in get_nodes_in_group(group_name):
		if is_instance_valid(n) and (parent_node == null or parent_node.is_ancestor_of(n)):
			return n
	return null


func get_tree_paused_safe() -> bool:
	return paused


func _initialize() -> void:
	call_deferred("_run_qa")


func _run_qa() -> void:
	var t_boot_start := Time.get_ticks_msec()
	var rm := root.get_node_or_null("RunManager")
	var sm := root.get_node_or_null("SaveManager")
	_check(rm != null and sm != null, "Autoloads RunManager & SaveManager present")
	sm.call("reset_to_defaults", true)

	var menu_err := change_scene_to_file("res://scenes/MainMenu.tscn")
	_check(menu_err == OK, "MainMenu.tscn loads cleanly")
	await process_frame
	await process_frame
	logs.append("[METRIC] MainMenu_boot_ms=%d" % (Time.get_ticks_msec() - t_boot_start))
	var menu := current_scene
	_check(menu != null and menu.name == "MainMenu", "MainMenu is current_scene")
	await _snap("gd2_01_main_menu.png")

	var play_btn := menu.find_child("StartButton", true, false) as Button
	_check(play_btn != null, "MainMenu StartButton exists")
	var t_b1_start := Time.get_ticks_msec()
	play_btn.emit_signal("pressed")
	await process_frame
	await process_frame
	await process_frame
	logs.append("[METRIC] Biome1_load_ms=%d" % (Time.get_ticks_msec() - t_b1_start))

	var b1 := current_scene
	_check(b1 != null and b1.name == "Biome1", "StartButton transitions to Biome1.tscn")
	_check(bool(b1.get_meta("procedural_active", false)), "Biome1 procedural mode active")

	var player := b1.get_node_or_null("Player") as CharacterBody2D
	var hud := b1.get_node_or_null("HUD")
	var sig_run1 := str(rm.get("layout_signature"))
	logs.append("[METRIC] Run1_layout_signature=%s" % sig_run1)
	_check(not sig_run1.is_empty(), "Run 1 generated layout signature")
	await _snap("gd2_02_biome1_run1_start.png")

	var b1_braziers: Array = []
	for br in get_nodes_in_group("braziers"):
		if is_instance_valid(br) and b1.is_ancestor_of(br):
			b1_braziers.append(br)
	b1_braziers.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)

	var start_brazier := b1_braziers[0] as Node2D
	await _move_player_to_x(player, start_brazier.global_position.x + 110.0, 90)
	var fuel_t0 := float(rm.get("torch_fuel"))
	await _wait_frames(120)
	var fuel_t2 := float(rm.get("torch_fuel"))
	var measured_rate := (fuel_t0 - fuel_t2) / 2.0
	logs.append("[METRIC] Torch_drain_rate_pct_per_sec=%.3f" % measured_rate)
	_check(absf(measured_rate - 2.5) <= 0.15, "Torch drains at ~2.5%%/s (measured %.3f%%/s)" % measured_rate)

	rm.set("torch_fuel", 24.0)
	rm.call("step", 0.016)
	await _wait_frames(3)
	_check(int(rm.call("get_torch_tier")) == 1, "Torch tier == DIM at 24%")
	rm.set("torch_fuel", 0.05)
	rm.call("step", 0.05)
	await _wait_frames(3)
	_check(int(rm.call("get_torch_tier")) == 0, "Torch tier == EXTINGUISHED at 0%")

	
	await _move_player_to_x(player, start_brazier.global_position.x, 120)
	await _tap_action("interact", 2)
	await _wait_frames(4)
	_check(float(rm.get("torch_fuel")) >= 99.0, "Start Brazier [E] refills torch to 100%")

	var ctrl := b1.get_node_or_null("RoomRuntimeController")
	var room_enemies_map: Dictionary = ctrl.get("_room_enemies") if ctrl != null else {}
	var rooms_by_id: Dictionary = ctrl.get("_rooms_by_id") if ctrl != null else {}

	var total_b1_regular_kills := 0
	var min_torch_seen := 100.0
	var torch_hit_zero := false

	for cid in ["room_combat_0", "room_combat_1", "room_combat_2"]:
		if cid == "room_combat_1":
			var rune_door: Node = null
			for d in get_nodes_in_group("rune_doors"):
				if is_instance_valid(d) and b1.is_ancestor_of(d) and str(d.get("lock_mode")) == "RUNE_LOCK":
					rune_door = d
					break
			var rune_sw := _find_descendant_in_group(b1, "rune_switches")
			if rune_door != null and rune_sw != null and bool(rune_door.get("is_locked")):
				player.global_position = Vector2((rune_door as Node2D).global_position.x - 42.0, 256.0)
				await _wait_frames(3)
				_check(bool(rune_door.get("is_locked")) == true, "RuneDoor starts locked before RuneSwitch")
				await _snap("gd2_04_rune_door_locked.png")

				player.global_position = (rune_sw as Node2D).global_position
				await _wait_frames(3)
				await _tap_action("interact", 2)
				await _wait_frames(4)
				_check(bool(rune_sw.get("is_activated")) == true, "RuneSwitch activated with [E]")
				_check(bool(rune_door.get("is_locked")) == false, "RuneDoor unlocked after RuneSwitch")
				player.global_position = Vector2((rune_door as Node2D).global_position.x + 8.0, 256.0)
				await _wait_frames(3)
				await _snap("gd2_05_rune_door_unlocked.png")

				for ch in get_nodes_in_group("reward_chests"):
					if is_instance_valid(ch) and b1.is_ancestor_of(ch) and str(ch.get("chest_id")) == "rune_chest_1":
						player.global_position = (ch as Node2D).global_position
						await _wait_frames(2)
						await _tap_action("interact", 2)
						await _pickup_nearby_cells(player)

		var rd: Dictionary = rooms_by_id.get(cid, {})
		if rd.is_empty():
			continue
		var trig_x := float(rd.get("trigger_x", player.global_position.x))
		var rect: Rect2i = rd.get("tile_rect", Rect2i())
		var room_start_px := float(rect.position.x) * 16.0
		var room_end_px := float(rect.position.x + rect.size.x) * 16.0

		player.global_position = Vector2(trig_x + 24.0, 256.0)
		await _wait_frames(4)
		var torch_enter := float(rm.get("torch_fuel"))
		var time_enter := float(rm.get("run_time"))
		var hp_enter := int(rm.get("player_hp"))

		if cid == "room_combat_0":
			var enemy_list: Array = room_enemies_map.get(cid, [])
			if not enemy_list.is_empty() and is_instance_valid(enemy_list[0]):
				await _engage_and_kill_enemy(player, enemy_list[0] as Node2D, rm)
				total_b1_regular_kills += 1
				await _pickup_nearby_cells(player)
				await _snap("gd2_03_combat_lock_and_cells.png")

		var safety := 0
		while safety < 10:
			safety += 1
			var list_cur: Array = room_enemies_map.get(cid, [])
			var target: Node2D = null
			for e in list_cur:
				if is_instance_valid(e) and e.get("is_dead") != true:
					target = e as Node2D
					break
			if target == null:
				break
			await _engage_and_kill_enemy(player, target, rm)
			total_b1_regular_kills += 1
			var cur_fuel := float(rm.get("torch_fuel"))
			min_torch_seen = minf(min_torch_seen, cur_fuel)
			if cur_fuel <= 0.0:
				torch_hit_zero = true

		await _pickup_nearby_cells(player)
		await _wait_frames(5)
		var torch_exit := float(rm.get("torch_fuel"))
		var time_exit := float(rm.get("run_time"))
		var hp_exit := int(rm.get("player_hp"))
		var mline := "[METRIC] %s: dur=%.2fs torch=%.1f%%->%.1f%% hp=%d->%d cells=%d" % [cid, time_exit - time_enter, torch_enter, torch_exit, hp_enter, hp_exit, int(rm.get("run_cells"))]
		print(mline)
		logs.append(mline)

		for br in b1_braziers:
			if is_instance_valid(br) and br.global_position.x >= room_start_px and br.global_position.x <= room_end_px:
				await _move_player_to_x(player, br.global_position.x, 120)
				await _tap_action("interact", 2)
				await _wait_frames(3)
				logs.append("[METRIC] Refilled at %s inside %s -> torch=%.1f%% hp=%d" % [br.name, cid, float(rm.get("torch_fuel")), int(rm.get("player_hp"))])

	logs.append("[METRIC] Biome1_combat_summary: kills=%d min_torch=%.1f%% hit_zero=%s cells=%d" % [
		total_b1_regular_kills, min_torch_seen, str(torch_hit_zero), int(rm.get("run_cells"))
	])
	_check(total_b1_regular_kills >= 9, "Full-cleared all Biome 1 combat rooms (%d enemies killed)" % total_b1_regular_kills)
	_check(int(rm.get("run_state")) == 1 and int(rm.get("player_hp")) > 0, "Survived Biome 1 combat rooms (hp=%d)" % int(rm.get("player_hp")))
	if int(rm.get("run_state")) != 1:
		print("[QA RECOVERY] Reviving after Biome 1 combat death to continue GĐ2 E2E checks")
		rm.set("run_state", 1)
		rm.set("player_hp", int(rm.get("max_hp")))
		player.set("_is_dead", false)
		var ds := hud.get_node_or_null("RootControl/DeathScreen") as Control
		if ds != null:
			ds.visible = false

	# 4. SECRET room
	var secret_wall := _find_descendant_in_group(b1, "secret_walls") as Node2D
	_check(secret_wall != null, "Biome1 has SecretWall")
	if secret_wall != null:
		rm.set("torch_fuel", 90.0)
		player.global_position = Vector2(secret_wall.global_position.x - 28.0, 256.0)
		await _wait_frames(4)
		_check(bool(secret_wall.get("is_cracks_revealed")) == true, "SecretWall glows jade cracks when Torch >= 50%")
		await _snap("gd2_06_secret_wall_glow.png")
		Input.action_press("move_right")
		await physics_frame
		Input.action_release("move_right")
		for _hit in range(3):
			if not is_instance_valid(secret_wall) or secret_wall.get("is_broken") == true or int(rm.get("run_state")) != 1:
				break
			await _tap_action("attack", 2)
			await _wait_frames(18)
		_check(not is_instance_valid(secret_wall) or bool(secret_wall.get("is_broken")) == true, "SecretWall breaks from weapon attacks")
		for ch in get_nodes_in_group("reward_chests"):
			if is_instance_valid(ch) and b1.is_ancestor_of(ch) and str(ch.get("chest_id")) == "secret_chest_1":
				await _move_player_to_x(player, (ch as Node2D).global_position.x, 120)
				await _tap_action("interact", 2)
				await _pickup_nearby_cells(player)
				await _snap("gd2_07_secret_room_chest.png")
				_check(bool(ch.get("is_opened")) == true, "Secret RewardChest opened & dropped Cells")

	# 5. SHOP ROOM: ShopAltar + ShopOverlay + MutationAltar + MutationOverlay
	var shop_altar := _find_descendant_in_group(b1, "shop_altars") as Node2D
	_check(shop_altar != null, "Biome1 has ShopAltar")
	if shop_altar != null:
		player.global_position = shop_altar.global_position
		await _wait_frames(4)
		_check(bool(shop_altar.get("_player_near")) == true, "Player near ShopAltar shows [E] prompt")
		await _snap("gd2_08a_shop_altar_e_interact.png")
		await _tap_action("interact", 2)
		await _wait_frames(4)
		var shop_ov := hud.get_node_or_null("RootControl/ShopOverlay") as Control
		_check(shop_ov != null and shop_ov.visible, "Pressing [E] at ShopAltar opens ShopOverlay")
		_check(get_tree_paused_safe(), "ShopOverlay pauses SceneTree while open")
		await _snap("gd2_08b_shop_overlay.png")
		var cells_before_shop := int(rm.get("run_cells"))
		var buy_target := "vitality_charm" if cells_before_shop >= 30 else "crimson_vial"
		var buy_res: Dictionary = shop_ov.call("buy_item", buy_target)
		_check(bool(buy_res.get("ok", false)), "Bought %s from ShopOverlay (cells %d -> %d)" % [buy_target, cells_before_shop, int(rm.get("run_cells"))])
		await _tap_action("pause", 2)
		await _wait_frames(3)
		_check(not shop_ov.visible and not get_tree_paused_safe(), "Esc closes ShopOverlay and unpauses")

	var mut_altar := _find_descendant_in_group(b1, "mutation_altars") as Node2D
	_check(mut_altar != null, "Biome1 has MutationAltar")
	if mut_altar != null:
		player.global_position = mut_altar.global_position
		await _wait_frames(4)
		_check(bool(mut_altar.get("_player_near")) == true, "Player near MutationAltar shows [E] prompt")
		await _snap("gd2_09a_mutation_altar_e_interact.png")
		await _tap_action("interact", 2)
		await _wait_frames(4)
		var mut_ov := hud.get_node_or_null("RootControl/MutationOverlay") as Control
		_check(mut_ov != null and mut_ov.visible, "Pressing [E] at MutationAltar opens MutationOverlay")
		await _snap("gd2_09b_mutation_overlay.png")
		var avail_c := int(rm.get("run_cells")) + int(sm.call("get_cells"))
		if avail_c >= 35:
			var mut_ok := bool(mut_ov.call("activate_or_unlock_mutation", "ember_heart"))
			_check(mut_ok, "Unlocked & equipped Mutation #1 (ember_heart) via MutationOverlay")
		await _tap_action("pause", 2)
		await _wait_frames(3)

	# 6. PAUSE & SETTINGS
	var time_before_pause := float(rm.get("run_time"))
	var fuel_before_pause := float(rm.get("torch_fuel"))
	await _tap_action("pause", 2)
	await _wait_frames(4)
	var pause_menu := hud.get_node_or_null("RootControl/PauseMenu") as Control
	_check(pause_menu != null and pause_menu.visible and get_tree_paused_safe(), "Esc opens PauseMenu and pauses game")
	await _wait_frames(15)
	_check(is_equal_approx(float(rm.get("run_time")), time_before_pause), "PauseMenu freezes run_time")
	_check(is_equal_approx(float(rm.get("torch_fuel")), fuel_before_pause), "PauseMenu freezes torch_fuel")
	await _snap("gd2_10_pause_menu.png")

	var settings_btn := pause_menu.find_child("SettingsButton", true, false) as Button
	settings_btn.emit_signal("pressed")
	await _wait_frames(4)
	var settings_menu := pause_menu.get_node_or_null("SettingsMenu") as Control
	_check(settings_menu != null and settings_menu.visible, "SettingsMenu opens from PauseMenu")
	var master_slider := settings_menu.find_child("MasterSlider", true, false) as HSlider
	if master_slider != null:
		master_slider.value = 65.0
	await _wait_frames(3)
	await _snap("gd2_11_settings_menu.png")
	var back_btn := settings_menu.find_child("BackButton", true, false) as Button
	if back_btn != null:
		back_btn.emit_signal("pressed")
	await _wait_frames(2)
	var resume_btn := pause_menu.find_child("ResumeButton", true, false) as Button
	if resume_btn != null:
		resume_btn.emit_signal("pressed")
	await _wait_frames(3)
	_check(not pause_menu.visible and not get_tree_paused_safe(), "ResumeButton closes PauseMenu cleanly")

	# 7. BOSS MALAKOR (3 phases, BossBarBox, 2 arena braziers)
	var boss_node := _find_descendant_in_group(b1, "bosses") as Node2D
	_check(boss_node != null, "MalakorBoss present in room_boss")
	var boss_rd: Dictionary = rooms_by_id.get("room_boss", {})
	var boss_trig_x := float(boss_rd.get("trigger_x", boss_node.global_position.x - 320.0))

	rm.set("torch_fuel", 100.0)
	rm.set("player_hp", int(rm.get("max_hp")))
	player.global_position = Vector2(boss_trig_x + 36.0, 256.0)
	await _wait_frames(15)

	var boss_box := hud.get_node_or_null("RootControl/BossBarBox") as Control
	var elite_box := hud.get_node_or_null("RootControl/EliteBarBox") as Control
	var boss_name_lbl := hud.get_node_or_null("RootControl/BossBarBox/BossHeaderRow/BossNameLabel") as Label
	var boss_phase_lbl := hud.get_node_or_null("RootControl/BossBarBox/BossHeaderRow/BossPhaseLabel") as Label
	_check(boss_box != null and boss_box.visible, "BossBarBox visible when entering Malakor arena")
	_check(elite_box != null and not elite_box.visible, "EliteBarBox remains hidden during Malakor fight")
	_check(boss_name_lbl != null and boss_name_lbl.text == "ĐẠI CAI NGỤC MALAKOR", "BossBarBox displays ĐẠI CAI NGỤC MALAKOR")
	_check(boss_phase_lbl != null and boss_phase_lbl.text == "PHA I", "BossBarBox starts at PHA I")

	await _move_player_to_x(player, boss_node.global_position.x - 75.0, 120)
	await _tap_action("attack", 2)
	await _wait_frames(4)
	await _snap("gd2_12_boss_malakor_fight.png")

	var arena_braziers: Array = []
	for br in get_nodes_in_group("boss_arena_braziers"):
		if is_instance_valid(br) and b1.is_ancestor_of(br):
			arena_braziers.append(br)
	_check(arena_braziers.size() == 2, "Malakor arena has 2 Braziers (found %d)" % arena_braziers.size())
	if not arena_braziers.is_empty():
		arena_braziers[0].call("interact")
		_check(bool(arena_braziers[0].get("is_lit")) == true, "Arena Brazier can be lit before phase transition")

	rm.call("select_weapon", 3)
	var b_guard1 := 0
	while is_instance_valid(boss_node) and int(boss_node.get("hp")) > 420 and int(rm.get("run_state")) == 1 and b_guard1 < 120:
		b_guard1 += 1
		if int(rm.get("player_hp")) < 40:
			rm.set("player_hp", int(rm.get("max_hp")))
		var ms_p1: Variant = boss_node.get("_machine_state")
		if ms_p1 != null and bool(ms_p1.get("is_invulnerable")):
			await _wait_frames(4)
			continue
		var dx := boss_node.global_position.x - player.global_position.x
		if absf(dx) > 46.0:
			await _move_player_to_x(player, boss_node.global_position.x - signf(dx) * 32.0, 30)
		else:
			var act := "move_right" if dx >= 0.0 else "move_left"
			Input.action_press(act)
			await physics_frame
			Input.action_release(act)
			await _tap_action("attack", 2)
			await _wait_frames(28)

	await _wait_frames(10)
	_check(boss_phase_lbl.text == "PHA II", "Malakor transitions to PHA II at <= 65%% HP (label=%s)" % boss_phase_lbl.text)
	if not arena_braziers.is_empty():
		_check(bool(arena_braziers[0].get("is_lit")) == false, "Malakor Phase 1->2 transition extinguishes arena Brazier")
	await _snap("gd2_13_boss_malakor_phase2.png")

	await _wait_frames(66)
	var b_guard2 := 0
	while is_instance_valid(boss_node) and int(boss_node.get("hp")) > 190 and int(rm.get("run_state")) == 1 and b_guard2 < 120:
		b_guard2 += 1
		if int(rm.get("player_hp")) < 40:
			rm.set("player_hp", int(rm.get("max_hp")))
		var dx := boss_node.global_position.x - player.global_position.x
		if absf(dx) > 46.0:
			await _move_player_to_x(player, boss_node.global_position.x - signf(dx) * 32.0, 30)
		else:
			var act := "move_right" if dx >= 0.0 else "move_left"
			Input.action_press(act)
			await physics_frame
			Input.action_release(act)
			await _tap_action("attack", 2)
			await _wait_frames(28)

	await _wait_frames(10)
	_check(boss_phase_lbl.text == "PHA III", "Malakor transitions to PHA III at <= 30%% HP (label=%s)" % boss_phase_lbl.text)
	await _snap("gd2_14_boss_malakor_phase3.png")

	await _wait_frames(75)
	var cells_before_malakor := int(rm.get("run_cells"))
	var b_guard3 := 0
	while is_instance_valid(boss_node) and boss_node.get("is_dead") != true and int(rm.get("run_state")) == 1 and b_guard3 < 120:
		b_guard3 += 1
		if int(rm.get("player_hp")) < 40:
			rm.set("player_hp", int(rm.get("max_hp")))
		var dx := boss_node.global_position.x - player.global_position.x
		if absf(dx) > 46.0:
			await _move_player_to_x(player, boss_node.global_position.x - signf(dx) * 32.0, 30)
		else:
			var act := "move_right" if dx >= 0.0 else "move_left"
			Input.action_press(act)
			await physics_frame
			Input.action_release(act)
			await _tap_action("attack", 2)
			await _wait_frames(26)

	await _pickup_nearby_cells(player)
	await _wait_frames(8)
	_check(bool(rm.get("boss_defeated")) == true, "Malakor defeated sets RunManager.boss_defeated == true")
	_check(not boss_box.visible, "BossBarBox hides after Malakor defeated")
	_check(int(rm.get("run_cells")) - cells_before_malakor == 45, "Malakor dropped 45 Cells (gained %d)" % [int(rm.get("run_cells")) - cells_before_malakor])
	_check(bool(sm.call("is_blueprint_found", "hellfire_greatsword")), "Blueprint #1 marked found on Malakor defeat")
	await _snap("gd2_15_malakor_defeated.png")

	# 8. EXIT GATE BIOME 1 -> BIOME 2
	var b1_gate := _find_descendant_in_group(b1, "exit_gates") as Node2D
	_check(b1_gate != null, "Biome1 ExitGate present")
	player.global_position = b1_gate.global_position
	await _wait_frames(3)
	await _tap_action("interact", 2)
	await _wait_frames(6)

	var b2 := current_scene
	_check(b2 != null and b2.name == "Biome2", "ExitGate transitions cleanly to Biome2.tscn")
	_check(int(rm.get("current_biome")) == 2, "RunManager.current_biome == 2")
	var b2_hud := b2.get_node_or_null("HUD")
	var b2_trans := b2_hud.get_node_or_null("RootControl/BiomeTransition") as Control
	_check(b2_trans != null and b2_trans.visible, "BiomeTransition plays at start of Biome2.tscn")
	await _snap("gd2_16_biome2_arrival.png")

	b2_trans.call("dismiss")
	await _wait_frames(4)
	var b2_cm := b2.get_node_or_null("Lighting/CanvasModulate") as CanvasModulate
	_check(b2_cm != null and b2_cm.color.is_equal_approx(Color("#38314d")), "Biome2 CanvasModulate starts at #38314d")

	var b2_player := b2.get_node_or_null("Player") as CharacterBody2D
	if int(rm.get("run_cells")) < 180:
		rm.call("add_run_cells", 180 - int(rm.get("run_cells")))

	var b2_shop_ov := b2_hud.get_node_or_null("RootControl/ShopOverlay") as Control
	b2_shop_ov.call("open_shop")
	await _wait_frames(2)
	var bp_res: Dictionary = b2_shop_ov.call("contribute_blueprint_step")
	_check(bool(bp_res.get("unlocked", false)), "Unlocked Blueprint #1 (Hellfire Greatsword) for 60 Cells")
	b2_shop_ov.call("close_shop")

	var b2_mut_ov := b2_hud.get_node_or_null("RootControl/MutationOverlay") as Control
	b2_mut_ov.call("open_overlay")
	await _wait_frames(2)
	for mid in ["ember_heart", "blood_ignite", "shadow_step"]:
		b2_mut_ov.call("activate_or_unlock_mutation", mid)
	b2_mut_ov.call("close_overlay")
	await _wait_frames(3)
	_check((rm.get("active_mutations") as Array).size() == 3, "Equipped all 3 Mutations in run")

	_check(bool(rm.call("select_weapon", 4)), "Weapon 5 (Hellfire Greatsword) selectable after unlock")
	await _tap_action("attack", 2)
	await _wait_frames(15)
	await _snap("gd2_18_hellfire_greatsword.png")
	await _wait_frames(15)

	var b2_sw := _find_descendant_in_group(b2, "secret_walls") as Node2D
	if b2_sw != null:
		var b2_holder := b2_sw.get_node_or_null("BlocksHolder")
		var uses_catacombs := false
		if b2_holder != null:
			for ch in b2_holder.get_children():
				if ch is Sprite2D and ch.texture is AtlasTexture:
					if (ch.texture as AtlasTexture).atlas.resource_path.ends_with("catacombs_tileset.png"):
						uses_catacombs = true
						break
		_check(uses_catacombs, "Biome2 SecretWall uses catacombs_tileset.png")

	var b2_ctrl := b2.get_node_or_null("RoomRuntimeController")
	var b2_rooms: Dictionary = b2_ctrl.get("_rooms_by_id") if b2_ctrl != null else {}
	var seen_b2_types: Dictionary = {}
	for n in get_nodes_in_group("enemies"):
		if is_instance_valid(n) and b2.is_ancestor_of(n) and n.get("enemy_id") != null:
			seen_b2_types[str(n.get("enemy_id"))] = true
	_check(seen_b2_types.has("crypt_spearman") and seen_b2_types.has("lantern_wraith") and seen_b2_types.has("cursed_bell_bearer"),
		"Biome2 spawns all 3 new enemy types (found: %s)" % str(seen_b2_types.keys()))

	var c0_b2: Dictionary = b2_rooms.get("room_combat_0", {})
	if not c0_b2.is_empty():
		b2_player.global_position = Vector2(float(c0_b2.get("trigger_x", 400.0)) + 48.0, 256.0)
		await _wait_frames(10)
		await _snap("gd2_17_biome2_enemies.png")

	var judge := _find_descendant_in_group(b2, "elite") as Node2D
	var elite_rd: Dictionary = b2_rooms.get("room_elite", {})
	_check(judge != null and str(judge.get("enemy_id")) == "ashen_inquisitor", "Biome2 spawns AshenJudge Elite")
	if judge != null:
		b2_player.global_position = Vector2(float(elite_rd.get("trigger_x", judge.global_position.x - 280.0)) + 40.0, 256.0)
	await _wait_frames(8)

	var b2_elite_box := b2_hud.get_node_or_null("RootControl/EliteBarBox") as Control
	var b2_elite_lbl := b2_hud.get_node_or_null("RootControl/EliteBarBox/EliteNameLabel") as Label
	_check(b2_elite_box != null and b2_elite_box.visible, "Biome2 EliteBarBox visible when entering room_elite")
	_check(b2_elite_lbl != null and b2_elite_lbl.text == "THẨM PHÁN TRO TÀN", "Biome2 EliteBarBox displays THẨM PHÁN TRO TÀN (got '%s')" % (b2_elite_lbl.text if b2_elite_lbl != null else ""))

	if judge != null:
		await _move_player_to_x(b2_player, judge.global_position.x - 56.0, 120)
	await _tap_action("attack", 2)
	await _wait_frames(4)
	await _snap("gd2_19_biome2_ashen_judge.png")

	rm.call("select_weapon", 4)
	var j_guard := 0
	while is_instance_valid(judge) and judge.get("is_dead") != true and int(rm.get("run_state")) == 1 and j_guard < 120:
		j_guard += 1
		if int(rm.get("player_hp")) < 40:
			rm.set("player_hp", int(rm.get("max_hp")))
		var dx := judge.global_position.x - b2_player.global_position.x
		if absf(dx) > 54.0:
			await _move_player_to_x(b2_player, judge.global_position.x - signf(dx) * 38.0, 30)
		else:
			var act := "move_right" if dx >= 0.0 else "move_left"
			Input.action_press(act)
			await physics_frame
			Input.action_release(act)
			await _tap_action("attack", 2)
			await _wait_frames(22)

	await _wait_frames(8)
	_check(bool(rm.get("elite_defeated")) == true, "Defeating AshenJudge sets elite_defeated == true")

	var b2_gate := _find_descendant_in_group(b2, "exit_gates") as Node2D
	_check(b2_gate != null, "Biome2 ExitGate present")
	if b2_gate != null:
		b2_player.global_position = b2_gate.global_position
	await _wait_frames(3)
	await _tap_action("interact", 2)
	await _wait_frames(6)

	var vic_screen := b2_hud.get_node_or_null("RootControl/VictoryScreen") as Control
	_check(vic_screen != null and vic_screen.visible and int(rm.get("run_state")) == 2, "VictoryScreen shown after Biome2 ExitGate")
	await _snap("gd2_20_victory_screen.png")

	var replay_btn := vic_screen.find_child("ReplayButton", true, false) as Button
	if replay_btn == null:
		replay_btn = vic_screen.find_child("PlayAgainButton", true, false) as Button
	_check(replay_btn != null, "VictoryScreen Replay button found")
	replay_btn.emit_signal("pressed")
	await _wait_frames(8)

	var r2_b1 := current_scene
	_check(r2_b1 != null and r2_b1.name == "Biome1", "Replay starts Run 2 in Biome1.tscn")
	var sig_run2 := str(rm.get("layout_signature"))
	logs.append("[METRIC] Run2_layout_signature=%s" % sig_run2)
	_check(sig_run2 != sig_run1, "Run 2 layout differs from Run 1 (%s != %s)" % [sig_run2, sig_run1])
	_check(int(rm.call("get_available_weapon_count")) == 5, "Hellfire Greatsword (Slot 5) persists into Run 2")
	_check((rm.get("active_mutations") as Array).is_empty(), "Run 2 starts with fresh empty active_mutations")
	await _snap("gd2_21_biome1_run2_diff_layout.png")

	rm.call("equip_mutation", "ember_heart", true)
	rm.call("add_run_cells", 27)
	var meta_cells_before_death := int(sm.call("get_cells"))
	rm.call("apply_damage", 999)
	await _wait_frames(6)
	var r2_hud := r2_b1.get_node_or_null("HUD")
	var death_screen := r2_hud.get_node_or_null("RootControl/DeathScreen") as Control
	_check(death_screen != null and death_screen.visible and int(rm.get("run_state")) == 3, "DeathScreen shown on 0 HP")
	_check(int(rm.get("run_cells")) == 0, "Death clears unsubmitted run_cells to 0")
	_check((rm.get("active_mutations") as Array).is_empty(), "Death clears active_mutations")
	_check(int(sm.call("get_cells")) == meta_cells_before_death, "Death preserves SaveManager meta cells")
	_check(bool(sm.call("has_blueprint", "hellfire_greatsword")), "Death preserves unlocked Blueprint #1")
	_check(bool(sm.call("has_mutation", "ember_heart")), "Death preserves unlocked Mutation")
	await _snap("gd2_22_death_screen.png")

	for line in logs:
		print(line)
	print("QA_PLAYTEST_GD2_SUMMARY passed=%d failed=%d" % [checks_passed, checks_failed])
	quit(0 if checks_failed == 0 else 1)







