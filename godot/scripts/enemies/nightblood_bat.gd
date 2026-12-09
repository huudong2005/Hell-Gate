extends EnemyBase

## Dơi Huyết Đêm (Nightblood Bat) — Biome 1 flying enemy (28 HP).
## Idle hover -> Aggro Hover above player -> Telegraph (lock vector) -> Straight Dive -> Recover.

const SHEET_PATH := "res://art/enemy_nightblood_bat.png"
const SHEET_JSON_PATH := "res://art/enemy_nightblood_bat.json"

enum AIState {
	IDLE,
	AGGRO_HOVER,
	TELEGRAPH,
	DIVE,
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
var _dive_cooldown: float = 0.4
var _dive_hit_player: bool = false


func _on_enemy_ready() -> void:
	enemy_id = "nightblood_bat"
	_load_enemy_stats()
	_home_pos = global_position
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_setup_animations()


func _setup_animations() -> void:
	if sprite == null:
		return
	if _load_frames_from_json(sprite, SHEET_JSON_PATH):
		sprite.play("idle")
		return
	var frames := _build_sheet_frames(SHEET_PATH, Vector2i(32, 32), [
		{"name": "idle", "row": 0, "cols": 4, "fps": 8.0, "loop": true},
		{"name": "move", "row": 1, "cols": 4, "fps": 12.0, "loop": true},
		{"name": "attack", "row": 2, "cols": 4, "fps": 0.0, "loop": false},
		{"name": "hurt", "row": 3, "cols": 2, "fps": 8.0, "loop": false},
	])
	if frames != null:
		sprite.sprite_frames = frames
		sprite.centered = true
		sprite.offset = Vector2.ZERO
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
	var detect_range := float(_stats.get("detect_range", 180.0)) * float(ctx.get("detect_mult", 1.0))
	var attack_range := float(_stats.get("attack_range", 120.0))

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
				_enter_state(AIState.AGGRO_HOVER)

		AIState.AGGRO_HOVER:
			if player == null or global_position.distance_to(player.global_position + Vector2(0, -18)) > detect_range * 1.6:
				_enter_state(AIState.IDLE)
			else:
				var p_center := player.global_position + Vector2(0, -18)
				facing = 1 if p_center.x >= global_position.x else -1
				sprite.flip_h = facing < 0

				var hover_target := p_center + Vector2(_hover_side * 64.0, -72.0 + sin(_hover_elapsed * 3.0) * 6.0)
				var to_hover := hover_target - global_position
				var fly_spd := float(_stats.get("fly_speed", 75.0)) * speed_mult
				if to_hover.length() > 6.0:
					velocity = to_hover.normalized() * fly_spd
				else:
					velocity = Vector2.ZERO
				_play_anim("move")

				if _dive_cooldown <= 0.0 and global_position.distance_to(p_center) <= attack_range:
					# Lock vector at start of TELEGRAPH so player can cleanly dodge!
					_dive_dir = (p_center - global_position).normalized()
					if _dive_dir.length_squared() < 0.01:
						_dive_dir = Vector2(float(facing), 0.7).normalized()
					_enter_state(AIState.TELEGRAPH)

		AIState.TELEGRAPH:
			velocity = Vector2.ZERO
			if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("attack_windup"):
				_play_anim("attack_windup")
			else:
				sprite.animation = "attack"
				sprite.pause()
				sprite.frame = 0
			if int(_state_timer * 20.0) % 2 == 0:
				sprite.modulate = Color(1.45, 0.5, 0.5, 1.0)
			var tele_dur := float(_stats.get("telegraph_lit", 0.48)) if bool(ctx.get("is_lit_weakened", false)) else float(_stats.get("telegraph", 0.38))
			if bool(ctx.get("is_dark_empowered", false)):
				tele_dur *= 0.85
			if _state_timer >= tele_dur:
				_dive_hit_player = false
				_enter_state(AIState.DIVE)

		AIState.DIVE:
			var dive_spd := float(_stats.get("dive_speed", 210.0))
			if bool(ctx.get("is_dark_empowered", false)):
				dive_spd = float(_stats.get("dive_speed_dark", 250.0))
			elif bool(ctx.get("is_lit_weakened", false)):
				dive_spd *= float(_stats.get("light_dive_speed_mult", 0.85))
			velocity = _dive_dir * dive_spd
			facing = 1 if _dive_dir.x >= 0.0 else -1
			sprite.flip_h = facing < 0
			if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("attack_strike"):
				_play_anim("attack_strike")
			else:
				sprite.animation = "attack"
				sprite.pause()
				sprite.frame = 1 if _state_timer < 0.2 else 2

			_check_dive_hit()
			if _state_timer >= float(_stats.get("dive_duration", 0.40)) or is_on_floor() or is_on_wall():
				_hover_side = -_hover_side
				_enter_state(AIState.RECOVER)

		AIState.RECOVER:
			var fly_up := float(_stats.get("fly_speed", 75.0)) * speed_mult * 1.15
			velocity = Vector2(float(_hover_side) * fly_up * 0.4, -fly_up)
			if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("attack_recovery"):
				_play_anim("attack_recovery")
			else:
				sprite.animation = "attack"
				sprite.pause()
				sprite.frame = 3
			if _state_timer >= float(_stats.get("recover", 0.60)):
				_dive_cooldown = 0.55
				_enter_state(AIState.AGGRO_HOVER)

		AIState.STAGGER:
			velocity = velocity.move_toward(Vector2.ZERO, 320.0 * delta)
			_play_anim("hurt")
			if _state_timer >= 0.22:
				_enter_state(AIState.AGGRO_HOVER)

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
	var base_dmg := int(_stats.get("damage", 12))
	for area in contact_area.get_overlapping_areas():
		var p := area.get_parent() as Node2D
		if p != null and p.is_in_group("player"):
			if _deal_damage_to_player(p, base_dmg, 100.0):
				_dive_hit_player = true
				return
	for body in contact_area.get_overlapping_bodies():
		if body is Node2D and body.is_in_group("player"):
			if _deal_damage_to_player(body as Node2D, base_dmg, 100.0):
				_dive_hit_player = true
				return


func _play_anim(anim_name: String) -> void:
	if sprite == null:
		return
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)
