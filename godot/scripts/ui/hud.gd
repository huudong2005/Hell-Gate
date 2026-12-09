extends CanvasLayer

## GD1–GD5 In-Game HUD (480x270 pixel-art crisp layout per docs/DESIGN.md §9 & §10, GAME-DESIGN.md §25).
## Connects to RunManager & SaveManager signals for HP, Fervour (0..100), Torch (3 tiers),
## fixed 1-sword Kiếm Gác Ngục slot, Bile Flasks ([F] X/Y), Sword Heart, Prayer ([U]),
## 4 Rosary Beads slots, Cells, Biome/Room, Boss Health Bar, and all Overlays.

signal pause_opened
signal pause_closed
signal shop_opened
signal shop_closed
signal mutation_opened
signal mutation_closed

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

const WEAPONS_ICONS_PATH := "res://art/weapons_icons.png"
const GREATSWORD_ICON_PATH := "res://art/icon_greatsword.png"
const CELL_ORB_PATH := "res://art/cell_orb.png"

const MUTATION_ICON_PATHS := {
	"ember_heart": "res://art/icon_mut_flame.png",
	"blood_ignite": "res://art/icon_mut_blood.png",
	"shadow_step": "res://art/icon_mut_ash.png",
}

const BOSS_PHASE_QUOTES := {
	1: "Ánh lửa nhỏ nhoi... cũng dám bước vào ngục giam của ta sao?",
	2: "Xiềng xích đã nứt — hãy nếm lửa tro của kẻ bất tử!",
	3: "Ngọn đuốc chưa tắt... thì tro tàn này sẽ nuốt chửng ngươi!",
}

const HP_BAR_INNER_W := 102.0
const FERVOUR_BAR_INNER_W := 94.0
const TORCH_BAR_INNER_W := 94.0
const ELITE_BAR_INNER_W := 218.0
const BOSS_BAR_INNER_W := 228.0
const BANNER_FADE_DURATION := 0.45

const PRAYER_SHORT_NAMES := {
	"prayer_light_pillar": "Thánh Trụ",
	"prayer_twin_lightning": "Song Lôi",
	"prayer_aegis": "Thánh Giáp",
}

const HEART_SHORT_NAMES := {
	"heart_hellfire": "Lửa Ngục",
	"heart_blood": "Huyết Tế",
	"heart_stone": "Hắc Diện",
}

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

@onready var root_control: Control = $RootControl

# Top-left bars
@onready var hp_frame: ColorRect = $RootControl/TopLeftMargin/TopLeftVBox/HpRow/HpFrame
@onready var hp_fill: ColorRect = $RootControl/TopLeftMargin/TopLeftVBox/HpRow/HpFrame/HpFill
@onready var hp_highlight: ColorRect = $RootControl/TopLeftMargin/TopLeftVBox/HpRow/HpFrame/HpFill/HpHighlight
@onready var hp_label: Label = $RootControl/TopLeftMargin/TopLeftVBox/HpRow/HpLabel

@onready var fervour_frame: ColorRect = $RootControl/TopLeftMargin/TopLeftVBox/FervourRow/FervourFrame
@onready var fervour_fill: ColorRect = $RootControl/TopLeftMargin/TopLeftVBox/FervourRow/FervourFrame/FervourFill
@onready var fervour_highlight: ColorRect = $RootControl/TopLeftMargin/TopLeftVBox/FervourRow/FervourFrame/FervourFill/FervourHighlight
@onready var fervour_label: Label = $RootControl/TopLeftMargin/TopLeftVBox/FervourRow/FervourLabel

@onready var torch_frame: ColorRect = $RootControl/TopLeftMargin/TopLeftVBox/TorchRow/TorchFrame
@onready var torch_fill: ColorRect = $RootControl/TopLeftMargin/TopLeftVBox/TorchRow/TorchFrame/TorchFill
@onready var torch_label: Label = $RootControl/TopLeftMargin/TopLeftVBox/TorchRow/TorchLabel

@onready var elite_status_dot: ColorRect = $RootControl/TopLeftMargin/TopLeftVBox/EliteStatusRow/EliteDot
@onready var elite_status_label: Label = $RootControl/TopLeftMargin/TopLeftVBox/EliteStatusRow/EliteStatusLabel
@onready var active_mutations_row: HBoxContainer = $RootControl/TopLeftMargin/TopLeftVBox/ActiveMutationsRow

# Top-right Cells & Biome/Room
@onready var biome_room_label: Label = $RootControl/TopRightMargin/TopRightVBox/BiomeRoomLabel
@onready var cell_icon: TextureRect = $RootControl/TopRightMargin/TopRightVBox/CellsRow/CellIcon
@onready var cells_label: Label = $RootControl/TopRightMargin/TopRightVBox/CellsRow/CellsLabel

# Bottom-left single sword + Flasks & Sword Heart
@onready var weapon_name_label: Label = $RootControl/BottomLeftMargin/WeaponVBox/WeaponNameLabel
@onready var weapon_slots_row: HBoxContainer = $RootControl/BottomLeftMargin/WeaponVBox/WeaponSlotsRow
@onready var flask_panel: PanelContainer = $RootControl/GearBadgesRow/FlaskPanel
@onready var flask_label: Label = $RootControl/GearBadgesRow/FlaskPanel/FlaskLabel
@onready var heart_panel: PanelContainer = $RootControl/GearBadgesRow/HeartPanel
@onready var heart_label: Label = $RootControl/GearBadgesRow/HeartPanel/HeartLabel
@onready var weapon_slot5_holder: Control = $RootControl/WeaponSlot5Holder

# Bottom-right Prayer & 4 Rosary Beads
@onready var prayer_panel: PanelContainer = $RootControl/BottomRightMargin/BottomRightVBox/PrayerPanel
@onready var prayer_key_label: Label = $RootControl/BottomRightMargin/BottomRightVBox/PrayerPanel/PrayerRow/PrayerKeyLabel
@onready var prayer_name_label: Label = $RootControl/BottomRightMargin/BottomRightVBox/PrayerPanel/PrayerRow/PrayerNameLabel
@onready var beads_title_label: Label = $RootControl/BottomRightMargin/BottomRightVBox/BeadsRow/BeadsTitleLabel
@onready var beads_slots_row: HBoxContainer = $RootControl/BottomRightMargin/BottomRightVBox/BeadsRow/BeadsSlotsRow

# Top-center banner & Lore popup
@onready var banner_anchor: Control = $RootControl/BannerAnchor
@onready var banner_panel: PanelContainer = $RootControl/BannerAnchor/BannerPanel
@onready var banner_title_label: Label = $RootControl/BannerAnchor/BannerPanel/MarginContainer/VBoxContainer/BannerTitle
@onready var banner_body_label: Label = $RootControl/BannerAnchor/BannerPanel/MarginContainer/VBoxContainer/BannerBody

@onready var lore_panel: PanelContainer = $RootControl/LorePanel
@onready var lore_tag_label: Label = $RootControl/LorePanel/MarginContainer/VBoxContainer/HeaderRow/LoreTagLabel
@onready var lore_title_label: Label = $RootControl/LorePanel/MarginContainer/VBoxContainer/HeaderRow/LoreTitleLabel
@onready var lore_close_button: Button = $RootControl/LorePanel/MarginContainer/VBoxContainer/HeaderRow/LoreCloseButton
@onready var lore_divider: ColorRect = $RootControl/LorePanel/MarginContainer/VBoxContainer/LoreDivider
@onready var lore_body_label: Label = $RootControl/LorePanel/MarginContainer/VBoxContainer/LoreBodyLabel

@onready var boss_death_quote_panel: PanelContainer = $RootControl/BossDeathQuotePanel
@onready var boss_death_quote_label: Label = $RootControl/BossDeathQuotePanel/MarginContainer/BossDeathQuoteLabel

# Interaction prompt
@onready var prompt_panel: PanelContainer = $RootControl/PromptPanel
@onready var prompt_label: Label = $RootControl/PromptPanel/MarginContainer/PromptLabel

# Bottom-center Elite bar (GD1 / Biome 2 Elite)
@onready var elite_bar_box: VBoxContainer = $RootControl/EliteBarBox
@onready var elite_name_label: Label = $RootControl/EliteBarBox/EliteNameLabel
@onready var elite_bar_frame: ColorRect = $RootControl/EliteBarBox/EliteBarFrame
@onready var elite_bar_fill: ColorRect = $RootControl/EliteBarBox/EliteBarFrame/EliteBarFill
@onready var elite_bar_highlight: ColorRect = $RootControl/EliteBarBox/EliteBarFrame/EliteBarFill/EliteBarHighlight

# Bottom-center Boss bar (GD2 Boss Malakor)
@onready var boss_bar_box: VBoxContainer = $RootControl/BossBarBox
@onready var boss_quote_label: Label = $RootControl/BossBarBox/BossQuoteLabel
@onready var boss_name_label: Label = $RootControl/BossBarBox/BossHeaderRow/BossNameLabel
@onready var boss_phase_label: Label = $RootControl/BossBarBox/BossHeaderRow/BossPhaseLabel
@onready var boss_bar_frame: ColorRect = $RootControl/BossBarBox/BossBarFrame
@onready var boss_bar_fill: ColorRect = $RootControl/BossBarBox/BossBarFrame/BossBarFill
@onready var boss_bar_highlight: ColorRect = $RootControl/BossBarBox/BossBarFrame/BossBarFill/BossBarHighlight
@onready var boss_phase_mark_65: ColorRect = $RootControl/BossBarBox/BossBarFrame/PhaseMark65
@onready var boss_phase_mark_30: ColorRect = $RootControl/BossBarBox/BossBarFrame/PhaseMark30

