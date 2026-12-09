extends Control

## GD2 Shop Overlay ("NGƯỜI BUÔN TRO TÀN") — displays all 5 items from GameData.SHOP_ITEMS,
## Blueprint #1 ("Đại Kiếm Lửa Ngục", 60 Cells, partial/full contribution), and current Cells
## (RunManager.run_cells + SaveManager.get_cells()). Pauses gameplay while open.

signal closed
signal item_purchased(item_id: String, result: Dictionary)
signal blueprint_unlocked(blueprint_id: String)

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

const CELL_ORB_PATH := "res://art/cell_orb.png"
const GREATSWORD_ICON_PATH := "res://art/icon_greatsword.png"
const BLUEPRINT_ID := "hellfire_greatsword"

@onready var overlay: ColorRect = $Overlay
@onready var card_panel: PanelContainer = $CenterContainer/CardPanel
@onready var title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/HeaderRow/TitleLabel
@onready var cells_icon: TextureRect = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/HeaderRow/CellsBox/CellsIcon
@onready var cells_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/HeaderRow/CellsBox/CellsLabel
@onready var items_list: VBoxContainer = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/ItemsList
@onready var blueprint_panel: PanelContainer = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/BlueprintPanel
@onready var blueprint_icon: TextureRect = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/BlueprintPanel/MarginContainer/HBoxContainer/BlueprintIcon
@onready var blueprint_title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/BlueprintPanel/MarginContainer/HBoxContainer/TextVBox/BlueprintTitleLabel
@onready var blueprint_progress_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/BlueprintPanel/MarginContainer/HBoxContainer/TextVBox/BlueprintProgressLabel
@onready var blueprint_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/BlueprintPanel/MarginContainer/HBoxContainer/BlueprintButton
@onready var status_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/FooterRow/StatusLabel
@onready var close_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/FooterRow/CloseButton

var _run_manager_override: Node = null
var _save_manager_override: Node = null
var _item_rows: Dictionary = {} # item_id -> {row, name_lbl, desc_lbl, cost_lbl, button}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_styles_and_copy()
	_build_item_rows()
	blueprint_button.pressed.connect(contribute_blueprint_step)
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
		status_label.text = "Tinh chất đổi lấy thép và lửa."
		status_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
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


