extends Area2D

## Ember orb projectile fired by Ashen Cultist (10x10 hitbox, 155 px/s, 280 px range).

const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")
const EMBER_TEX_PATH := "res://art/projectile_ember.png"

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var direction: Vector2 = Vector2.LEFT
var speed: float = 155.0
var max_range: float = 280.0
var damage: int = 18
var _traveled: float = 0.0
var _spent: bool = false


func _ready() -> void:
	_setup_sprite()
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func configure(p_dir: Vector2, p_damage: int = 18, p_speed: float = 155.0, p_range: float = 280.0) -> void:
	direction = p_dir.normalized() if p_dir.length_squared() > 0.0001 else Vector2.LEFT
	damage = p_damage
	speed = p_speed
	max_range = p_range
	rotation = direction.angle()


func _setup_sprite() -> void:
	if sprite == null:
		return
	var tex := load(EMBER_TEX_PATH) as Texture2D
	if tex == null:
		return
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	frames.add_animation("fly")
	frames.set_animation_speed("fly", 12.0)
	frames.set_animation_loop("fly", true)
	for col in range(4):
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(col * 16, 0, 16, 16)
		frames.add_frame("fly", atlas)
	sprite.sprite_frames = frames
	sprite.offset = Vector2(-2, 0)
	sprite.play("fly")


func _physics_process(delta: float) -> void:
	if _spent:
		return
	var step := direction * speed * delta
	position += step
	_traveled += step.length()
	if _traveled >= max_range:
		_burst_and_free()


func _on_area_entered(area: Area2D) -> void:
	if _spent or area == null:
		return
	var target := area.get_parent()
	if target != null and target.is_in_group("player") and target.has_method("receive_hit"):
		if bool(target.call("receive_hit", damage, global_position)):
			_spent = true
			_burst_and_free()


func _on_body_entered(body: Node) -> void:
	if _spent or body == null:
		return
	if body.is_in_group("player") and body.has_method("receive_hit"):
		if bool(body.call("receive_hit", damage, global_position)):
			_spent = true
			_burst_and_free()
		return
	# Hit wall / terrain
	_spent = true
	_burst_and_free()


func _burst_and_free() -> void:
	var root := get_parent()
	if root != null:
		var fx := _HitSparksScene.instantiate()
		fx.global_position = global_position
		root.add_child(fx)
		if fx.has_method("burst"):
			fx.call("burst", "fire", direction.x)
	queue_free()