# Overlays
@onready var biome_transition: Control = $RootControl/BiomeTransition
@onready var shop_overlay: Control = $RootControl/ShopOverlay
@onready var mutation_overlay: Control = $RootControl/MutationOverlay
@onready var pause_menu: Control = $RootControl/PauseMenu
@onready var settings_menu: Control = $RootControl/SettingsMenu
@onready var death_screen: Control = $RootControl/DeathScreen
@onready var victory_screen: Control = $RootControl/VictoryScreen
@onready var debug_overlay: Control = $RootControl/DebugOverlay

var _slot_panels: Array[Panel] = []
var _slot_active_styles: Array[StyleBoxFlat] = []
var _bead_slot_panels: Array[Panel] = []
var _bead_slot_labels: Array[Label] = []

var _fervour_current: float = 0.0
var _fervour_max: float = 100.0
var _equipped_prayer_id: String = ""
var _equipped_heart_id: String = ""
var _flasks_current: int = 2
var _flasks_max: int = 2
var _equipped_beads: Array[String] = []

var _torch_percent: float = 100.0
var _torch_tier: int = 2
var _flash_elapsed: float = 0.0

var _banner_hold_left: float = 0.0
var _banner_fade_left: float = 0.0
var _lore_hold_left: float = 0.0
var _lore_fade_left: float = 0.0
var _boss_death_quote_hold_left: float = 0.0
var _boss_death_quote_fade_left: float = 0.0

var _custom_prompt_active: bool = false
var _custom_prompt_text: String = ""
var _custom_prompt_world_pos: Vector2 = Vector2.ZERO
var _custom_prompt_has_world_pos: bool = false

var _elite_engaged: bool = false
var _elite_hp: int = 260
var _elite_max_hp: int = 260
var _elite_frenzy: bool = false
var _elite_name_override: String = ""

var _boss_engaged: bool = false
var _boss_id: String = "malakor"
var _boss_hp: int = 650
var _boss_max_hp: int = 650
var _boss_phase: int = 1
var _boss_phase_thresholds: Array[float] = [0.65, 0.30]
var _boss_quote_timer: float = 0.0

var _current_biome_id: int = 1
var _room_suffix: String = ""
var _played_biome_transition_id: int = 0
var _run_manager: Node = null
var _save_manager: Node = null


func _ready() -> void:
	add_to_group("hud")
	_setup_static_styles()
	_connect_overlay_signals()
	_connect_run_manager()
	_connect_save_manager()
	_build_weapon_slots()
	_build_bead_slots()
	_sync_from_run_manager()
	call_deferred("_check_biome2_entry_transition")


func _exit_tree() -> void:
	_disconnect_run_manager()
	_disconnect_save_manager()


func _process(delta: float) -> void:
	_flash_elapsed += delta
	_update_torch_warning_flash()
	_update_banner_timer(delta)
	_update_lore_timer(delta)
	_update_boss_quote_timer(delta)
	_update_boss_death_quote_timer(delta)
	_update_prompt_display()


func _unhandled_input(event: InputEvent) -> void:
	if not InputMap.has_action("pause") or not event.is_action_pressed("pause"):
		return
	if death_screen.visible or victory_screen.visible:
		return

	if settings_menu != null and settings_menu.visible:
		close_settings_menu()
		get_viewport().set_input_as_handled()
		return
	if shop_overlay != null and shop_overlay.visible:
		close_shop_overlay()
		get_viewport().set_input_as_handled()
		return
	if mutation_overlay != null and mutation_overlay.visible:
		close_mutation_overlay()
		get_viewport().set_input_as_handled()
		return
	if pause_menu != null and pause_menu.visible:
		var pm_settings := pause_menu.get_node_or_null("SettingsMenu") as Control
		if pm_settings != null and pm_settings.visible:
			if pm_settings.has_method("close_menu"):
				pm_settings.call("close_menu")
			get_viewport().set_input_as_handled()
			return
		close_pause_menu()
		get_viewport().set_input_as_handled()
		return

	var rm := _get_run_manager()
	if rm != null and int(rm.get("run_state")) == 1:
		open_pause_menu()
		get_viewport().set_input_as_handled()


func set_run_manager(rm: Node) -> void:
	_disconnect_run_manager()
	_run_manager = rm
	if shop_overlay != null and shop_overlay.has_method("set_run_manager"):
		shop_overlay.call("set_run_manager", rm)
	if mutation_overlay != null and mutation_overlay.has_method("set_run_manager"):
		mutation_overlay.call("set_run_manager", rm)
	if pause_menu != null and pause_menu.has_method("set_run_manager"):
		pause_menu.call("set_run_manager", rm)
	if victory_screen != null and victory_screen.has_method("set_run_manager"):
		victory_screen.call("set_run_manager", rm)
	if is_inside_tree():
		_connect_run_manager()
		_build_weapon_slots()
		_sync_from_run_manager()


func set_debug_manager(dm: Node) -> void:
	if debug_overlay != null and debug_overlay.has_method("set_debug_manager"):
		debug_overlay.call("set_debug_manager", dm)


func get_debug_overlay() -> Control:
	return debug_overlay


func set_save_manager(sm: Node) -> void:
	_disconnect_save_manager()
	_save_manager = sm
	if shop_overlay != null and shop_overlay.has_method("set_save_manager"):
		shop_overlay.call("set_save_manager", sm)
	if mutation_overlay != null and mutation_overlay.has_method("set_save_manager"):
		mutation_overlay.call("set_save_manager", sm)
	if pause_menu != null and pause_menu.has_method("set_save_manager"):
		pause_menu.call("set_save_manager", sm)
	if settings_menu != null and settings_menu.has_method("set_save_manager"):
		settings_menu.call("set_save_manager", sm)
	if is_inside_tree():
		_connect_save_manager()
		_build_weapon_slots()
		_sync_from_run_manager()


