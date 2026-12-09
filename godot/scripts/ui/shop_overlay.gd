extends Control

## GĐ5 Shop / Skill Shrine Overlay ("NGƯỜI BUÔN TRO TÀN") — displays Sword Skills
## (4 branches × T1/T2), 3 Prayers, 3 Sword Hearts (buff + penalty), Bile Flask upgrades/refills,
## and Sacred Oil from GameData.SHOP_ITEMS. NO weapons sold in GĐ5. Pauses gameplay while open.

signal closed
signal item_purchased(item_id: String, result: Dictionary)

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

const CELL_ORB_PATH := "res://art/cell_orb.png"

const TAB_DEFS: Array[Dictionary] = [
	{"id": "all", "label": "TẤT CẢ"},
	{"id": "skill", "label": "KỸ NĂNG"},
	{"id": "prayer", "label": "CẦU NGUYỆN"},
	{"id": "heart", "label": "TIM KIẾM"},
	{"id": "supply", "label": "HUYẾT & ĐUỐC"},
]

@onready var overlay: ColorRect = $Overlay
@onready var card_panel: PanelContainer = $CenterContainer/CardPanel
@onready var title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/HeaderRow/TitleLabel
@onready var cells_icon: TextureRect = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/HeaderRow/CellsBox/CellsIcon
@onready var cells_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/HeaderRow/CellsBox/CellsLabel
@onready var tabs_row: HBoxContainer = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/TabsRow
@onready var scroll_container: ScrollContainer = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/ScrollContainer
@onready var items_list: VBoxContainer = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/ScrollContainer/ItemsList
@onready var status_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/FooterRow/StatusLabel
@onready var close_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/FooterRow/CloseButton

var _run_manager_override: Node = null
var _save_manager_override: Node = null
var _active_tab: String = "all"
var _tab_buttons: Dictionary = {} # tab_id -> Button
var _item_rows: Dictionary = {} # item_id -> {row, category, name_lbl, desc_lbl, cost_lbl, button}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_styles_and_copy()
	_build_tabs()
	_build_item_rows()
	close_button.pressed.connect(close_shop)
	visibility_changed.connect(_on_visibility_changed)
	refresh_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if (InputMap.has_action("pause") and event.is_action_pressed("pause")) or event.is_action_pressed("ui_cancel"):
		close_shop()
		get_viewport().set_input_as_handled()


func set_run_manager(rm: Node) -> void:
	_run_manager_override = rm
	if is_inside_tree():
		refresh_ui()


func set_save_manager(sm: Node) -> void:
	_save_manager_override = sm
	if is_inside_tree():
		refresh_ui()


func _get_run_manager() -> Node:
	if is_instance_valid(_run_manager_override):
		return _run_manager_override
	if is_inside_tree():
		return get_node_or_null("/root/RunManager")
	return null


func _get_save_manager() -> Node:
	if is_instance_valid(_save_manager_override):
		return _save_manager_override
	if is_inside_tree():
		return get_node_or_null("/root/SaveManager")
	return null


func open_shop() -> void:
	if status_label != null:
		status_label.text = _GameData.get_copy(
			"shop_greeting_gd5",
			"Tinh chất đổi lấy kinh nguyện, tim kiếm và huyết lộ."
		)
		status_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
	set_category_tab("all")
	refresh_ui()
	visible = true
	var rm := _get_run_manager()
	if rm != null and rm.has_method("set_paused"):
		rm.call("set_paused", true)
	if is_inside_tree() and get_tree() != null:
		get_tree().paused = true
	if is_inside_tree():
		call_deferred("_focus_close_if_visible")


func close_shop() -> void:
	if not visible:
		return
	_release_owned_focus()
	visible = false
	var rm := _get_run_manager()
	if rm != null and rm.has_method("set_paused"):
		rm.call("set_paused", false)
	if is_inside_tree() and get_tree() != null:
		get_tree().paused = false
	closed.emit()


func _focus_close_if_visible() -> void:
	if visible and is_inside_tree() and close_button != null and close_button.is_visible_in_tree():
		close_button.grab_focus()


func _release_owned_focus() -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner != null and (focus_owner == self or is_ancestor_of(focus_owner)):
		focus_owner.release_focus()


func _build_tabs() -> void:
	for child in tabs_row.get_children():
		child.queue_free()
	_tab_buttons.clear()

	for tab in TAB_DEFS:
		var tab_id := str(tab["id"])
		var btn := Button.new()
		btn.name = "Tab_%s" % tab_id
		btn.text = str(tab["label"])
		btn.add_theme_font_size_override("font_size", 6)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var captured := tab_id
		btn.pressed.connect(func() -> void: set_category_tab(captured))
		tabs_row.add_child(btn)
		_tab_buttons[tab_id] = btn
	_refresh_tab_styles()


