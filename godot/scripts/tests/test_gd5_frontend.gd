extends SceneTree

## Headless verification tests for GĐ5 Frontend scenes & scripts:
## - HUD GĐ5: Fervour bar, Prayer slot ([U] + ready highlight), Sword Heart badge,
##            Bile Flasks ([F] X/Y), 4 Rosary Bead slots, fixed 1-sword Kiếm Gác Ngục (no 4-weapon bar),
##            realtime updates via fervour_changed / prayer_changed / heart_changed / flasks_changed / beads_changed.
## - ShopOverlay GĐ5: 8 Sword Skills (T1/T2 lock flow), 3 Prayers (buy + swap), 3 Sword Hearts (buff + penalty),
##                    Bile Flasks & Sacred Oil — ZERO weapons.
## - MutationOverlay GĐ5: CHUỖI KINH CẦU NGUYỆN — 3 Rosary Bead choices, equip up to max 4 slots.

const _GameData := preload("res://scripts/run/game_data.gd")
const _RunManager := preload("res://scripts/run/run_manager.gd")
const _SaveManager := preload("res://scripts/save/save_manager.gd")

const TEST_SAVE_PATH := "user://test_gd5_frontend_save.json"

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var logs: Array[String] = []

	_cleanup_test_save()
	await _test_hud_gd5_elements_and_signals(logs)
	await _test_shop_overlay_gd5(logs)
	await _test_bead_altar_overlay_gd5(logs)
	_cleanup_test_save()
	paused = false

	for line in logs:
		print(line)

	if _failures.size() > 0:
		push_error("GD5 frontend tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD5 frontend tests PASSED: %d/%d assertions" % [_passed, _passed])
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


func _make_test_save_manager() -> Node:
	_cleanup_test_save()
	var sm := _SaveManager.new()
	sm.set_save_path(TEST_SAVE_PATH)
	sm.load_from_disk()
	return sm