func _setup_static_styles() -> void:
	hp_frame.color = _Theme.COL_STONE_RIM
	hp_frame.get_node("HpBg").color = _Theme.COL_STONE_VOID
	hp_fill.color = _Theme.COL_BLOOD_MID
	hp_highlight.color = _Theme.COL_BLOOD_BRIGHT
	hp_label.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)
	hp_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	hp_label.add_theme_constant_override("outline_size", 1)

	fervour_frame.color = _Theme.COL_STONE_RIM
	fervour_frame.get_node("FervourBg").color = _Theme.COL_STONE_VOID
	fervour_fill.color = _Theme.COL_FERVOUR_MID
	fervour_highlight.color = _Theme.COL_FERVOUR_BRIGHT
	fervour_label.add_theme_color_override("font_color", _Theme.COL_FERVOUR_BRIGHT)
	fervour_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	fervour_label.add_theme_constant_override("outline_size", 1)

	torch_frame.color = _Theme.COL_STONE_RIM
	torch_frame.get_node("TorchBg").color = _Theme.COL_STONE_VOID
	torch_fill.color = _Theme.COL_TORCH_CORE
	torch_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	torch_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	torch_label.add_theme_constant_override("outline_size", 1)

	elite_status_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	elite_status_label.add_theme_constant_override("outline_size", 1)

	biome_room_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
	biome_room_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	biome_room_label.add_theme_constant_override("outline_size", 1)

	cells_label.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
	cells_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	cells_label.add_theme_constant_override("outline_size", 1)
	var orb_tex := load(CELL_ORB_PATH) as Texture2D
	if orb_tex != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = orb_tex
		atlas.region = Rect2(0, 0, 16, 16)
		cell_icon.texture = atlas

	weapon_name_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	weapon_name_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	weapon_name_label.add_theme_constant_override("outline_size", 1)

	flask_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(Color(_Theme.COL_STONE_VOID, 0.90), _Theme.COL_BLOOD_MID, 1, 4, 2)
	)
	flask_label.add_theme_color_override("font_color", _Theme.COL_BLOOD_BRIGHT)
	flask_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	flask_label.add_theme_constant_override("outline_size", 1)

	heart_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(Color(_Theme.COL_STONE_VOID, 0.90), _Theme.COL_STONE_RIM, 1, 4, 2)
	)
	heart_label.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)
	heart_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	heart_label.add_theme_constant_override("outline_size", 1)

	prayer_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(Color(_Theme.COL_STONE_VOID, 0.90), _Theme.COL_STONE_RIM, 1, 5, 2)
	)
	prayer_key_label.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)
	prayer_key_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	prayer_key_label.add_theme_constant_override("outline_size", 1)
	prayer_name_label.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)
	prayer_name_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	prayer_name_label.add_theme_constant_override("outline_size", 1)

	beads_title_label.text = _GameData.get_copy("hud_beads_short", "KINH")
	beads_title_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
	beads_title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	beads_title_label.add_theme_constant_override("outline_size", 1)

	banner_panel.visible = false
	banner_panel.modulate = Color.WHITE
	banner_title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	banner_title_label.add_theme_constant_override("outline_size", 1)
	banner_body_label.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)
	banner_body_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	banner_body_label.add_theme_constant_override("outline_size", 1)

	if lore_panel != null:
		lore_panel.visible = false
		lore_panel.modulate = Color.WHITE
		lore_panel.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(Color(_Theme.COL_STONE_VOID, 0.92), _Theme.COL_JADE_DEEP, 1, 8, 5)
		)
	if lore_tag_label != null:
		lore_tag_label.text = "CỔ TỰ"
		lore_tag_label.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
		lore_tag_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		lore_tag_label.add_theme_constant_override("outline_size", 1)
	if lore_title_label != null:
		lore_title_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
		lore_title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		lore_title_label.add_theme_constant_override("outline_size", 1)
	if lore_close_button != null:
		_Theme.apply_secondary_button(lore_close_button, 4, 1)
		if not lore_close_button.pressed.is_connected(hide_lore):
			lore_close_button.pressed.connect(hide_lore)
	if lore_divider != null:
		lore_divider.color = _Theme.COL_STONE_RIM
	if lore_body_label != null:
		lore_body_label.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)
		lore_body_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		lore_body_label.add_theme_constant_override("outline_size", 1)

	if boss_death_quote_panel != null:
		boss_death_quote_panel.visible = false
		boss_death_quote_panel.modulate = Color.WHITE
		boss_death_quote_panel.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(Color(_Theme.COL_STONE_VOID, 0.88), _Theme.COL_TORCH_CORE, 1, 8, 3)
		)
	if boss_death_quote_label != null:
		boss_death_quote_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
		boss_death_quote_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		boss_death_quote_label.add_theme_constant_override("outline_size", 1)

	prompt_panel.visible = false
	prompt_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(Color(_Theme.COL_STONE_VOID, 0.85), _Theme.COL_TORCH_CORE, 1, 8, 3)
	)
	prompt_label.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)
	prompt_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	prompt_label.add_theme_constant_override("outline_size", 1)

	elite_bar_box.visible = false
	elite_name_label.text = "CAI NGỤC VÔ DIỆN"
	elite_name_label.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)
	elite_name_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	elite_name_label.add_theme_constant_override("outline_size", 1)
	elite_bar_frame.color = _Theme.COL_STONE_RIM
	elite_bar_frame.get_node("EliteBarBg").color = _Theme.COL_STONE_VOID
	elite_bar_fill.color = _Theme.COL_BLOOD_MID
	elite_bar_highlight.color = _Theme.COL_BLOOD_BRIGHT

	boss_bar_box.visible = false
	boss_quote_label.visible = false
	boss_quote_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	boss_quote_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	boss_quote_label.add_theme_constant_override("outline_size", 1)
	boss_name_label.text = _GameData.get_copy("boss_malakor_title", "ĐẠI CAI NGỤC MALAKOR")
	boss_name_label.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)
	boss_name_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	boss_name_label.add_theme_constant_override("outline_size", 1)
	boss_phase_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	boss_phase_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	boss_phase_label.add_theme_constant_override("outline_size", 1)
	boss_bar_frame.color = _Theme.COL_STONE_RIM
	boss_bar_frame.get_node("BossBarBg").color = _Theme.COL_STONE_VOID
	boss_bar_fill.color = _Theme.COL_BLOOD_MID
	boss_bar_highlight.color = _Theme.COL_BLOOD_BRIGHT
	boss_phase_mark_65.color = _Theme.COL_TORCH_CORE
	boss_phase_mark_30.color = _Theme.COL_TORCH_CORE
	boss_phase_mark_65.offset_left = 1.0 + roundf(BOSS_BAR_INNER_W * 0.65)
	boss_phase_mark_65.offset_right = boss_phase_mark_65.offset_left + 1.0
	boss_phase_mark_30.offset_left = 1.0 + roundf(BOSS_BAR_INNER_W * 0.30)
	boss_phase_mark_30.offset_right = boss_phase_mark_30.offset_left + 1.0

	biome_transition.visible = false
	shop_overlay.visible = false
	mutation_overlay.visible = false
	pause_menu.visible = false
	settings_menu.visible = false
	death_screen.visible = false
	victory_screen.visible = false


func _connect_overlay_signals() -> void:
	if pause_menu != null and pause_menu.has_signal("resumed"):
		pause_menu.connect("resumed", func() -> void: pause_closed.emit())
	if shop_overlay != null:
		if shop_overlay.has_signal("closed"):
			shop_overlay.connect("closed", func() -> void: shop_closed.emit())
	if mutation_overlay != null and mutation_overlay.has_signal("closed"):
		mutation_overlay.connect("closed", func() -> void: mutation_closed.emit())


func _is_hellfire_unlocked() -> bool:
	return false


func _build_weapon_slots() -> void:
	for child in weapon_slots_row.get_children():
		weapon_slots_row.remove_child(child)
		child.queue_free()
	if weapon_slot5_holder != null:
		weapon_slot5_holder.visible = false
		for child in weapon_slot5_holder.get_children():
			weapon_slot5_holder.remove_child(child)
			child.queue_free()
	_slot_panels.clear()
	_slot_active_styles.clear()

	# GĐ5: Single fixed sword slot — Kiếm Gác Ngục (no 1-5 / Q / R weapon switching)
	var sheet := load(WEAPONS_ICONS_PATH) as Texture2D
	var sword := _GameData.get_weapon(0)
	var slot_holder := Control.new()
	slot_holder.name = "WardenBladeSlot"
	slot_holder.custom_minimum_size = Vector2(20, 22)
	slot_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := Panel.new()
	panel.position = Vector2(0, 1)
	panel.size = Vector2(20, 20)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.tooltip_text = str(sword.get("name_vi", "Kiếm Gác Ngục"))

	var active_sb := _Theme.make_panel_style(_Theme.COL_STONE_MID, _Theme.COL_TORCH_CORE, 1, 0, 0)
	_slot_active_styles.append(active_sb)
	panel.add_theme_stylebox_override("panel", active_sb)

	var icon := TextureRect.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.stretch_mode = TextureRect.STRETCH_KEEP
	icon.position = Vector2(2, 2)
	icon.size = Vector2(16, 16)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if sheet != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(0, 0, 16, 16)
		icon.texture = atlas
	panel.add_child(icon)

	slot_holder.add_child(panel)
	weapon_slots_row.add_child(slot_holder)
	_slot_panels.append(panel)


func _build_bead_slots() -> void:
	if beads_slots_row == null:
		return
	for child in beads_slots_row.get_children():
		beads_slots_row.remove_child(child)
		child.queue_free()
	_bead_slot_panels.clear()
	_bead_slot_labels.clear()

	for i in range(_GameData.MAX_ROSARY_BEADS):
		var slot := Panel.new()
		slot.name = "BeadSlot%d" % i
		slot.custom_minimum_size = Vector2(14, 14)
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		slot.tooltip_text = "Ô Chuỗi Kinh %d: Trống" % (i + 1)
		slot.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, 1, 0, 0)
		)

		var lbl := Label.new()
		lbl.name = "GlyphLabel"
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 7)
		lbl.add_theme_color_override("font_color", _Theme.COL_STONE_RIM)
		lbl.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		lbl.add_theme_constant_override("outline_size", 1)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = "·"
		slot.add_child(lbl)

		beads_slots_row.add_child(slot)
		_bead_slot_panels.append(slot)
		_bead_slot_labels.append(lbl)


func get_visible_weapon_slot_count() -> int:
	return _slot_panels.size()


func get_bead_slot_count() -> int:
	return _bead_slot_panels.size()


func _get_run_manager() -> Node:
	if is_instance_valid(_run_manager):
		return _run_manager
	if not is_inside_tree():
		return null
	_run_manager = get_node_or_null("/root/RunManager")
	return _run_manager


func _get_save_manager() -> Node:
	if is_instance_valid(_save_manager):
		return _save_manager
	if not is_inside_tree():
		return null
	_save_manager = get_node_or_null("/root/SaveManager")
	return _save_manager


func _connect_run_manager() -> void:
	var rm := _get_run_manager()
	if rm == null:
		return
	if not rm.hp_changed.is_connected(_on_hp_changed):
		rm.hp_changed.connect(_on_hp_changed)
	if not rm.torch_changed.is_connected(_on_torch_changed):
		rm.torch_changed.connect(_on_torch_changed)
	if not rm.weapon_changed.is_connected(_on_weapon_changed):
		rm.weapon_changed.connect(_on_weapon_changed)
	if not rm.elite_defeated_changed.is_connected(_on_elite_defeated_changed):
		rm.elite_defeated_changed.connect(_on_elite_defeated_changed)
	if rm.has_signal("boss_defeated_changed") and not rm.boss_defeated_changed.is_connected(_on_boss_defeated_changed):
		rm.boss_defeated_changed.connect(_on_boss_defeated_changed)
	if not rm.run_state_changed.is_connected(_on_run_state_changed):
		rm.run_state_changed.connect(_on_run_state_changed)
	if not rm.banner_requested.is_connected(_on_banner_requested):
		rm.banner_requested.connect(_on_banner_requested)
	if rm.has_signal("cells_changed") and not rm.cells_changed.is_connected(_on_cells_changed):
		rm.cells_changed.connect(_on_cells_changed)
	if rm.has_signal("biome_changed") and not rm.biome_changed.is_connected(_on_biome_changed):
		rm.biome_changed.connect(_on_biome_changed)
	if rm.has_signal("mutations_changed") and not rm.mutations_changed.is_connected(_on_mutations_changed):
		rm.mutations_changed.connect(_on_mutations_changed)
	if rm.has_signal("fervour_changed") and not rm.fervour_changed.is_connected(_on_fervour_changed):
		rm.fervour_changed.connect(_on_fervour_changed)
	if rm.has_signal("prayer_changed") and not rm.prayer_changed.is_connected(_on_prayer_changed):
		rm.prayer_changed.connect(_on_prayer_changed)
	if rm.has_signal("heart_changed") and not rm.heart_changed.is_connected(_on_heart_changed):
		rm.heart_changed.connect(_on_heart_changed)
	if rm.has_signal("flasks_changed") and not rm.flasks_changed.is_connected(_on_flasks_changed):
		rm.flasks_changed.connect(_on_flasks_changed)
	if rm.has_signal("beads_changed") and not rm.beads_changed.is_connected(_on_beads_changed):
		rm.beads_changed.connect(_on_beads_changed)


