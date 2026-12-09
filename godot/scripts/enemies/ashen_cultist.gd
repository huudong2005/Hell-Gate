extends EnemyBase

## Phù Thủy Tro Tàn (Ashen Cultist) — Biome 1 ranged caster enemy (38 HP).
## Guards / maintains distance -> retreats if player < 56px -> cast windup with aim line -> shoots EnemyEmber.

const _EnemyEmberScene := preload("res://scenes/enemies/EnemyEmber.tscn")
const SHEET_PATH := "res://art/enemy_ashen_cultist.png"
const SHEET_JSON_PATH := "res://art/enemy_ashen_cultist.json"

enum AIState {
	IDLE,
	RETREAT,
	CAST_WINDUP,
	SHOOT_RECOVER,
	STAGGER,
}

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var soft_shadow: Sprite2D = $SoftShadow
@onready var floor_ray: RayCast2D = $FloorRayCast
@onready var back_ledge_ray: RayCast2D = $BackLedgeRayCast
@onready var aim_line: Line2D = $AimLine

var _ai_state: int = AIState.IDLE
var _state_timer: float = 0.0
var _shoot_cooldown: float = 0.4
var _retreat_cooldown: float = 0.0
var _retreat_dir: int = 1
var _aim_dir: Vector2 = Vector2.LEFT


func _on_enemy_ready() -> void:
	enemy_id = "ashen_cultist"
	_load_enemy_stats()
	_setup_animations()
	if aim_line != null:
		aim_line.visible = false


func _setup_animations() -> void:
	if sprite == null:
		return
	if _load_frames_from_json(sprite, SHEET_JSON_PATH):
		sprite.play("idle")
		return
	var frames := _build_sheet_frames(SHEET_PATH, Vector2i(48, 48), [
		{"name": "idle", "row": 0, "cols": 4, "fps": 6.0, "loop": true},
		{"name": "move", "row": 1, "cols": 4, "fps": 8.0, "loop": true},
		{"name": "attack", "row": 2, "cols": 4, "fps": 0.0, "loop": false},
		{"name": "hurt", "row": 3, "cols": 2, "fps": 8.0, "loop": false},
	])
	if frames != null:
		sprite.sprite_frames = frames
		sprite.centered = true
		sprite.offset = Vector2(0, -23)
		sprite.play("idle")


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if _tick_hit_stop_and_flash(delta, sprite):
		return

	if not is_on_floor():
		velocity.y = minf(360.0, velocity.y + _gravity * delta)
	else:
		velocity.y = 0.0

	if _knockback_timer > 0.0:
		_knockback_timer = maxf(0.0, _knockback_timer - delta)
		velocity.x = _knockback_vel.x
		move_and_slide()
		_update_ground_shadow(soft_shadow, floor_ray, 1.0)
		return

	var ctx := _get_torch_context()
	var player := _get_player()
	var detect_range := float(_stats.get("detect_range", 240.0)) * float(ctx.get("detect_mult", 1.0))
	var attack_range := float(_stats.get("attack_range", 220.0))
	var retreat_trigger := float(_stats.get("retreat_trigger_range", 56.0))

	_state_timer += delta
	_shoot_cooldown = maxf(0.0, _shoot_cooldown - delta)
	_retreat_cooldown = maxf(0.0, _retreat_cooldown - delta)

	match _ai_state:
		AIState.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			_play_anim("idle")
			if aim_line != null:
				aim_line.visible = false

			if player != null:
				var dist := global_position.distance_to(player.global_position)
				if dist <= detect_range:
					_face_player(player)
					if dist <= retreat_trigger and _retreat_cooldown <= 0.0:
						_start_retreat(player)
					elif dist <= attack_range and _shoot_cooldown <= 0.0:
						_enter_state(AIState.CAST_WINDUP)
					elif dist > attack_range:
						# Step cautiously closer
						var spd := float(_stats.get("move_speed", 42.0)) * float(ctx.get("speed_mult", 1.0))
						if not _has_ledge_at(facing):
							velocity.x = float(facing) * spd
							_play_anim("move")

		AIState.RETREAT:
			var retreat_dist := float(_stats.get("retreat_distance", 48.0))
			var retreat_dur := float(_stats.get("retreat_duration", 0.25))
			var retreat_spd := retreat_dist / maxf(0.05, retreat_dur)
			if _has_ledge_at(_retreat_dir) or is_on_wall():
				velocity.x = 0.0
			else:
				velocity.x = float(_retreat_dir) * retreat_spd
			_play_anim("move")
			if _state_timer >= retreat_dur:
				_retreat_cooldown = float(_stats.get("retreat_cooldown", 2.5))
				if player != null:
					_face_player(player)
				_enter_state(AIState.CAST_WINDUP if _shoot_cooldown <= 0.0 else AIState.IDLE)

		AIState.CAST_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if player != null:
				_face_player(player)
				var spawn_pos := global_position + Vector2(float(facing) * 12.0, -24.0)
				var target_pos := player.global_position + Vector2(0.0, -18.0)
				_aim_dir = (target_pos - spawn_pos).normalized()
				_update_aim_line(spawn_pos, target_pos)

			var windup_dur := float(_stats.get("cast_windup_lit", 0.78)) if bool(ctx.get("is_lit_weakened", false)) else float(_stats.get("cast_windup", 0.65))
			if bool(ctx.get("is_dark_empowered", false)):
				windup_dur *= 0.85

			if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("attack_windup"):
				_play_anim("attack_windup")
			else:
				sprite.animation = "attack"
				sprite.pause()
				sprite.frame = 0 if _state_timer < windup_dur * 0.5 else 1

			if _state_timer >= windup_dur:
				if aim_line != null:
					aim_line.visible = false
				_fire_ember(ctx)
				_shoot_cooldown = float(_stats.get("shoot_cooldown", 1.10))
				_enter_state(AIState.SHOOT_RECOVER)

		AIState.SHOOT_RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("attack_recovery"):
				_play_anim("attack_recovery")
			else:
				sprite.animation = "attack"
				sprite.pause()
				sprite.frame = 2 if _state_timer < 0.12 else 3
			if _state_timer >= 0.25:
				_enter_state(AIState.IDLE)

		AIState.STAGGER:
			if aim_line != null:
				aim_line.visible = false
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
			_play_anim("hurt")
			if _state_timer >= 0.22:
				_enter_state(AIState.IDLE)

	move_and_slide()
	_update_ground_shadow(soft_shadow, floor_ray, 1.0)


