extends Control

## GD2 Settings Menu ("CÀI ĐẶT") — reads/writes master_volume, sfx_volume, fullscreen
## directly through SaveManager so AudioServer / DisplayServer apply and auto-save.

signal closed

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

@onready var overlay: ColorRect = $Overlay
@onready var card_panel: PanelContainer = $CenterContainer/CardPanel
@onready var title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/SubtitleLabel

@onready var master_title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/MasterRow/MasterLabel
@onready var master_slider: HSlider = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/MasterRow/MasterSlider
@onready var master_value_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/MasterRow/MasterValueLabel

@onready var sfx_title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/SfxRow/SfxLabel
@onready var sfx_slider: HSlider = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/SfxRow/SfxSlider
@onready var sfx_value_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/SfxRow/SfxValueLabel

@onready var music_title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/MusicRow/MusicLabel
@onready var music_slider: HSlider = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/MusicRow/MusicSlider
@onready var music_value_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/MusicRow/MusicValueLabel

@onready var fullscreen_title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/FullscreenRow/FullscreenLabel
@onready var fullscreen_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/FullscreenRow/FullscreenButton

@onready var back_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/ButtonsRow/BackButton

var _save_manager_override: Node = null
var _syncing_ui: bool = false
var _fullscreen_enabled: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_styles_and_copy()
	master_slider.value_changed.connect(_on_master_slider_changed)
	sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	if music_slider != null:
		music_slider.value_changed.connect(_on_music_slider_changed)
	fullscreen_button.pressed.connect(_on_fullscreen_pressed)
	back_button.pressed.connect(_on_back_pressed)
	visibility_changed.connect(_on_visibility_changed)
	refresh_from_save()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if (InputMap.has_action("pause") and event.is_action_pressed("pause")) or event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()


func set_save_manager(sm: Node) -> void:
	_save_manager_override = sm
	if is_inside_tree():
		refresh_from_save()


func _get_save_manager() -> Node:
	if is_instance_valid(_save_manager_override):
		return _save_manager_override
	if is_inside_tree():
		return get_node_or_null("/root/SaveManager")
	return null


func open_menu() -> void:
	refresh_from_save()
	visible = true
	if is_inside_tree():
		back_button.call_deferred("grab_focus")


func close_menu() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func refresh_from_save() -> void:
	var settings := {
		"master_volume": 0.85,
		"sfx_volume": 0.90,
		"music_volume": 0.75,
		"fullscreen": false,
	}
	var sm := _get_save_manager()
	if sm != null and sm.has_method("get_settings"):
		var loaded: Variant = sm.call("get_settings")
		if loaded is Dictionary:
			settings = loaded

	_syncing_ui = true
	var m_vol := clampf(float(settings.get("master_volume", 0.85)), 0.0, 1.0)
	var s_vol := clampf(float(settings.get("sfx_volume", 0.90)), 0.0, 1.0)
	var mu_vol := clampf(float(settings.get("music_volume", 0.75)), 0.0, 1.0)
	_fullscreen_enabled = bool(settings.get("fullscreen", false))

	if master_slider != null:
		master_slider.value = m_vol
	if sfx_slider != null:
		sfx_slider.value = s_vol
	if music_slider != null:
		music_slider.value = mu_vol
	_update_value_labels(m_vol, s_vol, mu_vol)
	_update_fullscreen_button_visual()
	_syncing_ui = false


func set_master_volume(val: float) -> void:
	var clamped := clampf(val, 0.0, 1.0)
	if master_slider != null:
		master_slider.value = clamped
	else:
		_commit_settings({"master_volume": clamped})


func set_sfx_volume(val: float) -> void:
	var clamped := clampf(val, 0.0, 1.0)
	if sfx_slider != null:
		sfx_slider.value = clamped
	else:
		_commit_settings({"sfx_volume": clamped})


func set_music_volume(val: float) -> void:
	var clamped := clampf(val, 0.0, 1.0)
	if music_slider != null:
		if is_equal_approx(music_slider.value, clamped):
			_update_value_labels(float(master_slider.value), float(sfx_slider.value), clamped)
			_commit_settings({"music_volume": clamped})
		else:
			music_slider.value = clamped
	else:
		_commit_settings({"music_volume": clamped})


func set_fullscreen_enabled(enabled: bool) -> void:
	_fullscreen_enabled = enabled
	_update_fullscreen_button_visual()
	_commit_settings({"fullscreen": _fullscreen_enabled})


