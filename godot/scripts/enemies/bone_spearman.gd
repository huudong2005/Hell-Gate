extends EnemyBase

## Bộ Xương Cầm Giáo (Crypt Spearman) — Biome 2 walker enemy (60 HP).
## Patrol -> Chase -> Windup (0.45s / 0.55s lit) -> Lunge Thrust (46x18 hitbox) -> Recovery -> Backhop if close.

const SHEET_PATH := "res://art/bone_spearman_sheet.png"
const SHEET_JSON_PATH := "res://art/bone_spearman_sheet.json"

enum AIState {
	PATROL,
	CHASE,
	WINDUP,
	LUNGE_THRUST,
	RECOVERY,
	BACKHOP,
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


func _on_enemy_ready() -> void:
	enemy_id = "crypt_spearman"
	_load_enemy_stats()
	_setup_animations()
	_update_facing_nodes()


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
		{"name": "death", "row": 4, "cols": 4, "fps": 10.0, "loop": false},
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
	var speed_mult := float(ctx.get("speed_mult", 1.0))
	var detect_range := float(_stats.get("detect_range", 170.0)) * float(ctx.get("detect_mult", 1.0))
	var attack_range := float(_stats.get("attack_range", 48.0))

	_state_timer += delta
	_patrol_turn_timer = maxf(0.0, _patrol_turn_timer - delta)

	match _ai_state:
		AIState.PATROL:
			var patrol_spd := float(_stats.get("patrol_speed", 44.0)) * speed_mult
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
				if dist_x <= attack_range and dist_y <= 32.0:
					_enter_state(AIState.WINDUP)
				elif _is_ledge_ahead():
					velocity.x = 0.0
					_play_anim("idle")
				else:
					var chase_spd := float(_stats.get("chase_speed_dark", 94.0)) if bool(ctx.get("is_dark_empowered", false)) else float(_stats.get("chase_speed", 78.0)) * speed_mult
					velocity.x = float(facing) * chase_spd
					_play_anim("move")

		AIState.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			sprite.animation = "attack"
			sprite.pause()
			sprite.frame = 0
			if int(_state_timer * 18.0) % 2 == 0:
				sprite.modulate = Color(1.45, 0.45, 0.45, 1.0)
			var w_dur := float(_stats.get("windup_lit", 0.55)) if bool(ctx.get("is_lit_weakened", false)) else float(_stats.get("windup", 0.45))
			if bool(ctx.get("is_dark_empowered", false)):
				w_dur *= 0.85
			if _state_timer >= w_dur:
				_attack_hit_player = false
				var lunge_px := float(_stats.get("lunge_px", 24.0))
				var act_dur := float(_stats.get("active", 0.14))
				velocity.x = float(facing) * (lunge_px / maxf(0.05, act_dur))
				_enter_state(AIState.LUNGE_THRUST)

		AIState.LUNGE_THRUST:
			sprite.animation = "attack"
			sprite.pause()
			sprite.frame = 1
			velocity.x = move_toward(velocity.x, 0.0, 180.0 * delta)
			_check_attack_overlap()
			if _state_timer >= float(_stats.get("active", 0.14)):
				_enter_state(AIState.RECOVERY)

		AIState.RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
			sprite.animation = "attack"
			sprite.pause()
			sprite.frame = 2 if _state_timer < 0.25 else 3
			if _state_timer >= float(_stats.get("recovery", 0.50)):
				if player != null and absf(player.global_position.x - global_position.x) < 20.0:
					_enter_state(AIState.BACKHOP)
				else:
					_enter_state(AIState.CHASE)

		AIState.BACKHOP:
			var hop_spd := 32.0 / 0.18
			if _has_ledge_at(-facing) or is_on_wall():
				velocity.x = 0.0
			else:
				velocity.x = float(-facing) * hop_spd
			_play_anim("move")
			if _state_timer >= 0.18:
				_enter_state(AIState.CHASE)

		AIState.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
			_play_anim("hurt")
			if _state_timer >= float(_stats.get("stagger", 0.22)):
				_enter_state(AIState.CHASE)

	move_and_slide()
	_update_ground_shadow(soft_shadow, floor_ray, 1.0)


func _enter_state(new_state: int) -> void:
	_ai_state = new_state
	_state_timer = 0.0


func _on_hit_received(hit_info: Dictionary, _final_dmg: int, _ctx: Dictionary) -> void:
	var kb_px := float(hit_info.get("knockback_px", 16.0))
	var pop_vy := float(hit_info.get("pop_up_vy", 0.0))
	_apply_knockback(hit_info.get("source_pos", global_position), kb_px, pop_vy, 0.14)
	var interrupts := bool(hit_info.get("interrupts_windup", false))
	if _ai_state == AIState.WINDUP:
		if interrupts:
			_enter_state(AIState.STAGGER)
	elif _ai_state != AIState.LUNGE_THRUST:
		_enter_state(AIState.STAGGER)


func _check_attack_overlap() -> void:
	if _attack_hit_player or attack_area == null:
		return
	var base_dmg := int(_stats.get("damage", 18))
	for area in attack_area.get_overlapping_areas():
		var p := area.get_parent() as Node2D
		if p != null and p.is_in_group("player"):
			if _deal_damage_to_player(p, base_dmg, 120.0):
				_attack_hit_player = true
				return
	for body in attack_area.get_overlapping_bodies():
		if body is Node2D and body.is_in_group("player"):
			if _deal_damage_to_player(body as Node2D, base_dmg, 120.0):
				_attack_hit_player = true
				return


func _can_see_player(player: Node2D, detect_range: float) -> bool:
	if player == null:
		return false
	return global_position.distance_to(player.global_position) <= detect_range and absf(player.global_position.y - global_position.y) <= 64.0


func _should_turn_for_wall_or_ledge() -> bool:
	return is_on_wall() or _is_ledge_ahead()


func _is_ledge_ahead() -> bool:
	return _has_ledge_at(facing)


func _has_ledge_at(dir_x: int) -> bool:
	if not is_on_floor() or ledge_ray == null:
		return false
	ledge_ray.position.x = float(dir_x) * 10.0
	ledge_ray.force_raycast_update()
	return not ledge_ray.is_colliding()


func _update_facing_nodes() -> void:
	if sprite != null:
		sprite.flip_h = facing < 0
	if ledge_ray != null:
		ledge_ray.position.x = float(facing) * 10.0
	if attack_area != null:
		attack_area.position.x = float(facing) * 26.0


func _play_anim(anim_name: String) -> void:
	if sprite == null:
		return
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)