func _disconnect_run_manager() -> void:
	if not is_instance_valid(_run_manager):
		_run_manager = null
		return
	if _run_manager.hp_changed.is_connected(_on_hp_changed):
		_run_manager.hp_changed.disconnect(_on_hp_changed)
	if _run_manager.torch_changed.is_connected(_on_torch_changed):
		_run_manager.torch_changed.disconnect(_on_torch_changed)
	if _run_manager.weapon_changed.is_connected(_on_weapon_changed):
		_run_manager.weapon_changed.disconnect(_on_weapon_changed)
	if _run_manager.elite_defeated_changed.is_connected(_on_elite_defeated_changed):
		_run_manager.elite_defeated_changed.disconnect(_on_elite_defeated_changed)
	if _run_manager.has_signal("boss_defeated_changed") and _run_manager.boss_defeated_changed.is_connected(_on_boss_defeated_changed):
		_run_manager.boss_defeated_changed.disconnect(_on_boss_defeated_changed)
	if _run_manager.run_state_changed.is_connected(_on_run_state_changed):
		_run_manager.run_state_changed.disconnect(_on_run_state_changed)
	if _run_manager.banner_requested.is_connected(_on_banner_requested):
		_run_manager.banner_requested.disconnect(_on_banner_requested)
	if _run_manager.has_signal("cells_changed") and _run_manager.cells_changed.is_connected(_on_cells_changed):
		_run_manager.cells_changed.disconnect(_on_cells_changed)
	if _run_manager.has_signal("biome_changed") and _run_manager.biome_changed.is_connected(_on_biome_changed):
		_run_manager.biome_changed.disconnect(_on_biome_changed)
	if _run_manager.has_signal("mutations_changed") and _run_manager.mutations_changed.is_connected(_on_mutations_changed):
		_run_manager.mutations_changed.disconnect(_on_mutations_changed)
	if _run_manager.has_signal("fervour_changed") and _run_manager.fervour_changed.is_connected(_on_fervour_changed):
		_run_manager.fervour_changed.disconnect(_on_fervour_changed)
	if _run_manager.has_signal("prayer_changed") and _run_manager.prayer_changed.is_connected(_on_prayer_changed):
		_run_manager.prayer_changed.disconnect(_on_prayer_changed)
	if _run_manager.has_signal("heart_changed") and _run_manager.heart_changed.is_connected(_on_heart_changed):
		_run_manager.heart_changed.disconnect(_on_heart_changed)
	if _run_manager.has_signal("flasks_changed") and _run_manager.flasks_changed.is_connected(_on_flasks_changed):
		_run_manager.flasks_changed.disconnect(_on_flasks_changed)
	if _run_manager.has_signal("beads_changed") and _run_manager.beads_changed.is_connected(_on_beads_changed):
		_run_manager.beads_changed.disconnect(_on_beads_changed)
	_run_manager = null


func _connect_save_manager() -> void:
	var sm := _get_save_manager()
	if sm == null:
		return
	if sm.has_signal("meta_changed") and not sm.is_connected("meta_changed", _on_meta_changed):
		sm.connect("meta_changed", _on_meta_changed)


func _disconnect_save_manager() -> void:
	if not is_instance_valid(_save_manager):
		_save_manager = null
		return
	if _save_manager.has_signal("meta_changed") and _save_manager.is_connected("meta_changed", _on_meta_changed):
		_save_manager.disconnect("meta_changed", _on_meta_changed)
	_save_manager = null


func _sync_from_run_manager() -> void:
	var rm := _get_run_manager()
	if rm == null:
		_on_hp_changed(_GameData.PLAYER_MAX_HP, _GameData.PLAYER_MAX_HP)
		_on_fervour_changed(0.0, _GameData.MAX_FERVOUR)
		_on_torch_changed(_GameData.TORCH_MAX_FUEL, _GameData.TORCH_MAX_FUEL, 2)
		_on_weapon_changed(0, _GameData.get_weapon(0))
		_on_flasks_changed(_GameData.BASE_MAX_FLASKS, _GameData.BASE_MAX_FLASKS)
		_on_prayer_changed("")
		_on_heart_changed("")
		_on_beads_changed([])
		_refresh_elite_status(false)
		_on_cells_changed(0, 0)
		_refresh_biome_room_label(1)
		_on_mutations_changed([], {})
		return

	_on_hp_changed(int(rm.get("player_hp")), int(rm.get("max_hp")))
	_on_fervour_changed(float(rm.get("fervour")), float(rm.get("max_fervour")))
	var tier := int(rm.call("get_torch_tier")) if rm.has_method("get_torch_tier") else 2
	_on_torch_changed(float(rm.get("torch_fuel")), float(rm.get("max_torch_fuel")), tier)

	var cur_weapon: Dictionary = rm.call("get_current_weapon") if rm.has_method("get_current_weapon") else _GameData.get_weapon(0)
	_on_weapon_changed(0, cur_weapon)
	_on_flasks_changed(int(rm.get("flasks")), int(rm.get("max_flasks")))
	_on_prayer_changed(str(rm.get("equipped_prayer")))
	_on_heart_changed(str(rm.get("equipped_heart")))
	var beads: Array[String] = []
	if rm.get("equipped_beads") is Array:
		for b in rm.get("equipped_beads"):
			beads.append(str(b))
	_on_beads_changed(beads)

	var biome_id := maxi(1, int(rm.get("current_biome")))
	_current_biome_id = biome_id
	_boss_id = "azrael" if biome_id >= 3 else "malakor"
	_boss_phase_thresholds = _get_boss_phase_thresholds(_boss_id)
	_apply_boss_phase_marks(_boss_phase_thresholds)
	if biome_id < 2:
		_played_biome_transition_id = 0
		_elite_name_override = ""
	_refresh_biome_room_label(biome_id)

	_refresh_elite_status(_is_elite_defeated())

	var run_c := int(rm.get("run_cells"))
	var meta_c := int(rm.call("get_meta_cells")) if rm.has_method("get_meta_cells") else 0
	_on_cells_changed(run_c, meta_c)

	var muts: Array[String] = []
	if rm.get("active_mutations") is Array:
		for m in rm.get("active_mutations"):
			muts.append(str(m))
	_on_mutations_changed(muts, {})

	var state := int(rm.get("run_state"))
	_apply_run_state_overlays(state)

	if state == 1 and biome_id >= 2 and _played_biome_transition_id != biome_id:
		_played_biome_transition_id = biome_id
		play_biome_transition(biome_id)
	# When MainMenu calls RunManager.start_run() before changing scene to Biome1,
	# HUD mounts right after banner_requested fired. Show the intro banner cleanly.
	elif state == 1 and biome_id == 1 and float(rm.get("run_time")) < 0.35:
		show_banner(
			_GameData.get_copy("biome1_title"),
			_GameData.get_copy("biome1_intro"),
			3.5,
			"biome_intro"
		)


func _on_meta_changed(_data: Dictionary) -> void:
	pass


func _on_hp_changed(current_hp: int, max_hp: int) -> void:
	if not is_inside_tree():
		return
	var safe_max := maxi(1, max_hp)
	var ratio := clampf(float(current_hp) / float(safe_max), 0.0, 1.0)
	hp_fill.size.x = roundf(HP_BAR_INNER_W * ratio)
	hp_fill.visible = current_hp > 0
	hp_label.text = "%d/%d" % [maxi(0, current_hp), safe_max]


func _on_fervour_changed(current: float, max_val: float) -> void:
	if not is_inside_tree():
		return
	var safe_max := maxf(1.0, max_val)
	_fervour_current = clampf(current, 0.0, safe_max)
	_fervour_max = safe_max
	var ratio := _fervour_current / safe_max
	fervour_fill.size.x = roundf(FERVOUR_BAR_INNER_W * ratio)
	fervour_fill.visible = _fervour_current > 0.0
	fervour_label.text = "%d/%d" % [int(roundf(_fervour_current)), int(roundf(safe_max))]
	_refresh_prayer_display()


