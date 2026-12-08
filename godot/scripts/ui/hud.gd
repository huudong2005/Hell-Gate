extends CanvasLayer

## GD1 + GD2 In-Game HUD (480x270 pixel-art crisp layout per docs/DESIGN.md §9 & §10).
## Connects to RunManager & SaveManager signals for HP, Torch (3 tiers), 4-5 Weapon slots
## (incl. weapon_prev R and slot 5 Đại Kiếm Lửa Ngục), Cells, Biome/Room, Active Mutations,
## Boss Health Bar (65% & 30% phase marks + quotes), Pause/Settings/Shop/Mutation overlays,
## BiomeTransition, DeathScreen & VictoryScreen.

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
const TORCH_BAR_INNER_W := 94.0
const ELITE_BAR_INNER_W := 218.0
const BOSS_BAR_INNER_W := 228.0
const BANNER_FADE_DURATION := 0.45

@onready var root_control: Control = $RootControl

# Top-left bars
@onready var hp_frame: ColorRect = $RootControl/TopLeftMargin/TopLeftVBox/HpRow/HpFrame
@onready var hp_fill: ColorRect = $RootControl/TopLeftMargin/TopLeftVBox/HpRow/HpFrame/HpFill
@onready var hp_highlight: ColorRect = $RootControl/TopLeftMargin/TopLeftVBox/HpRow/HpFrame/HpFill/HpHighlight
@onready var hp_label: Label = $RootControl/TopLeftMargin/TopLeftVBox/HpRow/HpLabel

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

# Bottom-left weapon slots
@onready var weapon_name_label: Label = $RootControl/BottomLeftMargin/WeaponVBox/WeaponNameLabel
@onready var weapon_slots_row: HBoxContainer = $RootControl/BottomLeftMargin/WeaponVBox/WeaponSlotsRow
@onready var weapon_slot5_holder: Control = $RootControl/WeaponSlot5Holder

# Top-center banner
@onready var banner_anchor: Control = $RootControl/BannerAnchor
@onready var banner_panel: PanelContainer = $RootControl/BannerAnchor/BannerPanel
@onready var banner_title_label: Label = $RootControl/BannerAnchor/BannerPanel/MarginContainer/VBoxContainer/BannerTitle
@onready var banner_body_label: Label = $RootControl/BannerAnchor/BannerPanel/MarginContainer/VBoxContainer/BannerBody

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

var _slot_panels: Array[Panel] = []
var _slot_key_labels: Array[Label] = []
var _slot_active_styles: Array[StyleBoxFlat] = []
var _slot_inactive_styles: Array[StyleBoxFlat] = []
var _slots_include_greatsword: bool = false

var _torch_percent: float = 100.0
var _torch_tier: int = 2
var _flash_elapsed: float = 0.0

var _banner_hold_left: float = 0.0
var _banner_fade_left: float = 0.0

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
var _boss_hp: int = 650
var _boss_max_hp: int = 650
var _boss_phase: int = 1
var _boss_quote_timer: float = 0.0

var _current_biome_id: int = 1
var _room_suffix: String = ""
var _played_biome2_entry_transition: bool = false
var _run_manager: Node = null
var _save_manager: Node = null


func _ready() -> void:
	add_to_group("hud")
	_setup_static_styles()
	_connect_overlay_signals()
	_connect_run_manager()
	_connect_save_manager()
	_build_weapon_slots()
	_sync_from_run_manager()
	call_deferred("_check_biome2_entry_transition")


func _exit_tree() -> void:
	_disconnect_run_manager()
	_disconnect_save_manager()


func _process(delta: float) -> void:
	_flash_elapsed += delta
	_update_torch_warning_flash()
	_update_banner_timer(delta)
	_update_boss_quote_timer(delta)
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
	if is_inside_tree():
		_connect_run_manager()
		_build_weapon_slots()
		_sync_from_run_manager()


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

	banner_panel.visible = false
	banner_panel.modulate = Color.WHITE
	banner_title_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	banner_title_label.add_theme_constant_override("outline_size", 1)
	banner_body_label.add_theme_color_override("font_color", _Theme.COL_SLASH_PEAK)
	banner_body_label.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
	banner_body_label.add_theme_constant_override("outline_size", 1)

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
		if shop_overlay.has_signal("blueprint_unlocked"):
			shop_overlay.connect("blueprint_unlocked", func(_bp_id: String) -> void:
				_build_weapon_slots()
				var rm := _get_run_manager()
				if rm != null:
					_on_weapon_changed(int(rm.get("current_weapon_index")), rm.call("get_current_weapon"))
			)
	if mutation_overlay != null and mutation_overlay.has_signal("closed"):
		mutation_overlay.connect("closed", func() -> void: mutation_closed.emit())


