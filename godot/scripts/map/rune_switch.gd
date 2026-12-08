extends Node2D

## Interactive Rune Switch: activates on [E] (interact) OR weapon/bolt hit (take_hit).
## Unlocks all matching RuneDoor nodes with lock_id == target_lock_id.

signal activated(switch_id: String, target_lock_id: String)

const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")
const RUNE_SWITCH_TEX := "res://art/rune_switch.png"

@export var switch_id: String = "rune_sw_1"
@export var target_lock_id: String = "rune_gate_1"
@export var interact_radius: float = 42.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var rune_light: PointLight2D = $RuneLight
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/MarginContainer/Label

var is_activated: bool = false
var _player_near: bool = false


func _ready() -> void:
	add_to_group("rune_switches")
	add_to_group("hittables")
	_setup_visual()
	_sync_visual()


func configure(p_switch_id: String, p_target_lock_id: String) -> void:
	switch_id = p_switch_id
	target_lock_id = p_target_lock_id


func _setup_visual() -> void:
	if sprite != null:
		var tex := load(RUNE_SWITCH_TEX) as Texture2D
		if tex != null:
			sprite.texture = tex
			sprite.hframes = 2
			sprite.vframes = 1
			sprite.centered = true
			sprite.offset = Vector2(0.0, -11.0)
	if prompt_label != null:
		prompt_label.text = "[E] / Đánh để kích hoạt Ấn Ký"
	if prompt_panel != null:
		prompt_panel.visible = false


func _sync_visual() -> void:
	if sprite != null:
		sprite.frame = 1 if is_activated else 0
		sprite.modulate = Color.WHITE
	if rune_light != null:
		rune_light.color = Color(0.37, 0.95, 0.84, 1.0) if is_activated else Color(1.0, 0.55, 0.25, 1.0)
		rune_light.energy = 1.25 if is_activated else 0.55


func _process(_delta: float) -> void:
	if is_activated:
		_player_near = false
		if prompt_panel != null:
			prompt_panel.visible = false
		return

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
	if is_activated or not _player_near:
		return
	if RunManager.run_state != RunManager.RunState.PLAYING:
		return
	if InputMap.has_action("interact") and event.is_action_pressed("interact"):
		interact()
		get_viewport().set_input_as_handled()


func take_hit(_hit_info: Dictionary = {}) -> Dictionary:
	var changed := interact()
	return {"hit": true, "damage": 0, "killed": false, "activated": changed}


func interact() -> bool:
	if is_activated:
		return false
	is_activated = true
	_sync_visual()
	if prompt_panel != null:
		prompt_panel.visible = false
	_spawn_sparks()
	_unlock_matching_doors()
	var rm := get_node_or_null("/root/RunManager") if is_inside_tree() else null
	if rm != null and rm.has_method("grant_rune_key"):
		rm.call("grant_rune_key")
	activated.emit(switch_id, target_lock_id)
	return true


func _unlock_matching_doors() -> void:
	if not is_inside_tree():
		return
	for door in get_tree().get_nodes_in_group("rune_doors"):
		if door == null:
			continue
		if str(door.get("lock_id")) == target_lock_id and door.has_method("register_switch_activated"):
			door.call("register_switch_activated", switch_id)


func _spawn_sparks() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := _HitSparksScene.instantiate()
	fx.global_position = global_position + Vector2(0.0, -8.0)
	parent.add_child(fx)
	if fx.has_method("burst"):
		fx.call("burst", "crit", 0.0)
