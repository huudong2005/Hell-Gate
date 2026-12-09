extends EnemyBase

## Hắc Kỵ Sĩ Xiềng Lửa (Cinder Knight) — Biome 3 shield-bearing melee enemy (105 HP).
## Frontal attacks outside Strong Torch light / heavy hits are reduced by 40% (SHIELD_STANCE).
## Pattern A: SHIELD_BASH (< 28px, 18 HP); Pattern B: CINDER_SLASH (<= 44px, 24 HP).

const SHEET_JSON_PATH := "res://art/cinder_knight_sheet.json"

enum AIState {
	PATROL,
	CHASE,
	BASH_WINDUP,
	BASH_ACTIVE,
	SLASH_WINDUP,
	SLASH_ACTIVE,
	RECOVERY,
	SHIELD_BREAK,
	STAGGER,
}

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var soft_shadow: Sprite2D = $SoftShadow
@onready var floor_ray: RayCast2D = $FloorRayCast
@onready var ledge_ray: RayCast2D = $LedgeRayCast
@onready var attack_area: Area2D = $AttackHitbox

var _ai_state: int = AIState.PATROL
var _state_timer: float = 0.0
var _patrol_turn_timer: float = 0.0
var _attack_hit_player: bool = false
var _shield_broken_timer: float = 0.0


func _on_enemy_ready() -> void:
	enemy_id = "cinder_knight"
	_load_enemy_stats()
	_load_frames_from_json(sprite, SHEET_JSON_PATH)
	if sprite != null:
		sprite.play("idle")
	_update_facing_nodes()


func is_shield_active(ctx: Dictionary = {}) -> bool:
	if _shield_broken_timer > 0.0:
		return false
	if bool(ctx.get("is_lit_weakened", false)):
		return false
	return _ai_state == AIState.PATROL or _ai_state == AIState.CHASE


func take_hit(hit_info: Dictionary) -> Dictionary:
	if is_dead:
		return {"hit": false, "damage": 0, "killed": false}
	var ctx := _get_torch_context()
	var source_pos: Vector2 = hit_info.get("source_pos", global_position)
	var is_frontal := ((source_pos.x - global_position.x) * float(facing) >= 0.0)
	var breaks_shield := bool(ctx.get("is_lit_weakened", false)) or (not is_frontal) or int(hit_info.get("poise_damage", 0)) >= 1 or bool(hit_info.get("interrupts_windup", false)) or bool(hit_info.get("applies_burn", false))

	var modified_info := hit_info.duplicate(true)
	if is_shield_active(ctx) and is_frontal and not breaks_shield:
		var red := float(_stats.get("shield_damage_reduction", 0.40))
		modified_info["damage"] = maxi(1, roundi(float(hit_info.get("damage", 10)) * (1.0 - red)))
		modified_info["knockback_px"] = float(hit_info.get("knockback_px", 10.0)) * 0.35
		modified_info["blocked_by_shield"] = true
		_spawn_sparks("dust", float(facing))
	elif breaks_shield and _shield_broken_timer <= 0.0 and (_ai_state == AIState.PATROL or _ai_state == AIState.CHASE):
		_shield_broken_timer = 1.8
		_enter_state(AIState.SHIELD_BREAK)

	return super.take_hit(modified_info)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if _tick_hit_stop_and_flash(delta, sprite):
		return

	_shield_broken_timer = maxf(0.0, _shield_broken_timer - delta)

	if not is_on_floor():
		velocity.y = minf(360.0, velocity.y + _gravity * delta)
	else:
		velocity.y = 0.0

	if _knockback_timer > 0.0:
		_knockback_timer = maxf(0.0, _knockback_timer - delta)
		velocity.x = _knockback_vel.x
		move_and_slide()
		_update_ground_shadow(soft_shadow, floor_ray, 1.1)
		return

	var ctx := _get_torch_context()
	var player := _get_player()
	var speed_mult := float(ctx.get("speed_mult", 1.0))
	var detect_range := float(_stats.get("detect_range", 180.0)) * float(ctx.get("detect_mult", 1.0))
	var attack_range := float(_stats.get("attack_range", 44.0))
	var bash_range := float(_stats.get("bash_range", 28.0))

	_state_timer += delta
	_patrol_turn_timer = maxf(0.0, _patrol_turn_timer - delta)

	match _ai_state:
		AIState.PATROL:
			var patrol_spd := float(_stats.get("patrol_speed", 46.0)) * speed_mult
			if _should_turn_for_wall_or_ledge() and _patrol_turn_timer <= 0.0:
				facing = -facing
				_patrol_turn_timer = 0.35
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
				if dist_x <= bash_range and dist_y <= 34.0:
					_enter_state(AIState.BASH_WINDUP)
				elif dist_x <= attack_range and dist_y <= 34.0:
					_enter_state(AIState.SLASH_WINDUP)
				elif _is_ledge_ahead():
					velocity.x = 0.0
					_play_anim("shield_stance" if is_shield_active(ctx) else "idle")
				else:
					var chase_spd := float(_stats.get("chase_speed_dark", 102.0)) if bool(ctx.get("is_dark_empowered", false)) else float(_stats.get("chase_speed", 84.0)) * speed_mult
					velocity.x = float(facing) * chase_spd
					_play_anim("move")

		AIState.BASH_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			if sprite != null:
				sprite.animation = "attack_bash"
				sprite.pause()
				sprite.frame = 0
			if int(_state_timer * 18.0) % 2 == 0 and sprite != null:
				sprite.modulate = Color(1.4, 0.55, 0.45, 1.0)
			var w_dur := 0.38 * (1.15 if bool(ctx.get("is_lit_weakened", false)) else (0.85 if bool(ctx.get("is_dark_empowered", false)) else 1.0))
			if _state_timer >= w_dur:
				_attack_hit_player = false
				velocity.x = float(facing) * 140.0
				_enter_state(AIState.BASH_ACTIVE)

		AIState.BASH_ACTIVE:
			if sprite != null:
				sprite.animation = "attack_bash"
				sprite.pause()
				sprite.frame = 1 if _state_timer < 0.06 else 2
			velocity.x = move_toward(velocity.x, 0.0, 260.0 * delta)
			_check_attack_overlap(int(_stats.get("bash_damage", 18)), 165.0)
			if _state_timer >= 0.12:
				_enter_state(AIState.RECOVERY)

		AIState.SLASH_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			if sprite != null:
				sprite.animation = "attack_slash"
				sprite.pause()
				sprite.frame = 0 if _state_timer < 0.24 else 1
			if int(_state_timer * 18.0) % 2 == 0 and sprite != null:
				sprite.modulate = Color(1.45, 0.55, 0.35, 1.0)
			var w_dur := float(_stats.get("windup_lit", 0.58)) if bool(ctx.get("is_lit_weakened", false)) else float(_stats.get("windup", 0.48))
			if bool(ctx.get("is_dark_empowered", false)):
				w_dur *= 0.85
			if _state_timer >= w_dur:
				_attack_hit_player = false
				velocity.x = float(facing) * 150.0
				_enter_state(AIState.SLASH_ACTIVE)

		AIState.SLASH_ACTIVE:
			if sprite != null:
				sprite.animation = "attack_slash"
				sprite.pause()
				sprite.frame = 2 if _state_timer < 0.07 else 3
			velocity.x = move_toward(velocity.x, 0.0, 240.0 * delta)
			_check_attack_overlap(int(_stats.get("damage", 24)), 135.0)
			if _state_timer >= float(_stats.get("active", 0.14)):
				_enter_state(AIState.RECOVERY)

		AIState.RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
			if sprite != null:
				if sprite.animation == "attack_bash":
					sprite.frame = 3
				else:
					sprite.animation = "attack_slash"
					sprite.frame = 4 if _state_timer < 0.26 else 5
				sprite.pause()
			if _state_timer >= float(_stats.get("recovery", 0.52)):
				_enter_state(AIState.CHASE)

		AIState.SHIELD_BREAK:
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
			_play_anim("shield_break")
			if _state_timer >= 0.28:
				_enter_state(AIState.CHASE)

		AIState.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
			_play_anim("hurt")
			if _state_timer >= 0.22:
				_enter_state(AIState.CHASE)

	move_and_slide()
	_update_ground_shadow(soft_shadow, floor_ray, 1.1)


