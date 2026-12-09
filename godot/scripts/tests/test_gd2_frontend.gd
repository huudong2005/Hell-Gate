extends SceneTree

## Headless verification tests for GD2 Frontend scenes & scripts:
## - PauseMenu (Esc toggle, process_mode = PROCESS_MODE_ALWAYS, get_tree().paused, 4 buttons)
## - SettingsMenu (master_volume, sfx_volume, fullscreen -> SaveManager + AudioServer + reload)
## - MainMenu (CÀI ĐẶT button -> SettingsMenu, Best Run display from SaveManager)
## - ShopOverlay (5 items from GameData.SHOP_ITEMS + Blueprint #1 60 Cells + icon_greatsword.png)
## - MutationOverlay (3 Mutations: ember_heart, blood_ignite, shadow_step + icons + unlock/equip 3 slots)
## - HUD GD2 (Boss Health Bar with 65%/30% ticks & phase quotes, Cells, Biome/Room, Active Mutations,
##           weapon_prev R key, 5th weapon slot Đại Kiếm Lửa Ngục, public overlay open/close methods)
## - BiomeTransition (HẦM MỘ TRO TÀN intro on Biome 1 -> Biome 2)

const _GameData := preload("res://scripts/run/game_data.gd")
const _RunManager := preload("res://scripts/run/run_manager.gd")
const _SaveManager := preload("res://scripts/save/save_manager.gd")

const TEST_SAVE_PATH := "user://test_gd2_frontend_save.json"

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var logs: Array[String] = []

	var master_idx := AudioServer.get_bus_index("Master")
	var sfx_idx := AudioServer.get_bus_index("SFX")
	var orig_master_db := AudioServer.get_bus_volume_db(master_idx)
	var orig_sfx_db := AudioServer.get_bus_volume_db(sfx_idx)

	_cleanup_test_save()
	await _test_settings_and_main_menu(logs)
	await _test_pause_menu_and_esc_toggle(logs)
	await _test_shop_overlay(logs)
	await _test_mutation_overlay(logs)
	await _test_hud_gd2_and_biome_transition(logs)
	await _test_overlay_guards_focus_and_altar_prompts(logs)
	_cleanup_test_save()

	AudioServer.set_bus_volume_db(master_idx, orig_master_db)
	AudioServer.set_bus_volume_db(sfx_idx, orig_sfx_db)
	paused = false

	for line in logs:
		print(line)

	if _failures.size() > 0:
		push_error("GD2 frontend tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD2 frontend tests PASSED: %d/%d assertions" % [_passed, _passed])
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


func _test_settings_and_main_menu(logs: Array[String]) -> void:
	var sm := _make_test_save_manager()

	var settings_packed := load("res://scenes/ui/SettingsMenu.tscn") as PackedScene
	_assert_true(settings_packed != null, "SettingsMenu.tscn loads", logs)
	var settings_ui := settings_packed.instantiate()
	root.add_child(settings_ui)
	settings_ui.call("set_save_manager", sm)
	await process_frame

	_assert_eq(settings_ui.process_mode, Node.PROCESS_MODE_ALWAYS, "SettingsMenu process_mode == ALWAYS", logs)

	var master_slider := settings_ui.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/MasterRow/MasterSlider") as HSlider
	var sfx_slider := settings_ui.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/SfxRow/SfxSlider") as HSlider
	var fs_btn := settings_ui.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/FullscreenRow/FullscreenButton") as Button
	var back_btn := settings_ui.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/ButtonsRow/BackButton") as Button

	_assert_approx(master_slider.value, 0.85, 0.001, "SettingsMenu initial master_volume == 0.85", logs)
	_assert_approx(sfx_slider.value, 0.90, 0.001, "SettingsMenu initial sfx_volume == 0.90", logs)
	_assert_eq(fs_btn.text, "TẮT", "SettingsMenu initial fullscreen == TẮT", logs)
	_assert_eq(back_btn.text, "QUAY LẠI", "SettingsMenu back button == QUAY LẠI", logs)

	# Mutate settings through UI -> persists via SaveManager & updates AudioServer
	settings_ui.call("set_master_volume", 0.45)
	settings_ui.call("set_sfx_volume", 0.35)
	settings_ui.call("set_fullscreen_enabled", true)
	_assert_eq(fs_btn.text, "BẬT", "SettingsMenu fullscreen toggle updates to BẬT", logs)

	var master_idx := AudioServer.get_bus_index("Master")
	var sfx_idx := AudioServer.get_bus_index("SFX")
	_assert_approx(db_to_linear(AudioServer.get_bus_volume_db(master_idx)), 0.45, 0.02, "SettingsMenu applies Master bus volume", logs)
	_assert_approx(db_to_linear(AudioServer.get_bus_volume_db(sfx_idx)), 0.35, 0.02, "SettingsMenu applies SFX bus volume", logs)
	_assert_eq(sm.call("is_fullscreen_applied"), true, "SettingsMenu applies fullscreen via SaveManager", logs)

	# Verify reload from disk in new SaveManager
	var sm_reload := _SaveManager.new()
	sm_reload.set_save_path(TEST_SAVE_PATH)
	sm_reload.load_from_disk()
	var loaded_s: Dictionary = sm_reload.call("get_settings")
	_assert_approx(float(loaded_s.get("master_volume", 0.0)), 0.45, 0.001, "Reloaded master_volume == 0.45", logs)
	_assert_approx(float(loaded_s.get("sfx_volume", 0.0)), 0.35, 0.001, "Reloaded sfx_volume == 0.35", logs)
	_assert_eq(loaded_s.get("fullscreen", false), true, "Reloaded fullscreen == true", logs)

	settings_ui.queue_free()
	sm_reload.free()

	# MainMenu: Settings button + Best Run display
	var mm_packed := load("res://scenes/MainMenu.tscn") as PackedScene
	_assert_true(mm_packed != null, "MainMenu.tscn loads", logs)
	var mm := mm_packed.instantiate()
	root.add_child(mm)
	mm.call("set_save_manager", sm)
	await process_frame

	var best_lbl := mm.get_node("CenterContainer/VBoxContainer/BestRunLabel") as Label
	var settings_btn := mm.get_node("CenterContainer/VBoxContainer/ButtonsRow/SettingsButton") as Button
	var mm_settings := mm.get_node("SettingsMenu") as Control
	_assert_eq(settings_btn.text, "CÀI ĐẶT", "MainMenu has CÀI ĐẶT button", logs)
	_assert_eq(best_lbl.visible, false, "MainMenu BestRunLabel hidden before any run", logs)

	mm.call("open_settings")
	_assert_eq(mm_settings.visible, true, "MainMenu open_settings() shows SettingsMenu", logs)
	mm_settings.call("close_menu")
	_assert_eq(mm_settings.visible, false, "SettingsMenu.close_menu() hides SettingsMenu", logs)

	sm.call("record_run_end", {"victory": true, "run_time": 124.5, "enemies_killed": 19, "biomes_cleared": 2, "bank_cells": 15})
	mm.call("refresh_best_run")
	_assert_eq(best_lbl.visible, true, "MainMenu BestRunLabel visible after recorded run", logs)
	_assert_true(best_lbl.text.contains("Tầng 2") and best_lbl.text.contains("19"), "MainMenu BestRunLabel shows biomes & kills", logs)

	mm.queue_free()
	sm.free()
	logs.append("[PASS] SettingsMenu & MainMenu (SaveManager persistence, AudioServer, Best Run)")


