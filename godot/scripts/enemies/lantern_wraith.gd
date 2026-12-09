extends EnemyBase

## Hồn Ma Lồng Đèn (Lantern Wraith) — Biome 2 flying twin-shot caster (42 HP).
## Hovers diagonally above player (90-140 px horizontal, 32-56 px above).
## Casts 2 spirit orbs split +-14 degrees; Phase Drifts across player if < 48 px.

const _EnemyEmberScene := preload("res://scenes/enemies/EnemyEmber.tscn")
const SHEET_PATH := "res://art/lantern_wraith_sheet.png"
const SHEET_JSON_PATH := "res://art/lantern_wraith_sheet.json"

enum AIState {
	IDLE,
	HOVER_DRIFT,
	CAST_WINDUP,
	PHASE_DRIFT,
	STAGGER,
}

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var lantern_light: PointLight2D = $LanternLight
@onready var aim_line_a: Line2D = $AimLineA
@onready var aim_line_b: Line2D = $AimLineB

var _ai_state: int = AIState.IDLE
var _state_timer: float = 0.0
var _hover_elapsed: float = 0.0
var _home_pos: Vector2 = Vector2.ZERO
var _hover_side: float = 1.0
var _shoot_cooldown: float = 0.6
var _aim_dir: Vector2 = Vector2.LEFT
var _phase_target: Vector2 = Vector2.ZERO


func _on_enemy_ready() -> void:
	enemy_id = "lantern_wraith"
	_load_enemy_stats()
	_home_pos = global_position
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_setup_animations()
	_hide_aim_lines()