func _on_flasks_changed(current: int, max_val: int) -> void:
	if not is_inside_tree() or flask_label == null:
		return
	_flasks_current = maxi(0, current)
	_flasks_max = maxi(1, max_val)
	flask_label.text = "[F] %d/%d" % [_flasks_current, _flasks_max]
	var has_flask := _flasks_current > 0
	flask_label.add_theme_color_override("font_color", _Theme.COL_BLOOD_BRIGHT if has_flask else _Theme.COL_MIST_COLD)
	flask_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(
			Color(_Theme.COL_STONE_VOID, 0.90),
			_Theme.COL_BLOOD_BRIGHT if has_flask else _Theme.COL_STONE_RIM,
			1,
			4,
			2
		)
	)


func _on_prayer_changed(prayer_id: String) -> void:
	if not is_inside_tree():
		return
	_equipped_prayer_id = prayer_id.strip_edges()
	_refresh_prayer_display()


func _refresh_prayer_display() -> void:
	if prayer_panel == null or prayer_name_label == null or prayer_key_label == null:
		return
	if _equipped_prayer_id.is_empty():
		prayer_name_label.text = "Trống"
		prayer_panel.tooltip_text = "%s: Chưa trang bị" % _GameData.get_copy("hud_prayer", "CẦU NGUYỆN")
		prayer_panel.modulate = Color(0.85, 0.85, 0.85, 0.85)
		prayer_panel.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(Color(_Theme.COL_STONE_VOID, 0.90), _Theme.COL_STONE_RIM, 1, 5, 2)
		)
		prayer_key_label.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)
		prayer_name_label.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)
		return

	var spec := _GameData.get_prayer(_equipped_prayer_id)
	var full_name := str(spec.get("name_vi", _equipped_prayer_id))
	var short_name := str(PRAYER_SHORT_NAMES.get(_equipped_prayer_id, full_name))
	var cost := float(spec.get("fervour_cost", 0.0))
	var ready := _fervour_current >= cost
	prayer_name_label.text = short_name
	prayer_panel.tooltip_text = "%s (%d Nhiệt Huyết)" % [full_name, int(roundf(cost))]
	prayer_panel.modulate = Color.WHITE if ready else Color(0.75, 0.75, 0.82, 0.90)
	prayer_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(
			_Theme.COL_FERVOUR_DEEP if ready else Color(_Theme.COL_STONE_VOID, 0.90),
			_Theme.COL_FERVOUR_BRIGHT if ready else _Theme.COL_STONE_RIM,
			1,
			5,
			2
		)
	)
	prayer_key_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE if ready else _Theme.COL_MIST_COLD)
	prayer_name_label.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK if ready else _Theme.COL_STEEL_EDGE)


func is_prayer_ready_highlighted() -> bool:
	if _equipped_prayer_id.is_empty():
		return false
	var spec := _GameData.get_prayer(_equipped_prayer_id)
	return _fervour_current >= float(spec.get("fervour_cost", 999.0))


func _on_heart_changed(heart_id: String) -> void:
	if not is_inside_tree() or heart_label == null:
		return
	_equipped_heart_id = heart_id.strip_edges()
	var prefix := _GameData.get_copy("hud_heart_short", "TIM")
	if _equipped_heart_id.is_empty():
		heart_label.text = "%s: Trống" % prefix
		heart_panel.tooltip_text = "%s: Chưa rèn" % _GameData.get_copy("hud_heart", "TIM KIẾM")
		heart_label.add_theme_color_override("font_color", _Theme.COL_MIST_COLD)
		heart_panel.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(Color(_Theme.COL_STONE_VOID, 0.90), _Theme.COL_STONE_RIM, 1, 4, 2)
		)
		return

	var spec := _GameData.get_sword_heart(_equipped_heart_id)
	var full_name := str(spec.get("name_vi", _equipped_heart_id))
	var short_name := str(HEART_SHORT_NAMES.get(_equipped_heart_id, full_name))
	heart_label.text = "%s: %s" % [prefix, short_name]
	heart_panel.tooltip_text = "%s — %s" % [full_name, str(spec.get("description_vi", ""))]
	heart_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)
	heart_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(Color(_Theme.COL_STONE_MID, 0.95), _Theme.COL_TORCH_MID, 1, 4, 2)
	)


func _on_beads_changed(beads: Array) -> void:
	if not is_inside_tree():
		return
	_equipped_beads.clear()
	for b in beads:
		_equipped_beads.append(str(b))
	if _bead_slot_panels.size() != _GameData.MAX_ROSARY_BEADS:
		_build_bead_slots()

	for i in range(_bead_slot_panels.size()):
		var slot := _bead_slot_panels[i]
		var lbl := _bead_slot_labels[i]
		if i < _equipped_beads.size():
			var bead_id := _equipped_beads[i]
			var spec := _GameData.get_rosary_bead(bead_id)
			var b_name := str(spec.get("name_vi", bead_id))
			var b_desc := str(spec.get("description_vi", ""))
			slot.tooltip_text = "%s — %s" % [b_name, b_desc]
			slot.add_theme_stylebox_override(
				"panel",
				_Theme.make_panel_style(_Theme.COL_STONE_MID, _Theme.COL_JADE_BRIGHT, 1, 0, 0)
			)
			lbl.text = str(BEAD_GLYPHS.get(bead_id, "✦"))
			lbl.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
		else:
			slot.tooltip_text = "Ô Chuỗi Kinh %d: Trống" % (i + 1)
			slot.add_theme_stylebox_override(
				"panel",
				_Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, 1, 0, 0)
			)
			lbl.text = "·"
			lbl.add_theme_color_override("font_color", _Theme.COL_STONE_RIM)


func _on_torch_changed(fuel: float, max_fuel: float, tier: int) -> void:
	if not is_inside_tree():
		return
	var safe_max := maxf(1.0, max_fuel)
	var ratio := clampf(fuel / safe_max, 0.0, 1.0)
	_torch_percent = ratio * 100.0
	_torch_tier = tier

	torch_fill.size.x = roundf(TORCH_BAR_INNER_W * ratio)
	torch_label.text = "%d%%" % int(roundf(_torch_percent))
	_update_torch_warning_flash()
	_refresh_elite_status(_is_elite_defeated())


func _update_torch_warning_flash() -> void:
	if _torch_percent <= 0.0 or _torch_tier == 0:
		torch_fill.color = _Theme.COL_STONE_BG_DARK
		torch_label.add_theme_color_override("font_color", _Theme.COL_BLOOD_BRIGHT)
		return

	if _torch_percent < _GameData.TORCH_LOW_WARNING:
		var pulse := 0.5 + 0.5 * sin(_flash_elapsed * 12.0)
		var warn_col := _Theme.COL_TORCH_MID.lerp(_Theme.COL_BLOOD_BRIGHT, pulse)
		torch_fill.color = warn_col
		torch_label.add_theme_color_override("font_color", _Theme.COL_BLOOD_BRIGHT if pulse > 0.45 else _Theme.COL_TORCH_MID)
		return

	if _torch_tier == 1 or _torch_percent < _GameData.TORCH_STRONG_MIN:
		torch_fill.color = _Theme.COL_TORCH_MID
		torch_label.add_theme_color_override("font_color", _Theme.COL_TORCH_MID)
		return

	torch_fill.color = _Theme.COL_TORCH_CORE
	torch_label.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE)


func _on_weapon_changed(_weapon_index: int, weapon_data: Dictionary) -> void:
	if not is_inside_tree():
		return
	var name_vi := str(weapon_data.get("name_vi", ""))
	if name_vi.is_empty():
		name_vi = str(_GameData.get_weapon(0).get("name_vi", "Kiếm Gác Ngục"))
	weapon_name_label.text = name_vi
	if _slot_panels.size() > 0 and _slot_active_styles.size() > 0:
		_slot_panels[0].add_theme_stylebox_override("panel", _slot_active_styles[0])
		_slot_panels[0].position.y = 1.0


func _on_cells_changed(run_cells: int, _meta_cells: int) -> void:
	if not is_inside_tree() or cells_label == null:
		return
	cells_label.text = "%d Cells" % maxi(0, run_cells)


func _on_biome_changed(biome_id: int) -> void:
	if not is_inside_tree():
		return
	_current_biome_id = biome_id
	_elite_name_override = ""
	_elite_engaged = false
	_boss_engaged = false
	_boss_id = "azrael" if biome_id >= 3 else "malakor"
	_boss_phase_thresholds = _get_boss_phase_thresholds(_boss_id)
	_apply_boss_phase_marks(_boss_phase_thresholds)
	_room_suffix = ""
	_refresh_biome_room_label(biome_id)
	_refresh_elite_status(_is_elite_defeated())
	if biome_id >= 2:
		_played_biome_transition_id = biome_id
		play_biome_transition(biome_id)
	else:
		_played_biome_transition_id = 0


func _check_biome2_entry_transition() -> void:
	if not is_inside_tree():
		return
	var rm := _get_run_manager()
	if rm == null:
		return
	var state := int(rm.get("run_state"))
	var biome_id := maxi(1, int(rm.get("current_biome")))
	if biome_id != _current_biome_id:
		_current_biome_id = biome_id
		_boss_id = "azrael" if biome_id >= 3 else "malakor"
		_boss_phase_thresholds = _get_boss_phase_thresholds(_boss_id)
		_apply_boss_phase_marks(_boss_phase_thresholds)
		_refresh_biome_room_label(biome_id)
	_refresh_elite_status(_is_elite_defeated())
	if state == 1 and biome_id >= 2 and _played_biome_transition_id != biome_id:
		_played_biome_transition_id = biome_id
		play_biome_transition(biome_id)


