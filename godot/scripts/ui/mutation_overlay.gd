extends Control

## GD2 Mutation Selection Overlay ("CHỌN BIẾN DỊ") — displays all 3 Mutations
## (ember_heart, blood_ignite, shadow_step) with icons, descriptions, unlock/equip
## state (up to 3 slots), and Cell unlocking via SaveManager + RunManager.

signal closed
signal mutation_unlocked(mutation_id: String)
signal mutation_equipped(mutation_id: String)

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

const MUTATION_ICON_PATHS := {
	"ember_heart": "res://art/icon_mut_flame.png",
	"blood_ignite": "res://art/icon_mut_blood.png",
	"shadow_step": "res://art/icon_mut_ash.png",
}

@onready var overlay: ColorRect = $Overlay
@onready var card_panel: PanelContainer = $CenterContainer/CardPanel
@onready var title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/HeaderRow/TitleLabel
@onready var slot_info_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/HeaderRow/SlotInfoLabel
@onready var subtitle_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/SubtitleLabel
@onready var cards_row: HBoxContainer = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/CardsRow
@onready var status_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/FooterRow/StatusLabel
@onready var close_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/FooterRow/CloseButton

var _run_manager_override: Node = null
var _save_manager_override: Node = null
var _mutation_cards: Dictionary = {} # mut_id -> {card, icon, name_lbl, state_lbl, desc_lbl, button}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_styles_and_copy()
	_build_mutation_cards()
	close_button.pressed.connect(close_overlay)
	visibility_changed.connect(_on_visibility_changed)
	refresh_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if (InputMap.has_action("pause") and event.is_action_pressed("pause")) or event.is_action_pressed("ui_cancel"):
		close_overlay()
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


func open_overlay() -> void:
	if status_label != null:
		status_label.text = "Chọn hoặc mở khóa biến dị cho run."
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


func close_overlay() -> void:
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


func _build_mutation_cards() -> void:
	for child in cards_row.get_children():
		child.queue_free()
	_mutation_cards.clear()

	for mut in _GameData.get_all_mutations():
		var mut_id := str(mut.get("id", ""))
		var card := PanelContainer.new()
		card.name = "MutationCard_%s" % mut_id
		card.custom_minimum_size = Vector2(118, 128)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_STONE_RIM, 1, 6, 5)
		)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 3)
		card.add_child(vbox)

		var icon_holder := CenterContainer.new()
		vbox.add_child(icon_holder)

		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.custom_minimum_size = Vector2(16, 16)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.stretch_mode = TextureRect.STRETCH_KEEP
		var icon_path: String = str(MUTATION_ICON_PATHS.get(mut_id, ""))
		if not icon_path.is_empty():
			icon.texture = load(icon_path) as Texture2D
		icon_holder.add_child(icon)

		var name_lbl := Label.new()
		name_lbl.name = "NameLabel"
		name_lbl.text = str(mut.get("name_vi", mut_id))
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 8)
		name_lbl.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)
		name_lbl.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		name_lbl.add_theme_constant_override("outline_size", 1)
		vbox.add_child(name_lbl)

		var state_lbl := Label.new()
		state_lbl.name = "StateLabel"
		state_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		state_lbl.add_theme_font_size_override("font_size", 6)
		vbox.add_child(state_lbl)

		var desc_lbl := Label.new()
		desc_lbl.name = "DescLabel"
		desc_lbl.text = str(mut.get("description_vi", ""))
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 6)
		desc_lbl.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
		vbox.add_child(desc_lbl)

		var btn := Button.new()
		btn.name = "ActionButton"
		btn.add_theme_font_size_override("font_size", 7)
		btn.text = "CHỌN"
		_Theme.apply_primary_button(btn, 6, 3)
		var captured_id := mut_id
		btn.pressed.connect(func() -> void: activate_or_unlock_mutation(captured_id))
		vbox.add_child(btn)

		cards_row.add_child(card)
		_mutation_cards[mut_id] = {
			"card": card,
			"icon": icon,
			"name_lbl": name_lbl,
			"state_lbl": state_lbl,
			"desc_lbl": desc_lbl,
			"button": btn,
		}


