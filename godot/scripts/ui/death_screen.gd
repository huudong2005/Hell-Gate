extends Control

## GD1 Death Screen ("ÁNH LỬA ĐÃ TẮT") — shown when RunState.GAME_OVER.

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

const BIOME1_SCENE_PATH := "res://scenes/Biome1.tscn"
const MAIN_MENU_SCENE_PATH := "res://scenes/MainMenu.tscn"

@onready var overlay: ColorRect = $Overlay
@onready var card_panel: PanelContainer = $CenterContainer/CardPanel
@onready var title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/SubtitleLabel
@onready var body_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/BodyLabel
@onready var retry_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/ButtonsRow/RetryButton
@onready var main_menu_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/ButtonsRow/MainMenuButton


func _ready() -> void:
	_apply_styles_and_copy()
	retry_button.pressed.connect(_on_retry_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	visibility_changed.connect(_on_visibility_changed)
	if visible:
		retry_button.grab_focus()


func _apply_styles_and_copy() -> void:
	overlay.color = Color(_Theme.COL_BG_ABYSS, 0.85) # #070910d9
	card_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_BLOOD_DEEP, 1, 14, 12)
	)

	title_label.text = _GameData.get_copy("death_title")
	title_label.add_theme_color_override("font_color", _Theme.COL_BLOOD_BRIGHT)
	title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	title_label.add_theme_constant_override("outline_size", 1)

	subtitle_label.text = _GameData.get_copy("death_subtitle")
	subtitle_label.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)

	body_label.text = _GameData.get_copy("death_body")
	body_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)

	retry_button.text = _GameData.get_copy("death_cta")
	main_menu_button.text = "VỀ MÀN HÌNH CHÍNH"

	_Theme.apply_primary_button(retry_button, 12, 5)
	_Theme.apply_secondary_button(main_menu_button, 10, 5)


func _on_visibility_changed() -> void:
	if visible and is_inside_tree():
		retry_button.call_deferred("grab_focus")


func _on_retry_pressed() -> void:
	var rm := get_node_or_null("/root/RunManager")
	if rm != null and rm.has_method("reset_run"):
		rm.reset_run(true)
	get_tree().change_scene_to_file(BIOME1_SCENE_PATH)


func _on_main_menu_pressed() -> void:
	var rm := get_node_or_null("/root/RunManager")
	if rm != null and rm.has_method("reset_run"):
		rm.reset_run(false)
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
