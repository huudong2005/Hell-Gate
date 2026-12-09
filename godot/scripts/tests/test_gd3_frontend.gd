extends SceneTree

## Headless verification tests for GD3 Frontend scenes & scripts:
## - HUD Biome 3 (Thánh Điện Lò Ngục, Elite Kẻ Gác Cổng Hắc Diện, Boss Vua Nguyền Azrael 70%/35% ticks & 4 quotes)
## - BiomeTransition Tầng 3 (THÁNH ĐIỆN LÒ NGỤC / THE INFERNAL SANCTUM + biome3_intro)
## - LorePanel popup (GameData.LORE_ENTRIES + SaveManager.discovered_lore)
## - VictoryScreen 3-Biome (PHÁ TAN CỔNG ĐỊA NGỤC / CURSE BROKEN — HELL GATE UNSEALED) vs Biome 2 fallback
## - DebugOverlay (hidden when disabled/release, F1 toggle, compact 480x270, all action buttons)
## - PauseMenu & SettingsMenu in Biome 3 + DebugOverlay + Music bus slider (music_volume)

const _GameData := preload("res://scripts/run/game_data.gd")
const _RunManager := preload("res://scripts/run/run_manager.gd")
const _SaveManager := preload("res://scripts/save/save_manager.gd")
const _DebugManager := preload("res://scripts/debug/debug_manager.gd")

const TEST_SAVE_PATH := "user://test_gd3_frontend_save.json"

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var logs: Array[String] = []

	var master_idx := AudioServer.get_bus_index("Master")
	var sfx_idx := AudioServer.get_bus_index("SFX")
	var music_idx := AudioServer.get_bus_index("Music")
	var orig_master_db := AudioServer.get_bus_volume_db(master_idx)
	var orig_sfx_db := AudioServer.get_bus_volume_db(sfx_idx)
	var orig_music_db := AudioServer.get_bus_volume_db(music_idx) if music_idx >= 0 else 0.0

	_cleanup_test_save()
	await _test_settings_music_slider(logs)
	await _test_hud_biome3_azrael_and_lore(logs)
	await _test_victory_screen_3biome_vs_2biome(logs)
	await _test_debug_overlay_and_pause_in_biome3(logs)
	_cleanup_test_save()

	AudioServer.set_bus_volume_db(master_idx, orig_master_db)
	AudioServer.set_bus_volume_db(sfx_idx, orig_sfx_db)
	if music_idx >= 0:
		AudioServer.set_bus_volume_db(music_idx, orig_music_db)
	_DebugManager.set_test_override_mode(-1)
	paused = false

	for line in logs:
		print(line)

	if _failures.size() > 0:
		push_error("GD3 frontend tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD3 frontend tests PASSED: %d/%d assertions" % [_passed, _passed])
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


func _make_test_save_manager() -> Node:
	_cleanup_test_save()
	var sm := _SaveManager.new()
	sm.set_save_path(TEST_SAVE_PATH)
	sm.load_from_disk()
	return sm


func _test_settings_music_slider(logs: Array[String]) -> void:
	var sm := _make_test_save_manager()
	var settings_packed := load("res://scenes/ui/SettingsMenu.tscn") as PackedScene
	_assert_true(settings_packed != null, "SettingsMenu.tscn loads for GD3", logs)
	var settings_ui := settings_packed.instantiate()
	root.add_child(settings_ui)
	settings_ui.call("set_save_manager", sm)
	await process_frame

	var music_lbl := settings_ui.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/MusicRow/MusicLabel") as Label
	var music_slider := settings_ui.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/MusicRow/MusicSlider") as HSlider
	var music_val_lbl := settings_ui.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/MusicRow/MusicValueLabel") as Label

	_assert_eq(music_lbl.text, "Âm lượng nhạc", "SettingsMenu music label == Âm lượng nhạc", logs)
	_assert_approx(music_slider.value, 0.75, 0.001, "SettingsMenu initial music_volume == 0.75", logs)
	_assert_eq(music_val_lbl.text, "75%", "SettingsMenu initial music value label == 75%", logs)

	settings_ui.call("set_music_volume", 0.35)
	_assert_eq(music_val_lbl.text, "35%", "SettingsMenu music value label updates to 35%", logs)

	var music_idx := AudioServer.get_bus_index("Music")
	_assert_true(music_idx >= 0, "AudioServer has Music bus", logs)
	if music_idx >= 0:
		_assert_approx(db_to_linear(AudioServer.get_bus_volume_db(music_idx)), 0.35, 0.02, "SettingsMenu applies Music bus volume", logs)

	var sm_reload := _SaveManager.new()
	sm_reload.set_save_path(TEST_SAVE_PATH)
	sm_reload.load_from_disk()
	var loaded_s: Dictionary = sm_reload.call("get_settings")
	_assert_approx(float(loaded_s.get("music_volume", 0.0)), 0.35, 0.001, "Reloaded music_volume == 0.35", logs)

	settings_ui.queue_free()
	sm_reload.free()
	sm.free()
	await process_frame
	logs.append("[PASS] SettingsMenu Music bus slider & SaveManager persistence")


