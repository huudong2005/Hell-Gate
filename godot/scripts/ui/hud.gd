extends CanvasLayer

## GD1 In-Game HUD (480x270 pixel-art crisp layout per docs/DESIGN.md §9 & COPY-GD1.md).
## Connects to RunManager signals for HP, Torch (3 tiers), 4 Weapon slots, Banners,
## Brazier/Gate interaction prompts, Elite status/HP bar, and Death/Victory overlays.

const _GameData := preload("res://scripts/run/game_data.gd")
const _Theme := preload("res://scripts/ui/gothic_ui_theme.gd")

const WEAPONS_ICONS_PATH := "res://art/weapons_icons.png"

const HP_BAR_INNER_W := 102.0
const TORCH_BAR_INNER_W := 94.0
const ELITE_BAR_INNER_W := 218.0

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

# Bottom-left weapon slots
@onready var weapon_name_label: Label = $RootControl/BottomLeftMargin/WeaponVBox/WeaponNameLabel
@onready var weapon_slots_row: HBoxContainer = $RootControl/BottomLeftMargin/WeaponVBox/WeaponSlotsRow

# Top-center banner
@onready var banner_anchor: Control = $RootControl/BannerAnchor
@onready var banner_panel: PanelContainer = $RootControl/BannerAnchor/BannerPanel
@onready var banner_title_label: Label = $RootControl/BannerAnchor/BannerPanel/MarginContainer/VBoxContainer/BannerTitle
@onready var banner_body_label: Label = $RootControl/BannerAnchor/BannerPanel/MarginContainer/VBoxContainer/BannerBody

# Interaction prompt
@onready var prompt_panel: PanelContainer = $RootControl/PromptPanel
@onready var prompt_label: Label = $RootControl/PromptPanel/MarginContainer/PromptLabel

# Bottom-center Elite bar
@onready var elite_bar_box: VBoxContainer = $RootControl/EliteBarBox
@onready var elite_name_label: Label = $RootControl/EliteBarBox/EliteNameLabel
@onready var elite_bar_frame: ColorRect = $RootControl/EliteBarBox/EliteBarFrame
@onready var elite_bar_fill: ColorRect = $RootControl/EliteBarBox/EliteBarFrame/EliteBarFill
@onready var elite_bar_highlight: ColorRect = $RootControl/EliteBarBox/EliteBarFrame/EliteBarFill/EliteBarHighlight

# Overlays
@onready var death_screen: Control = $RootControl/DeathScreen
@onready var victory_screen: Control = $RootControl/VictoryScreen

var _slot_panels: Array[Panel] = []
var _slot_key_labels: Array[Label] = []
var _slot_active_styles: Array[StyleBoxFlat] = []
var _slot_inactive_styles: Array[StyleBoxFlat] = []

var _torch_percent: float = 100.0
var _torch_tier: int = 2
var _flash_elapsed: float = 0.0

var _banner_hold_left: float = 0.0
var _banner_fade_left: float = 0.0
const BANNER_FADE_DURATION := 0.45

var _custom_prompt_active: bool = false
var _custom_prompt_text: String = ""
var _custom_prompt_world_pos: Vector2 = Vector2.ZERO
var _custom_prompt_has_world_pos: bool = false

var _elite_engaged: bool = false
var _elite_hp: int = 260
var _elite_max_hp: int = 260
var _elite_frenzy: bool = false
var _run_manager: Node = null


func _ready() -> void:
	_setup_static_styles()
	_build_weapon_slots()
	_connect_run_manager()
	_sync_from_run_manager()


func _exit_tree() -> void:
	_disconnect_run_manager()


func _process(delta: float) -> void:
	_flash_elapsed += delta
	_update_torch_warning_flash()
	_update_banner_timer(delta)
	_update_prompt_display()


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

	death_screen.visible = false
	victory_screen.visible = false


func _build_weapon_slots() -> void:
	for child in weapon_slots_row.get_children():
		child.queue_free()
	_slot_panels.clear()
	_slot_key_labels.clear()
	_slot_active_styles.clear()
	_slot_inactive_styles.clear()

	var sheet := load(WEAPONS_ICONS_PATH) as Texture2D
	var weapons := _GameData.get_all_weapons()

	for i in range(_GameData.WEAPON_COUNT):
		var slot_holder := Control.new()
		slot_holder.custom_minimum_size = Vector2(20, 22)
		slot_holder.mouse_filter = Control.MOUSE_FILTER_PASS

		var panel := Panel.new()
		panel.position = Vector2(0, 2)
		panel.size = Vector2(20, 20)
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.tooltip_text = str(weapons[i].get("name_vi", "")) if i < weapons.size() else ""

		var active_sb := _Theme.make_panel_style(_Theme.COL_STONE_MID, _Theme.COL_TORCH_CORE, 1, 0, 0)
		var inactive_sb := _Theme.make_panel_style(_Theme.COL_STONE_VOID, _Theme.COL_STONE_RIM, 1, 0, 0)
		_slot_active_styles.append(active_sb)
		_slot_inactive_styles.append(inactive_sb)
		panel.add_theme_stylebox_override("panel", inactive_sb)

		if sheet != null:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(i * 16, 0, 16, 16)

			var icon := TextureRect.new()
			icon.texture = atlas
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.stretch_mode = TextureRect.STRETCH_KEEP
			icon.position = Vector2(2, 2)
			icon.size = Vector2(16, 16)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
				var rm := get_node_or_null("/root/RunManager")
				if rm != null and rm.has_method("select_weapon"):
					rm.select_weapon(slot_idx)
		)

		slot_holder.add_child(panel)
		weapon_slots_row.add_child(slot_holder)
		_slot_panels.append(panel)
		_slot_key_labels.append(key_lbl)