func set_room_info(room_label: String) -> void:
	_room_suffix = room_label.strip_edges()
	_refresh_biome_room_label(_current_biome_id)


func _refresh_biome_room_label(biome_id: int) -> void:
	if biome_room_label == null:
		return
	var info := _GameData.get_biome_info(biome_id)
	var fallback_name := "Ngục Tối"
	if biome_id == 2:
		fallback_name = "Hầm Mộ Tro Tàn"
	elif biome_id >= 3:
		fallback_name = "Thánh Điện Lò Ngục"
	var b_name := str(info.get("name_vi", fallback_name)).to_upper()
	var base := "TẦNG %d: %s" % [biome_id, b_name]
	biome_room_label.text = "%s · %s" % [base, _room_suffix] if not _room_suffix.is_empty() else base


func _on_mutations_changed(active_mutations: Array, _modifiers: Dictionary) -> void:
	if not is_inside_tree() or active_mutations_row == null:
		return
	for child in active_mutations_row.get_children():
		active_mutations_row.remove_child(child)
		child.queue_free()

	if active_mutations.is_empty():
		active_mutations_row.visible = false
		return

	active_mutations_row.visible = true
	for mut_id_var in active_mutations:
		var mut_id := str(mut_id_var)
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(16, 16)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_theme_stylebox_override(
			"panel",
			_Theme.make_panel_style(_Theme.COL_STONE_BG_DARK, _Theme.COL_JADE_BRIGHT, 1, 0, 0)
		)
		var icon := TextureRect.new()
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.stretch_mode = TextureRect.STRETCH_KEEP
		icon.position = Vector2(1, 1)
		icon.size = Vector2(14, 14)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon_path := str(MUTATION_ICON_PATHS.get(mut_id, ""))
		if not icon_path.is_empty():
			icon.texture = load(icon_path) as Texture2D
		slot.add_child(icon)
		active_mutations_row.add_child(slot)


func _on_elite_defeated_changed(defeated: bool) -> void:
	if not is_inside_tree():
		return
	if defeated:
		_elite_engaged = false
	_refresh_elite_status(defeated)


func _on_boss_defeated_changed(defeated: bool) -> void:
	if not is_inside_tree():
		return
	if defeated:
		var was_azrael := (_boss_id == "azrael") or (_current_biome_id >= 3)
		set_boss_engaged(false)
		if was_azrael:
			_show_boss_death_quote("azrael")
	else:
		_refresh_elite_status(_is_elite_defeated())


func _is_procedural_biome1_boss() -> bool:
	if _current_biome_id != 1:
		return false
	if _boss_engaged:
		return true
	var rm := _get_run_manager()
	if rm != null and bool(rm.get("boss_defeated")):
		return true
	var parent := get_parent()
	if parent != null and (parent.has_meta("procedural_active") or parent.get_node_or_null("RoomRuntimeController") != null):
		return true
	if is_inside_tree() and get_tree() != null and not get_tree().get_nodes_in_group("bosses").is_empty():
		return true
	return false


func _get_elite_upper_name() -> String:
	if not _elite_name_override.is_empty():
		return _elite_name_override.to_upper()
	if _current_biome_id >= 3:
		return "KẺ GÁC CỔNG HẮC DIỆN"
	if _current_biome_id == 2:
		return "THẨM PHÁN TRO TÀN"
	if _is_procedural_biome1_boss():
		return "ĐẠI CAI NGỤC MALAKOR"
	return "CAI NGỤC VÔ DIỆN"


func _get_elite_display_name() -> String:
	var upper := _get_elite_upper_name()
	if upper == "CAI NGỤC VÔ DIỆN":
		return "Cai Ngục Vô Diện"
	if upper == "THẨM PHÁN TRO TÀN":
		return "Thẩm Phán Tro Tàn"
	if upper == "KẺ GÁC CỔNG HẮC DIỆN":
		return "Kẻ Gác Cổng Hắc Diện"
	if upper == "ĐẠI CAI NGỤC MALAKOR":
		return "Đại Cai Ngục Malakor"
	return _elite_name_override if not _elite_name_override.is_empty() else upper


func _get_boss_display_name() -> String:
	if _boss_id == "azrael":
		return "Vua Nguyền Azrael"
	if _boss_id == "malakor":
		return "Đại Cai Ngục Malakor"
	return "Vua Nguyền Azrael" if _current_biome_id >= 3 else "Đại Cai Ngục Malakor"


func _refresh_elite_status(defeated: bool) -> void:
	var elite_upper := _get_elite_upper_name()
	var elite_display := _get_elite_display_name()
	if elite_name_label != null:
		elite_name_label.text = elite_upper

	if _boss_engaged:
		var boss_display := _get_boss_display_name()
		var boss_frenzy := (_boss_phase >= 3) or (_torch_percent <= 0.0)
		elite_status_dot.color = _Theme.COL_BLOOD_BRIGHT
		elite_status_label.text = "%s: Cuồng Bạo!" % boss_display if boss_frenzy else "%s: Đấu trường" % boss_display
		elite_status_label.add_theme_color_override("font_color", _Theme.COL_BLOOD_BRIGHT if boss_frenzy else _Theme.COL_TORCH_CORE)
		elite_bar_box.visible = false
		return

	if defeated:
		var defeated_display := _get_boss_display_name() if (_current_biome_id >= 3 and _is_boss_defeated()) else elite_display
		elite_status_dot.color = _Theme.COL_JADE_BRIGHT
		elite_status_label.text = "%s: Đã hạ gục" % defeated_display
		elite_status_label.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
		elite_bar_box.visible = false
		return

	if _elite_engaged:
		var frenzy_active := _elite_frenzy or (_torch_percent <= 0.0)
		elite_status_dot.color = _Theme.COL_BLOOD_BRIGHT
		elite_status_label.text = "%s: Cuồng Bạo!" % elite_display if frenzy_active else "%s: Đấu trường" % elite_display
		elite_status_label.add_theme_color_override("font_color", _Theme.COL_BLOOD_BRIGHT if frenzy_active else _Theme.COL_TORCH_CORE)
		elite_bar_box.visible = not _boss_engaged
		return

	elite_status_dot.color = _Theme.COL_TORCH_MID
	elite_status_label.text = "%s: Chờ trong ngục" % elite_display
	elite_status_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
	elite_bar_box.visible = false


func set_elite_engaged(
	engaged: bool,
	current_hp: int = -1,
	max_hp: int = -1,
	elite_name: String = ""
) -> void:
	var cleaned_name := elite_name.strip_edges()
	if not cleaned_name.is_empty():
		_elite_name_override = cleaned_name
	elif engaged:
		_elite_name_override = ""

	if _is_elite_defeated():
		_elite_engaged = false
		_refresh_elite_status(true)
		return
	_elite_engaged = engaged
	if max_hp > 0:
		_elite_max_hp = max_hp
	if current_hp >= 0:
		_elite_hp = current_hp
	update_elite_hp(_elite_hp, _elite_max_hp)
	_refresh_elite_status(false)


func update_elite_hp(current_hp: int, max_hp: int) -> void:
	_elite_max_hp = maxi(1, max_hp)
	_elite_hp = clampi(current_hp, 0, _elite_max_hp)
	var ratio := clampf(float(_elite_hp) / float(_elite_max_hp), 0.0, 1.0)
	elite_bar_fill.size.x = roundf(ELITE_BAR_INNER_W * ratio)
	elite_bar_fill.visible = _elite_hp > 0
	var frenzy_thresh := 0.45 if _current_biome_id >= 2 else 0.40
	_elite_frenzy = (ratio < frenzy_thresh) or (_torch_percent <= 0.0)
	_refresh_elite_status(_is_elite_defeated())


func _resolve_boss_id(boss_name: String = "") -> String:
	var lower := boss_name.to_lower()
	if lower.contains("azrael") or lower.contains("vua nguyền"):
		return "azrael"
	if lower.contains("malakor") or lower.contains("đại cai ngục"):
		return "malakor"
	if _current_biome_id >= 3:
		return "azrael"
	return "malakor"


func _get_boss_phase_thresholds(boss_id: String) -> Array[float]:
	var spec := _GameData.get_boss(boss_id)
	var raw: Variant = spec.get("phase_thresholds", [])
	if raw is Array and (raw as Array).size() >= 2:
		return [float((raw as Array)[0]), float((raw as Array)[1])]
	if boss_id == "azrael":
		return [0.70, 0.35]
	return [0.65, 0.30]


func _apply_boss_phase_marks(thresholds: Array[float]) -> void:
	var t_high := thresholds[0] if thresholds.size() > 0 else 0.65
	var t_low := thresholds[1] if thresholds.size() > 1 else 0.30
	if boss_phase_mark_65 != null:
		boss_phase_mark_65.offset_left = 1.0 + roundf(BOSS_BAR_INNER_W * t_high)
		boss_phase_mark_65.offset_right = boss_phase_mark_65.offset_left + 1.0
	if boss_phase_mark_30 != null:
		boss_phase_mark_30.offset_left = 1.0 + roundf(BOSS_BAR_INNER_W * t_low)
		boss_phase_mark_30.offset_right = boss_phase_mark_30.offset_left + 1.0