func _enter_state(new_state: int) -> void:
	_ai_state = new_state
	_state_timer = 0.0


func _on_hit_received(hit_info: Dictionary, _final_dmg: int, _ctx: Dictionary) -> void:
	if bool(hit_info.get("blocked_by_shield", false)):
		_apply_knockback(hit_info.get("source_pos", global_position), float(hit_info.get("knockback_px", 6.0)), 0.0, 0.08)
		return
	var kb_px := float(hit_info.get("knockback_px", 14.0))
	var pop_vy := float(hit_info.get("pop_up_vy", 0.0))
	_apply_knockback(hit_info.get("source_pos", global_position), kb_px, pop_vy, 0.13)
	var interrupts := bool(hit_info.get("interrupts_windup", false))
	if _ai_state == AIState.BASH_WINDUP or _ai_state == AIState.SLASH_WINDUP:
		if interrupts:
			_enter_state(AIState.STAGGER)
	elif _ai_state != AIState.BASH_ACTIVE and _ai_state != AIState.SLASH_ACTIVE and _ai_state != AIState.SHIELD_BREAK:
		_enter_state(AIState.STAGGER)


func _check_attack_overlap(base_dmg: int, kb_speed: float) -> void:
	if _attack_hit_player or attack_area == null:
		return
	for area in attack_area.get_overlapping_areas():
		var p := area.get_parent() as Node2D
		if p != null and p.is_in_group("player"):
			if _deal_damage_to_player(p, base_dmg, kb_speed):
				_attack_hit_player = true
				return
	for body in attack_area.get_overlapping_bodies():
		if body is Node2D and body.is_in_group("player"):
			if _deal_damage_to_player(body as Node2D, base_dmg, kb_speed):
				_attack_hit_player = true
				return


func _can_see_player(player: Node2D, detect_range: float) -> bool:
	if player == null:
		return false
	return global_position.distance_to(player.global_position) <= detect_range and absf(player.global_position.y - global_position.y) <= 68.0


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
		ledge_ray.position.x = float(facing) * 10.0
	if attack_area != null:
		attack_area.position.x = float(facing) * 24.0


func _play_anim(anim_name: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation(anim_name) and (sprite.animation != anim_name or not sprite.is_playing()):
		sprite.play(anim_name)
