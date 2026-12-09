extends EnemyBase

## Thẩm Phán Tro Tàn (The Ashen Inquisitor) — Biome 2 Elite (360 HP).
## Poise 2, Enrage when HP < 45% or Torch == 0% (lit 50-100% +20% dmg & delays early frenzy).
## Patterns: CLEAVE_COMBO (2-hit), SHADOW_STEP (teleport behind player), ASH_RAIN (Enrage 3 meteors).

const _EmberTrailScene := preload("res://scenes/enemies/EmberTrail.tscn")
const SHEET_PATH := "res://art/ashen_judge_sheet.png"
const SHEET_JSON_PATH := "res://art/ashen_judge_sheet.json"

signal activated()
signal frenzy_changed(is_frenzy: bool)

enum AIState {
	IDLE,
	STALK,
	CLEAVE_1_WINDUP,
	CLEAVE_1_ACTIVE,
	CLEAVE_2_WINDUP,
	CLEAVE_2_ACTIVE,
	CLEAVE_RECOVERY,
	SHADOW_STEP_VANISH,
	SHADOW_STEP_STRIKE_WINDUP,
	SHADOW_STEP_STRIKE_ACTIVE,
	SHADOW_STEP_RECOVERY,
	ASH_RAIN_CAST,
	POISE_STUN,
}

@export var arena_x_min_override: float = -1.0
@export var arena_x_max_override: float = INF

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var soft_shadow: Sprite2D = $SoftShadow
@onready var floor_ray: RayCast2D = $FloorRayCast
@onready var cleave_area: Area2D = $CleaveHitbox
@onready var aura_light: PointLight2D = $AuraLight
@onready var frenzy_particles: CPUParticles2D = $FrenzyParticles

var is_active: bool = false
var is_frenzy: bool = false

var _ai_state: int = AIState.IDLE
var _state_timer: float = 0.0
var _attack_cooldown: float = 0.45
var _shadow_step_cooldown: float = 1.5
var _ash_rain_cooldown: float = 2.0
var _poise_counter: int = 0
var _poise_decay_timer: float = 0.0
var _hit_player_this_pattern: bool = false


func _on_enemy_ready() -> void:
	enemy_id = "ashen_inquisitor"
	_load_enemy_stats()
	is_elite = true
	add_to_group("elite")
	_setup_animations()
	_update_facing_nodes()
	if frenzy_particles != null:
		frenzy_particles.emitting = false