func set_category_tab(tab_id: String) -> void:
	_active_tab = tab_id
	_refresh_tab_styles()
	if scroll_container != null:
		scroll_container.scroll_vertical = 0
	for item_id in _item_rows.keys():
		var entry: Dictionary = _item_rows[item_id]
		var row_panel: Control = entry["row"]
		var cat := str(entry["category"])
		row_panel.visible = _matches_tab(cat, _active_tab)


func _matches_tab(category: String, tab_id: String) -> bool:
	if tab_id == "all":
		return true
	if tab_id == "supply":
		return category == "flask" or category == "torch"
	return category == tab_id


func _refresh_tab_styles() -> void:
	for tab_id in _tab_buttons.keys():
		var btn: Button = _tab_buttons[tab_id]
		if tab_id == _active_tab:
			_Theme.apply_primary_button(btn, 4, 2)
		else:
			_Theme.apply_secondary_button(btn, 4, 2)


func _build_item_rows() -> void:
	for child in items_list.get_children():
		child.queue_free()
	_item_rows.clear()

	for item in _GameData.get_all_shop_items():
		var item_id := str(item.get("id", ""))
		var category := str(item.get("category", ""))
		if category == "weapon":
			continue

		var row_panel := PanelContainer.new()
		row_panel.name = "ItemRow_%s" % item_id
		row_panel.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_STONE_RIM, 1, 5, 2)
		)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 5)
		row_panel.add_child(hbox)

		var text_vbox := VBoxContainer.new()
		text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_vbox.add_theme_constant_override("separation", 1)
		hbox.add_child(text_vbox)

		var name_lbl := Label.new()
		name_lbl.text = _format_item_title(item)
		name_lbl.add_theme_font_size_override("font_size", 7)
		name_lbl.add_theme_color_override("font_color", _get_category_title_color(category))
		name_lbl.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		name_lbl.add_theme_constant_override("outline_size", 1)
		text_vbox.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = _format_item_description(item)
		desc_lbl.add_theme_font_size_override("font_size", 6)
		desc_lbl.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_vbox.add_child(desc_lbl)

		var cost_lbl := Label.new()
		cost_lbl.text = "%d C" % int(item.get("cost", 0))
		cost_lbl.custom_minimum_size = Vector2(30, 0)
		cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cost_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cost_lbl.add_theme_font_size_override("font_size", 7)
		cost_lbl.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
		hbox.add_child(cost_lbl)

		var btn := Button.new()
		btn.name = "BuyButton"
		btn.custom_minimum_size = Vector2(70, 0)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.add_theme_font_size_override("font_size", 6)
		btn.text = "MUA"
		_Theme.apply_primary_button(btn, 4, 2)
		var captured_id := item_id
		btn.pressed.connect(func() -> void: _on_item_action_pressed(captured_id))
		hbox.add_child(btn)

		items_list.add_child(row_panel)
		_item_rows[item_id] = {
			"row": row_panel,
			"category": category,
			"name_lbl": name_lbl,
			"desc_lbl": desc_lbl,
			"cost_lbl": cost_lbl,
			"button": btn,
		}


func _format_item_title(item: Dictionary) -> String:
	var cat := str(item.get("category", ""))
	var base_name := str(item.get("name_vi", item.get("id", "")))
	if cat == "skill":
		var branch_id := str(item.get("skill_branch", ""))
		var tier := int(item.get("skill_tier", 1))
		var branch := _GameData.get_skill_branch(branch_id)
		var group_lbl := str(branch.get("group_label_vi", "KỸ NĂNG"))
		return "[%s · T%d] %s" % [group_lbl, tier, base_name]
	if cat == "prayer":
		return "[CẦU NGUYỆN] %s" % base_name
	if cat == "heart":
		return "[TIM KIẾM] %s" % base_name
	if cat == "flask":
		return "[HUYẾT LỘ] %s" % base_name
	if cat == "torch":
		return "[ĐUỐC] %s" % base_name
	return base_name


func _format_item_description(item: Dictionary) -> String:
	var desc := str(item.get("description_vi", ""))
	var cat := str(item.get("category", ""))
	if cat == "prayer":
		var f_cost := int(roundf(float(item.get("fervour_cost", 0.0))))
		return "%s (Tiêu hao: %d Nhiệt Huyết)" % [desc, f_cost]
	return desc