func _test_hud_biome3_azrael_and_lore(logs: Array[String]) -> void:
	var sm := _make_test_save_manager()
	var rm := _RunManager.new()
	rm.set_save_manager(sm)
	root.add_child(rm)
	rm.start_run(707)

	var hud_packed := load("res://scenes/ui/HUD.tscn") as PackedScene
	var hud := hud_packed.instantiate()
	root.add_child(hud)
	hud.call("set_run_manager", rm)
	hud.call("set_save_manager", sm)
	await process_frame

	# Advance Biome 1 -> Biome 2 -> Biome 3
	rm.register_enemy_killed("malakor", true)
	_assert_eq(rm.reach_exit_gate("NEXT_BIOME"), true, "Advance 1 -> 2 succeeds", logs)
	rm.register_enemy_killed("ashen_inquisitor", true)
	_assert_eq(rm.reach_exit_gate("NEXT_BIOME"), true, "Advance 2 -> 3 succeeds", logs)

	var trans := hud.get_node("RootControl/BiomeTransition") as Control
	var trans_floor := trans.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/FloorLabel") as Label
	var trans_title := trans.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/TitleLabel") as Label
	var trans_sub := trans.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/SubtitleLabel") as Label
	var trans_body := trans.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/BodyLabel") as Label

	_assert_eq(trans.visible, true, "BiomeTransition visible on Biome 2 -> Biome 3", logs)
	_assert_eq(trans_floor.text, "TẦNG 3", "BiomeTransition FloorLabel == TẦNG 3", logs)
	_assert_eq(trans_title.text, "THÁNH ĐIỆN LÒ NGỤC", "BiomeTransition TitleLabel == THÁNH ĐIỆN LÒ NGỤC", logs)
	_assert_eq(trans_sub.text, "THE INFERNAL SANCTUM", "BiomeTransition SubtitleLabel == THE INFERNAL SANCTUM", logs)
	_assert_eq(trans_body.text, _GameData.get_copy("biome3_intro"), "BiomeTransition BodyLabel == biome3_intro", logs)
	trans.call("dismiss")

	var biome_room_lbl := hud.get_node("RootControl/TopRightMargin/TopRightVBox/BiomeRoomLabel") as Label
	var elite_status_lbl := hud.get_node("RootControl/TopLeftMargin/TopLeftVBox/EliteStatusRow/EliteStatusLabel") as Label
	_assert_true(biome_room_lbl.text.contains("TẦNG 3: THÁNH ĐIỆN LÒ NGỤC"), "HUD BiomeRoomLabel shows TẦNG 3: THÁNH ĐIỆN LÒ NGỤC", logs)
	_assert_eq(elite_status_lbl.text, "Kẻ Gác Cổng Hắc Diện: Chờ trong ngục", "Biome 3 EliteStatusLabel defaults to Kẻ Gác Cổng Hắc Diện", logs)

	# Engage Elite Kẻ Gác Cổng Hắc Diện
	var elite_box := hud.get_node("RootControl/EliteBarBox") as VBoxContainer
	var elite_name_lbl := hud.get_node("RootControl/EliteBarBox/EliteNameLabel") as Label
	hud.call("set_elite_engaged", true, 480, 480, "KẺ GÁC CỔNG HẮC DIỆN")
	_assert_eq(elite_box.visible, true, "EliteBarBox visible for Kẻ Gác Cổng Hắc Diện", logs)
	_assert_eq(elite_name_lbl.text, "KẺ GÁC CỔNG HẮC DIỆN", "EliteNameLabel == KẺ GÁC CỔNG HẮC DIỆN", logs)
	hud.call("update_elite_hp", 200, 480) # < 45% frenzy
	_assert_eq(elite_status_lbl.text, "Kẻ Gác Cổng Hắc Diện: Cuồng Bạo!", "Kẻ Gác Cổng Hắc Diện enters Cuồng Bạo below 45% HP", logs)
	rm.register_enemy_killed("obsidian_gatekeeper", true)
	_assert_eq(elite_box.visible, false, "EliteBarBox hides when Kẻ Gác Cổng Hắc Diện defeated", logs)
	_assert_eq(elite_status_lbl.text, "Kẻ Gác Cổng Hắc Diện: Đã hạ gục", "EliteStatusLabel shows Kẻ Gác Cổng Hắc Diện: Đã hạ gục", logs)

	# Engage Boss Vua Nguyền Azrael (70% & 35% thresholds + 4 quotes)
	var boss_box := hud.get_node("RootControl/BossBarBox") as VBoxContainer
	var boss_name_lbl := hud.get_node("RootControl/BossBarBox/BossHeaderRow/BossNameLabel") as Label
	var boss_phase_lbl := hud.get_node("RootControl/BossBarBox/BossHeaderRow/BossPhaseLabel") as Label
	var boss_quote_lbl := hud.get_node("RootControl/BossBarBox/BossQuoteLabel") as Label
	var mark70 := hud.get_node("RootControl/BossBarBox/BossBarFrame/PhaseMark65") as ColorRect
	var mark35 := hud.get_node("RootControl/BossBarBox/BossBarFrame/PhaseMark30") as ColorRect
	var death_quote_panel := hud.get_node("RootControl/BossDeathQuotePanel") as PanelContainer
	var death_quote_lbl := hud.get_node("RootControl/BossDeathQuotePanel/MarginContainer/BossDeathQuoteLabel") as Label

	hud.call("set_boss_engaged", true, "VUA NGUYỀN AZRAEL", 950, 950, 1)
	_assert_eq(boss_box.visible, true, "BossBarBox visible for Azrael", logs)
	_assert_eq(boss_name_lbl.text, "VUA NGUYỀN AZRAEL", "BossNameLabel == VUA NGUYỀN AZRAEL", logs)
	_assert_eq(boss_phase_lbl.text, "PHA I", "Azrael starts at PHA I", logs)
	_assert_eq(boss_quote_lbl.text, _GameData.get_copy("boss_azrael_quote_intro"), "Azrael intro quote matches COPY-GD3.md", logs)
	_assert_eq(elite_status_lbl.text, "Vua Nguyền Azrael: Đấu trường", "EliteStatusLabel shows Vua Nguyền Azrael: Đấu trường", logs)
	_assert_approx(mark70.offset_left, 1.0 + roundf(228.0 * 0.70), 0.1, "Azrael phase tick 1 placed at 70%", logs)
	_assert_approx(mark35.offset_left, 1.0 + roundf(228.0 * 0.35), 0.1, "Azrael phase tick 2 placed at 35%", logs)

	hud.call("update_boss_hp", 665, 950) # 70% <= 70% -> Pha II
	_assert_eq(boss_phase_lbl.text, "PHA II", "Azrael transitions to PHA II at <= 70% HP", logs)
	_assert_eq(boss_quote_lbl.text, _GameData.get_copy("boss_azrael_quote_phase2"), "Azrael Phase 2 quote matches COPY-GD3.md", logs)

	hud.call("update_boss_hp", 330, 950) # 34.7% <= 35% -> Pha III
	_assert_eq(boss_phase_lbl.text, "PHA III", "Azrael transitions to PHA III at <= 35% HP", logs)
	_assert_eq(boss_quote_lbl.text, _GameData.get_copy("boss_azrael_quote_phase3"), "Azrael Phase 3 quote matches COPY-GD3.md", logs)
	_assert_eq(elite_status_lbl.text, "Vua Nguyền Azrael: Cuồng Bạo!", "EliteStatusLabel shows Vua Nguyền Azrael: Cuồng Bạo! in Pha III", logs)

	hud.call("update_boss_hp", 0, 950)
	rm.register_enemy_killed("azrael", true)
	_assert_eq(boss_box.visible, false, "BossBarBox hides when Azrael defeated", logs)
	_assert_eq(death_quote_panel.visible, true, "BossDeathQuotePanel visible on Azrael defeat", logs)
	_assert_eq(death_quote_lbl.text, _GameData.get_copy("boss_azrael_quote_death"), "Azrael death quote matches COPY-GD3.md", logs)
	_assert_eq(elite_status_lbl.text, "Vua Nguyền Azrael: Đã hạ gục", "EliteStatusLabel shows Vua Nguyền Azrael: Đã hạ gục", logs)

	# Lore Tablet Popup
	var lore_panel := hud.get_node("RootControl/LorePanel") as PanelContainer
	var lore_title := hud.get_node("RootControl/LorePanel/MarginContainer/VBoxContainer/HeaderRow/LoreTitleLabel") as Label
	var lore_body := hud.get_node("RootControl/LorePanel/MarginContainer/VBoxContainer/LoreBodyLabel") as Label
	_assert_eq(lore_panel.visible, false, "LorePanel initially hidden", logs)
	_assert_eq(hud.call("show_lore", "lore_b3_sanctum", 5.0), true, "HUD.show_lore('lore_b3_sanctum') succeeds", logs)
	_assert_eq(lore_panel.visible, true, "LorePanel visible after show_lore", logs)
	_assert_eq(lore_title.text, "Bia Khắc Hắc Diện", "LoreTitleLabel == Bia Khắc Hắc Diện", logs)
	_assert_eq(lore_body.text, str(_GameData.get_lore_entry("lore_b3_sanctum").get("body_vi", "")), "LoreBodyLabel matches GameData.LORE_ENTRIES", logs)
	_assert_eq(sm.call("has_discovered_lore", "lore_b3_sanctum"), true, "show_lore marks lore_b3_sanctum discovered in SaveManager", logs)
	hud.call("hide_lore")
	_assert_eq(lore_panel.visible, false, "HUD.hide_lore() hides LorePanel", logs)

	hud.queue_free()
	rm.queue_free()
	sm.free()
	await process_frame
	logs.append("[PASS] HUD Biome 3, BiomeTransition Tầng 3, Elite Kẻ Gác Cổng Hắc Diện, Azrael & LorePanel")


