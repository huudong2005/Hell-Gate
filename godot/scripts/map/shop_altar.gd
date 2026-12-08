extends Node2D

## Interactive Shop Altar ("Người Buôn Tro Tàn") placed in SHOP rooms.
## Pressing [E] opens ShopOverlay (if registered on HUD) or emits shop_requested.
## Also exposes direct helper methods buy_item() and contribute_blueprint() wired to ShopLogic + RunManager.

signal shop_requested(altar: Node)
signal item_purchased(item_id: String, result: Dictionary)
signal blueprint_contributed(result: Dictionary)

const _ShopLogic := preload("res://scripts/systems/shop_logic.gd")
const SHOP_ALTAR_TEX := "res://art/shop_altar.png"

@export var interact_radius: float = 46.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var lantern_light: PointLight2D = $LanternLight
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/MarginContainer/Label

var _player_near: bool = false


func _ready() -> void:
	add_to_group("shop_altars")
	_ensure_temp_texture()
	if prompt_label != null:
		prompt_label.text = "[E] Người Buôn Tro Tàn"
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
	var tex := load(SHOP_ALTAR_TEX) as Texture2D
	if tex != null:
		sprite.texture = tex
		sprite.centered = true
		sprite.offset = Vector2(0.0, -22.0)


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
	shop_requested.emit(self)
	if not is_inside_tree():
		return
	for hud in get_tree().get_nodes_in_group("hud"):
		if hud != null and hud.has_method("open_shop"):
			hud.call("open_shop", self)
			return
	var cur := get_tree().current_scene
	if cur != null:
		var hud_node := cur.get_node_or_null("HUD")
		if hud_node != null and hud_node.has_method("open_shop"):
			hud_node.call("open_shop", self)


func get_inventory() -> Array[Dictionary]:
	var rm := get_node_or_null("/root/RunManager") if is_inside_tree() else null
	var biome_id := int(rm.get("current_biome")) if rm != null else 1
	var snap := {}
	if rm != null:
		snap = {
			"shop_counts": rm.get("shop_purchases_biome"),
			"run_counts": rm.get("shop_purchases"),
		}
	return _ShopLogic.get_shop_inventory(biome_id, snap)


func buy_item(item_id: String) -> Dictionary:
	var rm := get_node_or_null("/root/RunManager") if is_inside_tree() else null
	if rm != null and rm.has_method("buy_shop_item"):
		var res: Dictionary = rm.call("buy_shop_item", item_id)
		if bool(res.get("ok", false)):
			item_purchased.emit(item_id, res)
		return res
	return {"ok": false, "reason": "no_run_manager"}


func contribute_blueprint(amount: int = -1, blueprint_id: String = "hellfire_greatsword") -> Dictionary:
	var rm := get_node_or_null("/root/RunManager") if is_inside_tree() else null
	var sm := get_node_or_null("/root/SaveManager") if is_inside_tree() else null
	if rm == null or sm == null:
		return {"ok": false, "reason": "missing_managers"}
	var run_cells := int(rm.get("run_cells"))
	if run_cells > 0 and rm.has_method("bank_run_cells"):
		rm.call("bank_run_cells", run_cells)
	var bp_cost := 60
	var res: Dictionary = sm.call("contribute_blueprint", blueprint_id, amount, bp_cost)
	blueprint_contributed.emit(res)
	return res