func _get_category_title_color(category: String) -> Color:
	match category:
		"skill":
			return _Theme.COL_TORCH_CORE
		"prayer":
			return _Theme.COL_FERVOUR_BRIGHT
		"heart":
			return _Theme.COL_BLOOD_BRIGHT
		"flask":
			return _Theme.COL_BLOOD_BRIGHT
		_:
			return _Theme.COL_SLASH_PEAK


func refresh_ui() -> void:
	if not is_inside_tree():
		return
	var rm := _get_run_manager()
	var sm := _get_save_manager()

	var run_cells := int(rm.get("run_cells")) if rm != null else 0
	var meta_cells := int(sm.call("get_cells")) if (sm != null and sm.has_method("get_cells")) else 0
	var current_biome := maxi(1, int(rm.get("current_biome"))) if rm != null else 1
	var shop_biome: Dictionary = rm.get("shop_purchases_biome") if (rm != null and rm.get("shop_purchases_biome") is Dictionary) else {}
	var shop_run: Dictionary = rm.get("shop_purchases") if (rm != null and rm.get("shop_purchases") is Dictionary) else {}
	var owned_prayers: Array = rm.get("owned_prayers") if (rm != null and rm.get("owned_prayers") is Array) else []
	var equipped_prayer := str(rm.get("equipped_prayer")) if rm != null else ""
	var equipped_heart := str(rm.get("equipped_heart")) if rm != null else ""
	var max_flasks := int(rm.get("max_flasks")) if rm != null else _GameData.BASE_MAX_FLASKS

	cells_label.text = "%d Cells (Kho: %d)" % [run_cells, meta_cells]

	for item in _GameData.get_all_shop_items():
		var item_id := str(item.get("id", ""))
		if not _item_rows.has(item_id):
			continue
		var entry: Dictionary = _item_rows[item_id]
		var btn: Button = entry["button"]
		var row_panel: PanelContainer = entry["row"]
		var cost_lbl: Label = entry["cost_lbl"]
		var category := str(item.get("category", ""))

		var cost := int(item.get("cost", 0))
		var allowed_biomes: Array = item.get("biomes", [1, 2, 3])
		var limit_shop := int(item.get("limit_per_shop", 1))
		var limit_run := int(item.get("limit_per_run", -1))
		var bought_shop := int(shop_biome.get(item_id, 0))
		var bought_run := int(shop_run.get(item_id, 0))
		var wrong_biome := not (current_biome in allowed_biomes)

		row_panel.visible = _matches_tab(category, _active_tab)

		if category == "skill":
			var branch := str(item.get("skill_branch", ""))
			var tier := int(item.get("skill_tier", 1))
			var has_this := rm != null and rm.has_method("has_skill") and bool(rm.call("has_skill", branch, tier))
			var missing_t1 := tier == 2 and (rm == null or not rm.has_method("has_skill") or not bool(rm.call("has_skill", branch, 1)))
			if has_this:
				_set_row_state(row_panel, btn, cost_lbl, _GameData.get_copy("skill_shrine_mastered", "ĐÃ KHẮC ẤN"), true, _Theme.COL_JADE_BRIGHT, _Theme.COL_STONE_VOID, _Theme.COL_JADE_DEEP, false)
			elif missing_t1:
				btn.tooltip_text = _GameData.get_copy("skill_shrine_need_t1", "Cần mở khóa Tầng 1 trước.")
				_set_row_state(row_panel, btn, cost_lbl, "CẦN T1", true, _Theme.COL_MIST_COLD, _Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, false)
			elif run_cells < cost:
				_set_row_state(row_panel, btn, cost_lbl, "Không đủ Cells", true, _Theme.COL_BLOOD_BRIGHT, _Theme.COL_STONE_BG_DARK, _Theme.COL_STONE_RIM, false)
			else:
				_set_row_state(row_panel, btn, cost_lbl, "KHẮC ẤN", false, _Theme.COL_JADE_BRIGHT, _Theme.COL_STONE_BG_DARK, _Theme.COL_TORCH_MID, true)
			continue

		if category == "prayer":
			var prayer_id := str(item.get("prayer_id", item_id))
			if equipped_prayer == prayer_id:
				_set_row_state(row_panel, btn, cost_lbl, _GameData.get_copy("prayer_equipped_label", "ĐANG KHẤN"), true, _Theme.COL_FERVOUR_BRIGHT, _Theme.COL_STONE_VOID, _Theme.COL_FERVOUR_MID, false)
			elif prayer_id in owned_prayers:
				_set_row_state(row_panel, btn, cost_lbl, "TRANG BỊ", false, _Theme.COL_FERVOUR_BRIGHT, _Theme.COL_STONE_BG_DARK, _Theme.COL_FERVOUR_BRIGHT, true)
			elif wrong_biome:
				_set_row_state(row_panel, btn, cost_lbl, "TẦNG " + _format_allowed_biomes(item), true, _Theme.COL_MIST_COLD, _Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, false)
			elif run_cells < cost:
				_set_row_state(row_panel, btn, cost_lbl, "Không đủ Cells", true, _Theme.COL_BLOOD_BRIGHT, _Theme.COL_STONE_BG_DARK, _Theme.COL_STONE_RIM, false)
			else:
				_set_row_state(row_panel, btn, cost_lbl, "MUA", false, _Theme.COL_JADE_BRIGHT, _Theme.COL_STONE_BG_DARK, _Theme.COL_FERVOUR_MID, true)
			continue

		if category == "heart":
			var heart_id := str(item.get("heart_id", item_id))
			var already_bought := limit_run > 0 and bought_run >= limit_run
			if equipped_heart == heart_id:
				_set_row_state(row_panel, btn, cost_lbl, "ĐANG RÈN", true, _Theme.COL_TORCH_CORE, _Theme.COL_STONE_VOID, _Theme.COL_TORCH_MID, false)
			elif already_bought:
				_set_row_state(row_panel, btn, cost_lbl, "TRANG BỊ", false, _Theme.COL_TORCH_CORE, _Theme.COL_STONE_BG_DARK, _Theme.COL_TORCH_MID, true)
			elif wrong_biome:
				_set_row_state(row_panel, btn, cost_lbl, "TẦNG " + _format_allowed_biomes(item), true, _Theme.COL_MIST_COLD, _Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, false)
			elif run_cells < cost:
				_set_row_state(row_panel, btn, cost_lbl, "Không đủ Cells", true, _Theme.COL_BLOOD_BRIGHT, _Theme.COL_STONE_BG_DARK, _Theme.COL_STONE_RIM, false)
			else:
				_set_row_state(row_panel, btn, cost_lbl, "MUA", false, _Theme.COL_JADE_BRIGHT, _Theme.COL_STONE_BG_DARK, _Theme.COL_BLOOD_MID, true)
			continue

		var is_sold_out := (limit_shop > 0 and bought_shop >= limit_shop) or (limit_run > 0 and bought_run >= limit_run)
		var max_flask_cap := item.has("bonus_max_flask") and max_flasks >= _GameData.HARD_MAX_FLASKS
		if is_sold_out:
			_set_row_state(row_panel, btn, cost_lbl, "ĐÃ MUA", true, _Theme.COL_MIST_COLD, _Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, false)
		elif max_flask_cap:
			_set_row_state(row_panel, btn, cost_lbl, "TỐI ĐA", true, _Theme.COL_MIST_COLD, _Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, false)
		elif wrong_biome:
			_set_row_state(row_panel, btn, cost_lbl, "TẦNG " + _format_allowed_biomes(item), true, _Theme.COL_MIST_COLD, _Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, false)
		elif run_cells < cost:
			_set_row_state(row_panel, btn, cost_lbl, "Không đủ Cells", true, _Theme.COL_BLOOD_BRIGHT, _Theme.COL_STONE_BG_DARK, _Theme.COL_STONE_RIM, false)
		else:
			_set_row_state(row_panel, btn, cost_lbl, "MUA", false, _Theme.COL_JADE_BRIGHT, _Theme.COL_STONE_BG_DARK, _Theme.COL_TORCH_MID, true)


