extends Area2D

## Temporary fiery ember hazard or delayed ash-rain telegraph explosion.
## Mode "trail": active immediately for `duration` seconds, deals `damage` on contact.
## Mode "meteor": shows warning circle for `telegraph` seconds, then explodes once for `damage`.

const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")

@export var mode: String = "trail" # "trail" | "meteor"
@export var damage: int = 8
@export var duration: float = 2.0
@export var telegraph_duration: float = 0.55
@export var radius: float = 16.0

@onready var visual: Sprite2D = $Visual
@onready var col_shape: CollisionShape2D = $CollisionShape2D

var _elapsed: float = 0.0
var _exploded: bool = false
var _hit_cooldown: float = 0.0


func _ready() -> void:
	_ensure_temp_texture()
	if mode == "meteor" and col_shape != null:
		col_shape.set_deferred("disabled", true)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func configure_trail(p_damage: int = 8, p_duration: float = 2.0) -> void:
	mode = "trail"
	damage = p_damage
	duration = p_duration
	radius = 12.0
	if col_shape != null and col_shape.shape is CircleShape2D:
		(col_shape.shape as CircleShape2D).radius = radius


func configure_meteor(p_damage: int = 18, p_telegraph: float = 0.55, p_radius: float = 22.0) -> void:
	mode = "meteor"
	damage = p_damage
	telegraph_duration = p_telegraph
	radius = p_radius
	if col_shape != null and col_shape.shape is CircleShape2D:
		(col_shape.shape as CircleShape2D).radius = radius


func _ensure_temp_texture() -> void:
	if visual == null:
		return
	# TEMP_PLACEHOLDER_ART: crisp 24x24 pixel ember ring / puddle
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outer := Color(0.88, 0.24, 0.16, 0.90)
	var inner := Color(1.0, 0.62, 0.20, 0.85)
	for y in range(24):
		for x in range(24):
			var d := Vector2(float(x) - 11.5, float(y) - 11.5).length()
			if mode == "meteor":
				if d >= 8.5 and d <= 11.0:
					img.set_pixel(x, y, outer)
				elif d <= 3.0:
					img.set_pixel(x, y, inner)
			else:
				if d <= 9.0 and y >= 10:
					img.set_pixel(x, y, inner if d <= 5.0 else outer)
	visual.texture = ImageTexture.create_from_image(img)
	if mode == "trail":
		visual.offset = Vector2(0.0, -4.0)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_hit_cooldown = maxf(0.0, _hit_cooldown - delta)

	if mode == "trail":
		if visual != null:
			visual.modulate.a = clampf(1.0 - (_elapsed / maxf(0.1, duration)) * 0.45, 0.2, 1.0)
		if _elapsed >= duration:
			queue_free()
		return

	# Meteor telegraph -> explode
	if not _exploded:
		if visual != null:
			var pulse := 0.55 + 0.45 * sin(_elapsed * 22.0)
			visual.modulate = Color(1.0, 0.45, 0.25, pulse)
		if _elapsed >= telegraph_duration:
			_exploded = true
			_trigger_meteor_blast()
	elif _elapsed >= telegraph_duration + 0.18:
		queue_free()


func _trigger_meteor_blast() -> void:
	if col_shape != null:
		col_shape.set_deferred("disabled", false)
	var parent := get_parent()
	if parent != null:
		var fx := _HitSparksScene.instantiate()
		fx.global_position = global_position + Vector2(0.0, -8.0)
		parent.add_child(fx)
		if fx.has_method("burst"):
			fx.call("burst", "fire", 0.0)
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			var p := node as Node2D
			if p != null and global_position.distance_to(p.global_position) <= radius + 8.0:
				if p.has_method("receive_hit"):
					p.call("receive_hit", damage, global_position, 130.0)
				break


func _on_area_entered(area: Area2D) -> void:
	if mode != "trail" or _hit_cooldown > 0.0 or area == null:
		return
	var target := area.get_parent()
	if target != null and target.is_in_group("player") and target.has_method("receive_hit"):
		if bool(target.call("receive_hit", damage, global_position, 85.0)):
			_hit_cooldown = 0.55


func _on_body_entered(body: Node) -> void:
	if mode != "trail" or _hit_cooldown > 0.0 or body == null:
		return
	if body.is_in_group("player") and body.has_method("receive_hit"):
		if bool(body.call("receive_hit", damage, global_position, 85.0)):
			_hit_cooldown = 0.55
