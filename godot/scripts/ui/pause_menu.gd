extends Control

## GD2 Pause Menu ("TẠM DỪNG") — toggles on Esc during gameplay, sets get_tree().paused = true
## (and RunManager.set_paused), and provides TIẾP TỤC, CÀI ĐẶT, VỀ MÀN HÌNH CHÍNH, THOÁT.

signal resumed
signal settings_requested
signal main_menu_requested
signal quit_requested

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

const MAIN_MENU_SCENE_PATH := "res://scenes/MainMenu.tscn"

@onready var overlay: ColorRect = $Overlay
@onready var center_container: CenterContainer = $CenterContainer
@onready var card_panel: PanelContainer = $CenterContainer/CardPanel
@onready var title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/SubtitleLabel
@onready var run_info_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/RunInfoLabel
@onready var resume_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/ResumeButton
@onready var settings_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/SettingsButton
@onready var main_menu_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/MainMenuButton
@onready var quit_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/QuitButton
@onready var settings_menu: Control = $SettingsMenu

var _run_manager_override: Node = null
var _save_manager_override: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_styles_and_copy()
	resume_button.pressed.connect(_on_resume_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	if settings_menu != null and settings_menu.has_signal("closed"):
		settings_menu.connect("closed", _on_settings_closed)
	visibility_changed.connect(_on_visibility_changed)
	if settings_menu != null:
		settings_menu.visible = false
	refresh_run_info()


func _unhandled_input(event: InputEvent) -> void:
	if not InputMap.has_action("pause") or not event.is_action_pressed("pause"):
		return
	if settings_menu != null and settings_menu.visible:
		return
	if visible:
		close_pause()
		get_viewport().set_input_as_handled()


func set_run_manager(rm: Node) -> void:
	_run_manager_override = rm
	if is_inside_tree():
		refresh_run_info()


func set_save_manager(sm: Node) -> void:
	_save_manager_override = sm
	if settings_menu != null and settings_menu.has_method("set_save_manager"):
		settings_menu.call("set_save_manager", sm)


func _get_run_manager() -> Node:
	if is_instance_valid(_run_manager_override):
		return _run_manager_override
	if is_inside_tree():
		return get_node_or_null("/root/RunManager")
	return null


func open_pause() -> void:
	refresh_run_info()
	if settings_menu != null:
		settings_menu.visible = false
	if center_container != null:
		center_container.visible = true
	visible = true
	var rm := _get_run_manager()
	if rm != null and rm.has_method("set_paused"):
		rm.call("set_paused", true)
	if is_inside_tree() and get_tree() != null:
		get_tree().paused = true
	if is_inside_tree():
		resume_button.call_deferred("grab_focus")


func close_pause() -> void:
	if settings_menu != null:
		settings_menu.visible = false
	if center_container != null:
		center_container.visible = true
	visible = false
	var rm := _get_run_manager()
	if rm != null and rm.has_method("set_paused"):
		rm.call("set_paused", false)
	if is_inside_tree() and get_tree() != null:
		get_tree().paused = false
	resumed.emit()


func toggle_pause() -> bool:
	if visible:
		close_pause()
		return false
	open_pause()
	return true


func open_settings() -> void:
	_on_settings_pressed()


func refresh_run_info() -> void:
	if run_info_label == null:
		return
	var rm := _get_run_manager()
	var biome_id := 1
	var run_sec := 0.0
	var cells := 0
	if rm != null:
		biome_id = maxi(1, int(rm.get("current_biome")))
		run_sec = maxf(0.0, float(rm.get("run_time")))
		cells = maxi(0, int(rm.get("run_cells")))
	var biome_info := _GameData.get_biome_info(biome_id)
	var biome_name := str(biome_info.get("name_vi", "Ngục Tối"))
	var mins := int(run_sec) / 60
	var secs := int(run_sec) % 60
	run_info_label.text = "Tầng %d: %s  |  %02d:%02d  |  %d Cells" % [biome_id, biome_name, mins, secs, cells]


func _on_resume_pressed() -> void:
	close_pause()


func _on_settings_pressed() -> void:
	settings_requested.emit()
	if settings_menu != null:
		if center_container != null:
			center_container.visible = false
		if settings_menu.has_method("set_save_manager") and is_instance_valid(_save_manager_override):
			settings_menu.call("set_save_manager", _save_manager_override)
		if settings_menu.has_method("open_menu"):
			settings_menu.call("open_menu")
		else:
			settings_menu.visible = true


func _on_settings_closed() -> void:
	if center_container != null:
		center_container.visible = true
	if visible and is_inside_tree():
		settings_button.call_deferred("grab_focus")


func _on_main_menu_pressed() -> void:
	main_menu_requested.emit()
	visible = false
	var rm := _get_run_manager()
	if rm != null and rm.has_method("set_paused"):
		rm.call("set_paused", false)
	if is_inside_tree() and get_tree() != null:
		get_tree().paused = false
	if rm != null and rm.has_method("reset_run"):
		rm.call("reset_run", false)
	if is_inside_tree() and get_tree() != null:
		get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)


func _on_quit_pressed() -> void:
	quit_requested.emit()
	if is_inside_tree() and get_tree() != null:
		get_tree().paused = false
		get_tree().quit()


func _on_visibility_changed() -> void:
	if visible and is_inside_tree():
		refresh_run_info()
		if settings_menu == null or not settings_menu.visible:
			resume_button.call_deferred("grab_focus")


func _apply_styles_and_copy() -> void:
	overlay.color = Color(_Theme.COL_BG_ABYSS, 0.80)
	card_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, 1, 12, 10)
	)

	title_label.text = _GameData.get_copy("pause_title", "TẠM DỪNG")
	title_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	title_label.add_theme_constant_override("outline_size", 1)

	subtitle_label.text = "PAUSED"
	subtitle_label.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)

	run_info_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
	run_info_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	run_info_label.add_theme_constant_override("outline_size", 1)

	resume_button.text = "TIẾP TỤC"
	settings_button.text = "CÀI ĐẶT"
	main_menu_button.text = "VỀ MÀN HÌNH CHÍNH"
	quit_button.text = "THOÁT"

	_Theme.apply_primary_button(resume_button, 12, 5)
	_Theme.apply_secondary_button(settings_button, 12, 4)
	_Theme.apply_secondary_button(main_menu_button, 12, 4)
	_Theme.apply_secondary_button(quit_button, 12, 4)