func _setup_animations() -> void:
	if sprite == null:
		return
	if _load_frames_from_json(sprite, SHEET_JSON_PATH):
		sprite.play("idle")
		return
	var frames := _build_sheet_frames(SHEET_PATH, Vector2i(64, 64), [
		{"name": "idle", "row": 0, "cols": 4, "fps": 6.0, "loop": true},
		{"name": "move", "row": 1, "cols": 4, "fps": 8.0, "loop": true},
		{"name": "cleave_combo", "row": 2, "cols": 6, "fps": 0.0, "loop": false},
		{"name": "shadow_step", "row": 3, "cols": 4, "fps": 10.0, "loop": false},
		{"name": "ash_rain", "row": 4, "cols": 4, "fps": 8.0, "loop": false},
		{"name": "hurt", "row": 5, "cols": 2, "fps": 6.0, "loop": false},
		{"name": "death", "row": 6, "cols": 4, "fps": 10.0, "loop": false},
	])
	if frames != null:
		sprite.sprite_frames = frames
		sprite.centered = true
		sprite.offset = Vector2(0, -31)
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

	var ctx := _get_torch_context()
	var player := _get_player()

	var hp_frenzy := float(hp) < float(max_hp) * float(_stats.get("frenzy_hp_threshold", 0.45))
	var want_frenzy := hp_frenzy or bool(ctx.get("force_frenzy", false))
	if want_frenzy and not is_frenzy and is_active:
		is_frenzy = true
		frenzy_changed.emit(true)
		if frenzy_particles != null:
			frenzy_particles.emitting = true
		if aura_light != null:
			aura_light.color = Color(0.75, 0.45, 1.0, 1.0)
			aura_light.energy = 0.90

	if _hit_flash_timer <= 0.0 and sprite != null and _ai_state != AIState.SHADOW_STEP_VANISH:
		sprite.modulate = Color(1.15, 0.88, 1.15, 1.0) if is_frenzy else Color.WHITE

	if _poise_decay_timer > 0.0:
		_poise_decay_timer = maxf(0.0, _poise_decay_timer - delta)
		if _poise_decay_timer <= 0.0:
			_poise_counter = 0

	_state_timer += delta
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_shadow_step_cooldown = maxf(0.0, _shadow_step_cooldown - delta)
	_ash_rain_cooldown = maxf(0.0, _ash_rain_cooldown - delta)

	match _ai_state:
		AIState.IDLE:
			velocity.x = 0.0
			_play_anim("idle")
			var detect_r := float(_stats.get("detect_range", 440.0))
			var x_ok := (player != null and player.global_position.x >= arena_x_min_override) if arena_x_min_override >= 0.0 else true
			if player != null and x_ok and global_position.distance_to(player.global_position) <= detect_r and absf(player.global_position.y - global_position.y) <= 140.0:
				is_active = true
				activated.emit()
				_face_player(player)
				_enter_state(AIState.STALK)

		AIState.STALK:
			if player == null:
				velocity.x = 0.0
				_play_anim("idle")
			else:
				_face_player(player)
				var dx := absf(player.global_position.x - global_position.x)
				var dy := absf(player.global_position.y - global_position.y)
				if is_frenzy and _attack_cooldown <= 0.0 and _ash_rain_cooldown <= 0.0 and dx <= 240.0:
					_enter_state(AIState.ASH_RAIN_CAST)
				elif _attack_cooldown <= 0.0 and dx <= float(_stats.get("attack_range", 64.0)) and dy <= 44.0:
					_enter_state(AIState.CLEAVE_1_WINDUP)
				elif _attack_cooldown <= 0.0 and _shadow_step_cooldown <= 0.0 and dx >= float(_stats.get("shadow_step_min_range", 100.0)) and dx <= float(_stats.get("shadow_step_max_range", 200.0)) and dy <= 60.0:
					_enter_state(AIState.SHADOW_STEP_VANISH)
				else:
					var spd := float(_stats.get("frenzy_speed", 82.0)) if is_frenzy else float(_stats.get("move_speed", 58.0))
					if dx > 28.0:
						velocity.x = float(facing) * spd
						_play_anim("move")
					else:
						velocity.x = 0.0
						_play_anim("idle")

		AIState.CLEAVE_1_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			sprite.animation = "cleave_combo"
			sprite.pause()
			sprite.frame = 0
			if _state_timer >= 0.48:
				_hit_player_this_pattern = false
				_enter_state(AIState.CLEAVE_1_ACTIVE)

		AIState.CLEAVE_1_ACTIVE:
			velocity.x = float(facing) * 40.0
			sprite.animation = "cleave_combo"
			sprite.pause()
			sprite.frame = 1
			_check_area_hit(cleave_area, int(_stats.get("cleave_1_damage", 22)), 140.0)
			if _state_timer >= 0.12:
				_enter_state(AIState.CLEAVE_2_WINDUP)

		AIState.CLEAVE_2_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			if player != null:
				_face_player(player)
			sprite.animation = "cleave_combo"
			sprite.pause()
			sprite.frame = 2
			if _state_timer >= 0.30:
				_hit_player_this_pattern = false
				_enter_state(AIState.CLEAVE_2_ACTIVE)

		AIState.CLEAVE_2_ACTIVE:
			velocity.x = float(facing) * (20.0 / 0.14)
			sprite.animation = "cleave_combo"
			sprite.pause()
			sprite.frame = 3
			_check_area_hit(cleave_area, int(_stats.get("cleave_2_damage", 26)), 180.0)
			if _state_timer >= 0.14:
				_enter_state(AIState.CLEAVE_RECOVERY)

		AIState.CLEAVE_RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			sprite.animation = "cleave_combo"
			sprite.pause()
			sprite.frame = 4 if _state_timer < 0.32 else 5
			if _state_timer >= 0.65:
				_attack_cooldown = 0.45
				_enter_state(AIState.STALK)

		AIState.SHADOW_STEP_VANISH:
			velocity.x = 0.0
			sprite.animation = "shadow_step"
			sprite.pause()
			sprite.frame = 0 if _state_timer < 0.25 else 1
			if _state_timer >= 0.55:
				_teleport_behind_player(player)
				_enter_state(AIState.SHADOW_STEP_STRIKE_WINDUP)

		AIState.SHADOW_STEP_STRIKE_WINDUP:
			velocity.x = 0.0
			if player != null:
				_face_player(player)
			sprite.animation = "shadow_step"
			sprite.pause()
			sprite.frame = 2
			if int(_state_timer * 24.0) % 2 == 0 and sprite != null:
				sprite.modulate = Color(1.4, 0.55, 1.0, 1.0)
			if _state_timer >= 0.35:
				_hit_player_this_pattern = false
				_enter_state(AIState.SHADOW_STEP_STRIKE_ACTIVE)

		AIState.SHADOW_STEP_STRIKE_ACTIVE:
			velocity.x = float(facing) * 60.0
			sprite.animation = "shadow_step"
			sprite.pause()
			sprite.frame = 3
			_check_area_hit(cleave_area, int(_stats.get("shadow_step_damage", 24)), 175.0)
			if _state_timer >= 0.12:
				_enter_state(AIState.SHADOW_STEP_RECOVERY)

		AIState.SHADOW_STEP_RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 560.0 * delta)
			sprite.animation = "cleave_combo"
			sprite.pause()
			sprite.frame = 5
			if _state_timer >= 0.55:
				_shadow_step_cooldown = float(_stats.get("shadow_step_cooldown", 4.0))
				_attack_cooldown = 0.50
				_enter_state(AIState.STALK)

		AIState.ASH_RAIN_CAST:
			velocity.x = 0.0
			_play_anim("ash_rain")
			if _state_timer >= 0.50:
				_spawn_ash_rain(player)
				_ash_rain_cooldown = float(_stats.get("ash_rain_cooldown", 5.0))
				_attack_cooldown = 0.65
				_enter_state(AIState.STALK)

		AIState.POISE_STUN:
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
			_play_anim("hurt")
			if _state_timer >= float(_stats.get("poise_stun_duration", 0.35)):
				_enter_state(AIState.STALK)

	if is_active and arena_x_min_override >= 0.0 and global_position.x <= arena_x_min_override + 2.0 and velocity.x < 0.0:
		velocity.x = 0.0
	move_and_slide()
	if is_active and arena_x_min_override >= 0.0 and global_position.x < arena_x_min_override:
		global_position.x = arena_x_min_override
	_update_ground_shadow(soft_shadow, floor_ray, 1.5)