func get_boss_phase_quote(phase: int, boss_id: String = "") -> String:
	var bid := boss_id if not boss_id.is_empty() else _boss_id
	if bid == "azrael":
		match phase:
			1:
				return _GameData.get_copy("boss_azrael_quote_intro", "")
			2:
				return _GameData.get_copy("boss_azrael_quote_phase2", "")
			3:
				return _GameData.get_copy("boss_azrael_quote_phase3", "")
			0, 4:
				return _GameData.get_copy("boss_azrael_quote_death", "")
	return str(BOSS_PHASE_QUOTES.get(phase, ""))


func set_boss_engaged(
	engaged: bool,
	boss_name: String = "",
	current_hp: int = -1,
	max_hp: int = -1,
	phase: int = 1
) -> void:
	var prev_boss_id := _boss_id
	var prev_hp := _boss_hp
	_boss_engaged = engaged
	if not engaged:
		boss_bar_box.visible = false
		boss_quote_label.visible = false
		_boss_quote_timer = 0.0
		if prev_boss_id == "azrael" and (prev_hp <= 0 or _is_boss_defeated()):
			_show_boss_death_quote("azrael")
		_refresh_elite_status(_is_elite_defeated())
		return

	_boss_id = _resolve_boss_id(boss_name)
	_boss_phase_thresholds = _get_boss_phase_thresholds(_boss_id)
	_apply_boss_phase_marks(_boss_phase_thresholds)
	var resolved_name := boss_name.strip_edges()
	if resolved_name.is_empty():
		resolved_name = _GameData.get_copy("boss_azrael_title", "VUA NGUYỀN AZRAEL") if _boss_id == "azrael" else _GameData.get_copy("boss_malakor_title", "ĐẠI CAI NGỤC MALAKOR")
	var default_max := int(_GameData.get_boss(_boss_id).get("max_hp", 950 if _boss_id == "azrael" else 650))
	var resolved_max := max_hp if max_hp > 0 else default_max
	var resolved_cur := current_hp if current_hp >= 0 else resolved_max

	if boss_death_quote_panel != null:
		boss_death_quote_panel.visible = false
	elite_bar_box.visible = false
	boss_name_label.text = resolved_name.to_upper()
	_boss_max_hp = maxi(1, resolved_max)
	_boss_hp = clampi(resolved_cur, 0, _boss_max_hp)
	_boss_phase = clampi(phase, 1, 3)
	boss_bar_box.visible = true
	_render_boss_bar()
	set_boss_phase(_boss_phase, get_boss_phase_quote(_boss_phase, _boss_id))
	_refresh_elite_status(_is_elite_defeated())


func update_boss_hp(current_hp: int, max_hp: int, phase: int = -1) -> void:
	_boss_max_hp = maxi(1, max_hp)
	_boss_hp = clampi(current_hp, 0, _boss_max_hp)
	var ratio := float(_boss_hp) / float(_boss_max_hp)
	var t_high := _boss_phase_thresholds[0] if _boss_phase_thresholds.size() > 0 else 0.65
	var t_low := _boss_phase_thresholds[1] if _boss_phase_thresholds.size() > 1 else 0.30
	var target_phase := phase
	if target_phase < 1:
		if ratio <= t_low or _torch_percent <= 0.0:
			target_phase = 3
		elif ratio <= t_high:
			target_phase = 2
		else:
			target_phase = 1
	target_phase = clampi(target_phase, 1, 3)
	if target_phase != _boss_phase:
		set_boss_phase(target_phase, get_boss_phase_quote(target_phase, _boss_id))
	if _boss_hp <= 0 and _boss_id == "azrael":
		var death_q := get_boss_phase_quote(4, "azrael")
		if not death_q.is_empty():
			boss_quote_label.text = death_q
			boss_quote_label.visible = true
			_boss_quote_timer = 3.2
			_show_boss_death_quote("azrael")
	_render_boss_bar()


func set_boss_phase(phase: int, quote: String = "") -> void:
	_boss_phase = clampi(phase, 1, 3)
	var roman := "PHA I"
	var phase_col := _Theme.COL_TORCH_CORE
	if _boss_phase == 2:
		roman = "PHA II"
		phase_col = _Theme.COL_TORCH_MID
	elif _boss_phase >= 3:
		roman = "PHA III"
		phase_col = _Theme.COL_BLOOD_BRIGHT
	boss_phase_label.text = roman
	boss_phase_label.add_theme_color_override("font_color", phase_col)

	var display_quote := quote if not quote.is_empty() else get_boss_phase_quote(_boss_phase, _boss_id)
	if not display_quote.is_empty():
		boss_quote_label.text = display_quote
		boss_quote_label.visible = true
		_boss_quote_timer = 3.2
	_refresh_elite_status(_is_elite_defeated())


func _show_boss_death_quote(boss_id: String = "") -> void:
	var quote := get_boss_phase_quote(4, boss_id)
	if quote.is_empty():
		return
	if boss_quote_label != null:
		boss_quote_label.text = quote
	if boss_death_quote_label != null and boss_death_quote_panel != null:
		boss_death_quote_label.text = quote
		boss_death_quote_panel.visible = true
		boss_death_quote_panel.modulate = Color.WHITE
		_boss_death_quote_hold_left = 3.2
		_boss_death_quote_fade_left = BANNER_FADE_DURATION


func _update_boss_death_quote_timer(delta: float) -> void:
	if boss_death_quote_panel == null or not boss_death_quote_panel.visible:
		return
	if _boss_death_quote_hold_left > 0.0:
		_boss_death_quote_hold_left = maxf(0.0, _boss_death_quote_hold_left - delta)
		return
	if _boss_death_quote_fade_left > 0.0:
		_boss_death_quote_fade_left = maxf(0.0, _boss_death_quote_fade_left - delta)
		boss_death_quote_panel.modulate = Color(1.0, 1.0, 1.0, _boss_death_quote_fade_left / BANNER_FADE_DURATION)
		if _boss_death_quote_fade_left <= 0.0:
			boss_death_quote_panel.visible = false


func _render_boss_bar() -> void:
	var ratio := clampf(float(_boss_hp) / float(_boss_max_hp), 0.0, 1.0)
	boss_bar_fill.size.x = roundf(BOSS_BAR_INNER_W * ratio)
	boss_bar_fill.visible = _boss_hp > 0


func _update_boss_quote_timer(delta: float) -> void:
	if _boss_quote_timer <= 0.0:
		return
	_boss_quote_timer = maxf(0.0, _boss_quote_timer - delta)
	if _boss_quote_timer <= 0.0 and boss_quote_label != null:
		boss_quote_label.visible = false


func _has_conflicting_overlay_open(target_overlay: Control = null) -> bool:
	if death_screen != null and death_screen != target_overlay and death_screen.visible:
		return true
	if victory_screen != null and victory_screen != target_overlay and victory_screen.visible:
		return true
	if settings_menu != null and settings_menu != target_overlay and settings_menu.visible:
		return true
	if pause_menu != null and pause_menu != target_overlay and pause_menu.visible:
		return true
	if pause_menu != null and target_overlay != pause_menu:
		var pm_settings := pause_menu.get_node_or_null("SettingsMenu") as Control
		if pm_settings != null and pm_settings != target_overlay and pm_settings.visible:
			return true
	if shop_overlay != null and shop_overlay != target_overlay and shop_overlay.visible:
		return true
	if mutation_overlay != null and mutation_overlay != target_overlay and mutation_overlay.visible:
		return true
	if (target_overlay == shop_overlay or target_overlay == mutation_overlay) and biome_transition != null and biome_transition.visible:
		return true
	return false


func open_pause_menu() -> void:
	if pause_menu == null or pause_menu.visible:
		return
	if _has_conflicting_overlay_open(pause_menu):
		return
	if prompt_panel != null:
		prompt_panel.visible = false
	if pause_menu.has_method("open_pause"):
		pause_menu.call("open_pause")
	else:
		pause_menu.visible = true
	pause_opened.emit()


func close_pause_menu() -> void:
	if pause_menu == null:
		return
	if pause_menu.has_method("close_pause"):
		pause_menu.call("close_pause")
	else:
		pause_menu.visible = false


func toggle_pause_menu() -> bool:
	if pause_menu != null and pause_menu.visible:
		close_pause_menu()
		return false
	open_pause_menu()
	return true


func open_settings_menu() -> void:
	if settings_menu == null:
		return
	if settings_menu.has_method("open_menu"):
		settings_menu.call("open_menu")
	else:
		settings_menu.visible = true


func close_settings_menu() -> void:
	if settings_menu == null:
		return
	if settings_menu.has_method("close_menu"):
		settings_menu.call("close_menu")
	else:
		settings_menu.visible = false


func open_shop_overlay() -> void:
	if shop_overlay == null or shop_overlay.visible:
		return
	var rm := _get_run_manager()
	if rm != null and int(rm.get("run_state")) != 1:
		return
	if _has_conflicting_overlay_open(shop_overlay):
		return
	if prompt_panel != null:
		prompt_panel.visible = false
	if shop_overlay.has_method("open_shop"):
		shop_overlay.call("open_shop")
	else:
		shop_overlay.visible = true
	shop_opened.emit()


func close_shop_overlay() -> void:
	if shop_overlay == null:
		return
	if shop_overlay.has_method("close_shop"):
		shop_overlay.call("close_shop")
	else:
		shop_overlay.visible = false


