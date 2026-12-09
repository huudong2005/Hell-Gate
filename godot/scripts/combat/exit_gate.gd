extends Node2D

## Hell Gate Exit Portal prop: locked until RunManager.elite_defeated == true.
## Entering or pressing [E] when unlocked triggers RunManager.reach_exit_gate().

const _GameData := preload("res://scripts/run/game_data.gd")
const _SpriteSheetLoader := preload("res://scripts/art/sprite_sheet_loader.gd")
const _AtmosphereFxBuilder := preload("res://scripts/art/atmosphere_fx_builder.gd")
const PORTAL_SHEET_PATH := "res://art/hell_gate_portal_sheet.png"
const FINAL_GATE_JSON_PATH := "res://art/hell_gate_final_sheet.json"
const PORTAL_FX_JSON := "res://fx/portal.json"

@export var interact_radius: float = 44.0
@export var trigger_on_touch_when_open: bool = true
@export var gate_mode: String = "AUTO"
@export var next_biome_scene: String = ""
@export var use_final_gate_art: bool = false
@export var requires_boss_defeated: bool = false

@onready var gate_sprite: AnimatedSprite2D = $GateSprite
@onready var portal_light: PointLight2D = $PortalLight
@onready var touch_area: Area2D = $TouchArea
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/MarginContainer/Label

var _is_open: bool = false
var _player_near: bool = false
var _is_transitioning: bool = false
var _portal_fx: AnimatedSprite2D = null


func _ready() -> void:
	add_to_group("exit_gates")
	_setup_animations()
	_ensure_portal_fx()
	_sync_gate_state(_is_gate_unlocked_in_run())

	if not RunManager.elite_defeated_changed.is_connected(_on_elite_defeated_changed):
		RunManager.elite_defeated_changed.connect(_on_elite_defeated_changed)
	if not RunManager.boss_defeated_changed.is_connected(_on_boss_defeated_changed):
		RunManager.boss_defeated_changed.connect(_on_boss_defeated_changed)
	if not RunManager.run_state_changed.is_connected(_on_run_state_changed):
		RunManager.run_state_changed.connect(_on_run_state_changed)
	if touch_area != null and not touch_area.body_entered.is_connected(_on_touch_area_body_entered):
		touch_area.body_entered.connect(_on_touch_area_body_entered)


func _is_gate_unlocked_in_run() -> bool:
	if requires_boss_defeated:
		return bool(RunManager.boss_defeated)
	return bool(RunManager.elite_defeated or RunManager.boss_defeated)


func _on_boss_defeated_changed(_defeated: bool) -> void:
	_sync_gate_state(_is_gate_unlocked_in_run())


func _setup_animations() -> void:
	if gate_sprite == null:
		return
	if use_final_gate_art:
		var loaded := _SpriteSheetLoader.apply_to_animated_sprite(gate_sprite, FINAL_GATE_JSON_PATH)
		if bool(loaded.get("ok", false)):
			return
	var tex := load(PORTAL_SHEET_PATH) as Texture2D
	if tex == null:
		return

	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")

	frames.add_animation("locked")
	frames.set_animation_speed("locked", 1.0)
	frames.set_animation_loop("locked", false)
	var locked_atlas := AtlasTexture.new()
	locked_atlas.atlas = tex
	locked_atlas.region = Rect2(0, 0, 48, 64)
	frames.add_frame("locked", locked_atlas)

	frames.add_animation("open")
	frames.set_animation_speed("open", 6.0)
	frames.set_animation_loop("open", true)
	for col in range(1, 4):
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(col * 48, 0, 48, 64)
		frames.add_frame("open", atlas)

	gate_sprite.sprite_frames = frames
	gate_sprite.centered = true
	gate_sprite.offset = Vector2(0, -30)


func _on_elite_defeated_changed(_defeated: bool) -> void:
	_sync_gate_state(_is_gate_unlocked_in_run())


func _on_run_state_changed(new_state: int, _prev_state: int) -> void:
	if new_state == RunManager.RunState.PLAYING:
		_sync_gate_state(_is_gate_unlocked_in_run())


func _ensure_portal_fx() -> void:
	if _portal_fx != null and is_instance_valid(_portal_fx):
		return
	var fx_scale := 0.85 if use_final_gate_art else 0.62
	var fx_color := Color(1.0, 0.50, 0.28, 0.92) if use_final_gate_art else Color(0.48, 1.0, 0.88, 0.85)
	_portal_fx = _AtmosphereFxBuilder.create_fx_sprite(PORTAL_FX_JSON, {
		"scale": fx_scale,
		"z_index": 1,
		"unshaded": true,
		"modulate": fx_color,
		"autoplay": false,
	})
	if _portal_fx != null:
		_portal_fx.name = "PortalFx"
		_portal_fx.position = Vector2(0.0, -14.0 if use_final_gate_art else -10.0)
		add_child(_portal_fx)


