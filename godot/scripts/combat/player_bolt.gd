extends Area2D

## Player ranged bolt for Nỏ Xương Đen (380 px/s, 360 px max range, 22 dmg, 0.04s target hit-stop).

const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")
const BOLT_TEX_PATH := "res://art/projectile_bolt.png"

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var direction_x: float = 1.0
var speed: float = 380.0
var max_range: float = 360.0
var damage: int = 22
var target_hit_stop: float = 0.04
var _traveled: float = 0.0
var _spent: bool = false


func _ready() -> void:
	_setup_sprite()
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func configure(p_dir: int, p_damage: int = 22, p_speed: float = 380.0, p_range: float = 360.0, p_hit_stop: float = 0.04) -> void:
	direction_x = 1.0 if p_dir >= 0 else -1.0
	damage = p_damage
	speed = p_speed
	max_range = p_range
	target_hit_stop = p_hit_stop
	if sprite != null:
		sprite.flip_h = direction_x < 0.0


func _setup_sprite() -> void:
	if sprite == null:
		return
	var tex := load(BOLT_TEX_PATH) as Texture2D
	if tex == null:
		return
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	frames.add_animation("fly")
	frames.set_animation_speed("fly", 16.0)
	frames.set_animation_loop("fly", true)
	for col in range(2):
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(col * 16, 0, 16, 8)
		frames.add_frame("fly", atlas)
	sprite.sprite_frames = frames
	sprite.flip_h = direction_x < 0.0
	sprite.play("fly")


func _physics_process(delta: float) -> void:
	if _spent:
		return
	var step_dist := speed * delta
	position.x += direction_x * step_dist
	_traveled += step_dist
	if _traveled >= max_range:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _spent or area == null:
		return
	var enemy := _resolve_enemy_target(area)
	if enemy == null:
		return
	_spent = true
	var hit_res: Variant = enemy.call("take_hit", {
		"damage": damage,
		"source_pos": global_position,
		"knockback_px": 14.0,
		"pop_up_vy": 0.0,
		"hit_stop": target_hit_stop,
		"is_crit": false,
		"interrupts_windup": false,
		"poise_damage": 0,
	})
	_play_bolt_hit_sfx(enemy, hit_res)
	_spawn_impact("blood")
	queue_free()


func _on_body_entered(body: Node) -> void:
	if _spent or body == null:
		return
	if (body.is_in_group("enemies") or body.is_in_group("hittables")) and body.has_method("take_hit"):
		_spent = true
		var hit_res: Variant = body.call("take_hit", {
			"damage": damage,
			"source_pos": global_position,
			"knockback_px": 14.0,
			"pop_up_vy": 0.0,
			"hit_stop": target_hit_stop,
			"is_crit": false,
			"interrupts_windup": false,
			"poise_damage": 0,
		})
		_play_bolt_hit_sfx(body, hit_res)
		_spawn_impact("blood" if body.is_in_group("enemies") else "dust")
		queue_free()
		return

	# Hit wall / terrain
	_spent = true
	_spawn_impact("dust")
	queue_free()


func _resolve_enemy_target(area: Area2D) -> Node:
	if area.has_method("take_hit"):
		return area
	var p := area.get_parent()
	if p != null and p.has_method("take_hit"):
		return p
	return null


func _spawn_impact(preset: String) -> void:
	var root := get_parent()
	if root == null:
		return
	var fx := _HitSparksScene.instantiate()
	fx.global_position = global_position
	root.add_child(fx)
	if fx.has_method("burst"):
		fx.call("burst", preset, direction_x)


func _play_bolt_hit_sfx(target: Node, hit_res: Variant) -> void:
	if not is_inside_tree():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am == null or not am.has_method("play_sfx"):
		return
	if hit_res is Dictionary and not bool((hit_res as Dictionary).get("hit", true)):
		am.call("play_sfx", "hit_blocked")
	elif target != null and (target.is_in_group("bosses") or target.get("is_elite") == true):
		am.call("play_sfx", "hit_boss")
	else:
		am.call("play_sfx", "hit_enemy")
