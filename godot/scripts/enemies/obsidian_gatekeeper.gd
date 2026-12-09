extends EnemyBase

## Kẻ Gác Cổng Hắc Diện (Obsidian Gatekeeper) — Biome 3 Elite (480 HP, Poise 3).
## Frenzy when HP < 45% or Torch == 0%.
## Patterns: TRIPLE_CLEAVE (24/24/30), LEAP_SLAM (28 + 2 flame pillars), DRAIN_SWEEP (Frenzy, -10% torch).

const _PillarScene := preload("res://scenes/enemies/InfernalPillar.tscn")
const SHEET_JSON_PATH := "res://art/obsidian_gatekeeper_sheet.json"

signal activated()
signal frenzy_changed(is_frenzy: bool)

enum AIState {
	IDLE,
	STALK,
	CLEAVE_WINDUP,
	CLEAVE_1,
	CLEAVE_GAP_1,
	CLEAVE_2,
	CLEAVE_GAP_2,
	CLEAVE_3,
	CLEAVE_RECOVERY,
	LEAP_WINDUP,
	LEAP_AIR,
	LEAP_RECOVERY,
	DRAIN_WINDUP,
	DRAIN_ACTIVE,
	DRAIN_RECOVERY,
	FRENZY_ROAR,
	POISE_STUN,
}

@export var arena_x_min_override: float = -1.0
@export var arena_x_max_override: float = INF

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var soft_shadow: Sprite2D = $SoftShadow
@onready var floor_ray: RayCast2D = $FloorRayCast
@onready var cleave_area: Area2D = $CleaveHitbox
@onready var drain_area: Area2D = $DrainHitbox
@onready var aura_light: PointLight2D = $AuraLight
@onready var frenzy_particles: CPUParticles2D = $FrenzyParticles

var is_active: bool = false
var is_frenzy: bool = false

var _ai_state: int = AIState.IDLE
var _state_timer: float = 0.0
var _attack_cooldown: float = 0.45
var _leap_cooldown: float = 1.5
var _drain_cooldown: float = 2.0
var _poise_counter: int = 0
var _poise_decay_timer: float = 0.0
var _hit_player_this_stage: bool = false
var _leap_target_x: float = 0.0
var _leap_start_x: float = 0.0
var _frenzy_roar_done: bool = false


