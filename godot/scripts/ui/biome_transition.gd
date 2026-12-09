extends Control

## GD2 Biome Transition Panel ("HẦM MỘ TRO TÀN") — displays the short intro card
## when advancing from Biome 1 to Biome 2, with smooth fade-out or manual dismiss.

signal transition_finished

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

@onready var overlay: ColorRect = $Overlay
@onready var card_panel: PanelContainer = $CenterContainer/CardPanel
@onready var floor_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/FloorLabel
@onready var title_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/SubtitleLabel
@onready var divider: ColorRect = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/Divider
@onready var body_label: Label = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/BodyLabel
@onready var continue_button: Button = $CenterContainer/CardPanel/MarginContainer/VBoxContainer/ButtonsRow/ContinueButton

var _hold_left: float = 0.0
var _fade_left: float = 0.0
const FADE_DURATION: float = 0.45


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_styles()
	continue_button.pressed.connect(dismiss)


func _process(delta: float) -> void:
	if not visible:
		return
	if _hold_left > 0.0:
		_hold_left = maxf(0.0, _hold_left - delta)
		return
	if _fade_left > 0.0:
		_fade_left = maxf(0.0, _fade_left - delta)
		modulate = Color(1.0, 1.0, 1.0, _fade_left / FADE_DURATION)
		if _fade_left <= 0.0:
			_finish()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept") or (InputMap.has_action("interact") and event.is_action_pressed("interact")):
		dismiss()
		get_viewport().set_input_as_handled()


func play_intro(biome_id: int = 2, duration: float = 2.4) -> void:
	var info := _GameData.get_biome_info(biome_id)
	var default_title := "NGỤC TỐI"
	var default_sub := "THE FORSAKEN GAOL"
	if biome_id == 2:
		default_title = "HẦM MỘ TRO TÀN"
		default_sub = "THE ASHEN CATACOMBS"
	elif biome_id >= 3:
		default_title = "THÁNH ĐIỆN LÒ NGỤC"
		default_sub = "THE INFERNAL SANCTUM"
	var title_str := str(info.get("name_vi", default_title)).to_upper()
	var sub_str := str(info.get("name_en", default_sub)).to_upper()
	var body_key := "biome%d_intro" % clampi(biome_id, 1, _GameData.MAX_BIOME)
	var body_str := _GameData.get_copy(body_key, _GameData.get_copy("biome1_intro", ""))

	floor_label.text = "TẦNG %d" % biome_id
	title_label.text = title_str
	subtitle_label.text = sub_str
	body_label.text = body_str

	modulate = Color.WHITE
	visible = true
	_hold_left = maxf(0.4, duration)
	_fade_left = FADE_DURATION
	if is_inside_tree():
		continue_button.call_deferred("grab_focus")


func dismiss() -> void:
	if not visible:
		return
	_finish()


func _finish() -> void:
	visible = false
	modulate = Color.WHITE
	_hold_left = 0.0
	_fade_left = 0.0
	transition_finished.emit()


func _apply_styles() -> void:
	overlay.color = Color(_Theme.COL_BG_ABYSS, 0.92)
	card_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_TORCH_MID, 1, 14, 10)
	)
	floor_label.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)
	title_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	title_label.add_theme_constant_override("outline_size", 1)
	subtitle_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
	divider.color = _Theme.COL_STONE_RIM
	body_label.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)
	continue_button.text = "TIẾP TỤC"
	_Theme.apply_primary_button(continue_button, 12, 4)