func _is_hellfire_unlocked() -> bool:
	var sm := _get_save_manager()
	if sm != null:
		if sm.has_method("is_blueprint_unlocked") and bool(sm.call("is_blueprint_unlocked", "hellfire_greatsword")):
			return true
		if sm.has_method("has_blueprint") and bool(sm.call("has_blueprint", "hellfire_greatsword")):
			return true
	var rm := _get_run_manager()
	if rm != null and rm.has_method("is_blueprint_unlocked") and bool(rm.call("is_blueprint_unlocked", "hellfire_greatsword")):
		return true
	return false


func _build_weapon_slots() -> void:
	for child in weapon_slots_row.get_children():
		weapon_slots_row.remove_child(child)
		child.queue_free()
	if weapon_slot5_holder != null:
		for child in weapon_slot5_holder.get_children():
			weapon_slot5_holder.remove_child(child)
			child.queue_free()
	_slot_panels.clear()
	_slot_key_labels.clear()
	_slot_active_styles.clear()
	_slot_inactive_styles.clear()

	var sheet := load(WEAPONS_ICONS_PATH) as Texture2D
	var greatsword_tex := load(GREATSWORD_ICON_PATH) as Texture2D
	var weapons := _GameData.get_all_weapons()
	_slots_include_greatsword = _is_hellfire_unlocked()
	var total_slots := _GameData.WEAPON_COUNT + (1 if _slots_include_greatsword else 0)
	if weapon_slot5_holder != null:
		weapon_slot5_holder.visible = _slots_include_greatsword

	for i in range(total_slots):
		var slot_holder := Control.new()
		slot_holder.custom_minimum_size = Vector2(20, 22)
		slot_holder.mouse_filter = Control.MOUSE_FILTER_PASS

		var panel := Panel.new()
		panel.position = Vector2(0, 2)
		panel.size = Vector2(20, 20)
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		if i < weapons.size():
			panel.tooltip_text = str(weapons[i].get("name_vi", ""))
		else:
			panel.tooltip_text = str(_GameData.get_blueprint("hellfire_greatsword").get("name_vi", "Đại Kiếm Lửa Ngục"))

		var active_sb := _Theme.make_panel_style(_Theme.COL_STONE_MID, _Theme.COL_TORCH_CORE, 1, 0, 0)
		var inactive_sb := _Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, 1, 0, 0)
		_slot_active_styles.append(active_sb)
		_slot_inactive_styles.append(inactive_sb)
		panel.add_theme_stylebox_override("panel", inactive_sb)

		var icon := TextureRect.new()
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.stretch_mode = TextureRect.STRETCH_KEEP
		icon.position = Vector2(2, 2)
		icon.size = Vector2(16, 16)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i < _GameData.WEAPON_COUNT and sheet != null:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(i * 16, 0, 16, 16)
			icon.texture = atlas
		elif i == 4 and greatsword_tex != null:
			icon.texture = greatsword_tex
		panel.add_child(icon)

		var key_lbl := Label.new()
		key_lbl.text = str(i + 1)
		key_lbl.position = Vector2(2, 0)
		key_lbl.add_theme_font_size_override("font_size", 7)
		key_lbl.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
		key_lbl.add_theme_color_override("font_outline_color", _Theme.COL_BG_ABYSS)
		key_lbl.add_theme_constant_override("outline_size", 1)
		key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(key_lbl)

		var slot_idx := i
		panel.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				var rm := _get_run_manager()
				if rm != null and rm.has_method("select_weapon"):
					rm.select_weapon(slot_idx)
		)

		slot_holder.add_child(panel)
		if i < _GameData.WEAPON_COUNT:
			weapon_slots_row.add_child(slot_holder)
		elif weapon_slot5_holder != null:
			weapon_slot5_holder.add_child(slot_holder)
		_slot_panels.append(panel)
		_slot_key_labels.append(key_lbl)


