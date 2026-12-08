extends Control

## GD1 Title Screen ("HELL GATE") — transitions into Biome1.tscn via RunManager.start_run().

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

const BIOME1_SCENE_PATH := "res://scenes/Biome1.tscn"

@onready var overlay: ColorRect = $Overlay
@onready var title_label: Label = $CenterContainer/VBoxContainer/TitleLabel
@onready var tagline_label: Label = $CenterContainer/VBoxContainer/TaglineLabel
@onready var start_button: Button = $CenterContainer/VBoxContainer/ButtonsRow/StartButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/ButtonsRow/QuitButton
@onready var controls_hint: Label = $ControlsHint


func _ready() -> void:
	_apply_styles_and_copy()
	start_button.pressed.connect(_on_start_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	start_button.grab_focus()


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

	start_button.text = _GameData.get_copy("title_cta")
	quit_button.text = "THOÁT"

	_Theme.apply_primary_button(start_button, 14, 6)
	_Theme.apply_secondary_button(quit_button, 12, 6)

	controls_hint.text = "A/D: Di chuyển  |  Space: Nhảy (x2)  |  Shift: Né  |  J/LMB: Đánh  |  1-4, Q/Tab: Đổi vũ khí  |  E: Tương tác"
	controls_hint.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)


func _on_start_pressed() -> void:
	var rm := get_node_or_null("/root/RunManager")
	if rm != null and rm.has_method("start_run"):
		rm.start_run()
	get_tree().change_scene_to_file(BIOME1_SCENE_PATH)


func _on_quit_pressed() -> void:
	get_tree().quit()