func _test_pause_menu_and_esc_toggle(logs: Array[String]) -> void:
	var rm := _RunManager.new()
	var sm := _make_test_save_manager()
	rm.set_save_manager(sm)
	root.add_child(rm)
	rm.start_run(101)

	var hud_packed := load("res://scenes/ui/HUD.tscn") as PackedScene
	var hud := hud_packed.instantiate()
	root.add_child(hud)
	hud.call("set_run_manager", rm)
	hud.call("set_save_manager", sm)
	await process_frame

	var pause_menu := hud.get_node("RootControl/PauseMenu") as Control
	_assert_eq(pause_menu.process_mode, Node.PROCESS_MODE_ALWAYS, "PauseMenu process_mode == ALWAYS", logs)
	_assert_eq(pause_menu.visible, false, "PauseMenu initially hidden", logs)

	var resume_btn := pause_menu.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/ResumeButton") as Button
	var settings_btn := pause_menu.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/SettingsButton") as Button
	var main_btn := pause_menu.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/MainMenuButton") as Button
	var quit_btn := pause_menu.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/QuitButton") as Button

	_assert_eq(resume_btn.text, "TIẾP TỤC", "PauseMenu button 1 == TIẾP TỤC", logs)
	_assert_eq(settings_btn.text, "CÀI ĐẶT", "PauseMenu button 2 == CÀI ĐẶT", logs)
	_assert_eq(main_btn.text, "VỀ MÀN HÌNH CHÍNH", "PauseMenu button 3 == VỀ MÀN HÌNH CHÍNH", logs)
	_assert_eq(quit_btn.text, "THOÁT", "PauseMenu button 4 == THOÁT", logs)

	# Simulate Esc key to open PauseMenu
	var esc_ev := InputEventKey.new()
	esc_ev.physical_keycode = KEY_ESCAPE
	esc_ev.pressed = true
	hud._unhandled_input(esc_ev)

	_assert_eq(pause_menu.visible, true, "Esc opens PauseMenu during PLAYING", logs)
	_assert_eq(paused, true, "Esc sets SceneTree.paused = true", logs)
	_assert_eq(rm.is_paused, true, "Esc sets RunManager.is_paused = true", logs)

	# Open SettingsMenu inside PauseMenu
	pause_menu.call("open_settings")
	var pm_settings := pause_menu.get_node("SettingsMenu") as Control
	_assert_eq(pm_settings.visible, true, "PauseMenu CÀI ĐẶT opens SettingsMenu", logs)
	# Pressing Esc while nested SettingsMenu is open closes SettingsMenu, keeps PauseMenu open
	hud._unhandled_input(esc_ev)
	_assert_eq(pm_settings.visible, false, "Esc closes nested SettingsMenu", logs)
	_assert_eq(pause_menu.visible, true, "PauseMenu stays open after closing nested SettingsMenu", logs)

	# Pressing Esc again closes PauseMenu & unpauses
	hud._unhandled_input(esc_ev)
	_assert_eq(pause_menu.visible, false, "Second Esc closes PauseMenu", logs)
	_assert_eq(paused, false, "Second Esc sets SceneTree.paused = false", logs)
	_assert_eq(rm.is_paused, false, "Second Esc sets RunManager.is_paused = false", logs)

	hud.queue_free()
	rm.queue_free()
	sm.free()
	await process_frame
	logs.append("[PASS] PauseMenu (Esc toggle, PROCESS_MODE_ALWAYS, get_tree().paused, 4 buttons, nested Settings)")


