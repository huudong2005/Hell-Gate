extends Node2D

## Hell Gate Exit Portal prop: locked until RunManager.elite_defeated == true.
## Entering or pressing [E] when unlocked triggers RunManager.reach_exit_gate().

const _GameData := preload("res://scripts/run/game_data.gd")
const PORTAL_SHEET_PATH := "res://art/hell_gate_portal_sheet.png"

@export var interact_radius: float = 44.0
@export var trigger_on_touch_when_open: bool = true

@onready var gate_sprite: AnimatedSprite2D = $GateSprite
@onready var portal_light: PointLight2D = $PortalLight
@onready var touch_area: Area2D = $TouchArea
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/MarginContainer/Label

var _is_open: bool = false
var _player_near: bool = false


func _ready() -> void:
	add_to_group("exit_gates")
	_setup_animations()
	_sync_gate_state(RunManager.elite_defeated)

	if not RunManager.elite_defeated_changed.is_connected(_on_elite_defeated_changed):
		RunManager.elite_defeated_changed.connect(_on_elite_defeated_changed)
	if not RunManager.run_state_changed.is_connected(_on_run_state_changed):
		RunManager.run_state_changed.connect(_on_run_state_changed)
	if touch_area != null and not touch_area.body_entered.is_connected(_on_touch_area_body_entered):
		touch_area.body_entered.connect(_on_touch_area_body_entered)


func _setup_animations() -> void:
	if gate_sprite == null:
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


func _on_elite_defeated_changed(defeated: bool) -> void:
	_sync_gate_state(defeated)


func _on_run_state_changed(new_state: int, _prev_state: int) -> void:
	if new_state == RunManager.RunState.PLAYING:
		_sync_gate_state(RunManager.elite_defeated)


func _sync_gate_state(unlocked: bool) -> void:
	_is_open = unlocked
	if gate_sprite != null and gate_sprite.sprite_frames != null:
		gate_sprite.play("open" if _is_open else "locked")
	if portal_light != null:
		portal_light.enabled = _is_open
		portal_light.energy = 1.45 if _is_open else 0.0
	if prompt_label != null:
		if _is_open:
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


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near:
		return
	if RunManager.run_state != RunManager.RunState.PLAYING:
		return
	if InputMap.has_action("interact") and event.is_action_pressed("interact"):
		RunManager.reach_exit_gate()
		get_viewport().set_input_as_handled()


func _on_touch_area_body_entered(body: Node) -> void:
	if not trigger_on_touch_when_open or not _is_open:
		return
	if RunManager.run_state != RunManager.RunState.PLAYING:
		return
	if body != null and body.is_in_group("player"):
		RunManager.reach_exit_gate()