func _build_item_rows() -> void:
	for child in items_list.get_children():
		child.queue_free()
	_item_rows.clear()

	for item in _GameData.get_all_shop_items():
		var item_id := str(item.get("id", ""))
		var row_panel := PanelContainer.new()
		row_panel.name = "ItemRow_%s" % item_id
		row_panel.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_STONE_RIM, 1, 5, 2)
		)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		row_panel.add_child(hbox)

		var text_vbox := VBoxContainer.new()
		text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_vbox.add_theme_constant_override("separation", 0)
		hbox.add_child(text_vbox)

		var name_lbl := Label.new()
		name_lbl.text = str(item.get("name_vi", item_id))
		name_lbl.add_theme_font_size_override("font_size", 8)
		name_lbl.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)
		name_lbl.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		name_lbl.add_theme_constant_override("outline_size", 1)
		text_vbox.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(item.get("description_vi", ""))
		desc_lbl.add_theme_font_size_override("font_size", 6)
		desc_lbl.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
		desc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text_vbox.add_child(desc_lbl)

		var cost_lbl := Label.new()
		cost_lbl.text = "%d C" % int(item.get("cost", 0))
		cost_lbl.custom_minimum_size = Vector2(30, 0)
		cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cost_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cost_lbl.add_theme_font_size_override("font_size", 8)
		cost_lbl.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
		hbox.add_child(cost_lbl)

		var btn := Button.new()
		btn.name = "BuyButton"
		btn.custom_minimum_size = Vector2(72, 0)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.add_theme_font_size_override("font_size", 7)
		btn.text = "MUA"
		_Theme.apply_primary_button(btn, 5, 2)
		var captured_id := item_id
		btn.pressed.connect(func() -> void: buy_item(captured_id))
		hbox.add_child(btn)

		items_list.add_child(row_panel)
		_item_rows[item_id] = {
			"row": row_panel,
			"name_lbl": name_lbl,
			"desc_lbl": desc_lbl,
			"cost_lbl": cost_lbl,
			"button": btn,
		}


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

	cells_label.text = "%d Cells (Kho: %d)" % [run_cells, meta_cells]

	for item in _GameData.get_all_shop_items():
		var item_id := str(item.get("id", ""))
		if not _item_rows.has(item_id):
			continue
		var entry: Dictionary = _item_rows[item_id]
		var btn: Button = entry["button"]
		var row_panel: PanelContainer = entry["row"]
		var cost_lbl: Label = entry["cost_lbl"]

		var cost := int(item.get("cost", 0))
		var allowed_biomes: Array = item.get("biomes", [1, 2])
		var limit_shop := int(item.get("limit_per_shop", 1))
		var limit_run := int(item.get("limit_per_run", -1))
		var bought_shop := int(shop_biome.get(item_id, 0))
		var bought_run := int(shop_run.get(item_id, 0))

		var is_sold_out := (limit_shop > 0 and bought_shop >= limit_shop) or (limit_run > 0 and bought_run >= limit_run)
		var wrong_biome := not (current_biome in allowed_biomes)

		if is_sold_out:
			btn.text = "ĐÃ MUA"
			btn.disabled = true
			_Theme.apply_secondary_button(btn, 5, 2)
			cost_lbl.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)
			row_panel.add_theme_stylebox_override(
				"panel",
				_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, 1, 5, 2)
			)
		elif wrong_biome:
			btn.text = "TẦNG " + _format_allowed_biomes(item)
			btn.disabled = true
			_Theme.apply_secondary_button(btn, 5, 2)
			cost_lbl.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)
			row_panel.add_theme_stylebox_override(
				"panel",
				_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, 1, 5, 2)
			)
		elif run_cells < cost:
			btn.text = "Không đủ Cells"
			btn.disabled = true
			_Theme.apply_secondary_button(btn, 4, 2)
			cost_lbl.add_theme_color_override("font_color", _Theme.COL_BLOOD_BRIGHT)
			row_panel.add_theme_stylebox_override(
				"panel",
				_Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_STONE_RIM, 1, 5, 2)
			)
		else:
			btn.text = "MUA"
			btn.disabled = false
			_Theme.apply_primary_button(btn, 5, 2)
			cost_lbl.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
			row_panel.add_theme_stylebox_override(
				"panel",
				_Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_TORCH_MID, 1, 5, 2)
			)

	_refresh_blueprint_section(run_cells, meta_cells)


func _refresh_blueprint_section(run_cells: int, meta_cells: int) -> void:
	var bp := _GameData.get_blueprint(BLUEPRINT_ID)
	var total_cost := int(bp.get("unlock_cost", 60))
	var bp_name := str(bp.get("name_vi", "Đại Kiếm Lửa Ngục"))
	blueprint_title_label.text = "Bản vẽ: %s (%d Cells)" % [bp_name, total_cost]

	var sm := _get_save_manager()
	var unlocked := sm != null and sm.has_method("has_blueprint") and bool(sm.call("has_blueprint", BLUEPRINT_ID))
	var progress := int(sm.call("get_blueprint_contribution", BLUEPRINT_ID)) if (sm != null and sm.has_method("get_blueprint_contribution")) else 0

	if unlocked:
		blueprint_progress_label.text = "Đã mở khóa vĩnh viễn (Phím 5)."
		blueprint_button.text = "ĐÃ MUA"
		blueprint_button.disabled = true
		_Theme.apply_secondary_button(blueprint_button, 5, 2)
		blueprint_panel.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_JADE_BRIGHT, 1, 6, 3)
		)
		return

	var remaining := maxi(0, total_cost - progress)
	var avail := run_cells + meta_cells
	blueprint_progress_label.text = "Đã góp: %d / %d Cells (còn %d)" % [progress, total_cost, remaining]

	if avail <= 0:
		blueprint_button.text = "Không đủ Cells"
		blueprint_button.disabled = true
		_Theme.apply_secondary_button(blueprint_button, 4, 2)
		blueprint_panel.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_STONE_RIM, 1, 6, 3)
		)
	elif avail >= remaining:
		blueprint_button.text = "MUA (%d C)" % remaining
		blueprint_button.disabled = false
		_Theme.apply_primary_button(blueprint_button, 5, 2)
		blueprint_panel.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_TORCH_CORE, 1, 6, 3)
		)
	else:
		blueprint_button.text = "GÓP (%d C)" % avail
		blueprint_button.disabled = false
		_Theme.apply_primary_button(blueprint_button, 5, 2)
		blueprint_panel.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_TORCH_MID, 1, 6, 3)
		)


