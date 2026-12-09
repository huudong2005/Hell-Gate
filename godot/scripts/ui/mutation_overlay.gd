extends Control

## GĐ5 Rosary Bead Selection Overlay ("CHUỖI KINH CẦU NGUYỆN") — replaces the old GĐ2–GĐ4
## Mutation selection while preserving scene/node/method compatibility with HUD & MutationAltar.
## Displays 3 Rosary Bead choices from RunManager.get_available_bead_choices(3), equips via
## RunManager.equip_bead(bead_id), tracks X/4 slots, and warns when all 4 slots are full.

signal closed
signal bead_equipped(bead_id: String)
signal mutation_equipped(mutation_id: String) # Backward-compatible alias

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

const BEAD_GLYPHS := {
	"bead_damage_up": "S",
	"bead_max_hp": "M",
	"bead_fervour_gain": "N",
	"bead_cells_bonus": "C",
	"bead_fire_resist": "L",
	"bead_dark_resist": "Q",
	"bead_move_speed": "P",
	"bead_exec_heal": "H",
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
var _current_choices: Array[Dictionary] = []
var _bead_cards: Dictionary = {} # bead_id -> {card, badge, name_lbl, state_lbl, desc_lbl, button}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_styles_and_copy()
	close_button.pressed.connect(close_overlay)
	visibility_changed.connect(_on_visibility_changed)
	_roll_and_build_choices()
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
		_roll_and_build_choices()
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


func open_overlay() -> void:
	_roll_and_build_choices()
	var rm := _get_run_manager()
	var equipped_count := _get_equipped_beads(rm).size()
	if equipped_count >= _GameData.MAX_ROSARY_BEADS:
		_set_status(
			_GameData.get_copy("bead_altar_full_msg", "Chuỗi kinh đã đủ số hạt tối đa."),
			_Theme.COL_TORCH_MID
		)
	else:
		_set_status("Chọn 1 hạt kinh để xâu vào chuỗi (tối đa %d ô)." % _GameData.MAX_ROSARY_BEADS, _Theme.COL_STEEL_EDGE)
	refresh_ui()
	visible = true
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


func _get_equipped_beads(rm: Node) -> Array[String]:
	var out: Array[String] = []
	if rm != null and rm.get("equipped_beads") is Array:
		for b in rm.get("equipped_beads"):
			out.append(str(b))
	return out


func _roll_and_build_choices() -> void:
	var rm := _get_run_manager()
	_current_choices.clear()
	if rm != null and rm.has_method("get_available_bead_choices"):
		var raw: Array = rm.call("get_available_bead_choices", 3)
		for item in raw:
			if item is Dictionary and not (item as Dictionary).is_empty():
				_current_choices.append((item as Dictionary).duplicate(true))
	else:
		var all_beads := _GameData.get_all_rosary_beads()
		for i in range(mini(3, all_beads.size())):
			_current_choices.append(all_beads[i])
	_build_bead_cards()


func _build_bead_cards() -> void:
	for child in cards_row.get_children():
		cards_row.remove_child(child)
		child.queue_free()
	_bead_cards.clear()

	for bead in _current_choices:
		var bead_id := str(bead.get("id", ""))
		var card := PanelContainer.new()
		card.name = "BeadCard_%s" % bead_id
		card.custom_minimum_size = Vector2(120, 126)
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

		var badge := Panel.new()
		badge.name = "BeadBadge"
		badge.custom_minimum_size = Vector2(20, 20)
		badge.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(_Theme.COL_STONE_MID, _Theme.COL_JADE_BRIGHT, 1, 0, 0)
		)
		var glyph := Label.new()
		glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.text = str(BEAD_GLYPHS.get(bead_id, "✦"))
		glyph.add_theme_font_size_override("font_size", 9)
		glyph.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
		glyph.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		glyph.add_theme_constant_override("outline_size", 1)
		badge.add_child(glyph)
		icon_holder.add_child(badge)

		var name_lbl := Label.new()
		name_lbl.name = "NameLabel"
		name_lbl.text = str(bead.get("name_vi", bead_id))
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
		desc_lbl.text = str(bead.get("description_vi", ""))
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 6)
		desc_lbl.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
		vbox.add_child(desc_lbl)

		var btn := Button.new()
		btn.name = "ActionButton"
		btn.add_theme_font_size_override("font_size", 7)
		btn.text = _GameData.get_copy("bead_altar_equip", "XÂU HẠT")
		_Theme.apply_primary_button(btn, 6, 3)
		var captured_id := bead_id
		btn.pressed.connect(func() -> void: select_bead(captured_id))
		vbox.add_child(btn)

		cards_row.add_child(card)
		_bead_cards[bead_id] = {
			"card": card,
			"badge": badge,
			"name_lbl": name_lbl,
			"state_lbl": state_lbl,
			"desc_lbl": desc_lbl,
			"button": btn,
		}


