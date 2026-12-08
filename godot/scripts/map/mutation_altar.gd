extends Node2D

## Interactive Mutation Altar ("Lò Luyện Hồn / Bệ Biến Dị") placed in Sanctuary / Shop.
## Pressing [E] opens MutationOverlay (if available on HUD) or emits mutation_altar_requested.

signal mutation_altar_requested(altar: Node)

const _MutationSystem := preload("res://scripts/systems/mutation_system.gd")
const ALTAR_TEX := "res://art/shop_altar.png"

@export var interact_radius: float = 46.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var altar_light: PointLight2D = $AltarLight
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/MarginContainer/Label

var _player_near: bool = false


func _ready() -> void:
	add_to_group("mutation_altars")
	_ensure_temp_texture()
	if prompt_label != null:
		prompt_label.text = "[E] Lò Luyện Hồn (Biến Dị)"
	if prompt_panel != null:
		prompt_panel.visible = false
	if is_instance_valid(RunManager) and RunManager.has_signal("pause_changed") and not RunManager.pause_changed.is_connected(_on_pause_changed):
		RunManager.pause_changed.connect(_on_pause_changed)


func _exit_tree() -> void:
	if is_instance_valid(RunManager) and RunManager.has_signal("pause_changed") and RunManager.pause_changed.is_connected(_on_pause_changed):
		RunManager.pause_changed.disconnect(_on_pause_changed)


func _on_pause_changed(paused: bool) -> void:
	if paused and prompt_panel != null:
		prompt_panel.visible = false


func _ensure_temp_texture() -> void:
	if sprite == null:
		return
	var tex := load(ALTAR_TEX) as Texture2D
	if tex != null:
		sprite.texture = tex
		sprite.centered = true
		sprite.offset = Vector2(0.0, -22.0)
		sprite.modulate = Color(0.75, 1.0, 0.92, 1.0)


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
		prompt_panel.visible = _player_near and RunManager.run_state == RunManager.RunState.PLAYING and not RunManager.is_paused


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near:
		return
	if RunManager.run_state != RunManager.RunState.PLAYING or RunManager.is_paused:
		return
	if InputMap.has_action("interact") and event.is_action_pressed("interact"):
		interact()
		get_viewport().set_input_as_handled()


func interact() -> void:
	if prompt_panel != null:
		prompt_panel.visible = false
	mutation_altar_requested.emit(self)
	if not is_inside_tree():
		return
	for hud in get_tree().get_nodes_in_group("hud"):
		if hud != null and hud.has_method("open_mutations"):
			hud.call("open_mutations", self)
			return
	var cur := get_tree().current_scene
	if cur != null:
		var hud_node := cur.get_node_or_null("HUD")
		if hud_node != null and hud_node.has_method("open_mutations"):
			hud_node.call("open_mutations", self)


func get_choices(seed_val: int = 1) -> Array[Dictionary]:
	var rm := get_node_or_null("/root/RunManager") if is_inside_tree() else null
	var sm := get_node_or_null("/root/SaveManager") if is_inside_tree() else null
	var unlocked: Array[String] = []
	if sm != null and sm.has_method("get_unlocked_mutations"):
		for m in sm.call("get_unlocked_mutations"):
			unlocked.append(str(m))
	var active: Array[String] = []
	if rm != null:
		for m in rm.get("active_mutations"):
			active.append(str(m))
	return _MutationSystem.roll_choices(unlocked, active, seed_val, 3)


func equip_mutation(mutation_id: String) -> bool:
	var rm := get_node_or_null("/root/RunManager") if is_inside_tree() else null
	if rm != null and rm.has_method("equip_mutation"):
		return bool(rm.call("equip_mutation", mutation_id, true))
	return false