func _setup_animations() -> void:
	if sprite == null:
		return
	if _load_frames_from_json(sprite, SHEET_JSON_PATH):
		sprite.play("idle")
		return
	var frames := _build_sheet_frames(SHEET_PATH, Vector2i(48, 48), [
		{"name": "idle", "row": 0, "cols": 4, "fps": 8.0, "loop": true},
		{"name": "move", "row": 0, "cols": 4, "fps": 8.0, "loop": true},
		{"name": "attack", "row": 1, "cols": 4, "fps": 0.0, "loop": false},
		{"name": "phase_drift", "row": 2, "col_start": 0, "cols": 2, "fps": 8.0, "loop": true},
		{"name": "hurt", "row": 2, "col_start": 2, "cols": 2, "fps": 8.0, "loop": false},
		{"name": "death", "row": 3, "cols": 4, "fps": 10.0, "loop": false},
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
	var detect_range := float(_stats.get("detect_range", 220.0)) * float(ctx.get("detect_mult", 1.0))
	var attack_range := float(_stats.get("attack_range", 180.0))

	_state_timer += delta
	_hover_elapsed += delta
	_shoot_cooldown = maxf(0.0, _shoot_cooldown - delta)

	match _ai_state:
		AIState.IDLE:
			_hide_aim_lines()
			var target_y := _home_pos.y + sin(_hover_elapsed * 2.2) * 7.0
			velocity = Vector2(0.0, (target_y - global_position.y) * 3.5)
			_play_anim("idle")
			if player != null and global_position.distance_to(player.global_position + Vector2(0, -18)) <= detect_range:
				_hover_side = 1.0 if global_position.x >= player.global_position.x else -1.0
				_enter_state(AIState.HOVER_DRIFT)

		AIState.HOVER_DRIFT:
			_hide_aim_lines()
			if player == null or global_position.distance_to(player.global_position + Vector2(0, -18)) > detect_range * 1.6:
				_enter_state(AIState.IDLE)
			else:
				var p_center := player.global_position + Vector2(0, -18)
				facing = 1 if p_center.x >= global_position.x else -1
				sprite.flip_h = facing < 0

				var dist := global_position.distance_to(p_center)
				if dist < 48.0:
					_hover_side = -_hover_side
					_phase_target = p_center + Vector2(_hover_side * 112.0, -44.0)
					_enter_state(AIState.PHASE_DRIFT)
				else:
					var hover_target := p_center + Vector2(_hover_side * 112.0, -44.0 + sin(_hover_elapsed * 2.8) * 6.0)
					var to_hover := hover_target - global_position
					var fly_spd := float(_stats.get("fly_speed_dark", 78.0)) if bool(ctx.get("is_dark_empowered", false)) else float(_stats.get("fly_speed", 65.0)) * speed_mult
					velocity = to_hover.normalized() * fly_spd if to_hover.length() > 6.0 else Vector2.ZERO
					_play_anim("move")

					if _shoot_cooldown <= 0.0 and dist <= attack_range:
						_enter_state(AIState.CAST_WINDUP)

		AIState.CAST_WINDUP:
			velocity = Vector2.ZERO
			if player != null:
				var p_center := player.global_position + Vector2(0, -18)
				facing = 1 if p_center.x >= global_position.x else -1
				sprite.flip_h = facing < 0
				_aim_dir = (p_center - global_position).normalized()
				_update_twin_aim_lines()

			var w_dur := float(_stats.get("cast_windup_lit", 0.72)) if bool(ctx.get("is_lit_weakened", false)) else float(_stats.get("cast_windup", 0.60))
			if bool(ctx.get("is_dark_empowered", false)):
				w_dur *= 0.85
			sprite.animation = "attack"
			sprite.pause()
			sprite.frame = 0 if _state_timer < w_dur * 0.5 else 1

			if _state_timer >= w_dur:
				_hide_aim_lines()
				_fire_double_shot(ctx)
				_shoot_cooldown = float(_stats.get("shoot_cooldown", 1.35))
				_enter_state(AIState.HOVER_DRIFT)

		AIState.PHASE_DRIFT:
			_hide_aim_lines()
			var to_target := _phase_target - global_position
			var drift_spd := float(_stats.get("fly_speed", 65.0)) * 2.1
			velocity = to_target.normalized() * drift_spd if to_target.length() > 8.0 else Vector2.ZERO
			_play_anim("phase_drift")
			if sprite != null:
				sprite.modulate = Color(1.0, 1.0, 1.0, 0.55)
			if _state_timer >= 0.80 or to_target.length() <= 10.0:
				_enter_state(AIState.HOVER_DRIFT)

		AIState.STAGGER:
			_hide_aim_lines()
			velocity = velocity.move_toward(Vector2.ZERO, 320.0 * delta)
			_play_anim("hurt")
			if _state_timer >= 0.24:
				_enter_state(AIState.HOVER_DRIFT)

	move_and_slide()


func _enter_state(new_state: int) -> void:
	_ai_state = new_state
	_state_timer = 0.0


func _on_hit_received(hit_info: Dictionary, _final_dmg: int, _ctx: Dictionary) -> void:
	_hide_aim_lines()
	var kb_px := float(hit_info.get("knockback_px", 18.0))
	_apply_knockback(hit_info.get("source_pos", global_position), kb_px, -25.0, 0.14)
	_enter_state(AIState.STAGGER)


func _fire_double_shot(ctx: Dictionary) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var base_dmg := int(_stats.get("damage", 16))
	var dmg := maxi(1, roundi(float(base_dmg) * float(ctx.get("damage_mult", 1.0))))
	var spd := float(_stats.get("projectile_speed", 140.0))
	if bool(ctx.get("is_dark_empowered", false)):
		spd *= 1.20
	elif bool(ctx.get("is_lit_weakened", false)):
		spd *= float(_stats.get("light_projectile_speed_mult", 0.85))
	var rng := float(_stats.get("projectile_range", 260.0))
	var spread_rad := deg_to_rad(float(_stats.get("spread_deg", 14.0)))

	for sign_dir in [-1.0, 1.0]:
		var orb := _EnemyEmberScene.instantiate()
		orb.global_position = global_position
		parent.add_child(orb)
		var dir := _aim_dir.rotated(sign_dir * spread_rad)
		if orb.has_method("configure"):
			orb.call("configure", dir, dmg, spd, rng)


func _update_twin_aim_lines() -> void:
	var spread := deg_to_rad(float(_stats.get("spread_deg", 14.0)))
	for pair in [[aim_line_a, -spread], [aim_line_b, spread]]:
		var ln: Line2D = pair[0]
		var ang: float = pair[1]
		if ln == null:
			continue
		ln.visible = true
		ln.clear_points()
		ln.add_point(Vector2.ZERO)
		ln.add_point(_aim_dir.rotated(ang) * 140.0)


func _hide_aim_lines() -> void:
	if aim_line_a != null:
		aim_line_a.visible = false
	if aim_line_b != null:
		aim_line_b.visible = false


func _play_anim(anim_name: String) -> void:
	if sprite == null:
		return
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)