func _test_shop_overlay(logs: Array[String]) -> void:
	var sm := _make_test_save_manager()
	var rm := _RunManager.new()
	rm.set_save_manager(sm)
	root.add_child(rm)
	rm.start_run(202)
	rm.apply_damage(50) # HP = 50/100

	var packed := load("res://scenes/ui/ShopOverlay.tscn") as PackedScene
	_assert_true(packed != null, "ShopOverlay.tscn loads", logs)
	var shop := packed.instantiate()
	root.add_child(shop)
	shop.call("set_run_manager", rm)
	shop.call("set_save_manager", sm)
	await process_frame

	var items_list := shop.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/ItemsList") as VBoxContainer
	_assert_eq(items_list.get_child_count(), 5, "ShopOverlay displays all 5 items from GameData.SHOP_ITEMS", logs)

	var bp_icon := shop.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/BlueprintPanel/MarginContainer/HBoxContainer/BlueprintIcon") as TextureRect
	_assert_true(bp_icon.texture != null and bp_icon.texture.resource_path == "res://art/icon_greatsword.png", "ShopOverlay Blueprint #1 uses icon_greatsword.png", logs)

	shop.call("open_shop")
	_assert_eq(shop.visible, true, "open_shop() shows ShopOverlay", logs)
	_assert_eq(paused, true, "ShopOverlay pauses gameplay while open", logs)

	var vial_btn := shop.call("get_item_button", "crimson_vial") as Button
	var elixir_btn := shop.call("get_item_button", "elixir_of_ember") as Button
	var bp_btn := shop.call("get_blueprint_button") as Button
	_assert_eq(vial_btn.text, "Không đủ Cells", "crimson_vial shows 'Không đủ Cells' at 0 Cells", logs)
	_assert_eq(vial_btn.disabled, true, "crimson_vial button disabled at 0 Cells", logs)
	_assert_eq(elixir_btn.text, "TẦNG 2/3", "elixir_of_ember shows TẦNG 2/3 in Biome 1", logs)
	_assert_eq(bp_btn.text, "Không đủ Cells", "Blueprint button shows 'Không đủ Cells' at 0 Cells", logs)

	# Give 25 run_cells -> buy crimson_vial (20 Cells)
	rm.add_run_cells(25)
	shop.call("refresh_ui")
	_assert_eq(vial_btn.text, "MUA", "crimson_vial shows 'MUA' at 25 Cells", logs)
	_assert_eq(vial_btn.disabled, false, "crimson_vial enabled at 25 Cells", logs)

	var buy_res: Dictionary = shop.call("buy_item", "crimson_vial")
	_assert_eq(buy_res.get("ok", false), true, "buy_item('crimson_vial') succeeds", logs)
	_assert_eq(rm.run_cells, 5, "run_cells reduced 25 -> 5", logs)
	_assert_eq(rm.player_hp, 90, "crimson_vial healed 50 -> 90 HP", logs)
	_assert_eq(vial_btn.text, "ĐÃ MUA", "crimson_vial updates to 'ĐÃ MUA'", logs)
	_assert_eq(vial_btn.disabled, true, "crimson_vial disabled after purchase", logs)

	# Blueprint partial + full unlock (60 Cells)
	rm.add_run_cells(25) # total 30 run_cells
	shop.call("refresh_ui")
	var c1: Dictionary = shop.call("contribute_blueprint_step")
	_assert_eq(c1.get("ok", false), true, "Partial blueprint contribution 30/60 succeeds", logs)
	_assert_eq(sm.call("has_blueprint", "hellfire_greatsword"), false, "Not unlocked at 30/60", logs)

	sm.call("add_cells", 30)
	shop.call("refresh_ui")
	var c2: Dictionary = shop.call("contribute_blueprint_step")
	_assert_eq(c2.get("ok", false), true, "Completing blueprint contribution succeeds", logs)
	_assert_eq(sm.call("has_blueprint", "hellfire_greatsword"), true, "Blueprint hellfire_greatsword unlocked at 60/60", logs)
	_assert_eq(bp_btn.text, "ĐÃ MUA", "Blueprint button shows 'ĐÃ MUA' after unlock", logs)

	shop.call("close_shop")
	_assert_eq(shop.visible, false, "close_shop() hides ShopOverlay", logs)
	_assert_eq(paused, false, "close_shop() unpauses gameplay", logs)

	shop.queue_free()
	rm.queue_free()
	sm.free()
	await process_frame
	logs.append("[PASS] ShopOverlay (5 items, Cells states MUA/ĐÃ MUA/Không đủ Cells, Blueprint #1)")