func get_visible_weapon_slot_count() -> int:
	return _slot_panels.size()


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
		_on_torch_changed(_GameData.TORCH_MAX_FUEL, _GameData.TORCH_MAX_FUEL, 2)
		_on_weapon_changed(0, _GameData.get_weapon(0))
		_refresh_elite_status(false)
		_on_cells_changed(0, 0)
		_refresh_biome_room_label(1)
		_on_mutations_changed([], {})
		return

	_on_hp_changed(int(rm.get("player_hp")), int(rm.get("max_hp")))
	var tier := int(rm.call("get_torch_tier")) if rm.has_method("get_torch_tier") else 2
	_on_torch_changed(float(rm.get("torch_fuel")), float(rm.get("max_torch_fuel")), tier)

	if _slots_include_greatsword != _is_hellfire_unlocked():
		_build_weapon_slots()
	var cur_idx := int(rm.get("current_weapon_index"))
	var cur_weapon: Dictionary = rm.call("get_current_weapon") if rm.has_method("get_current_weapon") else _GameData.get_weapon(cur_idx)
	_on_weapon_changed(cur_idx, cur_weapon)

	var biome_id := maxi(1, int(rm.get("current_biome")))
	_current_biome_id = biome_id
	if biome_id != 2:
		_played_biome2_entry_transition = false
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

	if state == 1 and biome_id == 2 and not _played_biome2_entry_transition:
		_played_biome2_entry_transition = true
		play_biome_transition(2)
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
	if not is_inside_tree():
		return
	if _slots_include_greatsword != _is_hellfire_unlocked():
		_build_weapon_slots()
		var rm := _get_run_manager()
		if rm != null:
			var idx := int(rm.get("current_weapon_index"))
			var w: Dictionary = rm.call("get_current_weapon") if rm.has_method("get_current_weapon") else _GameData.get_weapon(idx)
			_on_weapon_changed(idx, w)


func _on_hp_changed(current_hp: int, max_hp: int) -> void:
	if not is_inside_tree():
		return
	var safe_max := maxi(1, max_hp)
	var ratio := clampf(float(current_hp) / float(safe_max), 0.0, 1.0)
	hp_fill.size.x = roundf(HP_BAR_INNER_W * ratio)
	hp_fill.visible = current_hp > 0
	hp_label.text = "%d/%d" % [maxi(0, current_hp), safe_max]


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


func _on_weapon_changed(weapon_index: int, weapon_data: Dictionary) -> void:
	if not is_inside_tree():
		return
	if _slots_include_greatsword != _is_hellfire_unlocked() or (weapon_index == 4 and _slot_panels.size() < 5):
		_build_weapon_slots()

	var name_vi := str(weapon_data.get("name_vi", ""))
	if name_vi.is_empty():
		if weapon_index == 4:
			name_vi = str(_GameData.get_blueprint_weapon("hellfire_greatsword").get("name_vi", "Đại Kiếm Lửa Ngục"))
		else:
			name_vi = str(_GameData.get_weapon(weapon_index).get("name_vi", ""))
	weapon_name_label.text = name_vi

	for i in range(_slot_panels.size()):
		var panel := _slot_panels[i]
		var key_lbl := _slot_key_labels[i]
		var is_active := (i == weapon_index)
		panel.add_theme_stylebox_override("panel", _slot_active_styles[i] if is_active else _slot_inactive_styles[i])
		panel.position.y = 0.0 if is_active else 2.0
		key_lbl.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE if is_active else _Theme.COL_STEEL_EDGE)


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
	_room_suffix = ""
	_refresh_biome_room_label(biome_id)
	_refresh_elite_status(_is_elite_defeated())
	if biome_id == 2:
		_played_biome2_entry_transition = true
		play_biome_transition(2)
	else:
		_played_biome2_entry_transition = false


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
		_refresh_biome_room_label(biome_id)
	_refresh_elite_status(_is_elite_defeated())
	if state == 1 and biome_id == 2 and not _played_biome2_entry_transition:
		_played_biome2_entry_transition = true
		play_biome_transition(2)


func set_room_info(room_label: String) -> void:
	_room_suffix = room_label.strip_edges()
	_refresh_biome_room_label(_current_biome_id)