func refresh_ui() -> void:
	if not is_inside_tree():
		return
	var rm := _get_run_manager()
	var equipped := _get_equipped_beads(rm)
	var is_full := equipped.size() >= _GameData.MAX_ROSARY_BEADS

	slot_info_label.text = "Chuỗi kinh: %d / %d" % [equipped.size(), _GameData.MAX_ROSARY_BEADS]
	slot_info_label.add_theme_color_override(
		"font_color",
		_Theme.COL_TORCH_MID if is_full else _Theme.COL_JADE_BRIGHT
	)

	for bead in _current_choices:
		var bead_id := str(bead.get("id", ""))
		if not _bead_cards.has(bead_id):
			continue
		var entry: Dictionary = _bead_cards[bead_id]
		var card: PanelContainer = entry["card"]
		var state_lbl: Label = entry["state_lbl"]
		var btn: Button = entry["button"]

		var is_equipped := bead_id in equipped
		if is_equipped:
			state_lbl.text = _GameData.get_copy("bead_altar_equipped", "ĐÃ XÂU")
			state_lbl.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
			btn.text = _GameData.get_copy("bead_altar_equipped", "ĐÃ XÂU")
			btn.disabled = true
			_Theme.apply_secondary_button(btn, 6, 3)
			card.add_theme_stylebox_override(
				"panel",
				_Theme.make_panel_style(_Theme.COL_STONE_MID, _Theme.COL_JADE_BRIGHT, 1, 6, 5)
			)
		elif is_full:
			state_lbl.text = _GameData.get_copy("bead_altar_full", "CHUỖI ĐÃ ĐẦY")
			state_lbl.add_theme_color_override("font_color", _Theme.COL_TORCH_MID)
			btn.text = _GameData.get_copy("bead_altar_full", "CHUỖI ĐÃ ĐẦY")
			btn.disabled = true
			_Theme.apply_secondary_button(btn, 4, 3)
			card.add_theme_stylebox_override(
				"panel",
				_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, 1, 6, 5)
			)
		else:
			state_lbl.text = "SẴN SÀNG XÂU"
			state_lbl.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
			btn.text = _GameData.get_copy("bead_altar_equip", "XÂU HẠT")
			btn.disabled = false
			_Theme.apply_primary_button(btn, 6, 3)
			card.add_theme_stylebox_override(
				"panel",
				_Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_TORCH_MID, 1, 6, 5)
			)


func select_bead(bead_id: String) -> Dictionary:
	var rm := _get_run_manager()
	var spec := _GameData.get_rosary_bead(bead_id)
	if spec.is_empty():
		return {"ok": false, "reason": "unknown_bead"}
	if rm == null or not rm.has_method("equip_bead"):
		return {"ok": false, "reason": "no_run_manager"}

	var equipped := _get_equipped_beads(rm)
	if bead_id in equipped:
		return {"ok": false, "reason": "already_equipped"}
	if equipped.size() >= _GameData.MAX_ROSARY_BEADS:
		_set_status(_GameData.get_copy("bead_altar_full_msg", "Chuỗi kinh đã đủ số hạt tối đa."), _Theme.COL_TORCH_MID)
		refresh_ui()
		return {"ok": false, "reason": "slots_full"}

	var ok := bool(rm.call("equip_bead", bead_id))
	if ok:
		_set_status(_GameData.get_copy("bead_altar_equipped_msg", "Hạt kinh đã nhập vào chuỗi."), _Theme.COL_JADE_BRIGHT)
		bead_equipped.emit(bead_id)
		mutation_equipped.emit(bead_id)
		refresh_ui()
		return {"ok": true, "action": "equipped", "bead_id": bead_id}

	_set_status(_GameData.get_copy("bead_altar_full_msg", "Chuỗi kinh đã đủ số hạt tối đa."), _Theme.COL_TORCH_MID)
	refresh_ui()
	return {"ok": false, "reason": "equip_failed"}


func equip_bead(bead_id: String) -> Dictionary:
	return select_bead(bead_id)


func get_bead_card(bead_id: String) -> Control:
	if _bead_cards.has(bead_id):
		return _bead_cards[bead_id]["card"] as Control
	return null


func get_bead_button(bead_id: String) -> Button:
	if _bead_cards.has(bead_id):
		return _bead_cards[bead_id]["button"] as Button
	return null


func get_displayed_bead_ids() -> Array[String]:
	var out: Array[String] = []
	for bead in _current_choices:
		out.append(str(bead.get("id", "")))
	return out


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
		_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_JADE_BRIGHT, 1, 8, 6)
	)

	title_label.text = _GameData.get_copy("bead_altar_title", "CHUỖI KINH CẦU NGUYỆN")
	title_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	title_label.add_theme_constant_override("outline_size", 1)

	slot_info_label.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
	slot_info_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	slot_info_label.add_theme_constant_override("outline_size", 1)

	subtitle_label.text = _GameData.get_copy(
		"bead_altar_intro",
		"Xâu từng hạt kinh thánh vào chuỗi—mang sức mạnh hộ thân suốt hành trình."
	)
	subtitle_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)

	status_label.text = "Chọn 1 hạt kinh để xâu vào chuỗi (tối đa %d ô)." % _GameData.MAX_ROSARY_BEADS
	status_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)

	close_button.text = "RỜI ĐI"
	_Theme.apply_secondary_button(close_button, 10, 3)