func _on_enemy_ready() -> void:
	enemy_id = "obsidian_gatekeeper"
	_load_enemy_stats()
	is_elite = true
	add_to_group("elite")
	_load_frames_from_json(sprite, SHEET_JSON_PATH)
	if sprite != null:
		sprite.play("idle")
	_update_facing_nodes()
	if frenzy_particles != null:
		frenzy_particles.emitting = false


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if _tick_hit_stop_and_flash(delta, sprite):
		return

	if _ai_state != AIState.LEAP_AIR:
		if not is_on_floor():
			velocity.y = minf(360.0, velocity.y + _gravity * delta)
		else:
			velocity.y = 0.0

	var ctx := _get_torch_context()
	var player := _get_player()

	var hp_frenzy := float(hp) < float(max_hp) * float(_stats.get("frenzy_hp_threshold", 0.45))
	var want_frenzy := hp_frenzy or bool(ctx.get("force_frenzy", false))
	if want_frenzy and not is_frenzy and is_active:
		_trigger_frenzy()

	if _hit_flash_timer <= 0.0 and sprite != null:
		sprite.modulate = Color(1.18, 0.80, 0.80, 1.0) if is_frenzy else Color.WHITE

	if _poise_decay_timer > 0.0:
		_poise_decay_timer = maxf(0.0, _poise_decay_timer - delta)
		if _poise_decay_timer <= 0.0:
			_poise_counter = 0

	_state_timer += delta
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_leap_cooldown = maxf(0.0, _leap_cooldown - delta)
	_drain_cooldown = maxf(0.0, _drain_cooldown - delta)

	match _ai_state:
		AIState.IDLE:
			velocity.x = 0.0
			_play_anim("idle")
			var detect_r := float(_stats.get("detect_range", 480.0))
			var x_ok := (player != null and player.global_position.x >= arena_x_min_override) if arena_x_min_override >= 0.0 else true
			if player != null and x_ok and global_position.distance_to(player.global_position) <= detect_r and absf(player.global_position.y - global_position.y) <= 150.0:
				is_active = true
				activated.emit()
				_face_player(player)
				if want_frenzy and not _frenzy_roar_done:
					_trigger_frenzy()
				else:
					_enter_state(AIState.STALK)

		AIState.STALK:
			if player == null:
				velocity.x = 0.0
				_play_anim("idle")
			else:
				_face_player(player)
				var dx := absf(player.global_position.x - global_position.x)
				var dy := absf(player.global_position.y - global_position.y)
				if is_frenzy and _attack_cooldown <= 0.0 and _drain_cooldown <= 0.0 and dx <= 115.0 and dy <= 48.0:
					_enter_state(AIState.DRAIN_WINDUP)
				elif _attack_cooldown <= 0.0 and dx <= float(_stats.get("attack_range", 64.0)) and dy <= 48.0:
					_enter_state(AIState.CLEAVE_WINDUP)
				elif _attack_cooldown <= 0.0 and _leap_cooldown <= 0.0 and dx >= float(_stats.get("leap_min_range", 80.0)) and dx <= float(_stats.get("leap_max_range", 150.0)) and dy <= 64.0:
					_leap_target_x = player.global_position.x
					_enter_state(AIState.LEAP_WINDUP)
				else:
					var spd := float(_stats.get("frenzy_speed", 88.0)) if is_frenzy else float(_stats.get("move_speed", 62.0))
					if dx > 28.0:
						velocity.x = float(facing) * spd
						_play_anim("move")
					else:
						velocity.x = 0.0
						_play_anim("idle")

		AIState.CLEAVE_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			_set_anim_frame("triple_cleave", 0)
			if int(_state_timer * 18.0) % 2 == 0 and sprite != null:
				sprite.modulate = Color(1.4, 0.55, 0.35, 1.0)
			if _state_timer >= 0.45:
				_hit_player_this_stage = false
				_enter_state(AIState.CLEAVE_1)

		AIState.CLEAVE_1:
			velocity.x = float(facing) * 45.0
			_set_anim_frame("triple_cleave", 1)
			_check_area_hit(cleave_area, 24, 145.0)
			if _state_timer >= 0.12:
				_enter_state(AIState.CLEAVE_GAP_1)

		AIState.CLEAVE_GAP_1:
			velocity.x = move_toward(velocity.x, 0.0, 560.0 * delta)
			if player != null:
				_face_player(player)
			_set_anim_frame("triple_cleave", 2)
			if _state_timer >= 0.22:
				_hit_player_this_stage = false
				_enter_state(AIState.CLEAVE_2)

		AIState.CLEAVE_2:
			velocity.x = float(facing) * 55.0
			_set_anim_frame("triple_cleave", 3)
			_check_area_hit(cleave_area, 24, 150.0)
			if _state_timer >= 0.12:
				_enter_state(AIState.CLEAVE_GAP_2)

		AIState.CLEAVE_GAP_2:
			velocity.x = move_toward(velocity.x, 0.0, 560.0 * delta)
			if player != null:
				_face_player(player)
			_set_anim_frame("triple_cleave", 4)
			if _state_timer >= 0.22:
				_hit_player_this_stage = false
				_enter_state(AIState.CLEAVE_3)

		AIState.CLEAVE_3:
			velocity.x = float(facing) * 75.0
			_set_anim_frame("triple_cleave", 5)
			_check_area_hit(cleave_area, 30, 195.0)
			if _state_timer >= 0.14:
				_enter_state(AIState.CLEAVE_RECOVERY)

		AIState.CLEAVE_RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _state_timer >= 0.65:
				_attack_cooldown = 0.45 if is_frenzy else 0.65
				_enter_state(AIState.STALK)

		AIState.LEAP_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			if player != null and _state_timer < 0.25:
				_leap_target_x = player.global_position.x
				_face_player(player)
			_set_anim_frame("leap_slam", 0 if _state_timer < 0.27 else 1)
			if _state_timer >= 0.55:
				_leap_start_x = global_position.x
				_hit_player_this_stage = false
				_enter_state(AIState.LEAP_AIR)

		AIState.LEAP_AIR:
			var t := clampf(_state_timer / 0.35, 0.0, 1.0)
			var clamped_tx := _clamp_arena_x(_leap_target_x)
			velocity.x = (clamped_tx - _leap_start_x) / 0.35
			velocity.y = lerpf(-220.0, 220.0, t)
			_set_anim_frame("leap_slam", 2 if t < 0.5 else 3)
			if _state_timer >= 0.35:
				velocity.y = 0.0
				_trigger_leap_slam_impact()
				_enter_state(AIState.LEAP_RECOVERY)

		AIState.LEAP_RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 560.0 * delta)
			_set_anim_frame("leap_slam", 4 if _state_timer < 0.32 else 5)
			if _state_timer >= 0.65:
				_leap_cooldown = float(_stats.get("leap_cooldown", 4.5))
				_attack_cooldown = 0.55
				_enter_state(AIState.STALK)

		AIState.DRAIN_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			_set_anim_frame("drain_sweep", 0 if _state_timer < 0.28 else 1)
			if int(_state_timer * 20.0) % 2 == 0 and sprite != null:
				sprite.modulate = Color(1.4, 0.35, 0.9, 1.0)
			if _state_timer >= 0.55:
				_hit_player_this_stage = false
				_enter_state(AIState.DRAIN_ACTIVE)

		AIState.DRAIN_ACTIVE:
			velocity.x = float(facing) * 35.0
			_set_anim_frame("drain_sweep", 2)
			_check_drain_sweep_hit()
			if _state_timer >= 0.16:
				_enter_state(AIState.DRAIN_RECOVERY)

		AIState.DRAIN_RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 560.0 * delta)
			_set_anim_frame("drain_sweep", 3)
			if _state_timer >= 0.50:
				_drain_cooldown = float(_stats.get("drain_sweep_cooldown", 5.5))
				_attack_cooldown = 0.50
				_enter_state(AIState.STALK)

		AIState.FRENZY_ROAR:
			velocity.x = 0.0
			_play_anim("frenzy_roar")
			if _state_timer >= 0.45:
				_enter_state(AIState.STALK)

		AIState.POISE_STUN:
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
			_play_anim("hurt")
			if _state_timer >= 0.35:
				_enter_state(AIState.STALK)

	if is_active and arena_x_min_override >= 0.0 and global_position.x <= arena_x_min_override + 2.0 and velocity.x < 0.0:
		velocity.x = 0.0
	if is_active and arena_x_max_override < 100000.0 and global_position.x >= arena_x_max_override - 2.0 and velocity.x > 0.0:
		velocity.x = 0.0
	move_and_slide()
	if is_active:
		global_position.x = _clamp_arena_x(global_position.x)
	_update_ground_shadow(soft_shadow, floor_ray, 1.5)


