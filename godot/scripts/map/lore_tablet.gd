extends Node2D

## Interactive LoreTablet prop (Biome 3).
## Displays lore from GameData.LORE_ENTRIES via [E] and persists read ID in SaveManager.

const _GameData := preload("res://scripts/run/game_data.gd")
const _SpriteSheetLoader := preload("res://scripts/art/sprite_sheet_loader.gd")
const LORE_JSON_PATH := "res://art/lore_tablet.json"

signal lore_read(lore_id: String, entry: Dictionary)

@export var lore_id: String = "lore_b3_sanctum"
@export var interact_radius: float = 38.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var glow_light: PointLight2D = $GlowLight
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/MarginContainer/Label

var is_read: bool = false
var _player_near: bool = false


func _ready() -> void:
	add_to_group("lore_tablets")
	_SpriteSheetLoader.apply_to_animated_sprite(sprite, LORE_JSON_PATH)
	if prompt_label != null:
		prompt_label.text = "[E] Đọc Bia Cổ Tự"
	if prompt_panel != null:
		prompt_panel.visible = false
	_sync_read_state()


func configure(p_lore_id: String) -> void:
	lore_id = p_lore_id
	if is_inside_tree():
		_sync_read_state()


func _sync_read_state() -> void:
	var sm := get_node_or_null("/root/SaveManager") if is_inside_tree() else null
	if sm != null and sm.has_method("has_discovered_lore"):
		is_read = bool(sm.call("has_discovered_lore", lore_id))
	if sprite != null and sprite.sprite_frames != null:
		sprite.play("read" if is_read else "unread")
	if glow_light != null:
		glow_light.energy = 0.25 if is_read else 0.70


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
		interact()
		get_viewport().set_input_as_handled()


func interact() -> Dictionary:
	var entry := _GameData.get_lore_entry(lore_id)
	if entry.is_empty():
		return {}
	is_read = true
	var sm := get_node_or_null("/root/SaveManager") if is_inside_tree() else null
	if sm != null and sm.has_method("mark_lore_discovered"):
		sm.call("mark_lore_discovered", lore_id)
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation("read"):
		sprite.play("read")
	if glow_light != null:
		glow_light.energy = 0.25
	var shown_in_hud := false
	if is_inside_tree():
		for h in get_tree().get_nodes_in_group("hud"):
			if is_instance_valid(h) and h.has_method("show_lore"):
				if bool(h.call("show_lore", lore_id, 6.0)):
					shown_in_hud = true
					break
	if not shown_in_hud:
		var rm := get_node_or_null("/root/RunManager") if is_inside_tree() else null
		if rm != null and rm.has_signal("banner_requested"):
			rm.emit_signal(
				"banner_requested",
				str(entry.get("title_vi", "Bia Cổ Tự")),
				str(entry.get("body_vi", "")),
				5.5,
				"info"
			)
	lore_read.emit(lore_id, entry)
	return entry
