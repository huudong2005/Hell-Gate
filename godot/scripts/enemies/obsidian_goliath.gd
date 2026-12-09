extends EnemyBase

## Cự Khối Tro Sắt (Obsidian Goliath) — Biome 3 heavy enemy (135 HP, Poise 2).
## Pattern A: MACE_SLAM (<= 52px, 30 HP); Pattern B: CHAIN_PULL (64..115px, 20 HP + pulls 48px).

const _ProjectileScene := preload("res://scenes/enemies/EnemyProjectile.tscn")
const SHEET_JSON_PATH := "res://art/obsidian_goliath_sheet.json"
const CHAIN_BOLT_JSON := "res://art/projectile_blood_bolt.json"

enum AIState {
	PATROL,
	CHASE,
	SLAM_WINDUP,
	SLAM_ACTIVE,
	SLAM_RECOVERY,
	CHAIN_WINDUP,
	CHAIN_RECOVERY,
	POISE_STUN,
}

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var soft_shadow: Sprite2D = $SoftShadow
@onready var floor_ray: RayCast2D = $FloorRayCast
@onready var ledge_ray: RayCast2D = $LedgeRayCast
@onready var attack_area: Area2D = $AttackHitbox

var _ai_state: int = AIState.PATROL
var _state_timer: float = 0.0
var _patrol_turn_timer: float = 0.0
var _chain_cooldown: float = 1.5
var _poise_counter: int = 0
var _poise_decay_timer: float = 0.0
var _attack_hit_player: bool = false


func _on_enemy_ready() -> void:
	enemy_id = "obsidian_goliath"
	_load_enemy_stats()
	_load_frames_from_json(sprite, SHEET_JSON_PATH)
	if sprite != null:
		sprite.play("idle")
	_update_facing_nodes()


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
		_update_ground_shadow(soft_shadow, floor_ray, 1.35)
		return

	if _poise_decay_timer > 0.0:
		_poise_decay_timer = maxf(0.0, _poise_decay_timer - delta)
		if _poise_decay_timer <= 0.0:
			_poise_counter = 0

	var ctx := _get_torch_context()
	var player := _get_player()
	var speed_mult := float(ctx.get("speed_mult", 1.0))
	var detect_range := float(_stats.get("detect_range", 170.0)) * float(ctx.get("detect_mult", 1.0))
	var attack_range := float(_stats.get("attack_range", 52.0))
	var chain_min := float(_stats.get("chain_min_range", 64.0))
	var chain_max := float(_stats.get("chain_range", 115.0))

	_state_timer += delta
	_patrol_turn_timer = maxf(0.0, _patrol_turn_timer - delta)
	_chain_cooldown = maxf(0.0, _chain_cooldown - delta)

	match _ai_state:
		AIState.PATROL:
			var patrol_spd := float(_stats.get("patrol_speed", 32.0)) * speed_mult
			if _should_turn_for_wall_or_ledge() and _patrol_turn_timer <= 0.0:
				facing = -facing
				_patrol_turn_timer = 0.40
				_update_facing_nodes()
			velocity.x = float(facing) * patrol_spd
			_play_anim("move")
			if _can_see_player(player, detect_range):
				_enter_state(AIState.CHASE)

		AIState.CHASE:
			if not _can_see_player(player, detect_range * 1.3):
				_enter_state(AIState.PATROL)
			else:
				var dx := player.global_position.x - global_position.x
				if absf(dx) > 4.0:
					facing = 1 if dx > 0.0 else -1
					_update_facing_nodes()
				var dist_x := absf(dx)
				var dist_y := absf(player.global_position.y - global_position.y)
				if dist_x <= attack_range and dist_y <= 40.0:
					_enter_state(AIState.SLAM_WINDUP)
				elif _chain_cooldown <= 0.0 and dist_x >= chain_min and dist_x <= chain_max and dist_y <= 42.0:
					_enter_state(AIState.CHAIN_WINDUP)
				elif _is_ledge_ahead():
					velocity.x = 0.0
					_play_anim("idle")
				else:
					var chase_spd := float(_stats.get("chase_speed_dark", 60.0)) if bool(ctx.get("is_dark_empowered", false)) else float(_stats.get("chase_speed", 50.0)) * speed_mult
					velocity.x = float(facing) * chase_spd
					_play_anim("move")

		AIState.SLAM_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			if sprite != null:
				sprite.animation = "mace_slam"
				sprite.pause()
				sprite.frame = 0 if _state_timer < 0.35 else 1
			if int(_state_timer * 16.0) % 2 == 0 and sprite != null:
				sprite.modulate = Color(1.4, 0.5, 0.35, 1.0)
			var w_dur := float(_stats.get("windup_lit", 0.84)) if bool(ctx.get("is_lit_weakened", false)) else float(_stats.get("windup", 0.70))
			if bool(ctx.get("is_dark_empowered", false)):
				w_dur *= 0.85
			if _state_timer >= w_dur:
				_attack_hit_player = false
				_enter_state(AIState.SLAM_ACTIVE)

		AIState.SLAM_ACTIVE:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			if sprite != null:
				sprite.animation = "mace_slam"
				sprite.pause()
				sprite.frame = 2 if _state_timer < 0.09 else 3
			_check_attack_overlap()
			if _state_timer >= float(_stats.get("active", 0.18)):
				_enter_state(AIState.SLAM_RECOVERY)

		AIState.SLAM_RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			if sprite != null:
				sprite.animation = "mace_slam"
				sprite.pause()
				sprite.frame = 4 if _state_timer < 0.35 else 5
			if _state_timer >= float(_stats.get("recovery", 0.70)):
				_enter_state(AIState.CHASE)

		AIState.CHAIN_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			_play_anim("chain_pull")
			var cw_dur := 0.55 * (1.15 if bool(ctx.get("is_lit_weakened", false)) else (0.85 if bool(ctx.get("is_dark_empowered", false)) else 1.0))
			if _state_timer >= cw_dur:
				_fire_chain_pull(ctx)
				_chain_cooldown = float(_stats.get("chain_cooldown", 4.0))
				_enter_state(AIState.CHAIN_RECOVERY)

		AIState.CHAIN_RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			if _state_timer >= 0.45:
				_enter_state(AIState.CHASE)

		AIState.POISE_STUN:
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
			_play_anim("poise_stun")
			if _state_timer >= float(_stats.get("poise_stun_duration", 0.35)):
				_enter_state(AIState.CHASE)

	move_and_slide()
	_update_ground_shadow(soft_shadow, floor_ray, 1.35)