func buy_item(item_id: String) -> Dictionary:
	var rm := _get_run_manager()
	if rm == null or not rm.has_method("buy_shop_item"):
		return {"ok": false, "reason": "no_run_manager"}

	var res: Dictionary = rm.call("buy_shop_item", item_id)
	if bool(res.get("ok", false)):
		_set_status(_GameData.get_copy("shop_purchased", "Giao dịch hoàn tất."), _Theme.COL_JADE_BRIGHT)
		item_purchased.emit(item_id, res)
	else:
		var reason := str(res.get("reason", ""))
		if reason == "insufficient_cells":
			_set_status(_GameData.get_copy("shop_insufficient_cells", "Không đủ Cells."), _Theme.COL_BLOOD_BRIGHT)
		elif reason == "wrong_biome":
			_set_status("Chỉ bán ở Tầng %s." % _format_allowed_biomes(_GameData.get_shop_item(item_id)), _Theme.COL_TORCH_MID)
		else:
			_set_status("Không thể mua vật phẩm này.", _Theme.COL_TORCH_MID)
	refresh_ui()
	return res


func contribute_blueprint_step() -> Dictionary:
	var sm := _get_save_manager()
	if sm == null or not sm.has_method("contribute_blueprint"):
		return {"ok": false, "reason": "no_save_manager"}

	if sm.has_method("has_blueprint") and bool(sm.call("has_blueprint", BLUEPRINT_ID)):
		return {"ok": false, "reason": "already_unlocked"}

	var bp := _GameData.get_blueprint(BLUEPRINT_ID)
	var total_cost := int(bp.get("unlock_cost", 60))
	var cur_prog := int(sm.call("get_blueprint_contribution", BLUEPRINT_ID)) if sm.has_method("get_blueprint_contribution") else 0
	var remaining := maxi(0, total_cost - cur_prog)

	var rm := _get_run_manager()
	var run_c := int(rm.get("run_cells")) if rm != null else 0
	var meta_c := int(sm.call("get_cells")) if sm.has_method("get_cells") else 0
	var total_avail := run_c + meta_c

	if total_avail <= 0:
		_set_status(_GameData.get_copy("shop_insufficient_cells", "Không đủ Cells."), _Theme.COL_BLOOD_BRIGHT)
		refresh_ui()
		return {"ok": false, "reason": "insufficient_cells"}

	var to_spend := mini(total_avail, remaining)
	if rm != null and run_c > 0 and rm.has_method("bank_run_cells"):
		rm.call("bank_run_cells", mini(run_c, to_spend))

	var res: Dictionary = sm.call("contribute_blueprint", BLUEPRINT_ID, to_spend, total_cost, true)
	if bool(res.get("ok", false)):
		if bool(res.get("unlocked", false)):
			_set_status("ĐÃ MỞ KHÓA VŨ KHÍ MỚI: ĐẠI KIẾM LỬA NGỤC!", _Theme.COL_TORCH_CORE)
			blueprint_unlocked.emit(BLUEPRINT_ID)
		else:
			_set_status(
				"Đã góp %d Cells (%d/%d)." % [int(res.get("spent", 0)), int(res.get("progress", 0)), total_cost],
				_Theme.COL_JADE_BRIGHT
			)
	else:
		_set_status(_GameData.get_copy("shop_insufficient_cells", "Không đủ Cells."), _Theme.COL_BLOOD_BRIGHT)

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


func get_blueprint_button() -> Button:
	return blueprint_button


func _format_allowed_biomes(item: Dictionary) -> String:
	var allowed_biomes: Array = item.get("biomes", [1, 2])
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
	overlay.color = Color(_Theme.COL_BG_ABYSS, 0.80)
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

	var gs_tex := load(GREATSWORD_ICON_PATH) as Texture2D
	if gs_tex != null:
		blueprint_icon.texture = gs_tex

	blueprint_title_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	blueprint_title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	blueprint_title_label.add_theme_constant_override("outline_size", 1)
	blueprint_progress_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)

	status_label.text = "Tinh chất đổi lấy thép và lửa."
	status_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)

	close_button.text = "RỜI ĐI"
	_Theme.apply_secondary_button(close_button, 10, 3)