func _set_row_state(
	row_panel: PanelContainer,
	btn: Button,
	cost_lbl: Label,
	btn_text: String,
	is_disabled: bool,
	cost_col: Color,
	bg_col: Color,
	border_col: Color,
	primary: bool
) -> void:
	btn.text = btn_text
	btn.disabled = is_disabled
	if primary:
		_Theme.apply_primary_button(btn, 4, 2)
	else:
		_Theme.apply_secondary_button(btn, 4, 2)
	cost_lbl.add_theme_color_override("font_color", cost_col)
	row_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(bg_col, border_col, 1, 5, 2)
	)


func _on_item_action_pressed(item_id: String) -> void:
	var rm := _get_run_manager()
	var item := _GameData.get_shop_item(item_id)
	var cat := str(item.get("category", ""))

	if rm != null and cat == "prayer":
		var prayer_id := str(item.get("prayer_id", item_id))
		var owned: Array = rm.get("owned_prayers") if rm.get("owned_prayers") is Array else []
		if prayer_id in owned and str(rm.get("equipped_prayer")) != prayer_id:
			if rm.has_method("equip_prayer") and bool(rm.call("equip_prayer", prayer_id)):
				_set_status("Đã khấn lời cầu nguyện: %s" % str(item.get("name_vi", "")), _Theme.COL_FERVOUR_BRIGHT)
				refresh_ui()
				return

	if rm != null and cat == "heart":
		var heart_id := str(item.get("heart_id", item_id))
		var shop_run: Dictionary = rm.get("shop_purchases") if rm.get("shop_purchases") is Dictionary else {}
		if int(shop_run.get(item_id, 0)) >= 1 and str(rm.get("equipped_heart")) != heart_id:
			if rm.has_method("equip_heart") and bool(rm.call("equip_heart", heart_id)):
				_set_status("Đã rèn Tim Kiếm: %s" % str(item.get("name_vi", "")), _Theme.COL_TORCH_CORE)
				refresh_ui()
				return

	buy_item(item_id)


