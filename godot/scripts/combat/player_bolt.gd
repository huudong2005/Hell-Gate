extends Area2D

## Player projectile for GĐ5: Blood Projectile (T1 linear / T2 boomerang) & Charged Slash T2 Sword Beam.
## Keeps legacy configure() signature for backward compatibility with older tests/scenes.

const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")
const BOLT_TEX_PATH := "res://art/projectile_bolt.png"

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var col_shape: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D

var direction_x: float = 1.0
var speed: float = 320.0
var max_range: float = 240.0
var damage: int = 22
var target_hit_stop: float = 0.04
var projectile_kind: String = "blood" # "blood" | "sword_beam" | "bolt"
var is_boomerang: bool = false
var is_returning: bool = false
var return_speed: float = 360.0
var return_damage: int = 16
var max_pierce: int = 1
var blind_duration: float = 0.0
var owner_node: Node2D = null

var _traveled: float = 0.0
var _spent: bool = false
var _hit_targets_out: Array[Node] = []
var _hit_targets_return: Array[Node] = []
var _out_hits: int = 0


func _ready() -> void:
	_setup_sprite()
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func configure(p_dir: int, p_damage: int = 22, p_speed: float = 380.0, p_range: float = 360.0, p_hit_stop: float = 0.04) -> void:
	projectile_kind = "bolt"
	direction_x = 1.0 if p_dir >= 0 else -1.0
	damage = p_damage
	speed = p_speed
	max_range = p_range
	target_hit_stop = p_hit_stop
	is_boomerang = false
	is_returning = false
	max_pierce = 1
	blind_duration = 0.0
	if sprite != null:
		sprite.flip_h = direction_x < 0.0
		sprite.modulate = Color.WHITE


func configure_blood_projectile(
	p_dir: int,
	p_damage: int = 22,
	p_speed: float = 320.0,
	p_range: float = 240.0,
	p_boomerang: bool = false,
	p_return_speed: float = 360.0,
	p_return_damage: int = 16,
	p_max_pierce: int = 2,
	p_owner: Node2D = null
) -> void:
	projectile_kind = "blood"
	direction_x = 1.0 if p_dir >= 0 else -1.0
	damage = p_damage
	speed = p_speed
	max_range = p_range
	target_hit_stop = 0.04
	is_boomerang = p_boomerang
	is_returning = false
	return_speed = p_return_speed
	return_damage = p_return_damage
	max_pierce = p_max_pierce if p_boomerang else 1
	blind_duration = 0.0
	owner_node = p_owner
	_apply_hitbox_size(Vector2(16.0, 10.0))
	if sprite != null:
		sprite.flip_h = direction_x < 0.0
		sprite.modulate = Color(1.35, 0.22, 0.30, 1.0)
		sprite.scale = Vector2(1.25, 1.15)


func configure_sword_beam(
	p_dir: int,
	p_damage: int = 20,
	p_speed: float = 340.0,
	p_range: float = 220.0,
	p_blind_duration: float = 2.0
) -> void:
	projectile_kind = "sword_beam"
	direction_x = 1.0 if p_dir >= 0 else -1.0
	damage = p_damage
	speed = p_speed
	max_range = p_range
	target_hit_stop = 0.04
	is_boomerang = false
	is_returning = false
	max_pierce = 99
	blind_duration = p_blind_duration
	_apply_hitbox_size(Vector2(24.0, 14.0))
	if sprite != null:
		sprite.flip_h = direction_x < 0.0
		sprite.modulate = Color(1.45, 1.25, 0.65, 1.0)
		sprite.scale = Vector2(1.65, 1.45)


func _apply_hitbox_size(sz: Vector2) -> void:
	if col_shape == null:
		return
	var rect := col_shape.shape as RectangleShape2D
	if rect != null:
		var dup := rect.duplicate() as RectangleShape2D
		dup.size = sz
		col_shape.shape = dup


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
	if projectile_kind == "blood":
		sprite.modulate = Color(1.35, 0.22, 0.30, 1.0)
		sprite.scale = Vector2(1.25, 1.15)
	elif projectile_kind == "sword_beam":
		sprite.modulate = Color(1.45, 1.25, 0.65, 1.0)
		sprite.scale = Vector2(1.65, 1.45)


func _physics_process(delta: float) -> void:
	if _spent:
		return
	if is_returning:
		if is_instance_valid(owner_node):
			var target_pos := owner_node.global_position + Vector2(0.0, -18.0)
			var to_owner := target_pos - global_position
			var step_dist := return_speed * delta
			if to_owner.length() <= maxf(14.0, step_dist):
				_spent = true
				queue_free()
				return
			var dir_vec := to_owner.normalized()
			global_position += dir_vec * step_dist
			if sprite != null:
				sprite.flip_h = dir_vec.x < 0.0
		else:
			var step_dist := return_speed * delta
			position.x -= direction_x * step_dist
			_traveled -= step_dist
			if _traveled <= 0.0:
				_spent = true
				queue_free()
		return

	var step_dist := speed * delta
	position.x += direction_x * step_dist
	_traveled += step_dist
	if _traveled >= max_range:
		if is_boomerang:
			_begin_return()
		else:
			_spent = true
			queue_free()


func _begin_return() -> void:
	if is_returning:
		return
	is_returning = true
	if sprite != null:
		sprite.flip_h = direction_x > 0.0
		sprite.modulate = Color(1.6, 0.35, 0.45, 1.0)


func _on_area_entered(area: Area2D) -> void:
	if _spent or area == null:
		return
	var enemy := _resolve_enemy_target(area)
	if enemy == null:
		return
	call_deferred("_hit_enemy", enemy)


func _on_body_entered(body: Node) -> void:
	if _spent or body == null:
		return
	if body == owner_node:
		if is_returning:
			_spent = true
			queue_free()
		return
	if (body.is_in_group("enemies") or body.is_in_group("hittables")) and body.has_method("take_hit"):
		call_deferred("_hit_enemy", body)
		return

	# Hit wall / terrain
	if is_boomerang and not is_returning:
		_spawn_impact("blood")
		_begin_return()
		return
	_spent = true
	_spawn_impact("dust")
	queue_free()


func _hit_enemy(enemy: Node) -> void:
	if _spent or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
		return
	var hit_list := _hit_targets_return if is_returning else _hit_targets_out
	if enemy in hit_list:
		return
	hit_list.append(enemy)

	var dmg := return_damage if is_returning else damage
	var payload := {
		"damage": dmg,
		"source_pos": global_position,
		"knockback_px": 14.0,
		"pop_up_vy": 0.0,
		"hit_stop": target_hit_stop,
		"is_crit": false,
		"interrupts_windup": false,
		"poise_damage": 0,
	}
	if blind_duration > 0.0:
		payload["burn_lit_duration"] = blind_duration
		payload["burn_lit_dmg_mult"] = 1.25
		payload["applies_burn"] = false
		payload["illuminated_duration"] = blind_duration

	var hit_res: Variant = enemy.call("take_hit", payload)
	_play_bolt_hit_sfx(enemy, hit_res)
	_spawn_impact("fire" if projectile_kind == "sword_beam" else "blood")

	if projectile_kind == "sword_beam":
		return # Pierces all enemies along beam range

	if is_boomerang:
		if not is_returning:
			_out_hits += 1
			if _out_hits >= max_pierce:
				_begin_return()
		return

	_spent = true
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