func _test_hud_gd5_elements_and_signals(logs: Array[String]) -> void:
	var sm := _make_test_save_manager()
	var rm := _RunManager.new()
	rm.set_save_manager(sm)
	root.add_child(rm)
	rm.start_run(501)

	var hud_packed := load("res://scenes/ui/HUD.tscn") as PackedScene
	_assert_true(hud_packed != null, "HUD.tscn loads for GĐ5", logs)
	var hud := hud_packed.instantiate()
	root.add_child(hud)
	hud.call("set_run_manager", rm)
	hud.call("set_save_manager", sm)
	await process_frame

	# 1. Single fixed sword slot (Kiếm Gác Ngục, no 4-weapon switcher)
	var weapon_name := hud.get_node("RootControl/BottomLeftMargin/WeaponVBox/WeaponNameLabel") as Label
	var weapon_slots_row := hud.get_node("RootControl/BottomLeftMargin/WeaponVBox/WeaponSlotsRow") as HBoxContainer
	var slot5_holder := hud.get_node("RootControl/WeaponSlot5Holder") as Control
	_assert_eq(weapon_name.text, "Kiếm Gác Ngục", "HUD shows Kiếm Gác Ngục", logs)
	_assert_eq(weapon_slots_row.get_child_count(), 1, "HUD has exactly 1 sword slot (no 4-weapon bar)", logs)
	_assert_eq(hud.call("get_visible_weapon_slot_count"), 1, "get_visible_weapon_slot_count() == 1", logs)
	_assert_eq(slot5_holder.visible, false, "WeaponSlot5Holder hidden", logs)

	# 2. Layout safety: BannerAnchor & non-overlapping bottom corners
	var banner_anchor := hud.get_node("RootControl/BannerAnchor") as Control
	_assert_eq(banner_anchor.offset_top, 44.0, "BannerAnchor offset_top == 44.0", logs)
	_assert_eq(banner_anchor.offset_bottom, 96.0, "BannerAnchor offset_bottom == 96.0", logs)

	# 3. Fervour bar & fervour_changed signal
	var fervour_fill := hud.get_node("RootControl/TopLeftMargin/TopLeftVBox/FervourRow/FervourFrame/FervourFill") as ColorRect
	var fervour_lbl := hud.get_node("RootControl/TopLeftMargin/TopLeftVBox/FervourRow/FervourLabel") as Label
	_assert_eq(fervour_lbl.text, "0/100", "HUD Fervour starts at 0/100", logs)
	_assert_eq(fervour_fill.visible, false, "FervourFill hidden at 0", logs)

	rm.add_fervour(50.0)
	_assert_eq(fervour_lbl.text, "50/100", "HUD Fervour updates to 50/100 via fervour_changed", logs)
	_assert_eq(fervour_fill.visible, true, "FervourFill visible at 50/100", logs)
	_assert_true(fervour_fill.size.x > 40.0 and fervour_fill.size.x < 55.0, "FervourFill width scales to ~50%", logs)

	# 4. Prayer slot & prayer_changed + fervour_changed ready glow
	var prayer_key := hud.get_node("RootControl/BottomRightMargin/BottomRightVBox/PrayerPanel/PrayerRow/PrayerKeyLabel") as Label
	var prayer_name := hud.get_node("RootControl/BottomRightMargin/BottomRightVBox/PrayerPanel/PrayerRow/PrayerNameLabel") as Label
	_assert_eq(prayer_key.text, "[U]", "HUD Prayer key hint == [U]", logs)
	_assert_eq(prayer_name.text, "Trống", "HUD Prayer starts empty (Trống)", logs)
	_assert_eq(hud.call("is_prayer_ready_highlighted"), false, "Prayer not highlighted when empty", logs)

	rm.add_run_cells(200)
	var buy_p: Dictionary = rm.buy_prayer("prayer_light_pillar") # cost 50 fervour
	_assert_eq(buy_p.get("ok", false), true, "RunManager.buy_prayer succeeds", logs)
	_assert_eq(prayer_name.text, "Thánh Trụ", "HUD Prayer updates on prayer_changed", logs)
	_assert_eq(hud.call("is_prayer_ready_highlighted"), true, "HUD Prayer highlights ready when fervour (50) >= cost (50)", logs)

	rm.spend_fervour(30.0) # now 20 < 50
	_assert_eq(fervour_lbl.text, "20/100", "HUD Fervour updates to 20/100 after spend", logs)
	_assert_eq(hud.call("is_prayer_ready_highlighted"), false, "HUD Prayer dims when fervour < cost", logs)

	# 5. Sword Heart badge & heart_changed signal
	var heart_lbl := hud.get_node("RootControl/GearBadgesRow/HeartPanel/HeartLabel") as Label
	_assert_eq(heart_lbl.text, "TIM: Trống", "HUD Heart starts empty (TIM: Trống)", logs)
	rm.equip_heart("heart_hellfire")
	_assert_eq(heart_lbl.text, "TIM: Lửa Ngục", "HUD Heart updates to TIM: Lửa Ngục via heart_changed", logs)

	# 6. Bile Flasks counter & flasks_changed signal
	var flask_lbl := hud.get_node("RootControl/GearBadgesRow/FlaskPanel/FlaskLabel") as Label
	_assert_eq(flask_lbl.text, "[F] 2/2", "HUD Flasks starts at [F] 2/2", logs)
	rm.apply_damage(40)
	_assert_eq(rm.use_flask(), true, "RunManager.use_flask succeeds when damaged", logs)
	_assert_eq(flask_lbl.text, "[F] 1/2", "HUD Flasks updates to [F] 1/2 via flasks_changed", logs)
	rm.grant_bonus_max_flask()
	_assert_eq(flask_lbl.text, "[F] 2/3", "HUD Flasks updates to [F] 2/3 after max upgrade", logs)
	rm.refill_flasks()
	_assert_eq(flask_lbl.text, "[F] 3/3", "HUD Flasks updates to [F] 3/3 after refill", logs)

	# 7. 4 Rosary Bead slots & beads_changed signal
	var beads_row := hud.get_node("RootControl/BottomRightMargin/BottomRightVBox/BeadsRow/BeadsSlotsRow") as HBoxContainer
	_assert_eq(beads_row.get_child_count(), 4, "HUD has 4 Rosary Bead slots", logs)
	_assert_eq(hud.call("get_bead_slot_count"), 4, "get_bead_slot_count() == 4", logs)
	var b0_lbl := beads_row.get_child(0).get_node("GlyphLabel") as Label
	var b3_lbl := beads_row.get_child(3).get_node("GlyphLabel") as Label
	_assert_eq(b0_lbl.text, "·", "Bead slot 0 initially empty", logs)

	rm.equip_bead("bead_damage_up")
	rm.equip_bead("bead_max_hp")
	rm.equip_bead("bead_fervour_gain")
	rm.equip_bead("bead_exec_heal")
	_assert_eq(b0_lbl.text, "S", "Bead slot 0 shows glyph for bead_damage_up", logs)
	_assert_eq(b3_lbl.text, "H", "Bead slot 3 shows glyph for bead_exec_heal", logs)
	_assert_true((beads_row.get_child(0) as Control).tooltip_text.contains("Hạt Huyết Sắt"), "Bead slot 0 tooltip contains bead name", logs)

	hud.queue_free()
	rm.queue_free()
	sm.free()
	await process_frame
	logs.append("[PASS] HUD GĐ5 (Fervour, Prayer, Heart, Flasks, 4 Rosary Beads, 1 Sword, all signals)")


