extends Area2D

## Low floor shockwave spawned by Faceless Warden Pattern C during Frenzy
## (14x14 hitbox, 160 px/s, 180 px range, 18 dmg).

const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")
const WAVE_TEX_PATH := "res://art/projectile_shockwave.png"

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var direction_x: float = 1.0
var speed: float = 160.0
var max_range: float = 180.0
var damage: int = 18
var _traveled: float = 0.0
var _hit_player: bool = false


func _ready() -> void:
	_setup_sprite()
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func configure(p_dir_x: int, p_damage: int = 18, p_speed: float = 160.0, p_range: float = 180.0) -> void:
	direction_x = 1.0 if p_dir_x >= 0 else -1.0
	damage = p_damage
	speed = p_speed
	max_range = p_range
	if sprite != null:
		sprite.flip_h = direction_x < 0.0


func _setup_sprite() -> void:
	if sprite == null:
		return
	var tex := load(WAVE_TEX_PATH) as Texture2D
	if tex == null:
		return
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	frames.add_animation("wave")
	frames.set_animation_speed("wave", 10.0)
	frames.set_animation_loop("wave", true)
	for col in range(3):
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(col * 16, 0, 16, 16)
		frames.add_frame("wave", atlas)
	sprite.sprite_frames = frames
	sprite.offset = Vector2(0, -8)
	sprite.flip_h = direction_x < 0.0
	sprite.play("wave")


func _physics_process(delta: float) -> void:
	var step := speed * delta
	position.x += direction_x * step
	_traveled += step
	if _traveled >= max_range:
		_burst_and_free()


func _on_area_entered(area: Area2D) -> void:
	if _hit_player or area == null:
		return
	var target := area.get_parent()
	if target != null and target.is_in_group("player") and target.has_method("receive_hit"):
		if bool(target.call("receive_hit", damage, global_position, 130.0)):
			_hit_player = true
			_burst_and_free()


func _on_body_entered(body: Node) -> void:
	if body == null:
		return
	if body.is_in_group("player") and body.has_method("receive_hit"):
		if not _hit_player and bool(body.call("receive_hit", damage, global_position, 130.0)):
			_hit_player = true
			_burst_and_free()
		return
	# Hit arena wall
	_burst_and_free()


func _burst_and_free() -> void:
	var root := get_parent()
	if root != null:
		var fx := _HitSparksScene.instantiate()
		fx.global_position = global_position + Vector2(0, -6)
		root.add_child(fx)
		if fx.has_method("burst"):
			fx.call("burst", "fire", direction_x)
	queue_free()
