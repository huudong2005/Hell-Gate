extends EnemyBase

## Tế Tư Huyết Ấn (Blood-Sigil Acolyte) — Biome 3 ranged caster / trapper (64 HP).
## Alternates Blood Bolt (165 px/s, 22 HP) and Blood Sigil beneath Player (20 HP, CD 4.2s).
## Retreats 52 px when Player < 58 px; any hit interrupts cast windup.

const _ProjectileScene := preload("res://scenes/enemies/EnemyProjectile.tscn")
const _SigilScene := preload("res://scenes/enemies/BloodSigil.tscn")
const SHEET_JSON_PATH := "res://art/blood_acolyte_sheet.json"
const BOLT_JSON_PATH := "res://art/projectile_blood_bolt.json"

enum AIState {
	IDLE,
	RETREAT,
	CAST_BOLT,
	CAST_SIGIL,
	RECOVER,
	STAGGER,
}

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var soft_shadow: Sprite2D = $SoftShadow
@onready var floor_ray: RayCast2D = $FloorRayCast
@onready var back_ledge_ray: RayCast2D = $BackLedgeRayCast
@onready var aim_line: Line2D = $AimLine

var _ai_state: int = AIState.IDLE
var _state_timer: float = 0.0
var _shoot_cooldown: float = 0.45
var _sigil_cooldown: float = 1.8
var _retreat_cooldown: float = 0.0
var _retreat_dir: int = 1
var _aim_dir: Vector2 = Vector2.LEFT
var _sigil_spawned: bool = false


func _on_enemy_ready() -> void:
	enemy_id = "blood_sigil_acolyte"
	_load_enemy_stats()
	_load_frames_from_json(sprite, SHEET_JSON_PATH)
	if sprite != null:
		sprite.play("idle")
	if aim_line != null:
		aim_line.visible = false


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
	var detect_range := float(_stats.get("detect_range", 250.0)) * float(ctx.get("detect_mult", 1.0))
	var attack_range := float(_stats.get("attack_range", 230.0))
	var retreat_trigger := float(_stats.get("retreat_trigger_range", 58.0))

	_state_timer += delta
	_shoot_cooldown = maxf(0.0, _shoot_cooldown - delta)
	_sigil_cooldown = maxf(0.0, _sigil_cooldown - delta)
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
						_retreat_dir = -facing
						_enter_state(AIState.RETREAT)
					elif dist <= attack_range and _shoot_cooldown <= 0.0:
						if _sigil_cooldown <= 0.0:
							_sigil_spawned = false
							_enter_state(AIState.CAST_SIGIL)
						else:
							_enter_state(AIState.CAST_BOLT)
					elif dist > attack_range:
						var spd := float(_stats.get("move_speed", 44.0)) * float(ctx.get("speed_mult", 1.0))
						if not _has_ledge_at(facing):
							velocity.x = float(facing) * spd
							_play_anim("move")

		AIState.RETREAT:
			var r_dist := float(_stats.get("retreat_distance", 52.0))
			var r_dur := 0.25
			velocity.x = 0.0 if (_has_ledge_at(_retreat_dir) or is_on_wall()) else float(_retreat_dir) * (r_dist / r_dur)
			_play_anim("retreat")
			if _state_timer >= r_dur:
				_retreat_cooldown = 2.5
				if player != null:
					_face_player(player)
				_enter_state(AIState.CAST_BOLT if _shoot_cooldown <= 0.0 else AIState.IDLE)

		AIState.CAST_BOLT:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if player != null:
				_face_player(player)
				var spawn_pos := global_position + Vector2(float(facing) * 12.0, -24.0)
				var target_pos := player.global_position + Vector2(0.0, -18.0)
				_aim_dir = (target_pos - spawn_pos).normalized()
				_update_aim_line(spawn_pos, target_pos)
			var w_dur := float(_stats.get("cast_windup_lit", 0.78)) if bool(ctx.get("is_lit_weakened", false)) else float(_stats.get("cast_windup", 0.65))
			if bool(ctx.get("is_dark_empowered", false)):
				w_dur *= 0.85
			_play_anim("cast_bolt")
			if _state_timer >= w_dur:
				if aim_line != null:
					aim_line.visible = false
				_fire_blood_bolt(ctx)
				_shoot_cooldown = float(_stats.get("shoot_cooldown", 1.50))
				_enter_state(AIState.RECOVER)

		AIState.CAST_SIGIL:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if player != null:
				_face_player(player)
			_play_anim("cast_sigil")
			if not _sigil_spawned and _state_timer >= 0.30:
				_sigil_spawned = true
				_spawn_blood_sigil(player, ctx)
			if _state_timer >= 0.55:
				_sigil_cooldown = float(_stats.get("sigil_cooldown", 4.2))
				_shoot_cooldown = float(_stats.get("shoot_cooldown", 1.50))
				_enter_state(AIState.RECOVER)

		AIState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			_play_anim("idle")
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


func _fire_blood_bolt(ctx: Dictionary) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var bolt := _ProjectileScene.instantiate()
	bolt.global_position = global_position + Vector2(float(facing) * 12.0, -24.0)
	parent.add_child(bolt)
	var dmg := maxi(1, roundi(float(_stats.get("damage", 22)) * float(ctx.get("damage_mult", 1.0))))
	var spd := float(_stats.get("projectile_speed", 165.0))
	if bool(ctx.get("is_dark_empowered", false)):
		spd *= 1.15
	elif bool(ctx.get("is_lit_weakened", false)):
		spd *= 0.85
	if bolt.has_method("configure"):
		bolt.call("configure", {
			"direction": _aim_dir,
			"damage": dmg,
			"speed": spd,
			"max_range": float(_stats.get("projectile_range", 260.0)),
			"hitbox_size": _stats.get("projectile_hitbox", Vector2(10.0, 10.0)),
			"json_path": BOLT_JSON_PATH,
		})


func _spawn_blood_sigil(player: Node2D, ctx: Dictionary) -> void:
	var parent := get_parent()
	if parent == null or player == null:
		return
	var sigil := _SigilScene.instantiate()
	sigil.global_position = Vector2(player.global_position.x, player.global_position.y)
	parent.add_child(sigil)
	var base_dmg := int(_stats.get("sigil_damage", 20))
	var dmg := maxi(1, roundi(float(base_dmg) * float(ctx.get("damage_mult", 1.0))))
	var radius := float(_stats.get("sigil_radius_lit", 20.0)) if int(ctx.get("tier", 2)) == 2 else float(_stats.get("sigil_radius", 28.0))
	var windup := float(_stats.get("sigil_windup", 0.65))
	if sigil.has_method("configure"):
		sigil.call("configure", dmg, radius, windup)


func _on_hit_received(hit_info: Dictionary, _final_dmg: int, _ctx: Dictionary) -> void:
	if aim_line != null:
		aim_line.visible = false
	var kb_px := float(hit_info.get("knockback_px", 16.0))
	var pop_vy := float(hit_info.get("pop_up_vy", 0.0))
	_apply_knockback(hit_info.get("source_pos", global_position), kb_px, pop_vy, 0.14)
	_enter_state(AIState.STAGGER)


func _face_player(player: Node2D) -> void:
	if player == null:
		return
	var dx := player.global_position.x - global_position.x
	if absf(dx) > 2.0:
		facing = 1 if dx > 0.0 else -1
		if sprite != null:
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
	if sprite == null or sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation(anim_name) and (sprite.animation != anim_name or not sprite.is_playing()):
		sprite.play(anim_name)
