extends Node2D

## Interactive Brazier prop: refills Player torch to 100% on [E] within 40px,
## and pauses torch drain / refills +25%/s within 48px aura while lit.

const _GameData := preload("res://scripts/run/game_data.gd")
const _PixelfxLoader := preload("res://scripts/pixelfx_loader.gd")
const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")

const BRAZIER_SHEET_PATH := "res://art/brazier_states.png"
const TORCH_JSON_PATH := "res://fx/torch.json"
const TORCH_PNG_PATH := "res://fx/torch.png"

@export var brazier_id: String = "brazier_1"
@export var starts_lit: bool = false
@export var is_boss_arena: bool = false

@onready var base_sprite: Sprite2D = $BaseSprite
@onready var flame_sprite: AnimatedSprite2D = $FlameSprite
@onready var torch_light: PointLight2D = $TorchLight
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/MarginContainer/Label

var is_lit: bool = false
var _player_in_aura: bool = false
var _player_in_interact: bool = false


func _ready() -> void:
	add_to_group("braziers")
	if is_boss_arena:
		add_to_group("boss_arena_braziers")
	_setup_base_sprite()
	_setup_flame_fx()
	if prompt_label != null:
		prompt_label.text = _GameData.get_copy("brazier_prompt", "[E] Châm lại đuốc")
	if prompt_panel != null:
		prompt_panel.visible = false

	_set_lit(starts_lit or RunManager.is_brazier_lit(brazier_id))
	if not RunManager.run_state_changed.is_connected(_on_run_state_changed):
		RunManager.run_state_changed.connect(_on_run_state_changed)


func _setup_base_sprite() -> void:
	if base_sprite == null:
		return
	var tex := load(BRAZIER_SHEET_PATH) as Texture2D
	if tex != null:
		base_sprite.texture = tex
		base_sprite.hframes = 2
		base_sprite.vframes = 1
		base_sprite.centered = true
		base_sprite.offset = Vector2(0, -15)


func _setup_flame_fx() -> void:
	if flame_sprite == null:
		return
	var spec := _PixelfxLoader.load_into_animated_sprite(flame_sprite, TORCH_JSON_PATH, TORCH_PNG_PATH)
	if bool(spec.get("ok", false)):
		flame_sprite.play(str(spec.get("anim_name", "torch")))


func _on_run_state_changed(new_state: int, _prev_state: int) -> void:
	if new_state == RunManager.RunState.PLAYING:
		_set_lit(starts_lit or RunManager.is_brazier_lit(brazier_id))
		_player_in_aura = false
		_player_in_interact = false


func _set_lit(lit: bool) -> void:
	is_lit = lit
	if base_sprite != null:
		base_sprite.frame = 1 if is_lit else 0
	if flame_sprite != null:
		flame_sprite.visible = is_lit
	if torch_light != null:
		torch_light.enabled = is_lit


func _process(_delta: float) -> void:
	var player: Node2D = null
	for node in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			player = node as Node2D
			break
	if player == null:
		_player_in_aura = false
		_player_in_interact = false
		if prompt_panel != null:
			prompt_panel.visible = false
		return

	var dist := global_position.distance_to(player.global_position)
	_player_in_aura = is_lit and dist <= _GameData.BRAZIER_AURA_RADIUS
	_player_in_interact = dist <= _GameData.BRAZIER_INTERACT_RADIUS

	if prompt_panel != null:
		prompt_panel.visible = _player_in_interact and RunManager.run_state == RunManager.RunState.PLAYING and not _is_hud_banner_visible()

	_sync_global_brazier_aura()


func _is_hud_banner_visible() -> bool:
	if not is_inside_tree():
		return false
	for hud in get_tree().get_nodes_in_group("hud"):
		if not is_instance_valid(hud) or hud.is_queued_for_deletion():
			continue
		var banner := hud.get_node_or_null("RootControl/BannerAnchor/BannerPanel") as CanvasItem
		if banner != null and banner.visible:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_interact:
		return
	if RunManager.run_state != RunManager.RunState.PLAYING:
		return
	if InputMap.has_action("interact") and event.is_action_pressed("interact"):
		interact()
		get_viewport().set_input_as_handled()


func interact() -> void:
	_trigger_player_interact_anim()
	_set_lit(true)
	RunManager.refill_torch(brazier_id, true)
	RunManager.set_near_lit_brazier(true)
	_spawn_relight_sparks()
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "torch_relight", 0.04)


func _trigger_player_interact_anim() -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			if node.has_method("play_interact_anim"):
				node.call("play_interact_anim")
			break


func extinguish() -> void:
	if not is_lit:
		return
	_set_lit(false)
	_player_in_aura = false
	_sync_global_brazier_aura()
	_spawn_relight_sparks()
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "torch_extinguish", 0.04)


func is_player_in_lit_aura() -> bool:
	return _player_in_aura


func _sync_global_brazier_aura() -> void:
	var any_near := false
	for node in get_tree().get_nodes_in_group("braziers"):
		if node != null and node.has_method("is_player_in_lit_aura"):
			if bool(node.call("is_player_in_lit_aura")):
				any_near = true
				break
	RunManager.set_near_lit_brazier(any_near)


func _spawn_relight_sparks() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := _HitSparksScene.instantiate()
	fx.global_position = global_position + Vector2(0, -20)
	parent.add_child(fx)
	if fx.has_method("burst"):
		fx.call("burst", "fire", 0.0)