func _on_master_slider_changed(new_val: float) -> void:
	if _syncing_ui:
		return
	var clamped := clampf(new_val, 0.0, 1.0)
	var mu_vol := float(music_slider.value) if music_slider != null else 0.75
	_update_value_labels(clamped, float(sfx_slider.value), mu_vol)
	_commit_settings({"master_volume": clamped})


func _on_sfx_slider_changed(new_val: float) -> void:
	if _syncing_ui:
		return
	var clamped := clampf(new_val, 0.0, 1.0)
	var mu_vol := float(music_slider.value) if music_slider != null else 0.75
	_update_value_labels(float(master_slider.value), clamped, mu_vol)
	_commit_settings({"sfx_volume": clamped})


func _on_music_slider_changed(new_val: float) -> void:
	if _syncing_ui:
		return
	var clamped := clampf(new_val, 0.0, 1.0)
	_update_value_labels(float(master_slider.value), float(sfx_slider.value), clamped)
	_commit_settings({"music_volume": clamped})


func _on_fullscreen_pressed() -> void:
	_fullscreen_enabled = not _fullscreen_enabled
	_update_fullscreen_button_visual()
	_commit_settings({"fullscreen": _fullscreen_enabled})


func _on_back_pressed() -> void:
	close_menu()


func _on_visibility_changed() -> void:
	if visible and is_inside_tree():
		refresh_from_save()
		back_button.call_deferred("grab_focus")


func _commit_settings(patch: Dictionary) -> void:
	var sm := _get_save_manager()
	if sm != null and sm.has_method("set_settings"):
		sm.call("set_settings", patch, true)


func _update_value_labels(m_vol: float, s_vol: float, mu_vol: float = 0.75) -> void:
	if master_value_label != null:
		master_value_label.text = "%d%%" % roundi(m_vol * 100.0)
	if sfx_value_label != null:
		sfx_value_label.text = "%d%%" % roundi(s_vol * 100.0)
	if music_value_label != null:
		music_value_label.text = "%d%%" % roundi(mu_vol * 100.0)


func _update_fullscreen_button_visual() -> void:
	if fullscreen_button == null:
		return
	fullscreen_button.text = "BẬT" if _fullscreen_enabled else "TẮT"
	if _fullscreen_enabled:
		_Theme.apply_primary_button(fullscreen_button, 10, 3)
	else:
		_Theme.apply_secondary_button(fullscreen_button, 10, 3)


func _apply_styles_and_copy() -> void:
	overlay.color = Color(_Theme.COL_BG_ABYSS, 0.85)
	card_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, 1, 12, 10)
	)

	title_label.text = _GameData.get_copy("settings_title", "CÀI ĐẶT")
	title_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	title_label.add_theme_constant_override("outline_size", 1)

	subtitle_label.text = "SETTINGS"
	subtitle_label.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)

	for lbl in [master_title_label, sfx_title_label, music_title_label, fullscreen_title_label]:
		if lbl == null:
			continue
		lbl.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)
		lbl.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		lbl.add_theme_constant_override("outline_size", 1)

	master_title_label.text = "Âm lượng tổng"
	sfx_title_label.text = "Âm lượng hiệu ứng"
	if music_title_label != null:
		music_title_label.text = "Âm lượng nhạc"
	fullscreen_title_label.text = "Toàn màn hình"

	for v_lbl in [master_value_label, sfx_value_label, music_value_label]:
		if v_lbl == null:
			continue
		v_lbl.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
		v_lbl.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		v_lbl.add_theme_constant_override("outline_size", 1)

	_style_slider(master_slider)
	_style_slider(sfx_slider)
	_style_slider(music_slider)

	back_button.text = "QUAY LẠI"
	_Theme.apply_primary_button(back_button, 14, 5)
	_update_fullscreen_button_visual()


func _style_slider(slider: HSlider) -> void:
	if slider == null:
		return
	var track_bg := _Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_STONE_RIM, 1, 0, 3)
	var fill_area := _Theme.make_panel_style(_Theme.COL_TORCH_MID, _Theme.COL_TORCH_CORE, 1, 0, 3)
	var fill_hi := _Theme.make_panel_style(_Theme.COL_TORCH_CORE, _Theme.COL_TORCH_CORE, 1, 0, 3)
	slider.add_theme_stylebox_override("slider", track_bg)
	slider.add_theme_stylebox_override("grabber_area", fill_area)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hi)