func _enter_state(new_state: int) -> void:
	_ai_state = new_state
	_state_timer = 0.0


func _fire_chain_pull(ctx: Dictionary) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var hook := _ProjectileScene.instantiate()
	hook.global_position = global_position + Vector2(float(facing) * 16.0, -22.0)
	parent.add_child(hook)
	var dmg := maxi(1, roundi(float(_stats.get("chain_damage", 20)) * float(ctx.get("damage_mult", 1.0))))
	if hook.has_method("configure"):
		hook.call("configure", {
			"direction": Vector2(float(facing), 0.0),
			"damage": dmg,
			"speed": float(_stats.get("chain_speed", 240.0)),
			"max_range": float(_stats.get("chain_range", 115.0)) + 20.0,
			"pull_px": float(_stats.get("chain_pull_px", 48.0)),
			"pull_origin_x": global_position.x,
			"hitbox_size": Vector2(14.0, 12.0),
			"json_path": CHAIN_BOLT_JSON,
		})


func _on_hit_received(hit_info: Dictionary, _final_dmg: int, _ctx: Dictionary) -> void:
	var poise_dmg := int(hit_info.get("poise_damage", 0))
	if poise_dmg <= 0 and bool(hit_info.get("interrupts_windup", false)):
		poise_dmg = 1
	if poise_dmg > 0:
		_poise_counter += poise_dmg
		_poise_decay_timer = 3.5
		if _poise_counter >= int(_stats.get("poise_threshold", 2)):
			_poise_counter = 0
			_poise_decay_timer = 0.0
			_apply_knockback(hit_info.get("source_pos", global_position), 12.0, 0.0, 0.12)
			_enter_state(AIState.POISE_STUN)


func _check_attack_overlap() -> void:
	if _attack_hit_player or attack_area == null:
		return
	var base_dmg := int(_stats.get("damage", 30))
	for area in attack_area.get_overlapping_areas():
		var p := area.get_parent() as Node2D
		if p != null and p.is_in_group("player"):
			if _deal_damage_to_player(p, base_dmg, 175.0):
				_attack_hit_player = true
				return
	for body in attack_area.get_overlapping_bodies():
		if body is Node2D and body.is_in_group("player"):
			if _deal_damage_to_player(body as Node2D, base_dmg, 175.0):
				_attack_hit_player = true
				return


func _can_see_player(player: Node2D, detect_range: float) -> bool:
	if player == null:
		return false
	return global_position.distance_to(player.global_position) <= detect_range and absf(player.global_position.y - global_position.y) <= 72.0


func _should_turn_for_wall_or_ledge() -> bool:
	return is_on_wall() or _is_ledge_ahead()


func _is_ledge_ahead() -> bool:
	if not is_on_floor() or ledge_ray == null:
		return false
	ledge_ray.force_raycast_update()
	return not ledge_ray.is_colliding()


func _update_facing_nodes() -> void:
	if sprite != null:
		sprite.flip_h = facing < 0
	if ledge_ray != null:
		ledge_ray.position.x = float(facing) * 12.0
	if attack_area != null:
		attack_area.position.x = float(facing) * 26.0


func _play_anim(anim_name: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation(anim_name) and (sprite.animation != anim_name or not sprite.is_playing()):
		sprite.play(anim_name)