func _clamp_arena_x(x_val: float) -> float:
	var out := x_val
	if arena_x_min_override >= 0.0:
		out = maxf(arena_x_min_override + 8.0, out)
	if arena_x_max_override < 100000.0:
		out = minf(arena_x_max_override - 8.0, out)
	return out


func _trigger_leap_slam_impact() -> void:
	var player := _get_player()
	var dmg := int(_stats.get("leap_slam_damage", 28))
	if player != null and absf(player.global_position.x - global_position.x) <= 44.0 and absf(player.global_position.y - global_position.y) <= 40.0:
		_deal_damage_to_player(player, dmg, 190.0)
	_spawn_sparks("fire", 0.0)

	var parent := get_parent()
	if parent == null:
		return
	var pillar_dmg := int(_stats.get("leap_pillar_damage", 16))
	for off_x in [-36.0, 36.0]:
		var p := _PillarScene.instantiate()
		p.global_position = Vector2(_clamp_arena_x(global_position.x + off_x), global_position.y)
		parent.add_child(p)
		if p.has_method("configure"):
			p.call("configure", pillar_dmg, 0.05, 0.80, Vector2(24.0, 36.0), 0.35)


func _check_drain_sweep_hit() -> void:
	if _hit_player_this_stage or drain_area == null:
		return
	var dmg := int(_stats.get("drain_sweep_damage", 24))
	var drain := float(_stats.get("drain_sweep_torch_drain", 10.0))
	for area in drain_area.get_overlapping_areas():
		var p := area.get_parent() as Node2D
		if p != null and p.is_in_group("player"):
			if _deal_damage_to_player(p, dmg, 175.0):
				_hit_player_this_stage = true
				if RunManager.has_method("drain_torch_direct"):
					RunManager.call("drain_torch_direct", drain)
				return
	for body in drain_area.get_overlapping_bodies():
		if body is Node2D and body.is_in_group("player"):
			if _deal_damage_to_player(body as Node2D, dmg, 175.0):
				_hit_player_this_stage = true
				if RunManager.has_method("drain_torch_direct"):
					RunManager.call("drain_torch_direct", drain)
				return