func _test_mutation_overlay(logs: Array[String]) -> void:
	var sm := _make_test_save_manager()
	var rm := _RunManager.new()
	rm.set_save_manager(sm)
	root.add_child(rm)
	rm.start_run(303)

	var packed := load("res://scenes/ui/MutationOverlay.tscn") as PackedScene
	_assert_true(packed != null, "MutationOverlay.tscn loads", logs)
	var mut_ui := packed.instantiate()
	root.add_child(mut_ui)
	mut_ui.call("set_run_manager", rm)
	mut_ui.call("set_save_manager", sm)
	await process_frame

	var cards_row := mut_ui.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/CardsRow") as HBoxContainer
	_assert_eq(cards_row.get_child_count(), 3, "MutationOverlay displays 3 Mutation cards", logs)

	var expected_icons := {
		"ember_heart": "res://art/icon_mut_flame.png",
		"blood_ignite": "res://art/icon_mut_blood.png",
		"shadow_step": "res://art/icon_mut_ash.png",
	}
	for mut_id in expected_icons.keys():
		var card := mut_ui.call("get_mutation_card", mut_id) as Control
		_assert_true(card != null, "Mutation card exists for %s" % mut_id, logs)
		var icon := card.find_child("Icon", true, false) as TextureRect
		_assert_true(icon != null and icon.texture != null and icon.texture.resource_path == expected_icons[mut_id], "Mutation %s uses %s" % [mut_id, expected_icons[mut_id]], logs)

	mut_ui.call("open_overlay")
	_assert_eq(paused, true, "MutationOverlay pauses gameplay while open", logs)

	var ember_btn := mut_ui.call("get_mutation_button", "ember_heart") as Button
	_assert_eq(ember_btn.text, "Không đủ Cells", "Locked ember_heart shows 'Không đủ Cells' at 0 Cells", logs)

	# Give 120 Cells -> unlock all 3 (35 + 40 + 45 = 120) and equip all 3 (max 3 slots)
	rm.add_run_cells(120)
	mut_ui.call("refresh_ui")
	_assert_eq(ember_btn.text, "MỞ KHÓA (35 C)", "ember_heart shows unlock price with sufficient Cells", logs)

	var u1: Dictionary = mut_ui.call("activate_or_unlock_mutation", "ember_heart")
	_assert_eq(u1.get("action", ""), "unlocked", "ember_heart unlocked via Cells", logs)
	_assert_eq(ember_btn.text, "CHỌN", "Unlocked ember_heart button changes to 'CHỌN'", logs)

	var e1: Dictionary = mut_ui.call("activate_or_unlock_mutation", "ember_heart")
	_assert_eq(e1.get("action", ""), "equipped", "ember_heart equipped into run", logs)
	_assert_eq(ember_btn.text, "ĐÃ CHỌN", "Equipped ember_heart button changes to 'ĐÃ CHỌN'", logs)

	mut_ui.call("activate_or_unlock_mutation", "blood_ignite")
	mut_ui.call("activate_or_unlock_mutation", "blood_ignite")
	mut_ui.call("activate_or_unlock_mutation", "shadow_step")
	mut_ui.call("activate_or_unlock_mutation", "shadow_step")
	_assert_eq(rm.active_mutations.size(), 3, "All 3 Mutations equipped into active_mutations (max 3 slots)", logs)

	mut_ui.call("close_overlay")
	_assert_eq(paused, false, "MutationOverlay unpauses gameplay on close", logs)

	mut_ui.queue_free()
	rm.queue_free()
	sm.free()
	await process_frame
	logs.append("[PASS] MutationOverlay (3 mutations, icons, Cells unlock & equip 3 slots)")


