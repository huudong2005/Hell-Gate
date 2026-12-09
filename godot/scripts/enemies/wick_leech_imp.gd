extends EnemyBase

## Ác Linh Hút Đuốc (Wick-Leech Imp) — Biome 3 flying torch-leeching enemy (54 HP).
## Hovers 40-72 px above Player -> Telegraph -> Swoop (16 HP + drains -8% torch).
## If killed within 112 px while Torch > 0%, restores +10% torch fuel.

const SHEET_JSON_PATH := "res://art/wick_leech_sheet.json"

enum AIState {
	IDLE,
	HOVER_ORBIT,
	TELEGRAPH,
	LEECH_SWOOP,
	RECOVER,
	STAGGER,
}

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var contact_area: Area2D = $ContactHitbox

var _ai_state: int = AIState.IDLE
var _state_timer: float = 0.0
var _hover_elapsed: float = 0.0
var _home_pos: Vector2 = Vector2.ZERO
var _hover_side: float = 1.0
var _dive_dir: Vector2 = Vector2.DOWN
var _dive_cooldown: float = 0.45
var _dive_hit_player: bool = false


func _on_enemy_ready() -> void:
	enemy_id = "wick_leech_imp"
	_load_enemy_stats()
	_home_pos = global_position
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_load_frames_from_json(sprite, SHEET_JSON_PATH)
	if sprite != null:
		sprite.play("idle")


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if _tick_hit_stop_and_flash(delta, sprite):
		return

	if _knockback_timer > 0.0:
		_knockback_timer = maxf(0.0, _knockback_timer - delta)
		velocity = _knockback_vel
		move_and_slide()
		return

	var ctx := _get_torch_context()
	var player := _get_player()
	var speed_mult := float(ctx.get("speed_mult", 1.0))
	var detect_range := float(_stats.get("detect_range", 210.0)) * float(ctx.get("detect_mult", 1.0))
	var attack_range := float(_stats.get("attack_range", 135.0))

	_state_timer += delta
	_hover_elapsed += delta
	_dive_cooldown = maxf(0.0, _dive_cooldown - delta)

	match _ai_state:
		AIState.IDLE:
			var target_y := _home_pos.y + sin(_hover_elapsed * 2.5) * 8.0
			velocity = Vector2(0.0, (target_y - global_position.y) * 4.0)
			_play_anim("idle")
			if player != null and global_position.distance_to(player.global_position + Vector2(0, -18)) <= detect_range:
				_hover_side = 1.0 if global_position.x >= player.global_position.x else -1.0
				_enter_state(AIState.HOVER_ORBIT)

		AIState.HOVER_ORBIT:
			if player == null or global_position.distance_to(player.global_position + Vector2(0, -18)) > detect_range * 1.6:
				_enter_state(AIState.IDLE)
			else:
				var p_center := player.global_position + Vector2(0, -18)
				facing = 1 if p_center.x >= global_position.x else -1
				if sprite != null:
					sprite.flip_h = facing < 0
				var hover_target := p_center + Vector2(_hover_side * 68.0, -56.0 + sin(_hover_elapsed * 3.5) * 10.0)
				var to_hover := hover_target - global_position
				var fly_spd := float(_stats.get("fly_speed", 82.0)) * speed_mult
				velocity = to_hover.normalized() * fly_spd if to_hover.length() > 6.0 else Vector2.ZERO
				_play_anim("move")
				if _dive_cooldown <= 0.0 and global_position.distance_to(p_center) <= attack_range:
					_dive_dir = (p_center - global_position).normalized()
					if _dive_dir.length_squared() < 0.01:
						_dive_dir = Vector2(float(facing), 0.7).normalized()
					_enter_state(AIState.TELEGRAPH)

		AIState.TELEGRAPH:
			velocity = Vector2.ZERO
			_play_anim("attack_windup")
			if int(_state_timer * 20.0) % 2 == 0 and sprite != null:
				sprite.modulate = Color(1.4, 0.45, 0.95, 1.0)
			var tele_dur := float(_stats.get("telegraph_lit", 0.52)) if bool(ctx.get("is_lit_weakened", false)) else float(_stats.get("telegraph", 0.42))
			if bool(ctx.get("is_dark_empowered", false)):
				tele_dur *= 0.85
			if _state_timer >= tele_dur:
				_dive_hit_player = false
				_enter_state(AIState.LEECH_SWOOP)

		AIState.LEECH_SWOOP:
			var dive_spd := float(_stats.get("dive_speed", 230.0))
			if bool(ctx.get("is_dark_empowered", false)):
				dive_spd = float(_stats.get("dive_speed_dark", 275.0))
			elif bool(ctx.get("is_lit_weakened", false)):
				dive_spd *= float(_stats.get("light_dive_speed_mult", 0.85))
			velocity = _dive_dir * dive_spd
			facing = 1 if _dive_dir.x >= 0.0 else -1
			if sprite != null:
				sprite.flip_h = facing < 0
			_play_anim("attack_strike")
			_check_dive_hit()
			if _state_timer >= float(_stats.get("dive_duration", 0.36)) or is_on_floor() or is_on_wall():
				_hover_side = -_hover_side
				_enter_state(AIState.RECOVER)

		AIState.RECOVER:
			var fly_up := float(_stats.get("fly_speed", 82.0)) * speed_mult * 1.15
			velocity = Vector2(float(_hover_side) * fly_up * 0.45, -fly_up)
			_play_anim("move")
			if _state_timer >= 0.55:
				_dive_cooldown = 0.55
				_enter_state(AIState.HOVER_ORBIT)

		AIState.STAGGER:
			velocity = velocity.move_toward(Vector2.ZERO, 320.0 * delta)
			_play_anim("hurt")
			if _state_timer >= 0.22:
				_enter_state(AIState.HOVER_ORBIT)

	move_and_slide()