func _refresh_biome_room_label(biome_id: int) -> void:
	if biome_room_label == null:
		return
	var info := _GameData.get_biome_info(biome_id)
	var b_name := str(info.get("name_vi", "Ngục Tối" if biome_id == 1 else "Hầm Mộ Tro Tàn")).to_upper()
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
		set_boss_engaged(false)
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
	if upper == "ĐẠI CAI NGỤC MALAKOR":
		return "Đại Cai Ngục Malakor"
	return _elite_name_override if not _elite_name_override.is_empty() else upper


func _refresh_elite_status(defeated: bool) -> void:
	var elite_upper := _get_elite_upper_name()
	var elite_display := _get_elite_display_name()
	if elite_name_label != null:
		elite_name_label.text = elite_upper

	if defeated:
		elite_status_dot.color = _Theme.COL_JADE_BRIGHT
		elite_status_label.text = "%s: Đã hạ gục" % elite_display
		elite_status_label.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
		elite_bar_box.visible = false
		return

	if _boss_engaged:
		var boss_frenzy := (_boss_phase >= 3) or (_torch_percent <= 0.0)
		elite_status_dot.color = _Theme.COL_BLOOD_BRIGHT
		elite_status_label.text = "%s: Cuồng Bạo!" % elite_display if boss_frenzy else "%s: Đấu trường" % elite_display
		elite_status_label.add_theme_color_override("font_color", _Theme.COL_BLOOD_BRIGHT if boss_frenzy else _Theme.COL_TORCH_CORE)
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
	_elite_frenzy = (ratio < 0.40) or (_torch_percent <= 0.0)
	_refresh_elite_status(_is_elite_defeated())


func set_boss_engaged(
	engaged: bool,
	boss_name: String = "ĐẠI CAI NGỤC MALAKOR",
	current_hp: int = 650,
	max_hp: int = 650,
	phase: int = 1
) -> void:
	_boss_engaged = engaged
	if not engaged:
		boss_bar_box.visible = false
		boss_quote_label.visible = false
		_boss_quote_timer = 0.0
		_refresh_elite_status(_is_elite_defeated())
		return

	elite_bar_box.visible = false
	boss_name_label.text = boss_name.to_upper()
	_boss_max_hp = maxi(1, max_hp)
	_boss_hp = clampi(current_hp, 0, _boss_max_hp)
	_boss_phase = clampi(phase, 1, 3)
	boss_bar_box.visible = true
	_render_boss_bar()
	set_boss_phase(_boss_phase, str(BOSS_PHASE_QUOTES.get(_boss_phase, "")))
	_refresh_elite_status(_is_elite_defeated())


func update_boss_hp(current_hp: int, max_hp: int, phase: int = -1) -> void:
	_boss_max_hp = maxi(1, max_hp)
	_boss_hp = clampi(current_hp, 0, _boss_max_hp)
	var ratio := float(_boss_hp) / float(_boss_max_hp)
	var target_phase := phase
	if target_phase < 1:
		if ratio < 0.30 or _torch_percent <= 0.0:
			target_phase = 3
		elif ratio <= 0.65:
			target_phase = 2
		else:
			target_phase = 1
	target_phase = clampi(target_phase, 1, 3)
	if target_phase != _boss_phase:
		set_boss_phase(target_phase, str(BOSS_PHASE_QUOTES.get(target_phase, "")))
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

	var display_quote := quote if not quote.is_empty() else str(BOSS_PHASE_QUOTES.get(_boss_phase, ""))
	if not display_quote.is_empty():
		boss_quote_label.text = display_quote
		boss_quote_label.visible = true
		_boss_quote_timer = 3.2
	_refresh_elite_status(_is_elite_defeated())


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
		boss_bar_box.visible = false
		elite_bar_box.visible = false
		pause_menu.visible = false
		settings_menu.visible = false
		shop_overlay.visible = false
		mutation_overlay.visible = false
		biome_transition.visible = false
		_banner_hold_left = 0.0
		_banner_fade_left = 0.0


func _is_elite_defeated() -> bool:
	var rm := _get_run_manager()
	if rm == null:
		return false
	if _is_procedural_biome1_boss() and bool(rm.get("boss_defeated")):
		return true
	return bool(rm.get("elite_defeated"))