func _test_shop_overlay_gd5(logs: Array[String]) -> void:
	var sm := _make_test_save_manager()
	var rm := _RunManager.new()
	rm.set_save_manager(sm)
	root.add_child(rm)
	rm.start_run(502)
	rm.add_run_cells(600)

	var packed := load("res://scenes/ui/ShopOverlay.tscn") as PackedScene
	var shop := packed.instantiate()
	root.add_child(shop)
	shop.call("set_run_manager", rm)
	shop.call("set_save_manager", sm)
	await process_frame

	shop.call("open_shop")
	var item_ids: Array = shop.call("get_item_ids")
	_assert_eq(item_ids.size(), _GameData.get_all_shop_items().size(), "ShopOverlay lists all GĐ5 items", logs)

	# Verify ZERO weapons in shop
	for item_id in item_ids:
		var spec := _GameData.get_shop_item(str(item_id))
		_assert_true(str(spec.get("category", "")) != "weapon", "Shop item %s is not a weapon" % str(item_id), logs)

	# Verify Skills T1/T2 lock & buy flow
	var cs_t1_btn := shop.call("get_item_button", "skill_charged_slash_t1") as Button
	var cs_t2_btn := shop.call("get_item_button", "skill_charged_slash_t2") as Button
	_assert_eq(cs_t1_btn.text, "KHẮC ẤN", "T1 skill ready to buy at 600 Cells", logs)
	_assert_eq(cs_t1_btn.disabled, false, "T1 skill button enabled", logs)
	_assert_eq(cs_t2_btn.text, "CẦN T1", "T2 skill locked behind T1", logs)
	_assert_eq(cs_t2_btn.disabled, true, "T2 skill button disabled before T1", logs)

	var r_t1: Dictionary = shop.call("buy_item", "skill_charged_slash_t1")
	_assert_eq(r_t1.get("ok", false), true, "buy_item('skill_charged_slash_t1') succeeds", logs)
	_assert_eq(cs_t1_btn.text, "ĐÃ KHẮC ẤN", "T1 skill marked ĐÃ KHẮC ẤN", logs)
	_assert_eq(cs_t2_btn.text, "KHẮC ẤN", "T2 skill unlocks after T1 bought", logs)
	_assert_eq(cs_t2_btn.disabled, false, "T2 skill button enabled after T1 bought", logs)

	var r_t2: Dictionary = shop.call("buy_item", "skill_charged_slash_t2")
	_assert_eq(r_t2.get("ok", false), true, "buy_item('skill_charged_slash_t2') succeeds", logs)
	_assert_eq(rm.get_skill_tier("charged_slash"), 2, "RunManager skill tier == 2", logs)

	# Verify Prayers buy & swap
	var p1_btn := shop.call("get_item_button", "prayer_light_pillar") as Button
	var p2_btn := shop.call("get_item_button", "prayer_twin_lightning") as Button
	var r_p1: Dictionary = shop.call("buy_item", "prayer_light_pillar")
	_assert_eq(r_p1.get("ok", false), true, "buy_item('prayer_light_pillar') succeeds", logs)
	_assert_eq(p1_btn.text, "ĐANG KHẤN", "Bought prayer auto-equips as ĐANG KHẤN", logs)

	var r_p2: Dictionary = shop.call("buy_item", "prayer_twin_lightning")
	_assert_eq(r_p2.get("ok", false), true, "buy_item('prayer_twin_lightning') succeeds", logs)
	_assert_eq(p2_btn.text, "ĐANG KHẤN", "Second prayer becomes ĐANG KHẤN", logs)
	_assert_eq(p1_btn.text, "TRANG BỊ", "First owned prayer switches to TRANG BỊ button", logs)
	p1_btn.pressed.emit()
	_assert_eq(rm.equipped_prayer, "prayer_light_pillar", "Clicking TRANG BỊ re-equips owned prayer", logs)

	# Verify Sword Heart shows both buff & penalty and buys cleanly
	var h_row := shop.call("get_item_row", "heart_hellfire") as Control
	var h_btn := shop.call("get_item_button", "heart_hellfire") as Button
	var h_desc_ok := false
	for node in h_row.find_children("*", "Label", true, false):
		var lbl := node as Label
		if lbl.text.contains("+25%") and lbl.text.contains("-20%"):
			h_desc_ok = true
			break
	_assert_true(h_desc_ok, "heart_hellfire displays both buff (+25%) and penalty (-20%)", logs)
	var r_h: Dictionary = shop.call("buy_item", "heart_hellfire")
	_assert_eq(r_h.get("ok", false), true, "buy_item('heart_hellfire') succeeds", logs)
	_assert_eq(h_btn.text, "ĐANG RÈN", "heart_hellfire marked ĐANG RÈN after purchase", logs)

	# Verify Flask upgrade
	var r_f: Dictionary = shop.call("buy_item", "flask_upgrade")
	_assert_eq(r_f.get("ok", false), true, "buy_item('flask_upgrade') succeeds", logs)
	_assert_eq(rm.max_flasks, 3, "flask_upgrade increases max_flasks to 3", logs)

	# Verify category tab filtering
	shop.call("set_category_tab", "prayer")
	_assert_eq(shop.call("get_item_row", "prayer_light_pillar").visible, true, "Prayer tab shows prayers", logs)
	_assert_eq(shop.call("get_item_row", "skill_charged_slash_t1").visible, false, "Prayer tab hides skills", logs)
	shop.call("set_category_tab", "all")

	shop.call("close_shop")
	shop.queue_free()
	rm.queue_free()
	sm.free()
	await process_frame
	logs.append("[PASS] ShopOverlay GĐ5 (Skills T1/T2, Prayers, Hearts buff+penalty, Flasks, no weapons)")


