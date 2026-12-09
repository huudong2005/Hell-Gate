extends Control

## QA Debug Mode Overlay (GD3-PLAN.md §3.2, viewport 480x270).
## Hidden by default; stays disabled and invisible when DebugManager.is_debug_enabled() is false.

const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

@onready var card_panel: PanelContainer = $CardPanel
@onready var title_label: Label = $CardPanel/MarginContainer/VBoxContainer/HeaderRow/TitleLabel
@onready var close_button: Button = $CardPanel/MarginContainer/VBoxContainer/HeaderRow/CloseButton
@onready var status_label: Label = $CardPanel/MarginContainer/VBoxContainer/StatusLabel
@onready var divider: ColorRect = $CardPanel/MarginContainer/VBoxContainer/Divider

@onready var biome_label: Label = $CardPanel/MarginContainer/VBoxContainer/BiomeRow/BiomeLabel
@onready var biome1_button: Button = $CardPanel/MarginContainer/VBoxContainer/BiomeRow/Biome1Button
@onready var biome2_button: Button = $CardPanel/MarginContainer/VBoxContainer/BiomeRow/Biome2Button
@onready var biome3_button: Button = $CardPanel/MarginContainer/VBoxContainer/BiomeRow/Biome3Button

@onready var room_label: Label = $CardPanel/MarginContainer/VBoxContainer/RoomLabel
@onready var room_start_button: Button = $CardPanel/MarginContainer/VBoxContainer/RoomRow1/RoomStartButton
@onready var room_combat_button: Button = $CardPanel/MarginContainer/VBoxContainer/RoomRow1/RoomCombatButton
@onready var room_rune_button: Button = $CardPanel/MarginContainer/VBoxContainer/RoomRow1/RoomRuneButton
@onready var room_shop_button: Button = $CardPanel/MarginContainer/VBoxContainer/RoomRow1/RoomShopButton
@onready var room_secret_button: Button = $CardPanel/MarginContainer/VBoxContainer/RoomRow2/RoomSecretButton
@onready var room_boss_button: Button = $CardPanel/MarginContainer/VBoxContainer/RoomRow2/RoomBossButton
@onready var room_exit_button: Button = $CardPanel/MarginContainer/VBoxContainer/RoomRow2/RoomExitButton

@onready var torch_label: Label = $CardPanel/MarginContainer/VBoxContainer/TorchRow/TorchLabel
@onready var torch_full_button: Button = $CardPanel/MarginContainer/VBoxContainer/TorchRow/TorchFullButton
@onready var torch_zero_button: Button = $CardPanel/MarginContainer/VBoxContainer/TorchRow/TorchZeroButton
@onready var torch_freeze_button: Button = $CardPanel/MarginContainer/VBoxContainer/TorchRow/TorchFreezeButton

@onready var room_elite_button: Button = $CardPanel/MarginContainer/VBoxContainer/RoomRow2/RoomEliteButton
@onready var hp1_button: Button = $CardPanel/MarginContainer/VBoxContainer/ResourceRow2/Hp1Button
@onready var meta_cells_button: Button = $CardPanel/MarginContainer/VBoxContainer/ResourceRow2/MetaCellsButton
@onready var zero_cells_button: Button = $CardPanel/MarginContainer/VBoxContainer/ResourceRow2/ZeroCellsButton
@onready var add_cells_button: Button = $CardPanel/MarginContainer/VBoxContainer/ResourceRow/AddCellsButton
@onready var full_hp_button: Button = $CardPanel/MarginContainer/VBoxContainer/ResourceRow/FullHpButton
@onready var god_mode_button: Button = $CardPanel/MarginContainer/VBoxContainer/ResourceRow/GodModeButton

@onready var clear_room_button: Button = $CardPanel/MarginContainer/VBoxContainer/UtilityRow/ClearRoomButton
@onready var reset_flags_button: Button = $CardPanel/MarginContainer/VBoxContainer/UtilityRow/ResetFlagsButton