func _test_hud_gd2_and_biome_transition(logs: Array[String]) -> void:
	var sm := _make_test_save_manager()
	var rm := _RunManager.new()
	rm.set_save_manager(sm)
	root.add_child(rm)
	rm.start_run(404)

	var hud_packed := load("res://scenes/ui/HUD.tscn") as PackedScene
	var hud := hud_packed.instantiate()
	root.add_child(hud)
	hud.call("set_run_manager", rm)
	hud.call("set_save_manager", sm)
	await process_frame

	# 1. Top-Right Cells & Biome/Room
	var biome_room_lbl := hud.get_node("RootControl/TopRightMargin/TopRightVBox/BiomeRoomLabel") as Label
	var cells_lbl := hud.get_node("RootControl/TopRightMargin/TopRightVBox/CellsRow/CellsLabel") as Label
	var active_muts_row := hud.get_node("RootControl/TopLeftMargin/TopLeftVBox/ActiveMutationsRow") as HBoxContainer

	_assert_eq(cells_lbl.text, "0 Cells", "HUD initial CellsLabel == 0 Cells", logs)
	rm.add_run_cells(35)
	_assert_eq(cells_lbl.text, "35 Cells", "HUD CellsLabel updates on add_run_cells", logs)
	_assert_true(biome_room_lbl.text.contains("TẦNG 1"), "HUD BiomeRoomLabel starts at TẦNG 1", logs)
	hud.call("set_room_info", "Phòng 3")
	_assert_true(biome_room_lbl.text.contains("Phòng 3"), "HUD set_room_info updates BiomeRoomLabel", logs)

	# 2. Active Mutations icons on HUD
	_assert_eq(active_muts_row.visible, false, "ActiveMutationsRow hidden when 0 mutations", logs)
	sm.call("unlock_mutation", "ember_heart")
	sm.call("unlock_mutation", "shadow_step")
	rm.equip_mutation("ember_heart")
	rm.equip_mutation("shadow_step")
	_assert_eq(active_muts_row.visible, true, "ActiveMutationsRow visible when mutations active", logs)
	_assert_eq(active_muts_row.get_child_count(), 2, "ActiveMutationsRow displays 2 mutation icons", logs)

	# 3. Boss Health Bar (Malakor, 65% & 30% markers, phase quotes)
	var boss_box := hud.get_node("RootControl/BossBarBox") as VBoxContainer
	var boss_name_lbl := hud.get_node("RootControl/BossBarBox/BossHeaderRow/BossNameLabel") as Label
	var boss_phase_lbl := hud.get_node("RootControl/BossBarBox/BossHeaderRow/BossPhaseLabel") as Label
	var boss_quote_lbl := hud.get_node("RootControl/BossBarBox/BossQuoteLabel") as Label
	var boss_fill := hud.get_node("RootControl/BossBarBox/BossBarFrame/BossBarFill") as ColorRect
	var mark65 := hud.get_node("RootControl/BossBarBox/BossBarFrame/PhaseMark65") as ColorRect
	var mark30 := hud.get_node("RootControl/BossBarBox/BossBarFrame/PhaseMark30") as ColorRect

	_assert_eq(boss_box.visible, false, "BossBarBox initially hidden", logs)
	var elite_status_lbl := hud.get_node("RootControl/TopLeftMargin/TopLeftVBox/EliteStatusRow/EliteStatusLabel") as Label
	hud.call("set_boss_engaged", true, "ĐẠI CAI NGỤC MALAKOR", 650, 650, 1)
	_assert_eq(boss_box.visible, true, "BossBarBox visible when boss engaged", logs)
	_assert_eq(boss_name_lbl.text, "ĐẠI CAI NGỤC MALAKOR", "BossBarBox shows ĐẠI CAI NGỤC MALAKOR", logs)
	_assert_eq(boss_phase_lbl.text, "PHA I", "BossBarBox starts at PHA I", logs)
	_assert_eq(boss_quote_lbl.text, "Ánh lửa nhỏ nhoi... cũng dám bước vào ngục giam của ta sao?", "BossBarBox Phase 1 quote matches COPY-GD2.md", logs)
	_assert_eq(elite_status_lbl.text, "Đại Cai Ngục Malakor: Đấu trường", "TopLeft EliteStatusLabel shows Đại Cai Ngục Malakor during boss fight", logs)
	_assert_true(mark65.offset_left > mark30.offset_left and mark30.offset_left > 1.0, "BossBarFrame has 65% & 30% phase markers", logs)

	hud.call("update_boss_hp", 400, 650) # 61.5% <= 65% -> Pha II
	_assert_eq(boss_phase_lbl.text, "PHA II", "BossBarBox transitions to PHA II at <= 65% HP", logs)
	_assert_eq(boss_quote_lbl.text, "Xiềng xích đã nứt — hãy nếm lửa tro của kẻ bất tử!", "BossBarBox Phase 2 quote matches COPY-GD2.md", logs)
	_assert_true(boss_fill.size.x < 228.0, "BossBarFill shrinks on damage", logs)

	hud.call("update_boss_hp", 150, 650) # 23% < 30% -> Pha III
	_assert_eq(boss_phase_lbl.text, "PHA III", "BossBarBox transitions to PHA III at < 30% HP", logs)
	_assert_eq(boss_quote_lbl.text, "Ngọn đuốc chưa tắt... thì tro tàn này sẽ nuốt chửng ngươi!", "BossBarBox Phase 3 quote matches COPY-GD2.md", logs)
	_assert_eq(elite_status_lbl.text, "Đại Cai Ngục Malakor: Cuồng Bạo!", "TopLeft EliteStatusLabel shows Cuồng Bạo! in Pha III", logs)

	# 4. weapon_prev (R key) before & after Blueprint #1 unlock
	var weapon_name_lbl := hud.get_node("RootControl/BottomLeftMargin/WeaponVBox/WeaponNameLabel") as Label
	var slot5_holder := hud.get_node("RootControl/WeaponSlot5Holder") as Control
	_assert_eq(hud.call("get_visible_weapon_slot_count"), 4, "HUD has 4 weapon slots before Blueprint #1 unlock", logs)
	_assert_eq(slot5_holder.visible, false, "WeaponSlot5Holder hidden before Blueprint #1 unlock", logs)

	var r_ev := InputEventKey.new()
	r_ev.physical_keycode = KEY_R
	r_ev.pressed = true
	rm._unhandled_input(r_ev)
	_assert_eq(rm.current_weapon_index, 3, "Pressing R (weapon_prev) wraps 0 -> 3", logs)
	_assert_eq(weapon_name_lbl.text, "Rìu Phán Xử", "HUD updates weapon label to Rìu Phán Xử on R", logs)

	rm._unhandled_input(r_ev)
	_assert_eq(rm.current_weapon_index, 2, "Pressing R again cycles 3 -> 2", logs)
	_assert_eq(weapon_name_lbl.text, "Song Đao Bóng Tối", "HUD updates weapon label to Song Đao Bóng Tối", logs)

	# Unlock Blueprint #1 -> 5th slot appears & R wraps 0 -> 4 (Đại Kiếm Lửa Ngục)
	sm.call("unlock_blueprint", "hellfire_greatsword")
	_assert_eq(hud.call("get_visible_weapon_slot_count"), 5, "HUD expands to 5 weapon slots after hellfire_greatsword unlock", logs)
	_assert_eq(slot5_holder.visible, true, "WeaponSlot5Holder visible after hellfire_greatsword unlock", logs)
	rm.select_weapon(0)
	rm._unhandled_input(r_ev)
	_assert_eq(rm.current_weapon_index, 4, "Pressing R from slot 0 wraps to slot 4 when Blueprint #1 unlocked", logs)
	_assert_eq(weapon_name_lbl.text, "Đại Kiếm Lửa Ngục", "HUD shows Đại Kiếm Lửa Ngục at slot 4", logs)

	# 5. Public HUD overlay methods (incl. ShopAltar / MutationAltar aliases)
	hud.call("open_shop_overlay")
	_assert_eq(hud.get_node("RootControl/ShopOverlay").visible, true, "HUD.open_shop_overlay() opens ShopOverlay", logs)
	hud.call("close_shop_overlay")
	_assert_eq(hud.get_node("RootControl/ShopOverlay").visible, false, "HUD.close_shop_overlay() closes ShopOverlay", logs)

	hud.call("open_shop", null)
	_assert_eq(hud.get_node("RootControl/ShopOverlay").visible, true, "HUD.open_shop(altar) opens ShopOverlay", logs)
	hud.call("close_shop")
	_assert_eq(hud.get_node("RootControl/ShopOverlay").visible, false, "HUD.close_shop() closes ShopOverlay", logs)

	hud.call("open_mutation_overlay")
	_assert_eq(hud.get_node("RootControl/MutationOverlay").visible, true, "HUD.open_mutation_overlay() opens MutationOverlay", logs)
	hud.call("close_mutation_overlay")
	_assert_eq(hud.get_node("RootControl/MutationOverlay").visible, false, "HUD.close_mutation_overlay() closes MutationOverlay", logs)

	hud.call("open_mutations", null)
	_assert_eq(hud.get_node("RootControl/MutationOverlay").visible, true, "HUD.open_mutations(altar) opens MutationOverlay", logs)
	hud.call("close_mutations")
	_assert_eq(hud.get_node("RootControl/MutationOverlay").visible, false, "HUD.close_mutations() closes MutationOverlay", logs)

	# 6. Defeat Malakor & advance Biome 1 -> Biome 2 triggers BiomeTransition ("HẦM MỘ TRO TÀN")
	rm.register_enemy_killed("malakor", true)
	_assert_eq(boss_box.visible, false, "BossBarBox hides when Malakor defeated", logs)
	_assert_eq(elite_status_lbl.text, "Đại Cai Ngục Malakor: Đã hạ gục", "TopLeft EliteStatusLabel shows Đại Cai Ngục Malakor: Đã hạ gục", logs)
	_assert_eq(rm.reach_exit_gate("NEXT_BIOME"), true, "Advance Biome 1 -> Biome 2 succeeds", logs)

	var trans := hud.get_node("RootControl/BiomeTransition") as Control
	var trans_title := trans.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/TitleLabel") as Label
	_assert_eq(trans.visible, true, "BiomeTransition visible on Biome 1 -> Biome 2", logs)
	_assert_eq(trans_title.text, "HẦM MỘ TRO TÀN", "BiomeTransition title == HẦM MỘ TRO TÀN", logs)
	_assert_true(biome_room_lbl.text.contains("TẦNG 2"), "HUD BiomeRoomLabel updates to TẦNG 2", logs)

	# 7. Biome 2 Elite bar name ("THẨM PHÁN TRO TÀN")
	hud.call("set_elite_engaged", true, 200, 320, "THẨM PHÁN TRO TÀN")
	var elite_box := hud.get_node("RootControl/EliteBarBox") as VBoxContainer
	var elite_name_lbl := hud.get_node("RootControl/EliteBarBox/EliteNameLabel") as Label
	_assert_eq(elite_box.visible, true, "EliteBarBox visible for Biome 2 Elite", logs)
	_assert_eq(elite_name_lbl.text, "THẨM PHÁN TRO TÀN", "EliteNameLabel shows THẨM PHÁN TRO TÀN", logs)
	_assert_true(elite_status_lbl.text.contains("Thẩm Phán Tro Tàn"), "EliteStatusLabel shows Thẩm Phán Tro Tàn in Biome 2", logs)

	trans.call("dismiss")
	_assert_eq(trans.visible, false, "BiomeTransition.dismiss() hides panel cleanly", logs)

	hud.queue_free()
	rm.queue_free()
	sm.free()
	await process_frame

	# 8. Mounting procedural Biome1.tscn shows Malakor (not Cai Ngục Vô Diện), and Biome2.tscn auto-triggers BiomeTransition
	var rm_global := root.get_node_or_null("RunManager")
	if rm_global != null:
		rm_global.call("start_run", 505)
		var b1_packed := load("res://scenes/Biome1.tscn") as PackedScene
		_assert_true(b1_packed != null, "Procedural Biome1.tscn loads", logs)
		var b1 := b1_packed.instantiate()
		root.add_child(b1)
		await process_frame
		var b1_elite_status := b1.get_node("HUD/RootControl/TopLeftMargin/TopLeftVBox/EliteStatusRow/EliteStatusLabel") as Label
		_assert_eq(b1_elite_status.text, "Đại Cai Ngục Malakor: Chờ trong ngục", "Procedural Biome1 HUD shows Đại Cai Ngục Malakor: Chờ trong ngục", logs)
		b1.queue_free()
		await process_frame

		rm_global.call("register_enemy_killed", "malakor", true)
		rm_global.call("reach_exit_gate", "NEXT_BIOME")
		var b2_packed := load("res://scenes/Biome2.tscn") as PackedScene
		_assert_true(b2_packed != null, "Biome2.tscn loads", logs)
		var b2 := b2_packed.instantiate()
		root.add_child(b2)
		await process_frame
		var b2_hud := b2.get_node("HUD")
		var b2_trans := b2_hud.get_node("RootControl/BiomeTransition") as Control
		var b2_trans_title := b2_trans.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/TitleLabel") as Label
		var b2_elite_status := b2_hud.get_node("RootControl/TopLeftMargin/TopLeftVBox/EliteStatusRow/EliteStatusLabel") as Label
		_assert_eq(b2_trans.visible, true, "Biome2 HUD mount auto-plays BiomeTransition", logs)
		_assert_eq(b2_trans_title.text, "HẦM MỘ TRO TÀN", "Biome2 HUD BiomeTransition title == HẦM MỘ TRO TÀN", logs)
		_assert_true(b2_elite_status.text.contains("Thẩm Phán Tro Tàn"), "Biome2 HUD EliteStatusLabel defaults to Thẩm Phán Tro Tàn", logs)
		b2.queue_free()
		rm_global.call("reset_run", false)
		await process_frame

	logs.append("[PASS] HUD GĐ2 (BossBar 65%/30%, Cells, Biome/Room, Mutations, R weapon_prev, Slot 5, BiomeTransition)")