func open_shop(_altar: Node = null) -> void:
	open_shop_overlay()


func close_shop() -> void:
	close_shop_overlay()


func open_mutation_overlay() -> void:
	if mutation_overlay == null or mutation_overlay.visible:
		return
	var rm := _get_run_manager()
	if rm != null and int(rm.get("run_state")) != 1:
		return
	if _has_conflicting_overlay_open(mutation_overlay):
		return
	if prompt_panel != null:
		prompt_panel.visible = false
	if mutation_overlay.has_method("open_overlay"):
		mutation_overlay.call("open_overlay")
	else:
		mutation_overlay.visible = true
	mutation_opened.emit()


func close_mutation_overlay() -> void:
	if mutation_overlay == null:
		return
	if mutation_overlay.has_method("close_overlay"):
		mutation_overlay.call("close_overlay")
	else:
		mutation_overlay.visible = false


func open_mutations(_altar: Node = null) -> void:
	open_mutation_overlay()


func close_mutations() -> void:
	close_mutation_overlay()


func play_biome_transition(biome_id: int = 2, duration: float = 2.4) -> void:
	if biome_transition == null:
		return
	if biome_transition.has_method("play_intro"):
		biome_transition.call("play_intro", biome_id, duration)
	else:
		biome_transition.visible = true


func show_interact_prompt(text: String, world_pos: Vector2 = Vector2.ZERO, use_world_pos: bool = false) -> void:
	_custom_prompt_active = true
	_custom_prompt_text = text
	_custom_prompt_world_pos = world_pos
	_custom_prompt_has_world_pos = use_world_pos
	_update_prompt_display()


func hide_interact_prompt() -> void:
	_custom_prompt_active = false
	_custom_prompt_text = ""
	_custom_prompt_has_world_pos = false
	_update_prompt_display()


func _update_prompt_display() -> void:
	if not is_inside_tree():
		return
	var rm := _get_run_manager()
	var playing := rm == null or int(rm.get("run_state")) == 1
	var is_paused := rm != null and bool(rm.get("is_paused"))

	# Brazier.tscn and ExitGate.tscn render their own world-space prompts above the props.
	# HUD only displays a prompt when explicitly requested via show_interact_prompt().
	if not playing or is_paused or _has_conflicting_overlay_open(null) or not _custom_prompt_active or _custom_prompt_text.is_empty():
		prompt_panel.visible = false
		return

	prompt_label.text = _custom_prompt_text
	prompt_panel.visible = true
	prompt_panel.reset_size()

	var panel_size := prompt_panel.size
	if _custom_prompt_has_world_pos and get_viewport() != null:
		var canvas_xform := get_viewport().get_canvas_transform()
		var screen_pos := canvas_xform * _custom_prompt_world_pos
		var target_x := clampf(screen_pos.x - panel_size.x * 0.5, 8.0, 472.0 - panel_size.x)
		var target_y := clampf(screen_pos.y - 42.0 - panel_size.y, 8.0, 224.0 - panel_size.y)
		prompt_panel.position = Vector2(roundf(target_x), roundf(target_y))
	else:
		var default_y := 204.0 if (elite_bar_box.visible or boss_bar_box.visible) else 234.0
		prompt_panel.position = Vector2(roundf(240.0 - panel_size.x * 0.5), default_y)


func _on_banner_requested(title: String, body: String, duration: float, banner_type: String) -> void:
	if not is_inside_tree():
		return
	show_banner(title, body, duration, banner_type)


func show_banner(title: String, body: String = "", duration: float = 2.5, banner_type: String = "info") -> void:
	if not is_inside_tree():
		return
	var rm := _get_run_manager()
	if rm != null and int(rm.get("run_state")) != 1:
		return
	var border_col := _Theme.COL_TORCH_CORE
	var title_col := _Theme.COL_TORCH_CORE

	match banner_type:
		"torch_low":
			border_col = _Theme.COL_TORCH_MID
			title_col = _Theme.COL_TORCH_MID
		"torch_out", "warning":
			border_col = _Theme.COL_BLOOD_BRIGHT
			title_col = _Theme.COL_BLOOD_BRIGHT
		"elite_defeated":
			border_col = _Theme.COL_JADE_BRIGHT
			title_col = _Theme.COL_JADE_BRIGHT
		_:
			border_col = _Theme.COL_TORCH_CORE
			title_col = _Theme.COL_TORCH_CORE

	banner_panel.add_theme_stylebox_override(
		"panel",
		_Theme.make_panel_style(Color(_Theme.COL_STONE_VOID, 0.85), border_col, 1, 10, 5)
	)
	banner_title_label.add_theme_color_override("font_color", title_col)
	banner_title_label.text = title
	banner_title_label.visible = not title.is_empty()

	banner_body_label.text = body
	banner_body_label.visible = not body.is_empty()

	banner_panel.visible = true
	banner_panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_banner_hold_left = maxf(0.5, duration)
	_banner_fade_left = BANNER_FADE_DURATION


func _update_banner_timer(delta: float) -> void:
	if not banner_panel.visible:
		return
	if _banner_hold_left > 0.0:
		_banner_hold_left = maxf(0.0, _banner_hold_left - delta)
		return
	if _banner_fade_left > 0.0:
		_banner_fade_left = maxf(0.0, _banner_fade_left - delta)
		banner_panel.modulate = Color(1.0, 1.0, 1.0, _banner_fade_left / BANNER_FADE_DURATION)
		if _banner_fade_left <= 0.0:
			banner_panel.visible = false


func show_lore(lore_or_id: Variant, duration: float = 6.0) -> bool:
	if lore_panel == null or not is_inside_tree():
		return false
	var entry: Dictionary = {}
	var lore_id := ""
	if lore_or_id is String:
		lore_id = str(lore_or_id).strip_edges()
		entry = _GameData.get_lore_entry(lore_id)
	elif lore_or_id is Dictionary:
		entry = (lore_or_id as Dictionary).duplicate(true)
		lore_id = str(entry.get("id", "")).strip_edges()
		if (entry.get("title_vi", "") == "" or entry.get("body_vi", "") == "") and not lore_id.is_empty():
			var fallback_entry := _GameData.get_lore_entry(lore_id)
			if not fallback_entry.is_empty():
				entry = fallback_entry
	if entry.is_empty():
		return false

	var title_str := str(entry.get("title_vi", "Bia Cổ Tự"))
	var body_str := str(entry.get("body_vi", ""))
	if body_str.is_empty():
		return false

	if not lore_id.is_empty():
		var sm := _get_save_manager()
		if sm != null and sm.has_method("mark_lore_discovered"):
			sm.call("mark_lore_discovered", lore_id)

	lore_title_label.text = title_str
	lore_body_label.text = body_str
	lore_panel.visible = true
	lore_panel.modulate = Color.WHITE
	_lore_hold_left = maxf(0.8, duration)
	_lore_fade_left = BANNER_FADE_DURATION
	return true


func show_lore_tablet(lore_or_id: Variant, duration: float = 6.0) -> bool:
	return show_lore(lore_or_id, duration)


func hide_lore() -> void:
	if lore_panel == null:
		return
	lore_panel.visible = false
	lore_panel.modulate = Color.WHITE
	_lore_hold_left = 0.0
	_lore_fade_left = 0.0


func is_lore_visible() -> bool:
	return lore_panel != null and lore_panel.visible


func _update_lore_timer(delta: float) -> void:
	if lore_panel == null or not lore_panel.visible:
		return
	if _lore_hold_left > 0.0:
		_lore_hold_left = maxf(0.0, _lore_hold_left - delta)
		return
	if _lore_fade_left > 0.0:
		_lore_fade_left = maxf(0.0, _lore_fade_left - delta)
		lore_panel.modulate = Color(1.0, 1.0, 1.0, _lore_fade_left / BANNER_FADE_DURATION)
		if _lore_fade_left <= 0.0:
			hide_lore()


func _on_run_state_changed(new_state: int, _prev_state: int) -> void:
	if not is_inside_tree():
		return
	_apply_run_state_overlays(new_state)


func _apply_run_state_overlays(state: int) -> void:
	# RunState: TITLE=0, PLAYING=1, VICTORY=2, GAME_OVER=3
	death_screen.visible = (state == 3)
	victory_screen.visible = (state == 2)
	if state != 1:
		prompt_panel.visible = false
		banner_panel.visible = false
		if lore_panel != null:
			lore_panel.visible = false
		if boss_death_quote_panel != null:
			boss_death_quote_panel.visible = false
		boss_bar_box.visible = false
		elite_bar_box.visible = false
		pause_menu.visible = false
		settings_menu.visible = false
		shop_overlay.visible = false
		mutation_overlay.visible = false
		biome_transition.visible = false
		_banner_hold_left = 0.0
		_banner_fade_left = 0.0
		_lore_hold_left = 0.0
		_lore_fade_left = 0.0
		_boss_death_quote_hold_left = 0.0
		_boss_death_quote_fade_left = 0.0


func _is_boss_defeated() -> bool:
	var rm := _get_run_manager()
	return rm != null and bool(rm.get("boss_defeated"))


func _is_elite_defeated() -> bool:
	var rm := _get_run_manager()
	if rm == null:
		return false
	if _is_procedural_biome1_boss() and bool(rm.get("boss_defeated")):
		return true
	return bool(rm.get("elite_defeated"))