var _debug_manager_override: Node = null
var _connected_dm: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_styles()
	_connect_buttons()
	_connect_debug_manager()
	refresh_state()


func _exit_tree() -> void:
	_disconnect_debug_manager()


func set_debug_manager(dm: Node) -> void:
	_disconnect_debug_manager()
	_debug_manager_override = dm
	if is_inside_tree():
		_connect_debug_manager()
		refresh_state()


func _get_debug_manager() -> Node:
	if is_instance_valid(_debug_manager_override):
		return _debug_manager_override
	if is_inside_tree():
		return get_node_or_null("/root/DebugManager")
	return null


func _is_debug_enabled() -> bool:
	var dm := _get_debug_manager()
	return dm != null and dm.has_method("is_debug_enabled") and bool(dm.call("is_debug_enabled"))


func _connect_debug_manager() -> void:
	var dm := _get_debug_manager()
	if dm == null:
		return
	_connected_dm = dm
	if dm.has_signal("panel_toggled") and not dm.is_connected("panel_toggled", _on_panel_toggled):
		dm.connect("panel_toggled", _on_panel_toggled)
	if dm.has_signal("debug_state_changed") and not dm.is_connected("debug_state_changed", _on_debug_state_changed):
		dm.connect("debug_state_changed", _on_debug_state_changed)


func _disconnect_debug_manager() -> void:
	if not is_instance_valid(_connected_dm):
		_connected_dm = null
		return
	if _connected_dm.has_signal("panel_toggled") and _connected_dm.is_connected("panel_toggled", _on_panel_toggled):
		_connected_dm.disconnect("panel_toggled", _on_panel_toggled)
	if _connected_dm.has_signal("debug_state_changed") and _connected_dm.is_connected("debug_state_changed", _on_debug_state_changed):
		_connected_dm.disconnect("debug_state_changed", _on_debug_state_changed)
	_connected_dm = null


func _connect_buttons() -> void:
	close_button.pressed.connect(func() -> void:
		var dm := _get_debug_manager()
		if dm != null and dm.has_method("set_panel_visible"):
			dm.call("set_panel_visible", false)
	)
	biome1_button.pressed.connect(func() -> void: _call_dm("jump_to_biome", [1]))
	biome2_button.pressed.connect(func() -> void: _call_dm("jump_to_biome", [2]))
	biome3_button.pressed.connect(func() -> void: _call_dm("jump_to_biome", [3]))

	room_start_button.pressed.connect(func() -> void: _call_dm("warp_to_room", ["START"]))
	room_combat_button.pressed.connect(func() -> void: _call_dm("warp_to_room", ["COMBAT_0"]))
	room_rune_button.pressed.connect(func() -> void: _call_dm("warp_to_room", ["RUNE_LOCK"]))
	room_shop_button.pressed.connect(func() -> void: _call_dm("warp_to_room", ["SHOP"]))
	room_secret_button.pressed.connect(func() -> void: _call_dm("warp_to_room", ["SECRET"]))
	room_boss_button.pressed.connect(func() -> void: _call_dm("warp_to_room", ["BOSS"]))
	room_elite_button.pressed.connect(func() -> void: _call_dm("warp_to_room", ["ELITE"]))
	hp1_button.pressed.connect(func() -> void: _call_dm("set_hp", [1]))
	meta_cells_button.pressed.connect(func() -> void: _call_dm("add_meta_cells", [100]))
	zero_cells_button.pressed.connect(func() -> void: _call_dm("set_run_cells", [0]))
	room_exit_button.pressed.connect(func() -> void: _call_dm("warp_to_room", ["EXIT"]))

	torch_full_button.pressed.connect(func() -> void: _call_dm("set_torch_fuel", [100.0]))
	torch_zero_button.pressed.connect(func() -> void: _call_dm("set_torch_fuel", [0.0]))
	torch_freeze_button.pressed.connect(func() -> void: _call_dm("toggle_torch_frozen", []))

	add_cells_button.pressed.connect(func() -> void: _call_dm("add_run_cells", [100]))
	full_hp_button.pressed.connect(func() -> void: _call_dm("heal_full", []))
	god_mode_button.pressed.connect(func() -> void: _call_dm("toggle_god_mode", []))

	clear_room_button.pressed.connect(func() -> void: _call_dm("defeat_boss_or_room", []))
	reset_flags_button.pressed.connect(func() -> void: _call_dm("reset_debug_flags", []))


