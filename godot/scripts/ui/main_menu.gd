extends Control

## GD1 + GD2 Title Screen ("HELL GATE") — transitions into Biome1.tscn via RunManager.start_run(),
## opens SettingsMenu, and displays Best Run summary from SaveManager when available.

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

const BIOME1_SCENE_PATH := "res://scenes/Biome1.tscn"

@onready var overlay: ColorRect = $Overlay
@onready var title_label: Label = $CenterContainer/VBoxContainer/TitleLabel
@onready var tagline_label: Label = $CenterContainer/VBoxContainer/TaglineLabel
@onready var best_run_label: Label = $CenterContainer/VBoxContainer/BestRunLabel
@onready var start_button: Button = $CenterContainer/VBoxContainer/ButtonsRow/StartButton
@onready var settings_button: Button = $CenterContainer/VBoxContainer/ButtonsRow/SettingsButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/ButtonsRow/QuitButton
@onready var controls_hint: Label = $ControlsHint
@onready var settings_menu: Control = $SettingsMenu

var _save_manager_override: Node = null


func _ready() -> void:
	_apply_styles_and_copy()
	start_button.pressed.connect(_on_start_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	if settings_menu != null and settings_menu.has_signal("closed"):
		settings_menu.connect("closed", _on_settings_closed)
	if settings_menu != null:
		settings_menu.visible = false
	refresh_best_run()
	start_button.grab_focus()
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am != null and am.has_method("play_music"):
		am.call("play_music", "main_menu")


func set_save_manager(sm: Node) -> void:
	_save_manager_override = sm
	if settings_menu != null and settings_menu.has_method("set_save_manager"):
		settings_menu.call("set_save_manager", sm)
	if is_inside_tree():
		refresh_best_run()


func _get_save_manager() -> Node:
	if is_instance_valid(_save_manager_override):
		return _save_manager_override
	if is_inside_tree():
		return get_node_or_null("/root/SaveManager")
	return null


func refresh_best_run() -> void:
	if best_run_label == null:
		return
	var sm := _get_save_manager()
	if sm == null or not sm.has_method("get_best_run"):
		best_run_label.visible = false
		return
	var best: Dictionary = sm.call("get_best_run")
	var best_time := float(best.get("best_time", 0.0))
	var best_kills := int(best.get("best_kills", 0))
	var biomes := int(best.get("biomes_cleared", 0))
	var best_biome := int(best.get("best_biome", biomes))
	var display_tier := maxi(biomes, best_biome)
	var runs_won := int(best.get("runs_won", 0))
	if best_time <= 0.0 and best_kills <= 0 and display_tier <= 0:
		best_run_label.visible = false
		best_run_label.text = ""
		return

	var time_str := "--:--"
	if best_time > 0.0:
		var mins := int(best_time) / 60
		var secs := fmod(best_time, 60.0)
		time_str = "%02d:%04.1f" % [mins, secs]
	var cells := int(sm.call("get_cells")) if sm.has_method("get_cells") else 0
	if runs_won > 0:
		best_run_label.text = "Best: Tầng %d | Hạ: %d | Thắng: %d | %s | Cells: %d" % [
			display_tier, best_kills, runs_won, time_str, cells
		]
	else:
		best_run_label.text = "Best Run: Tầng %d  |  Hạ: %d  |  Nhanh nhất: %s  |  Cells: %d" % [
			display_tier, best_kills, time_str, cells
		]
	best_run_label.visible = true


func open_settings() -> void:
	_on_settings_pressed()


func _apply_styles_and_copy() -> void:
	overlay.color = Color(_Theme.COL_BG_ABYSS, 0.80) # #070910cc

	title_label.text = _GameData.get_copy("game_title")
	title_label.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)
	title_label.add_theme_color_override("font_shadow_color", _Theme.COL_BLOOD_DEEP)
	title_label.add_theme_constant_override("shadow_offset_x", 2)
	title_label.add_theme_constant_override("shadow_offset_y", 2)
	title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	title_label.add_theme_constant_override("outline_size", 1)

	tagline_label.text = _GameData.get_copy("title_tagline")
	tagline_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)

	best_run_label.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
	best_run_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	best_run_label.add_theme_constant_override("outline_size", 1)

	start_button.text = _GameData.get_copy("title_cta")
	settings_button.text = _GameData.get_copy("settings_title", "CÀI ĐẶT")
	quit_button.text = "THOÁT"

	_Theme.apply_primary_button(start_button, 14, 6)
	_Theme.apply_secondary_button(settings_button, 12, 6)
	_Theme.apply_secondary_button(quit_button, 12, 6)

	controls_hint.text = "A/D: Đi | Space: Nhảy | Shift: Trượt | J/LMB: Đánh | K/RMB: Đỡ | U: Khấn | I: Đạn Máu | F: Bình | E: Dùng | Esc: Dừng"
	controls_hint.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)


func _on_start_pressed() -> void:
	var rm := get_node_or_null("/root/RunManager")
	if rm != null and rm.has_method("start_run"):
		rm.start_run()
	get_tree().change_scene_to_file(BIOME1_SCENE_PATH)


func _on_settings_pressed() -> void:
	if settings_menu == null:
		return
	if is_instance_valid(_save_manager_override) and settings_menu.has_method("set_save_manager"):
		settings_menu.call("set_save_manager", _save_manager_override)
	if settings_menu.has_method("open_menu"):
		settings_menu.call("open_menu")
	else:
		settings_menu.visible = true


func _on_settings_closed() -> void:
	refresh_best_run()
	if is_inside_tree():
		settings_button.call_deferred("grab_focus")


func _on_quit_pressed() -> void:
	get_tree().quit()