func _trigger_frenzy() -> void:
	is_frenzy = true
	frenzy_changed.emit(true)
	if frenzy_particles != null:
		frenzy_particles.emitting = true
	if aura_light != null:
		aura_light.color = Color(1.0, 0.35, 0.20, 1.0)
		aura_light.energy = 0.95
	if not _frenzy_roar_done:
		_frenzy_roar_done = true
		_enter_state(AIState.FRENZY_ROAR)


func _enter_state(new_state: int) -> void:
	_ai_state = new_state
	_state_timer = 0.0


func _on_hit_received(hit_info: Dictionary, _final_dmg: int, _ctx: Dictionary) -> void:
	if not is_active:
		is_active = true
		activated.emit()
	var poise_dmg := int(hit_info.get("poise_damage", 0))
	if poise_dmg > 0:
		_poise_counter += poise_dmg
		_poise_decay_timer = 3.5
		if _poise_counter >= int(_stats.get("poise_threshold", 3)):
			_poise_counter = 0
			_poise_decay_timer = 0.0
			_apply_knockback(hit_info.get("source_pos", global_position), 14.0, 0.0, 0.12)
			_enter_state(AIState.POISE_STUN)


func _check_area_hit(area_node: Area2D, base_dmg: int, kb_speed: float) -> void:
	if _hit_player_this_stage or area_node == null:
		return
	for area in area_node.get_overlapping_areas():
		var p := area.get_parent() as Node2D
		if p != null and p.is_in_group("player"):
			if _deal_damage_to_player(p, base_dmg, kb_speed):
				_hit_player_this_stage = true
				return
	for body in area_node.get_overlapping_bodies():
		if body is Node2D and body.is_in_group("player"):
			if _deal_damage_to_player(body as Node2D, base_dmg, kb_speed):
				_hit_player_this_stage = true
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
		cleave_area.position.x = float(facing) * 32.0


func _set_anim_frame(anim_name: String, frame_idx: int) -> void:
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim_name):
		return
	sprite.animation = anim_name
	sprite.pause()
	sprite.frame = clampi(frame_idx, 0, maxi(0, sprite.sprite_frames.get_frame_count(anim_name) - 1))


func _play_anim(anim_name: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation(anim_name) and (sprite.animation != anim_name or not sprite.is_playing()):
		sprite.play(anim_name)