func _test_bead_altar_overlay_gd5(logs: Array[String]) -> void:
	var sm := _make_test_save_manager()
	var rm := _RunManager.new()
	rm.set_save_manager(sm)
	root.add_child(rm)
	rm.start_run(503)

	var packed := load("res://scenes/ui/MutationOverlay.tscn") as PackedScene
	var altar_ui := packed.instantiate()
	root.add_child(altar_ui)
	altar_ui.call("set_run_manager", rm)
	altar_ui.call("set_save_manager", sm)
	await process_frame

	var title_lbl := altar_ui.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/HeaderRow/TitleLabel") as Label
	var slot_lbl := altar_ui.get_node("CenterContainer/CardPanel/MarginContainer/VBoxContainer/HeaderRow/SlotInfoLabel") as Label
	_assert_eq(title_lbl.text, "CHUỖI KINH CẦU NGUYỆN", "Bead altar title == CHUỖI KINH CẦU NGUYỆN", logs)

	altar_ui.call("open_overlay")
	_assert_eq(slot_lbl.text, "Chuỗi kinh: 0 / 4", "SlotInfoLabel starts at 0 / 4", logs)

	var choices1: Array = altar_ui.call("get_displayed_bead_ids")
	_assert_eq(choices1.size(), 3, "Bead altar shows 3 choices", logs)

	# Equip all 3 displayed beads
	for bid in choices1:
		var res: Dictionary = altar_ui.call("select_bead", str(bid))
		_assert_eq(res.get("ok", false), true, "Equipping bead %s succeeds" % str(bid), logs)
	_assert_eq(rm.equipped_beads.size(), 3, "3 beads equipped", logs)
	_assert_eq(slot_lbl.text, "Chuỗi kinh: 3 / 4", "SlotInfoLabel updates to 3 / 4", logs)

	# Re-open altar to roll fresh choices & fill 4th slot, then verify 5th is blocked
	altar_ui.call("close_overlay")
	altar_ui.call("open_overlay")
	var choices2: Array = altar_ui.call("get_displayed_bead_ids")
	_assert_eq(choices2.size(), 3, "Second open rolls 3 remaining bead choices", logs)

	var res4: Dictionary = altar_ui.call("select_bead", str(choices2[0]))
	_assert_eq(res4.get("ok", false), true, "4th bead equips cleanly", logs)
	_assert_eq(rm.equipped_beads.size(), 4, "RunManager caps at 4 equipped beads", logs)
	_assert_eq(slot_lbl.text, "Chuỗi kinh: 4 / 4", "SlotInfoLabel shows 4 / 4", logs)

	var second_btn := altar_ui.call("get_bead_button", str(choices2[1])) as Button
	_assert_eq(second_btn.text, "CHUỖI ĐÃ ĐẦY", "Remaining bead button shows CHUỖI ĐÃ ĐẦY at 4/4", logs)
	_assert_eq(second_btn.disabled, true, "Remaining bead button disabled at 4/4", logs)

	var res5: Dictionary = altar_ui.call("select_bead", str(choices2[1]))
	_assert_eq(res5.get("ok", false), false, "5th bead rejected when 4/4 full", logs)

	altar_ui.call("close_overlay")
	altar_ui.queue_free()
	rm.queue_free()
	sm.free()
	await process_frame
	logs.append("[PASS] MutationOverlay GĐ5 (CHUỖI KINH CẦU NGUYỆN, 3 choices, max 4 slots)")
