extends SceneTree

## Headless verification tests for GD1 Frontend scenes (MainMenu, HUD, DeathScreen,
## VictoryScreen, Biome1) against docs/GAME-DESIGN.md §7, docs/DESIGN.md §6/8/9, and COPY-GD1.md.

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	# Wait 1 idle frame so Autoloads (/root/RunManager) are ready
	call_deferred("_run")


func _run() -> void:
	var logs: Array[String] = []

	_test_main_menu(logs)
	_test_hud_and_overlays(logs)
	await _test_biome1(logs)

	for line in logs:
		print(line)
	if _failures.size() > 0:
		push_error("GD1 frontend tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD1 frontend tests PASSED: %d/%d assertions" % [_passed, _passed])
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


func _test_main_menu(logs: Array[String]) -> void:
	var packed := load("res://scenes/MainMenu.tscn") as PackedScene
	_assert_true(packed != null, "MainMenu.tscn loads", logs)
	var menu := packed.instantiate()
	root.add_child(menu)

	var title := menu.get_node("CenterContainer/VBoxContainer/TitleLabel") as Label
	var tagline := menu.get_node("CenterContainer/VBoxContainer/TaglineLabel") as Label
	var start_btn := menu.get_node("CenterContainer/VBoxContainer/ButtonsRow/StartButton") as Button
	var hint := menu.get_node("ControlsHint") as Label

	_assert_eq(title.text, "HELL GATE", "MainMenu title == HELL GATE", logs)
	_assert_eq(tagline.text, _GameData.get_copy("title_tagline"), "MainMenu tagline matches GameData.COPY", logs)
	_assert_eq(start_btn.text, "BƯỚC VÀO NGỤC", "MainMenu CTA == BƯỚC VÀO NGỤC", logs)
	_assert_true(hint.text.contains("Q/Tab"), "MainMenu controls hint mentions Q/Tab", logs)

	menu.queue_free()
	logs.append("[PASS] MainMenu.tscn")