func refresh_ui() -> void:
	if not is_inside_tree():
		return
	var rm := _get_run_manager()
	var sm := _get_save_manager()

	var run_cells := int(rm.get("run_cells")) if rm != null else 0
	var meta_cells := int(sm.call("get_cells")) if (sm != null and sm.has_method("get_cells")) else 0
	var total_avail := run_cells + meta_cells

	var active: Array = []
	if rm != null and rm.get("active_mutations") is Array:
		active = rm.get("active_mutations")

	slot_info_label.text = "Slot: %d / %d  |  Cells: %d (Kho: %d)" % [
		active.size(),
		_GameData.MAX_ACTIVE_MUTATIONS,
		run_cells,
		meta_cells,
	]

	for mut in _GameData.get_all_mutations():
		var mut_id := str(mut.get("id", ""))
		if not _mutation_cards.has(mut_id):
			continue
		var entry: Dictionary = _mutation_cards[mut_id]
		var card: PanelContainer = entry["card"]
		var state_lbl: Label = entry["state_lbl"]
		var btn: Button = entry["button"]

		var cost := int(mut.get("unlock_cost", 35))
		var is_equipped := mut_id in active
		var is_unlocked := sm != null and sm.has_method("has_mutation") and bool(sm.call("has_mutation", mut_id))

		if is_equipped:
			state_lbl.text = "ĐANG TRANG BỊ"
			state_lbl.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
			btn.text = "ĐÃ CHỌN"
			btn.disabled = true
			_Theme.apply_secondary_button(btn, 6, 3)
			card.add_theme_stylebox_override(
				"panel",
				_Theme.make_panel_style(_Theme.COL_STONE_MID, _Theme.COL_JADE_BRIGHT, 1, 6, 5)
			)
		elif is_unlocked:
			state_lbl.text = "ĐÃ MỞ KHÓA"
			state_lbl.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
			if active.size() >= _GameData.MAX_ACTIVE_MUTATIONS:
				btn.text = "ĐỦ 3 SLOT"
				btn.disabled = true
				_Theme.apply_secondary_button(btn, 6, 3)
			else:
				btn.text = "CHỌN"
				btn.disabled = false
				_Theme.apply_primary_button(btn, 6, 3)
			card.add_theme_stylebox_override(
				"panel",
				_Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_TORCH_MID, 1, 6, 5)
			)
		else:
			state_lbl.text = "CHƯA MỞ · %d Cells" % cost
			state_lbl.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)
			if total_avail >= cost:
				btn.text = "MỞ KHÓA (%d C)" % cost
				btn.disabled = false
				_Theme.apply_primary_button(btn, 4, 3)
				card.add_theme_stylebox_override(
					"panel",
					_Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_STONE_RIM, 1, 6, 5)
				)
			else:
				btn.text = "Không đủ Cells"
				btn.disabled = true
				_Theme.apply_secondary_button(btn, 4, 3)
				card.add_theme_stylebox_override(
					"panel",
					_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, 1, 6, 5)
				)


func activate_or_unlock_mutation(mutation_id: String) -> Dictionary:
	var rm := _get_run_manager()
	var sm := _get_save_manager()
	var spec := _GameData.get_mutation(mutation_id)
	if spec.is_empty():
		return {"ok": false, "reason": "unknown_mutation"}

	var active: Array = rm.get("active_mutations") if (rm != null and rm.get("active_mutations") is Array) else []
	if mutation_id in active:
		return {"ok": false, "reason": "already_equipped"}

	var is_unlocked := sm != null and sm.has_method("has_mutation") and bool(sm.call("has_mutation", mutation_id))
	if is_unlocked:
		if rm == null or not rm.has_method("equip_mutation"):
			return {"ok": false, "reason": "no_run_manager"}
		var ok := bool(rm.call("equip_mutation", mutation_id, true))
		if ok:
			_set_status("Biến dị đã khắc vào máu.", _Theme.COL_JADE_BRIGHT)
			mutation_equipped.emit(mutation_id)
			refresh_ui()
			return {"ok": true, "action": "equipped", "mutation_id": mutation_id}
		_set_status("Đã đạt tối đa 3 slot biến dị.", _Theme.COL_TORCH_MID)
		refresh_ui()
		return {"ok": false, "reason": "equip_failed"}

	# Unlock flow using Cells
	if sm == null or not sm.has_method("purchase_mutation"):
		return {"ok": false, "reason": "no_save_manager"}

	var cost := int(spec.get("unlock_cost", 35))
	var run_c := int(rm.get("run_cells")) if rm != null else 0
	var meta_c := int(sm.call("get_cells")) if sm.has_method("get_cells") else 0
	if run_c + meta_c < cost:
		_set_status(_GameData.get_copy("shop_insufficient_cells", "Không đủ Cells."), _Theme.COL_BLOOD_BRIGHT)
		refresh_ui()
		return {"ok": false, "reason": "insufficient_cells"}

	if meta_c < cost and rm != null and run_c > 0 and rm.has_method("bank_run_cells"):
		var need_from_run := mini(run_c, cost - meta_c)
		rm.call("bank_run_cells", need_from_run)

	var purchased := bool(sm.call("purchase_mutation", mutation_id, cost, true))
	if purchased:
		_set_status("Đã mở khóa biến dị: %s" % str(spec.get("name_vi", "")), _Theme.COL_TORCH_CORE)
		mutation_unlocked.emit(mutation_id)
		refresh_ui()
		return {"ok": true, "action": "unlocked", "mutation_id": mutation_id}

	_set_status(_GameData.get_copy("shop_insufficient_cells", "Không đủ Cells."), _Theme.COL_BLOOD_BRIGHT)
	refresh_ui()
	return {"ok": false, "reason": "insufficient_cells"}


func get_mutation_card(mutation_id: String) -> Control:
	if _mutation_cards.has(mutation_id):
		return _mutation_cards[mutation_id]["card"] as Control
	return null


func get_mutation_button(mutation_id: String) -> Button:
	if _mutation_cards.has(mutation_id):
		return _mutation_cards[mutation_id]["button"] as Button
	return null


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
		_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_JADE_BRIGHT, 1, 8, 6)
	)

	title_label.text = _GameData.get_copy("mutation_title", "CHỌN BIẾN DỊ")
	title_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	title_label.add_theme_constant_override("outline_size", 1)

	slot_info_label.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
	slot_info_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	slot_info_label.add_theme_constant_override("outline_size", 1)

	subtitle_label.text = "Lời nguyền biến đổi theo dòng máu ngươi — tối đa 3 ô trong run."
	subtitle_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)

	status_label.text = "Chọn hoặc mở khóa biến dị cho run."
	status_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)

	close_button.text = "RỜI ĐI"
	_Theme.apply_secondary_button(close_button, 10, 3)