func _call_dm(method_name: String, args: Array) -> void:
	if not _is_debug_enabled():
		visible = false
		return
	var dm := _get_debug_manager()
	if dm == null or not dm.has_method(method_name):
		return
	dm.callv(method_name, args)
	refresh_state()


func _on_panel_toggled(is_open: bool) -> void:
	if not _is_debug_enabled():
		visible = false
		return
	visible = is_open
	if visible:
		refresh_state()


func _on_debug_state_changed(state: Dictionary) -> void:
	_apply_state_dict(state)


func refresh_state() -> void:
	if not _is_debug_enabled():
		visible = false
		return
	var dm := _get_debug_manager()
	if dm == null:
		visible = false
		return
	var state: Dictionary = dm.call("get_debug_state") if dm.has_method("get_debug_state") else {}
	_apply_state_dict(state)


func _apply_state_dict(state: Dictionary) -> void:
	if not bool(state.get("enabled", false)) or not _is_debug_enabled():
		visible = false
		return
	visible = bool(state.get("panel_visible", false))
	var biome_id := int(state.get("current_biome", 1))
	var hp := int(state.get("player_hp", 100))
	var max_hp := int(state.get("max_hp", 100))
	var torch := roundi(float(state.get("torch_fuel", 100.0)))
	var cells := int(state.get("run_cells", 0))
	var frozen := bool(state.get("torch_frozen", false))
	var god := bool(state.get("god_mode", false))

	if status_label != null:
		status_label.text = "T%d | HP %d/%d | Đuốc %d%% | %d C" % [biome_id, hp, max_hp, torch, cells]

	if torch_freeze_button != null:
		torch_freeze_button.set_pressed_no_signal(frozen)
		torch_freeze_button.text = "Đóng băng: BẬT" if frozen else "Đóng băng"
		if frozen:
			_Theme.apply_primary_button(torch_freeze_button, 4, 2)
		else:
			_Theme.apply_secondary_button(torch_freeze_button, 4, 2)

	if god_mode_button != null:
		god_mode_button.set_pressed_no_signal(god)
		god_mode_button.text = "Bất tử: BẬT" if god else "Bất tử"
		if god:
			_Theme.apply_primary_button(god_mode_button, 4, 2)
		else:
			_Theme.apply_secondary_button(god_mode_button, 4, 2)


func get_status_text() -> String:
	return status_label.text if status_label != null else ""


func _apply_styles() -> void:
	card_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(Color(_Theme.COL_STONE_VOID, 0.92), _Theme.COL_TORCH_MID, 1, 6, 5)
	)
	title_label.text = "GỠ LỖI QA [F1]"
	title_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	title_label.add_theme_constant_override("outline_size", 1)

	status_label.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
	status_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	status_label.add_theme_constant_override("outline_size", 1)

	divider.color = _Theme.COL_STONE_RIM

	for lbl in [biome_label, room_label, torch_label]:
		lbl.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
		lbl.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		lbl.add_theme_constant_override("outline_size", 1)

	var sec_buttons: Array[Button] = [
		close_button,
		biome1_button, biome2_button, biome3_button,
		room_start_button, room_combat_button, room_rune_button, room_shop_button,
		room_secret_button, room_boss_button, room_exit_button,
		torch_full_button, torch_zero_button, torch_freeze_button,
		add_cells_button, full_hp_button, god_mode_button,
		room_elite_button, hp1_button, meta_cells_button, zero_cells_button,
		reset_flags_button,
	]
	for btn in sec_buttons:
		_Theme.apply_secondary_button(btn, 4, 2)

	_Theme.apply_primary_button(clear_room_button, 5, 2)