func _enter_state(new_state: int) -> void:
	_ai_state = new_state
	_state_timer = 0.0


func _teleport_behind_player(player: Node2D) -> void:
	if player == null:
		return
	var p_facing := 1
	if player.has_method("get_facing"):
		p_facing = int(player.call("get_facing"))
	var target_x := player.global_position.x - float(p_facing) * 42.0
	if arena_x_min_override >= 0.0:
		target_x = maxf(arena_x_min_override + 16.0, target_x)
	if arena_x_max_override < 100000.0:
		target_x = minf(arena_x_max_override - 16.0, target_x)
	global_position.x = target_x
	_face_player(player)


func _spawn_ash_rain(player: Node2D) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var center_x := player.global_position.x if player != null else global_position.x
	var floor_y := global_position.y
	var dmg := int(_stats.get("ash_rain_damage", 18))
	for offset_x in [-48.0, 0.0, 48.0]:
		var meteor := _EmberTrailScene.instantiate()
		meteor.global_position = Vector2(center_x + offset_x, floor_y)
		parent.add_child(meteor)
		if meteor.has_method("configure_meteor"):
			meteor.call("configure_meteor", dmg, 0.55, 22.0)


func _on_hit_received(hit_info: Dictionary, _final_dmg: int, _ctx: Dictionary) -> void:
	if not is_active:
		is_active = true
		activated.emit()
	var poise_dmg := int(hit_info.get("poise_damage", 0))
	if poise_dmg > 0:
		_poise_counter += poise_dmg
		_poise_decay_timer = 3.5
		if _poise_counter >= int(_stats.get("poise_threshold", 2)):
			_poise_counter = 0
			_poise_decay_timer = 0.0
			_apply_knockback(hit_info.get("source_pos", global_position), 14.0, 0.0, 0.12)
			_enter_state(AIState.POISE_STUN)


func _check_area_hit(area_node: Area2D, base_dmg: int, kb_speed: float) -> void:
	if _hit_player_this_pattern or area_node == null:
		return
	for area in area_node.get_overlapping_areas():
		var p := area.get_parent() as Node2D
		if p != null and p.is_in_group("player"):
			if _deal_damage_to_player(p, base_dmg, kb_speed):
				_hit_player_this_pattern = true
				return
	for body in area_node.get_overlapping_bodies():
		if body is Node2D and body.is_in_group("player"):
			if _deal_damage_to_player(body as Node2D, base_dmg, kb_speed):
				_hit_player_this_pattern = true
				return


func _face_player(player: Node2D) -> void:
	if player == null:
		return
	var dx := player.global_position.x - global_position.x
	if absf(dx) > 4.0:
		facing = 1 if dx > 0.0 else -1
		_update_facing_nodes()


func _update_facing_nodes() -> void:
	if sprite != null:
		sprite.flip_h = facing < 0
	if cleave_area != null:
		cleave_area.position.x = float(facing) * 30.0


func _play_anim(anim_name: String) -> void:
	if sprite == null:
		return
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)