func _test_victory_screen_3biome_vs_2biome(logs: Array[String]) -> void:
	var sm := _make_test_save_manager()
	var rm := _RunManager.new()
	rm.set_save_manager(sm)
	root.add_child(rm)
	rm.start_run(808)

	var hud := (load("res://scenes/ui/HUD.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	hud.call("set_run_manager", rm)
	hud.call("set_save_manager", sm)
	await process_frame

	var victory_screen := hud.get_node("RootControl/VictoryScreen") as Control
	var v_title := victory_screen.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/TitleLabel") as Label
	var v_sub := victory_screen.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/SubtitleLabel") as Label
	var v_body := victory_screen.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/BodyLabel") as Label
	var v_stats := victory_screen.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/StatsLabel") as Label

	# Biome 2 fallback victory (old 2-biome path)
	rm.register_enemy_killed("malakor", true)
	rm.reach_exit_gate("NEXT_BIOME")
	rm.register_enemy_killed("ashen_inquisitor", true)
	rm.reach_exit_gate("AUTO")
	_assert_eq(victory_screen.visible, true, "VictoryScreen visible after Biome 2 AUTO exit", logs)
	_assert_eq(v_title.text, "VƯỢT QUA CỔNG ĐỊA NGỤC", "Biome 2 VictoryScreen keeps biome2_victory_title", logs)
	_assert_eq(v_sub.text, "HELL GATE CONQUERED", "Biome 2 VictoryScreen keeps biome2_victory_subtitle", logs)

	# Full 3-Biome victory after Azrael
	rm.reset_run(true, 809)
	rm.register_enemy_killed("malakor", true)
	rm.reach_exit_gate("NEXT_BIOME")
	rm.register_enemy_killed("ashen_inquisitor", true)
	rm.reach_exit_gate("NEXT_BIOME")
	hud.get_node("RootControl/BiomeTransition").call("dismiss")
	rm.step(12.5)
	rm.register_enemy_killed("azrael", true)
	rm.reach_exit_gate("VICTORY")

	_assert_eq(victory_screen.visible, true, "VictoryScreen visible after Biome 3 VICTORY", logs)
	_assert_eq(v_title.text, "PHÁ TAN CỔNG ĐỊA NGỤC", "Biome 3 VictoryScreen title == PHÁ TAN CỔNG ĐỊA NGỤC", logs)
	_assert_eq(v_sub.text, "CURSE BROKEN — HELL GATE UNSEALED", "Biome 3 VictoryScreen subtitle == CURSE BROKEN — HELL GATE UNSEALED", logs)
	_assert_eq(v_body.text, _GameData.get_copy("biome3_victory_body"), "Biome 3 VictoryScreen body matches COPY-GD3.md", logs)
	_assert_true(v_stats.text.contains("3/3") and v_stats.text.contains("3"), "Biome 3 VictoryScreen stats show 3/3 Tầng & kills", logs)

	hud.queue_free()
	rm.queue_free()
	sm.free()
	await process_frame
	logs.append("[PASS] VictoryScreen 3-Biome (PHÁ TAN CỔNG ĐỊA NGỤC) vs Biome 2 fallback")


func _test_debug_overlay_and_pause_in_biome3(logs: Array[String]) -> void:
	var sm := _make_test_save_manager()
	var rm := _RunManager.new()
	rm.set_save_manager(sm)
	root.add_child(rm)
	rm.start_run(909)

	var dm := _DebugManager.new()
	dm.set_run_manager(rm)
	dm.set_save_manager(sm)
	root.add_child(dm)

	# 1. Release simulation (_test_override_mode = 0) -> DebugOverlay stays hidden & F1 blocked
	_DebugManager.set_test_override_mode(0)
	var hud := (load("res://scenes/ui/HUD.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	hud.call("set_run_manager", rm)
	hud.call("set_save_manager", sm)
	hud.call("set_debug_manager", dm)
	await process_frame

	var dbg_ui := hud.call("get_debug_overlay") as Control
	_assert_true(dbg_ui != null, "HUD includes DebugOverlay", logs)
	_assert_eq(dbg_ui.visible, false, "DebugOverlay hidden by default", logs)
	_assert_eq(dm.toggle_panel(), false, "DebugManager.toggle_panel blocked when release mode simulated", logs)
	_assert_eq(dbg_ui.visible, false, "DebugOverlay remains hidden when debug disabled", logs)

	# 2. Debug enabled (_test_override_mode = 1) -> F1 toggles DebugOverlay
	_DebugManager.set_test_override_mode(1)
	var f1_ev := InputEventKey.new()
	f1_ev.keycode = KEY_F1
	f1_ev.pressed = true
	dm._unhandled_input(f1_ev)
	_assert_eq(dbg_ui.visible, true, "F1 opens DebugOverlay when debug enabled", logs)
	_assert_eq(dbg_ui.mouse_filter, Control.MOUSE_FILTER_IGNORE, "DebugOverlay root uses MOUSE_FILTER_IGNORE so gameplay is unobstructed", logs)

	var dbg_card := dbg_ui.get_node("CardPanel") as PanelContainer
	_assert_true(dbg_card.size.x <= 230.0 and dbg_card.size.y <= 220.0, "DebugOverlay CardPanel fits compactly on 480x270", logs)

	# Test DebugOverlay buttons
	var b3_btn := dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/BiomeRow/Biome3Button") as Button
	var torch_zero_btn := dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/TorchRow/TorchZeroButton") as Button
	var torch_full_btn := dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/TorchRow/TorchFullButton") as Button
	var torch_freeze_btn := dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/TorchRow/TorchFreezeButton") as Button
	var add_cells_btn := dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/ResourceRow/AddCellsButton") as Button
	var full_hp_btn := dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/ResourceRow/FullHpButton") as Button
	var god_btn := dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/ResourceRow/GodModeButton") as Button
	var clear_btn := dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/UtilityRow/ClearRoomButton") as Button

	# Jump to Biome 3 via DebugOverlay (signal-only since no Biome3 scene mounted in headless)
	var jumped_biomes: Array[int] = []
	dm.biome_jump_requested.connect(func(b: int) -> void: jumped_biomes.append(b))
	b3_btn.pressed.emit()
	_assert_eq(rm.current_biome, 3, "DebugOverlay B3 button sets RunManager.current_biome = 3", logs)
	_assert_true(jumped_biomes.size() > 0 and jumped_biomes[0] == 3, "DebugOverlay B3 emits biome_jump_requested(3)", logs)
	hud.get_node("RootControl/BiomeTransition").call("dismiss")

	# Torch 0%, 100%, Freeze
	torch_zero_btn.pressed.emit()
	_assert_approx(rm.torch_fuel, 0.0, 0.01, "DebugOverlay 0% sets torch_fuel = 0", logs)
	torch_full_btn.pressed.emit()
	_assert_approx(rm.torch_fuel, 100.0, 0.01, "DebugOverlay 100% sets torch_fuel = 100", logs)
	torch_freeze_btn.pressed.emit()
	_assert_eq(rm.debug_torch_frozen, true, "DebugOverlay Đóng băng enables debug_torch_frozen", logs)
	_assert_eq(torch_freeze_btn.button_pressed, true, "TorchFreezeButton reflects active state", logs)

	# +100 Cells, Full HP, God Mode
	add_cells_btn.pressed.emit()
	_assert_eq(rm.run_cells, 100, "DebugOverlay +100 Cells adds 100 run_cells", logs)
	rm.apply_damage(45)
	_assert_eq(rm.player_hp, 55, "Player takes damage before God Mode", logs)
	full_hp_btn.pressed.emit()
	_assert_eq(rm.player_hp, 100, "DebugOverlay Full HP heals player to 100", logs)
	god_btn.pressed.emit()
	_assert_eq(rm.debug_god_mode, true, "DebugOverlay Bất tử enables debug_god_mode", logs)
	rm.apply_damage(45)
	_assert_eq(rm.player_hp, 100, "Player takes 0 damage while God Mode active", logs)

	# Room warp signals (Start, Combat, Rune, Shop, Secret, Boss/Elite, Exit)
	var warped_rooms: Array[String] = []
	dm.warp_room_requested.connect(func(rt: String, _p: Vector2, _r: Dictionary) -> void: warped_rooms.append(rt))
	dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/RoomRow1/RoomStartButton").pressed.emit()
	dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/RoomRow1/RoomCombatButton").pressed.emit()
	dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/RoomRow1/RoomRuneButton").pressed.emit()
	dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/RoomRow1/RoomShopButton").pressed.emit()
	dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/RoomRow2/RoomSecretButton").pressed.emit()
	dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/RoomRow2/RoomBossButton").pressed.emit()
	dbg_ui.get_node("CardPanel/MarginContainer/VBoxContainer/RoomRow2/RoomExitButton").pressed.emit()
	_assert_eq(warped_rooms, ["START", "COMBAT_0", "RUNE_LOCK", "SHOP", "SECRET", "BOSS", "EXIT"], "DebugOverlay room buttons emit all 7 warp room keys", logs)

	# Clear Room / Boss button
	var cleared_count := [0]
	dm.clear_room_requested.connect(func() -> void: cleared_count[0] += 1)
	clear_btn.pressed.emit()
	_assert_eq(cleared_count[0], 1, "DebugOverlay Dọn phòng / Hạ Boss triggers clear_room_requested", logs)

	# Pause (Esc) & Settings work normally in Biome 3 even while DebugOverlay is open!
	var pause_menu := hud.get_node("RootControl/PauseMenu") as Control
	var run_info_lbl := pause_menu.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/RunInfoLabel") as Label
	var esc_ev := InputEventKey.new()
	esc_ev.physical_keycode = KEY_ESCAPE
	esc_ev.pressed = true
	hud._unhandled_input(esc_ev)
	_assert_eq(pause_menu.visible, true, "Esc opens PauseMenu in Biome 3 while DebugOverlay is open", logs)
	_assert_eq(paused, true, "PauseMenu pauses SceneTree in Biome 3", logs)
	_assert_true(run_info_lbl.text.contains("Tầng 3: Thánh Điện Lò Ngục"), "PauseMenu RunInfoLabel displays Tầng 3: Thánh Điện Lò Ngục", logs)

	pause_menu.call("open_settings")
	var pm_settings := pause_menu.get_node("SettingsMenu") as Control
	_assert_eq(pm_settings.visible, true, "PauseMenu opens nested SettingsMenu in Biome 3", logs)
	hud._unhandled_input(esc_ev)
	_assert_eq(pm_settings.visible, false, "Esc closes nested SettingsMenu in Biome 3", logs)
	hud._unhandled_input(esc_ev)
	_assert_eq(pause_menu.visible, false, "Second Esc closes PauseMenu in Biome 3", logs)
	_assert_eq(paused, false, "Second Esc unpauses SceneTree in Biome 3", logs)

	# F1 toggles DebugOverlay off
	dm._unhandled_input(f1_ev)
	_assert_eq(dbg_ui.visible, false, "Second F1 hides DebugOverlay", logs)

	hud.queue_free()
	dm.queue_free()
	rm.queue_free()
	sm.free()
	await process_frame
	logs.append("[PASS] DebugOverlay (release guard, F1 toggle, all buttons) & Pause/Settings in Biome 3")
