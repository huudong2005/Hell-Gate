extends Node2D

## RewardChest placed inside SECRET and RUNE_LOCK treasure vaults.
## Opens via [E] (interact) or attack hit (take_hit), spawning CellPickups + HP/Torch restore.

signal opened(chest_id: String, cells_spawned: int)

const _CellPickupScene := preload("res://scenes/items/CellPickup.tscn")
const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")

@export var chest_id: String = "secret_chest_1"
@export var cells_min: int = 18
@export var cells_max: int = 25
@export var heal_hp: int = 20
@export var refill_torch: bool = true
@export var drops_blueprint_if_missing: bool = false
@export var interact_radius: float = 40.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var glow_light: PointLight2D = $GlowLight
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/MarginContainer/Label

var is_opened: bool = false
var _player_near: bool = false


func _ready() -> void:
	add_to_group("reward_chests")
	add_to_group("hittables")
	_ensure_temp_texture()
	if prompt_label != null:
		prompt_label.text = "[E] Mở Rương Tro Tàn"
	if prompt_panel != null:
		prompt_panel.visible = false


func configure(cfg: Dictionary) -> void:
	chest_id = str(cfg.get("chest_id", chest_id))
	cells_min = int(cfg.get("cells_min", cells_min))
	cells_max = int(cfg.get("cells_max", cells_max))
	heal_hp = int(cfg.get("heal_hp", heal_hp))
	refill_torch = bool(cfg.get("refill_torch", refill_torch))
	drops_blueprint_if_missing = bool(cfg.get("drops_blueprint_if_missing", drops_blueprint_if_missing))


func _ensure_temp_texture() -> void:
	if sprite == null:
		return
	# TEMP_PLACEHOLDER_ART: 20x16 procedural ironbound ember chest
	var img := Image.create(20, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var wood := Color(0.24, 0.16, 0.13, 1.0)
	var trim := Color(0.55, 0.45, 0.25, 1.0)
	var core := Color(1.0, 0.76, 0.24, 1.0) if not is_opened else Color(0.20, 0.22, 0.28, 1.0)
	for y in range(4, 16):
		for x in range(1, 19):
			img.set_pixel(x, y, wood)
	for x in range(1, 19):
		img.set_pixel(x, 4, trim)
		img.set_pixel(x, 9, trim)
		img.set_pixel(x, 15, trim)
	for y in range(4, 16):
		img.set_pixel(1, y, trim)
		img.set_pixel(18, y, trim)
	img.set_pixel(9, 8, core)
	img.set_pixel(10, 8, core)
	img.set_pixel(9, 9, core)
	img.set_pixel(10, 9, core)
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.offset = Vector2(0.0, -8.0)


func _process(_delta: float) -> void:
	if is_opened:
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
	if is_opened or not _player_near:
		return
	if RunManager.run_state != RunManager.RunState.PLAYING:
		return
	if InputMap.has_action("interact") and event.is_action_pressed("interact"):
		interact()
		get_viewport().set_input_as_handled()


func take_hit(_hit_info: Dictionary = {}) -> Dictionary:
	var ok := interact()
	return {"hit": true, "damage": 0, "killed": false, "opened": ok}


func interact() -> bool:
	if is_opened:
		return false
	is_opened = true
	_ensure_temp_texture()
	if prompt_panel != null:
		prompt_panel.visible = false
	if glow_light != null:
		glow_light.energy = 0.25

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var total_cells := rng.randi_range(mini(cells_min, cells_max), maxi(cells_min, cells_max))
	_spawn_cells(total_cells, rng)

	var rm := get_node_or_null("/root/RunManager") if is_inside_tree() else null
	if rm != null:
		if heal_hp > 0 and rm.has_method("heal_player"):
			rm.call("heal_player", heal_hp)
		if refill_torch and rm.has_method("refill_torch"):
			rm.call("refill_torch", "", false)
		if drops_blueprint_if_missing:
			var sm := get_node_or_null("/root/SaveManager") if is_inside_tree() else null
			if sm != null and sm.has_method("is_blueprint_found") and not bool(sm.call("is_blueprint_found", "hellfire_greatsword")):
				if sm.has_method("mark_blueprint_found"):
					sm.call("mark_blueprint_found", "hellfire_greatsword")
				if rm.has_signal("banner_requested"):
					rm.emit_signal("banner_requested", "NHẶT ĐƯỢC BẢN VẼ", "Bản vẽ: Đại Kiếm Lửa Ngục!", 2.5, "blueprint")

	var parent := get_parent()
	if parent != null:
		var fx := _HitSparksScene.instantiate()
		fx.global_position = global_position + Vector2(0.0, -10.0)
		parent.add_child(fx)
		if fx.has_method("burst"):
			fx.call("burst", "crit", 0.0)

	opened.emit(chest_id, total_cells)
	return true


func _spawn_cells(total_cells: int, rng: RandomNumberGenerator) -> void:
	var parent := get_parent()
	if parent == null or total_cells <= 0:
		return
	var orb_count := mini(total_cells, 8)
	var base_val := total_cells / orb_count
	var rem := total_cells % orb_count
	for i in range(orb_count):
		var orb := _CellPickupScene.instantiate()
		var val := base_val + (1 if i < rem else 0)
		orb.global_position = global_position + Vector2(0.0, -10.0)
		parent.add_child(orb)
		if orb.has_method("configure"):
			var vx := rng.randf_range(-70.0, 70.0)
			var vy := rng.randf_range(-140.0, -85.0)
			orb.call("configure", val, Vector2(vx, vy), global_position.y)