func _test_overlay_guards_focus_and_altar_prompts(logs: Array[String]) -> void:
	var sm := _make_test_save_manager()
	var rm := _RunManager.new()
	rm.set_save_manager(sm)
	root.add_child(rm)
	rm.start_run(606)
	rm.add_run_cells(100)

	var hud_packed := load("res://scenes/ui/HUD.tscn") as PackedScene
	var hud := hud_packed.instantiate()
	root.add_child(hud)
	hud.call("set_run_manager", rm)
	hud.call("set_save_manager", sm)
	await process_frame

	var shop := hud.get_node("RootControl/ShopOverlay") as Control
	var mut_ui := hud.get_node("RootControl/MutationOverlay") as Control
	var pause_menu := hud.get_node("RootControl/PauseMenu") as Control
	var settings_menu := hud.get_node("RootControl/SettingsMenu") as Control

	# 1. ShopOverlay open -> blocks MutationOverlay & PauseMenu; buy & close restores unpaused + releases focus
	hud.call("open_shop", null)
	await process_frame
	_assert_eq(shop.visible, true, "Guard test: ShopOverlay opens cleanly", logs)
	_assert_eq(paused, true, "Guard test: ShopOverlay sets SceneTree.paused = true", logs)
	_assert_eq(rm.is_paused, true, "Guard test: ShopOverlay sets RunManager.is_paused = true", logs)

	hud.call("open_mutations", null)
	_assert_eq(mut_ui.visible, false, "Guard test: MutationOverlay cannot open over ShopOverlay", logs)
	hud.call("open_pause_menu")
	_assert_eq(pause_menu.visible, false, "Guard test: PauseMenu cannot open over ShopOverlay", logs)

	var buy_res: Dictionary = shop.call("buy_item", "crimson_vial")
	_assert_eq(buy_res.get("ok", false), true, "Guard test: buying in ShopOverlay succeeds", logs)
	var focus_before_close := root.gui_get_focus_owner()
	_assert_true(focus_before_close != null and shop.is_ancestor_of(focus_before_close), "Guard test: ShopOverlay holds focus while open", logs)

	hud.call("close_shop")
	_assert_eq(shop.visible, false, "Guard test: ShopOverlay closes", logs)
	_assert_eq(paused, false, "Guard test: SceneTree.paused == false after ShopOverlay close", logs)
	_assert_eq(rm.is_paused, false, "Guard test: RunManager.is_paused == false after ShopOverlay close", logs)
	var focus_after_shop := root.gui_get_focus_owner()
	_assert_true(focus_after_shop == null or not shop.is_ancestor_of(focus_after_shop), "Guard test: ShopOverlay releases focus on close", logs)

	# 2. MutationOverlay open -> blocks ShopOverlay & PauseMenu; equip & close restores unpaused + releases focus
	hud.call("open_mutations", null)
	await process_frame
	_assert_eq(mut_ui.visible, true, "Guard test: MutationOverlay opens cleanly", logs)
	_assert_eq(paused, true, "Guard test: MutationOverlay sets SceneTree.paused = true", logs)

	hud.call("open_shop", null)
	_assert_eq(shop.visible, false, "Guard test: ShopOverlay cannot open over MutationOverlay", logs)
	hud.call("open_pause_menu")
	_assert_eq(pause_menu.visible, false, "Guard test: PauseMenu cannot open over MutationOverlay", logs)

	var mut_u: Dictionary = mut_ui.call("activate_or_unlock_mutation", "ember_heart")
	_assert_eq(mut_u.get("ok", false), true, "Guard test: unlocking mutation succeeds", logs)
	var mut_e: Dictionary = mut_ui.call("activate_or_unlock_mutation", "ember_heart")
	_assert_eq(mut_e.get("ok", false), true, "Guard test: equipping mutation succeeds", logs)

	var esc_ev := InputEventKey.new()
	esc_ev.physical_keycode = KEY_ESCAPE
	esc_ev.pressed = true
	hud._unhandled_input(esc_ev)
	_assert_eq(mut_ui.visible, false, "Guard test: Esc closes MutationOverlay", logs)
	_assert_eq(paused, false, "Guard test: SceneTree.paused == false after MutationOverlay close", logs)
	_assert_eq(rm.is_paused, false, "Guard test: RunManager.is_paused == false after MutationOverlay close", logs)
	var focus_after_mut := root.gui_get_focus_owner()
	_assert_true(focus_after_mut == null or not mut_ui.is_ancestor_of(focus_after_mut), "Guard test: MutationOverlay releases focus on close", logs)

	# 3. PauseMenu / SettingsMenu open -> blocks ShopOverlay & MutationOverlay
	hud.call("open_pause_menu")
	_assert_eq(pause_menu.visible, true, "Guard test: PauseMenu opens when unpaused", logs)
	hud.call("open_shop", null)
	_assert_eq(shop.visible, false, "Guard test: ShopOverlay blocked while PauseMenu open", logs)
	hud.call("open_mutations", null)
	_assert_eq(mut_ui.visible, false, "Guard test: MutationOverlay blocked while PauseMenu open", logs)
	hud.call("close_pause_menu")
	_assert_eq(paused, false, "Guard test: PauseMenu close unpauses", logs)

	hud.call("open_settings_menu")
	_assert_eq(settings_menu.visible, true, "Guard test: SettingsMenu opens", logs)
	hud.call("open_shop", null)
	_assert_eq(shop.visible, false, "Guard test: ShopOverlay blocked while SettingsMenu open", logs)
	hud.call("open_mutations", null)
	_assert_eq(mut_ui.visible, false, "Guard test: MutationOverlay blocked while SettingsMenu open", logs)
	hud.call("close_settings_menu")

	# 4. ShopAltar & MutationAltar prompt_panel hides when RunManager.is_paused == true
	var rm_global := root.get_node_or_null("RunManager")
	if rm_global != null:
		rm_global.call("start_run", 707)
		var dummy_player := Node2D.new()
		dummy_player.add_to_group("player")
		dummy_player.position = Vector2(100, 100)
		root.add_child(dummy_player)

		var shop_altar := (load("res://scenes/props/ShopAltar.tscn") as PackedScene).instantiate() as Node2D
		shop_altar.position = Vector2(110, 100)
		root.add_child(shop_altar)

		var mut_altar := (load("res://scenes/props/MutationAltar.tscn") as PackedScene).instantiate() as Node2D
		mut_altar.position = Vector2(110, 100)
		root.add_child(mut_altar)
		await process_frame

		var shop_prompt := shop_altar.get_node("PromptPanel") as Control
		var mut_prompt := mut_altar.get_node("PromptPanel") as Control
		_assert_eq(shop_prompt.visible, true, "Altar test: ShopAltar prompt visible near player while unpaused", logs)
		_assert_eq(mut_prompt.visible, true, "Altar test: MutationAltar prompt visible near player while unpaused", logs)

		rm_global.call("set_paused", true)
		await process_frame
		_assert_eq(shop_prompt.visible, false, "Altar test: ShopAltar prompt hides when RunManager.is_paused == true", logs)
		_assert_eq(mut_prompt.visible, false, "Altar test: MutationAltar prompt hides when RunManager.is_paused == true", logs)

		rm_global.call("set_paused", false)
		await process_frame
		_assert_eq(shop_prompt.visible, true, "Altar test: ShopAltar prompt restores after unpause", logs)
		_assert_eq(mut_prompt.visible, true, "Altar test: MutationAltar prompt restores after unpause", logs)

		shop_altar.queue_free()
		mut_altar.queue_free()
		dummy_player.queue_free()
		rm_global.call("reset_run", false)
		await process_frame

	hud.queue_free()
	rm.queue_free()
	sm.free()
	await process_frame
	logs.append("[PASS] Overlay Guards, Focus Release & Altar Prompt Pause Hide")