func _sync_gate_state(unlocked: bool) -> void:
	_is_open = unlocked
	if gate_sprite != null and gate_sprite.sprite_frames != null:
		gate_sprite.play("open" if _is_open else "locked")
	if _portal_fx != null and is_instance_valid(_portal_fx):
		_portal_fx.visible = _is_open
		if _is_open:
			if not _portal_fx.is_playing():
				_portal_fx.play()
		else:
			_portal_fx.stop()
	if portal_light != null:
		portal_light.enabled = _is_open
		portal_light.energy = 1.45 if _is_open else 0.0
	if prompt_label != null:
		if _is_open:
			if gate_mode == "NEXT_BIOME":
				if next_biome_scene.contains("Biome3"):
					prompt_label.text = _GameData.get_copy("biome3_exit_prompt", "[E] Bước xuống Thánh Điện Lò Ngục")
				else:
					prompt_label.text = _GameData.get_copy("biome2_exit_prompt", "[E] Bước xuống Hầm Mộ Tro Tàn")
			elif use_final_gate_art:
				prompt_label.text = _GameData.get_copy("biome3_final_exit_prompt", "[E] Bước qua Cổng Địa Ngục")
			else:
				prompt_label.text = _GameData.get_copy("exit_prompt", "[E] Bước qua Cổng Thoát Ngục")
		else:
			prompt_label.text = "Cổng bị phong ấn"


func _process(_delta: float) -> void:
	var player: Node2D = null
	for node in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			player = node as Node2D
			break
	if player == null:
		_player_near = false
		if prompt_panel != null:
			prompt_panel.visible = false
		return

	_player_near = global_position.distance_to(player.global_position) <= interact_radius
	if prompt_panel != null:
		prompt_panel.visible = _player_near and RunManager.run_state == RunManager.RunState.PLAYING


func _locked_message() -> String:
	match int(RunManager.current_biome):
		3:
			if not bool(RunManager.elite_defeated):
				return _GameData.get_copy("elite_biome3_exit_locked", "Lối vào điện thờ vẫn bị phong ấn — hãy hạ Kẻ Gác Cổng Hắc Diện.")
			return _GameData.get_copy("boss_azrael_exit_locked", "Cổng Địa Ngục vẫn bị phong ấn — hãy hạ Vua Nguyền Azrael.")
		2:
			return _GameData.get_copy("elite_biome2_exit_locked", "Cổng Thoát Ngục vẫn bị phong ấn — hãy hạ Thẩm Phán Tro Tàn.")
	return _GameData.get_copy("exit_locked")


func _trigger_exit() -> void:
	if _is_transitioning:
		return
	if requires_boss_defeated and not bool(RunManager.boss_defeated):
		RunManager.banner_requested.emit(_locked_message(), "", 2.0, "warning")
		return

	var is_next_biome := (gate_mode == "NEXT_BIOME" and not next_biome_scene.is_empty())
	var suppressed_huds: Array[Node] = []
	if is_next_biome and is_inside_tree():
		for h in get_tree().get_nodes_in_group("hud"):
			if is_instance_valid(h) and h.has_method("_on_biome_changed"):
				var cb := Callable(h, "_on_biome_changed")
				if RunManager.biome_changed.is_connected(cb):
					RunManager.biome_changed.disconnect(cb)
					suppressed_huds.append(h)

	var ok := RunManager.reach_exit_gate(gate_mode)
	if not ok:
		for h in suppressed_huds:
			if is_instance_valid(h) and h.has_method("_on_biome_changed"):
				var cb := Callable(h, "_on_biome_changed")
				if not RunManager.biome_changed.is_connected(cb):
					RunManager.biome_changed.connect(cb)
		return

	if is_next_biome and is_inside_tree():
		_is_transitioning = true
		for h in get_tree().get_nodes_in_group("hud"):
			if not is_instance_valid(h):
				continue
			var trans := h.get_node_or_null("RootControl/BiomeTransition") as Control
			if trans != null:
				trans.visible = false
			var banner := h.get_node_or_null("RootControl/BannerAnchor/BannerPanel") as Control
			if banner != null:
				banner.visible = false
		RunManager.set_meta("pending_biome_transition", int(RunManager.current_biome))
		get_tree().call_deferred("change_scene_to_file", next_biome_scene)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near:
		return
	if RunManager.run_state != RunManager.RunState.PLAYING:
		return
	if InputMap.has_action("interact") and event.is_action_pressed("interact"):
		_trigger_exit()
		get_viewport().set_input_as_handled()


func _on_touch_area_body_entered(body: Node) -> void:
	if not trigger_on_touch_when_open or not _is_open:
		return
	if RunManager.run_state != RunManager.RunState.PLAYING:
		return
	if body != null and body.is_in_group("player"):
		_trigger_exit()