func _enter_state(new_state: int) -> void:
	_ai_state = new_state
	_state_timer = 0.0


func _start_retreat(player: Node2D) -> void:
	_face_player(player)
	_retreat_dir = -facing
	_enter_state(AIState.RETREAT)


func _fire_ember(ctx: Dictionary) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var ember := _EnemyEmberScene.instantiate()
	var spawn_pos := global_position + Vector2(float(facing) * 12.0, -24.0)
	ember.global_position = spawn_pos
	parent.add_child(ember)

	var base_dmg := int(_stats.get("damage", 18))
	var dmg := maxi(1, roundi(float(base_dmg) * float(ctx.get("damage_mult", 1.0))))
	var spd := float(_stats.get("projectile_speed", 155.0))
	if bool(ctx.get("is_dark_empowered", false)):
		spd *= 1.20
	elif bool(ctx.get("is_lit_weakened", false)):
		spd *= float(_stats.get("light_projectile_speed_mult", 0.85))
	var rng := float(_stats.get("projectile_range", 280.0))

	if ember.has_method("configure"):
		ember.call("configure", _aim_dir, dmg, spd, rng)


func _on_hit_received(hit_info: Dictionary, _final_dmg: int, _ctx: Dictionary) -> void:
	if aim_line != null:
		aim_line.visible = false
	var kb_px := float(hit_info.get("knockback_px", 16.0))
	var pop_vy := float(hit_info.get("pop_up_vy", 0.0))
	_apply_knockback(hit_info.get("source_pos", global_position), kb_px, pop_vy, 0.14)
	# Any hit immediately interrupts CAST_WINDUP per GAME-DESIGN.md §8.2
	_enter_state(AIState.STAGGER)


func _face_player(player: Node2D) -> void:
	if player == null or sprite == null:
		return
	var dx := player.global_position.x - global_position.x
	if absf(dx) > 2.0:
		facing = 1 if dx > 0.0 else -1
		sprite.flip_h = facing < 0


func _has_ledge_at(dir_x: int) -> bool:
	if not is_on_floor() or back_ledge_ray == null:
		return false
	back_ledge_ray.position.x = float(dir_x) * 10.0
	back_ledge_ray.force_raycast_update()
	return not back_ledge_ray.is_colliding()


func _update_aim_line(from_global: Vector2, to_global: Vector2) -> void:
	if aim_line == null:
		return
	aim_line.visible = true
	aim_line.clear_points()
	aim_line.add_point(to_local(from_global))
	aim_line.add_point(to_local(to_global))


func _play_anim(anim_name: String) -> void:
	if sprite == null:
		return
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)