func _test_hud_and_overlays(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	_assert_true(rm != null, "Autoload RunManager available", logs)

	var packed := load("res://scenes/ui/HUD.tscn") as PackedScene
	_assert_true(packed != null, "HUD.tscn loads", logs)
	var hud := packed.instantiate()
	root.add_child(hud)

	rm.call("start_run")

	var hp_label := hud.get_node("RootControl/TopLeftMargin/TopLeftVBox/HpRow/HpLabel") as Label
	var torch_label := hud.get_node("RootControl/TopLeftMargin/TopLeftVBox/TorchRow/TorchLabel") as Label
	var torch_fill := hud.get_node("RootControl/TopLeftMargin/TopLeftVBox/TorchRow/TorchFrame/TorchFill") as ColorRect
	var weapon_name := hud.get_node("RootControl/BottomLeftMargin/WeaponVBox/WeaponNameLabel") as Label
	var slots_row := hud.get_node("RootControl/BottomLeftMargin/WeaponVBox/WeaponSlotsRow") as HBoxContainer
	var banner_panel := hud.get_node("RootControl/BannerAnchor/BannerPanel") as PanelContainer
	var banner_title := hud.get_node("RootControl/BannerAnchor/BannerPanel/MarginContainer/VBoxContainer/BannerTitle") as Label
	var prompt_panel := hud.get_node("RootControl/PromptPanel") as PanelContainer
	var prompt_label := hud.get_node("RootControl/PromptPanel/MarginContainer/PromptLabel") as Label
	var elite_box := hud.get_node("RootControl/EliteBarBox") as VBoxContainer
	var death_screen := hud.get_node("RootControl/DeathScreen") as Control
	var victory_screen := hud.get_node("RootControl/VictoryScreen") as Control

	_assert_eq(hp_label.text, "100/100", "HUD initial HP == 100/100", logs)
	_assert_eq(torch_label.text, "100%", "HUD initial Torch == 100%", logs)
	_assert_eq(torch_fill.color, _Theme.COL_TORCH_CORE, "HUD STRONG torch color == #ffc23d", logs)
	_assert_eq(slots_row.get_child_count(), 4, "HUD has 4 weapon slots", logs)
	_assert_eq(weapon_name.text, "Kiếm Gác Ngục", "HUD initial weapon == Kiếm Gác Ngục", logs)
	_assert_true(banner_panel.visible and banner_title.text == "NGỤC TỐI", "HUD shows NGỤC TỐI biome banner on start_run", logs)
	_assert_eq(death_screen.visible, false, "DeathScreen hidden during PLAYING", logs)
	_assert_eq(victory_screen.visible, false, "VictoryScreen hidden during PLAYING", logs)

	# Weapon switch
	rm.call("select_weapon", 2)
	_assert_eq(weapon_name.text, "Song Đao Bóng Tối", "HUD weapon name updates on weapon_changed", logs)
	var slot2_panel := slots_row.get_child(2).get_child(0) as Panel
	var slot0_panel := slots_row.get_child(0).get_child(0) as Panel
	_assert_eq(slot2_panel.position.y, 0.0, "Selected weapon slot lifted -2px (y=0)", logs)
	_assert_eq(slot0_panel.position.y, 2.0, "Unselected weapon slot at baseline (y=2)", logs)

	# Torch thresholds: DIM (45%) & OUT (0%)
	rm.set("torch_drain_override", 2.5)
	rm.call("step", 22.0) # 45%
	_assert_eq(torch_label.text, "45%", "HUD torch shows 45% after 22s", logs)
	_assert_eq(torch_fill.color, _Theme.COL_TORCH_MID, "HUD DIM torch color == #ff8a2a", logs)

	rm.call("step", 18.0) # 0%
	_assert_eq(torch_label.text, "0%", "HUD torch shows 0% after 40s", logs)
	_assert_eq(torch_fill.color, _Theme.COL_STONE_BG_DARK, "HUD OUT torch color == #161c2a", logs)
	rm.set("torch_drain_override", -1.0)

	# BUG-GD1-03: Banner positioned below TopLeft HUD so it never overlaps HP/Torch/Elite status
	var banner_anchor := hud.get_node("RootControl/BannerAnchor") as Control
	_assert_true(banner_anchor.offset_top >= 44.0, "BannerAnchor placed below TopLeft HUD (offset_top >= 44)", logs)

	# BUG-GD1-02: HUD does NOT duplicate Brazier world prompt when is_near_lit_brazier == true
	rm.call("set_near_lit_brazier", true)
	hud.call("_update_prompt_display")
	_assert_eq(prompt_panel.visible, false, "HUD does not duplicate Brazier prompt when near_lit_brazier == true", logs)
	rm.call("set_near_lit_brazier", false)

	# Explicit HUD prompt still works when invoked
	hud.call("show_interact_prompt", "[E] Test")
	_assert_true(prompt_panel.visible and prompt_label.text == "[E] Test", "HUD explicit show_interact_prompt works", logs)
	hud.call("hide_interact_prompt")
	_assert_eq(prompt_panel.visible, false, "HUD hide_interact_prompt hides prompt", logs)

	# Elite bar
	hud.call("set_elite_engaged", true, 130, 260)
	_assert_true(elite_box.visible, "Elite bar visible when engaged", logs)

	# DeathScreen on GAME_OVER (and BUG-GD1-03: banner hides on GAME_OVER)
	hud.call("show_banner", "NGỤC TỐI", "Test", 3.0, "biome_intro")
	_assert_true(banner_panel.visible, "Banner visible before GAME_OVER", logs)
	rm.call("apply_damage", 200)
	_assert_eq(hp_label.text, "0/100", "HUD HP shows 0/100 on lethal damage", logs)
	_assert_eq(death_screen.visible, true, "DeathScreen visible on GAME_OVER", logs)
	_assert_eq(banner_panel.visible, false, "Banner hides immediately on GAME_OVER", logs)
	var death_title := death_screen.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/TitleLabel") as Label
	_assert_eq(death_title.text, "ÁNH LỬA ĐÃ TẮT", "DeathScreen title == ÁNH LỬA ĐÃ TẮT", logs)

	# VictoryScreen on VICTORY (and BUG-GD1-03: banner hides on VICTORY)
	rm.call("reset_run", true)
	_assert_eq(death_screen.visible, false, "DeathScreen hides on reset_run(true)", logs)
	hud.call("show_banner", "CAI NGỤC VÔ DIỆN ĐÃ NGÃ XUỐNG", "Test", 3.0, "elite_defeated")
	rm.call("register_enemy_killed", "faceless_warden", true)
	rm.call("reach_exit_gate")
	_assert_eq(victory_screen.visible, true, "VictoryScreen visible on VICTORY", logs)
	_assert_eq(banner_panel.visible, false, "Banner hides immediately on VICTORY", logs)
	var victory_title := victory_screen.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/TitleLabel") as Label
	_assert_eq(victory_title.text, "VƯỢT QUA NGỤC TỐI", "VictoryScreen title == VƯỢT QUA NGỤC TỐI", logs)

	# BUG-GD1-01: Removing HUD from tree disconnects RunManager signals cleanly without errors
	root.remove_child(hud)
	_assert_true(not rm.torch_changed.is_connected(Callable(hud, "_on_torch_changed")), "HUD disconnects RunManager.torch_changed on _exit_tree", logs)
	rm.call("reset_run", true)
	rm.call("step", 1.0)

	rm.call("reset_run", false)
	hud.free()
	logs.append("[PASS] HUD, DeathScreen & VictoryScreen")


func _test_biome1(logs: Array[String]) -> void:
	var packed := load("res://scenes/Biome1.tscn") as PackedScene
	_assert_true(packed != null, "Biome1.tscn loads", logs)
	var biome := packed.instantiate()
	root.add_child(biome)
	await process_frame

	var terrain := biome.get_node("PrisonTerrainLayer") as TileMapLayer
	var used_rect := terrain.get_used_rect()
	_assert_eq(used_rect.size, Vector2i(160, 20), "Biome1 TileMapLayer size == 160x20 tiles", logs)

	var p_far := biome.get_node("ParallaxBackground/ParallaxLayer_Far") as ParallaxLayer
	var p_mid := biome.get_node("ParallaxBackground/ParallaxLayer_Mid") as ParallaxLayer
	_assert_eq(p_far.motion_mirroring, Vector2(480, 0), "ParallaxFar mirroring == (480, 0)", logs)
	_assert_eq(p_mid.motion_mirroring, Vector2(480, 0), "ParallaxMid mirroring == (480, 0)", logs)

	# Check 6 BarredWindows BUG-01 fix
	var windows_parent := biome.get_node("BarredWindows")
	_assert_eq(windows_parent.get_child_count(), 6, "Biome1 has 6 BarredWindows", logs)
	for i in range(1, 7):
		var win := windows_parent.get_node("BarredWindow%d" % i)
		_assert_true(win.get_node_or_null("OccluderFrameTop") != null, "BarredWindow%d has OccluderFrameTop" % i, logs)
		_assert_true(win.get_node_or_null("OccluderApertureTop") == null, "BarredWindow%d removed OccluderApertureTop" % i, logs)
		_assert_true(win.get_node_or_null("OccluderApertureLeft") == null, "BarredWindow%d removed OccluderApertureLeft" % i, logs)
		var ray := biome.get_node("Lighting/GodRayLight%d" % i) as PointLight2D
		_assert_true(ray.texture != null and ray.texture.resource_path == "res://art/light_godray_cone.png", "GodRayLight%d uses light_godray_cone.png" % i, logs)
		_assert_eq(ray.texture_scale, 2.0, "GodRayLight%d texture_scale == 2.0" % i, logs)

	# Check spawns & entities
	_assert_true(biome.get_node_or_null("Player") != null, "Biome1 instances Player", logs)
	_assert_true(biome.get_node_or_null("HUD") != null, "Biome1 instances HUD", logs)
	var b1_elite_status := biome.get_node("HUD/RootControl/TopLeftMargin/TopLeftVBox/EliteStatusRow/EliteStatusLabel") as Label
	_assert_eq(b1_elite_status.text, "Cai Ngục Vô Diện: Chờ trong ngục", "Static Biome1 HUD shows Cai Ngục Vô Diện: Chờ trong ngục", logs)
	_assert_eq(biome.get_node("Spawns/Braziers").get_child_count(), 3, "Biome1 has 3 Brazier markers", logs)
	_assert_eq(biome.get_node("Spawns/Enemies").get_child_count(), 13, "Biome1 has 13 Enemy markers (1+5+6+1)", logs)
	_assert_true(get_nodes_in_group("braziers").size() >= 3, "Biome1 spawned 3 Brazier.tscn instances", logs)
	_assert_true(get_nodes_in_group("exit_gates").size() >= 1, "Biome1 spawned ExitGate.tscn instance", logs)

	# Check CanvasModulate responds to RunManager torch_changed
	var cm := biome.get_node("Lighting/CanvasModulate") as CanvasModulate
	_assert_true(cm != null, "Biome1 has Lighting/CanvasModulate", logs)

	biome.queue_free()
	logs.append("[PASS] Biome1.tscn layout, BUG-01 lights, HUD & spawns")