func _get_run_manager() -> Node:
	if is_instance_valid(_run_manager):
		return _run_manager
	if not is_inside_tree():
		return null
	_run_manager = get_node_or_null("/root/RunManager")
	return _run_manager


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
	if not rm.run_state_changed.is_connected(_on_run_state_changed):
		rm.run_state_changed.connect(_on_run_state_changed)
	if not rm.banner_requested.is_connected(_on_banner_requested):
		rm.banner_requested.connect(_on_banner_requested)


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
	if _run_manager.run_state_changed.is_connected(_on_run_state_changed):
		_run_manager.run_state_changed.disconnect(_on_run_state_changed)
	if _run_manager.banner_requested.is_connected(_on_banner_requested):
		_run_manager.banner_requested.disconnect(_on_banner_requested)
	_run_manager = null


func _sync_from_run_manager() -> void:
	var rm := _get_run_manager()
	if rm == null:
		_on_hp_changed(_GameData.PLAYER_MAX_HP, _GameData.PLAYER_MAX_HP)
		_on_torch_changed(_GameData.TORCH_MAX_FUEL, _GameData.TORCH_MAX_FUEL, 2)
		_on_weapon_changed(0, _GameData.get_weapon(0))
		_refresh_elite_status(false)
		return

	_on_hp_changed(int(rm.get("player_hp")), int(rm.get("max_hp")))
	var tier := int(rm.call("get_torch_tier")) if rm.has_method("get_torch_tier") else 2
	_on_torch_changed(float(rm.get("torch_fuel")), float(rm.get("max_torch_fuel")), tier)
	var cur_idx := int(rm.get("current_weapon_index"))
	var cur_weapon: Dictionary = rm.call("get_current_weapon") if rm.has_method("get_current_weapon") else _GameData.get_weapon(cur_idx)
	_on_weapon_changed(cur_idx, cur_weapon)
	_refresh_elite_status(bool(rm.get("elite_defeated")))

	var state := int(rm.get("run_state"))
	_apply_run_state_overlays(state)

	# When MainMenu calls RunManager.start_run() before changing scene to Biome1,
	# HUD mounts right after banner_requested fired. Show the intro banner cleanly.
	if state == 1 and float(rm.get("run_time")) < 0.35:
		show_banner(
			_GameData.get_copy("biome1_title"),
			_GameData.get_copy("biome1_intro"),
			3.5,
			"biome_intro"
		)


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
	var name_vi := str(weapon_data.get("name_vi", ""))
	if name_vi.is_empty():
		name_vi = str(_GameData.get_weapon(weapon_index).get("name_vi", ""))
	weapon_name_label.text = name_vi

	for i in range(_slot_panels.size()):
		var panel := _slot_panels[i]
		var key_lbl := _slot_key_labels[i]
		var is_active := (i == weapon_index)
		panel.add_theme_stylebox_override("panel", _slot_active_styles[i] if is_active else _slot_inactive_styles[i])
		panel.position.y = 0.0 if is_active else 2.0
		key_lbl.add_theme_color_override("font_color", _Theme.COL_TORCH_CORE if is_active else _Theme.COL_STEEL_EDGE)


func _on_elite_defeated_changed(defeated: bool) -> void:
	if not is_inside_tree():
		return
	if defeated:
		_elite_engaged = false
	_refresh_elite_status(defeated)


func _refresh_elite_status(defeated: bool) -> void:
	if defeated:
		elite_status_dot.color = _Theme.COL_JADE_BRIGHT
		elite_status_label.text = "Cai Ngục Vô Diện: Đã hạ gục"
		elite_status_label.add_theme_color_override("font_color", _Theme.COL_JADE_BRIGHT)
		elite_bar_box.visible = false
		return

	if _elite_engaged:
		var frenzy_active := _elite_frenzy or (_torch_percent <= 0.0)
		elite_status_dot.color = _Theme.COL_BLOOD_BRIGHT
		elite_status_label.text = "Cai Ngục Vô Diện: Cuồng Bạo!" if frenzy_active else "Cai Ngục Vô Diện: Đấu trường"
		elite_status_label.add_theme_color_override("font_color", _Theme.COL_BLOOD_BRIGHT if frenzy_active else _Theme.COL_TORCH_CORE)
		elite_bar_box.visible = true
		return

	elite_status_dot.color = _Theme.COL_TORCH_MID
	elite_status_label.text = "Cai Ngục Vô Diện: Chờ trong ngục"
	elite_status_label.add_theme_color_override("font_color", _Theme.COL_STEEL_EDGE)
	elite_bar_box.visible = false


func set_elite_engaged(engaged: bool, current_hp: int = -1, max_hp: int = -1) -> void:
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

	# Brazier.tscn and ExitGate.tscn render their own world-space prompts above the props.
	# HUD only displays a prompt when explicitly requested via show_interact_prompt().
	if not playing or not _custom_prompt_active or _custom_prompt_text.is_empty():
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
		var default_y := 214.0 if elite_bar_box.visible else 234.0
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
		_banner_hold_left = 0.0
		_banner_fade_left = 0.0


func _is_elite_defeated() -> bool:
	var rm := _get_run_manager()
	return rm != null and bool(rm.get("elite_defeated"))
