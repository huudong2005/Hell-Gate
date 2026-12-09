extends Area2D

## Configurable Biome 3 enemy/boss projectile (BloodBolt, ChainHook, EclipseCrescent, ShadowOrb).
## Supports JSON sheet loading, torch drain on hit, chain pull, and Strong-Torch melee shatter.

const _SpriteSheetLoader := preload("res://scripts/art/sprite_sheet_loader.gd")
const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var col_shape: CollisionShape2D = $CollisionShape2D

var direction: Vector2 = Vector2.LEFT
var speed: float = 165.0
var max_range: float = 280.0
var damage: int = 20
var torch_drain_on_hit: float = 0.0
var pull_px: float = 0.0
var pull_origin_x: float = 0.0
var breakable_in_strong_torch: bool = false
var homing_strength: float = 0.0
var ignore_walls: bool = false

var _traveled: float = 0.0
var _spent: bool = false


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func configure(cfg: Dictionary) -> void:
	var dir_val: Variant = cfg.get("direction", Vector2.LEFT)
	direction = (dir_val as Vector2).normalized() if (dir_val is Vector2 and (dir_val as Vector2).length_squared() > 0.0001) else Vector2.LEFT
	damage = int(cfg.get("damage", 20))
	speed = float(cfg.get("speed", 165.0))
	max_range = float(cfg.get("max_range", 280.0))
	torch_drain_on_hit = float(cfg.get("torch_drain", 0.0))
	pull_px = float(cfg.get("pull_px", 0.0))
	pull_origin_x = float(cfg.get("pull_origin_x", global_position.x))
	breakable_in_strong_torch = bool(cfg.get("breakable_in_strong_torch", false))
	homing_strength = float(cfg.get("homing_strength", 0.0))
	ignore_walls = bool(cfg.get("ignore_walls", false))

	if breakable_in_strong_torch:
		add_to_group("breakable_in_strong_torch")
		collision_layer = 72 # 64 (enemy attack) | 8 (detectable by player MeleeHitbox)

	var hb_size: Vector2 = cfg.get("hitbox_size", Vector2(12.0, 12.0))
	if col_shape != null and col_shape.shape is RectangleShape2D:
		var r := RectangleShape2D.new()
		r.size = hb_size
		col_shape.shape = r

	var json_path := str(cfg.get("json_path", ""))
	if not json_path.is_empty() and sprite != null:
		var loaded := _SpriteSheetLoader.apply_to_animated_sprite(sprite, json_path)
		if bool(loaded.get("ok", false)):
			sprite.play("fly")

	if bool(cfg.get("flip_with_dir", false)) and sprite != null:
		sprite.flip_h = direction.x < 0.0
	elif bool(cfg.get("rotate_with_dir", true)):
		rotation = direction.angle()


func shatter_by_player() -> void:
	if _spent or not breakable_in_strong_torch:
		return
	_spent = true
	_burst_and_free("crit")


func _physics_process(delta: float) -> void:
	if _spent:
		return
	if homing_strength > 0.0 and is_inside_tree():
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player != null and is_instance_valid(player):
			var desired := ((player.global_position + Vector2(0.0, -16.0)) - global_position).normalized()
			if desired.length_squared() > 0.01:
				direction = direction.lerp(desired, clampf(homing_strength * delta, 0.0, 1.0)).normalized()

	var step := direction * speed * delta
	position += step
	_traveled += step.length()
	if _traveled >= max_range:
		_burst_and_free("fire")


func _on_area_entered(area: Area2D) -> void:
	if _spent or area == null:
		return
	var target := area.get_parent()
	if target != null and target.is_in_group("player") and target.has_method("receive_hit"):
		_hit_player(target as Node2D)


func _on_body_entered(body: Node) -> void:
	if _spent or body == null:
		return
	if body.is_in_group("player") and body.has_method("receive_hit"):
		_hit_player(body as Node2D)
		return
	if not ignore_walls and not body.is_in_group("enemies"):
		_spent = true
		_burst_and_free("dust")


func _hit_player(player: Node2D) -> void:
	if bool(player.call("receive_hit", damage, global_position)):
		_spent = true
		if torch_drain_on_hit > 0.0 and RunManager.has_method("drain_torch_direct"):
			RunManager.call("drain_torch_direct", torch_drain_on_hit)
		if pull_px > 0.0:
			var pull_dir := -1.0 if player.global_position.x > pull_origin_x else 1.0
			player.global_position.x += pull_dir * pull_px
		_burst_and_free("fire")


func _burst_and_free(preset: String = "fire") -> void:
	var parent := get_parent()
	if parent != null:
		var fx := _HitSparksScene.instantiate()
		fx.global_position = global_position
		parent.add_child(fx)
		if fx.has_method("burst"):
			fx.call("burst", preset, direction.x)
	queue_free()