func buy_item(item_id: String) -> Dictionary:
	var rm := _get_run_manager()
	if rm == null or not rm.has_method("buy_shop_item"):
		return {"ok": false, "reason": "no_run_manager"}

	var res: Dictionary = rm.call("buy_shop_item", item_id)
	var item := _GameData.get_shop_item(item_id)
	var cat := str(item.get("category", ""))
	if bool(res.get("ok", false)):
		if cat == "skill":
			_set_status(_GameData.get_copy("skill_shrine_unlocked", "Kiếm pháp mới đã khắc vào lưỡi kiếm."), _Theme.COL_TORCH_CORE)
		else:
			_set_status(_GameData.get_copy("shop_purchased", "Giao dịch hoàn tất."), _Theme.COL_JADE_BRIGHT)
		item_purchased.emit(item_id, res)
	else:
		var reason := str(res.get("reason", ""))
		if reason == "insufficient_cells":
			_set_status(_GameData.get_copy("shop_insufficient_cells", "Không đủ Cells."), _Theme.COL_BLOOD_BRIGHT)
		elif reason == "requires_tier_1":
			_set_status(_GameData.get_copy("skill_shrine_need_t1", "Cần mở khóa Tầng 1 trước."), _Theme.COL_TORCH_MID)
		elif reason == "wrong_biome":
			_set_status("Chỉ bán ở Tầng %s." % _format_allowed_biomes(item), _Theme.COL_TORCH_MID)
		else:
			_set_status("Không thể mua vật phẩm này.", _Theme.COL_TORCH_MID)
	refresh_ui()
	return res


func get_item_row(item_id: String) -> Control:
	if _item_rows.has(item_id):
		return _item_rows[item_id]["row"] as Control
	return null


func get_item_button(item_id: String) -> Button:
	if _item_rows.has(item_id):
		return _item_rows[item_id]["button"] as Button
	return null


func get_item_ids() -> Array[String]:
	var out: Array[String] = []
	for k in _item_rows.keys():
		out.append(str(k))
	return out


func _format_allowed_biomes(item: Dictionary) -> String:
	var allowed_biomes: Array = item.get("biomes", [1, 2, 3])
	return "/".join(allowed_biomes.map(func(b: Variant) -> String: return str(b)))


func _set_status(msg: String, col: Color) -> void:
	if status_label == null:
		return
	status_label.text = msg
	status_label.add_theme_color_override("font_color", col)


func _on_visibility_changed() -> void:
	if not is_inside_tree():
		return
	if visible:
		refresh_ui()
	else:
		_release_owned_focus()


func _apply_styles_and_copy() -> void:
	overlay.color = Color(_Theme.COL_BG_ABYSS, 0.82)
	card_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_TORCH_MID, 1, 8, 6)
	)

	title_label.text = _GameData.get_copy("shop_title", "NGƯỜI BUÔN TRO TÀN")
	title_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	title_label.add_theme_constant_override("outline_size", 1)

	cells_label.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
	cells_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	cells_label.add_theme_constant_override("outline_size", 1)

	var orb_tex := load(CELL_ORB_PATH) as Texture2D
	if orb_tex != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = orb_tex
		atlas.region = Rect2(0, 0, 16, 16)
		cells_icon.texture = atlas

	status_label.text = _GameData.get_copy(
		"shop_greeting_gd5",
		"Tinh chất đổi lấy kinh nguyện, tim kiếm và huyết lộ."
	)
	status_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)

	close_button.text = "RỜI ĐI"
	_Theme.apply_secondary_button(close_button, 10, 3)