func _enter_state(new_state: int) -> void:
	_ai_state = new_state
	_state_timer = 0.0


func _on_hit_received(hit_info: Dictionary, _final_dmg: int, _ctx: Dictionary) -> void:
	var kb_px := float(hit_info.get("knockback_px", 18.0))
	_apply_knockback(hit_info.get("source_pos", global_position), kb_px, -35.0, 0.14)
	_enter_state(AIState.STAGGER)


func _check_dive_hit() -> void:
	if _dive_hit_player or contact_area == null:
		return
	var base_dmg := int(_stats.get("damage", 16))
	var drain := float(_stats.get("torch_drain_on_hit", 8.0))
	for area in contact_area.get_overlapping_areas():
		var p := area.get_parent() as Node2D
		if p != null and p.is_in_group("player"):
			if _deal_damage_to_player(p, base_dmg, 105.0):
				_dive_hit_player = true
				if RunManager.has_method("drain_torch_direct"):
					RunManager.call("drain_torch_direct", drain)
				return
	for body in contact_area.get_overlapping_bodies():
		if body is Node2D and body.is_in_group("player"):
			if _deal_damage_to_player(body as Node2D, base_dmg, 105.0):
				_dive_hit_player = true
				if RunManager.has_method("drain_torch_direct"):
					RunManager.call("drain_torch_direct", drain)
				return


func _die(kb_dir: float) -> void:
	if is_dead:
		return
	var player := _get_player()
	var restore_r := float(_stats.get("torch_restore_radius", 112.0))
	var restore_pct := float(_stats.get("torch_restore_on_lit_kill", 10.0))
	if player != null and global_position.distance_to(player.global_position) <= restore_r and float(RunManager.torch_fuel) > 0.0:
		if RunManager.has_method("debug_set_torch"):
			RunManager.call("debug_set_torch", float(RunManager.torch_fuel) + restore_pct)
		_spawn_sparks("fire", 0.0)
	super._die(kb_dir)


func _play_anim(anim_name: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation(anim_name) and (sprite.animation != anim_name or not sprite.is_playing()):
		sprite.play(anim_name)
