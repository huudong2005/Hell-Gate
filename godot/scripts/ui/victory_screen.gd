extends Control

## GD1 Victory Screen ("VƯỢT QUA NGỤC TỐI") — shown when RunState.VICTORY.

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

const BIOME1_SCENE_PATH := "res://scenes/Biome1.tscn"
const MAIN_MENU_SCENE_PATH := "res://scenes/MainMenu.tscn"

@onready var overlay: ColorRect = $Overlay
@onready var card_panel: PanelContainer = $CenterContainer/CardPanel
@onready var title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/SubtitleLabel
@onready var body_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/BodyLabel
@onready var stats_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/StatsLabel
@onready var replay_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/ButtonsRow/ReplayButton
@onready var main_menu_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/ButtonsRow/MainMenuButton


var _run_manager_override: Node = null


func _ready() -> void:
	_apply_styles_and_copy()
	refresh_stats()
	replay_button.pressed.connect(_on_replay_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	visibility_changed.connect(_on_visibility_changed)
	if visible:
		replay_button.grab_focus()


func set_run_manager(rm: Node) -> void:
	_run_manager_override = rm
	if is_inside_tree():
		refresh_stats()


func _get_run_manager() -> Node:
	if is_instance_valid(_run_manager_override):
		return _run_manager_override
	if is_inside_tree():
		return get_node_or_null("/root/RunManager")
	return null


func refresh_stats() -> void:
	var rm := _get_run_manager()
	var total_sec := 0.0
	var kills := 0
	var biome_id := 1
	var cleared := 0
	if rm != null:
		total_sec = float(rm.get("run_time"))
		kills = int(rm.get("enemies_killed"))
		biome_id = maxi(1, int(rm.get("current_biome")))
		if rm.get("biomes_cleared") != null:
			cleared = int(rm.get("biomes_cleared"))
	var mins := int(total_sec) / 60
	var secs := fmod(total_sec, 60.0)
	if biome_id >= 3 or cleared >= 3:
		title_label.text = _GameData.get_copy("biome3_victory_title", "PHÁ TAN CỔNG ĐỊA NGỤC")
		subtitle_label.text = _GameData.get_copy("biome3_victory_subtitle", "CURSE BROKEN — HELL GATE UNSEALED")
		body_label.text = _GameData.get_copy("biome3_victory_body")
		replay_button.text = _GameData.get_copy("biome3_victory_cta", "CHƠI LẠI")
		var cleared_display := clampi(maxi(cleared, biome_id), 1, _GameData.MAX_BIOME)
		stats_label.text = "Vượt: %d/%d Tầng   |   Thời gian: %02d:%04.1f   |   Quái đã hạ: %d" % [cleared_display, _GameData.MAX_BIOME, mins, secs, kills]
	elif biome_id == 2:
		title_label.text = _GameData.get_copy("biome2_victory_title")
		subtitle_label.text = _GameData.get_copy("biome2_victory_subtitle")
		body_label.text = _GameData.get_copy("biome2_victory_body")
		replay_button.text = _GameData.get_copy("victory_cta")
		stats_label.text = "Thời gian: %02d:%04.1f   |   Quái đã hạ: %d" % [mins, secs, kills]
	else:
		title_label.text = _GameData.get_copy("victory_title")
		subtitle_label.text = _GameData.get_copy("victory_subtitle")
		body_label.text = _GameData.get_copy("victory_body")
		replay_button.text = _GameData.get_copy("victory_cta")
		stats_label.text = "Thời gian: %02d:%04.1f   |   Quái đã hạ: %d" % [mins, secs, kills]


func _apply_styles_and_copy() -> void:
	overlay.color = Color(_Theme.COL_BG_ABYSS, 0.80) # #070910cc
	card_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_TORCH_CORE, 1, 14, 12)
	)

	title_label.text = _GameData.get_copy("victory_title")
	title_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	title_label.add_theme_constant_override("outline_size", 1)

	subtitle_label.text = _GameData.get_copy("victory_subtitle")
	subtitle_label.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)

	body_label.text = _GameData.get_copy("victory_body")
	body_label.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)

	stats_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)

	replay_button.text = _GameData.get_copy("victory_cta")
	main_menu_button.text = "VỀ MÀN HÌNH CHÍNH"

	_Theme.apply_primary_button(replay_button, 12, 5)
	_Theme.apply_secondary_button(main_menu_button, 10, 5)


func _on_visibility_changed() -> void:
	if visible:
		refresh_stats()
		if is_inside_tree():
			replay_button.call_deferred("grab_focus")


func _on_replay_pressed() -> void:
	var rm := get_node_or_null("/root/RunManager")
	if rm != null and rm.has_method("reset_run"):
		rm.reset_run(true)
	get_tree().change_scene_to_file(BIOME1_SCENE_PATH)


func _on_main_menu_pressed() -> void:
	var rm := get_node_or_null("/root/RunManager")
	if rm != null and rm.has_method("reset_run"):
		rm.reset_run(false)
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
