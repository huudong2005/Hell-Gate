extends EnemyBase

## Cai Ngục Vô Diện (Faceless Warden) — Biome 1 Elite (260 HP).
## Poise resistance, Pattern A Cleave, Pattern B Charge, and Frenzy (<40% HP or Torch 0%)
## adding Pattern C WardenShockwave on Cleave impact.

const _WardenShockwaveScene := preload("res://scenes/enemies/WardenShockwave.tscn")
const SHEET_PATH := "res://art/enemy_faceless_warden.png"
const SHEET_JSON_PATH := "res://art/enemy_faceless_warden.json"

signal activated()
signal frenzy_changed(is_frenzy: bool)

enum AIState {
	IDLE,
	STALK,
	CLEAVE_WINDUP,
	CLEAVE_ACTIVE,
	CLEAVE_RECOVERY,
	CHARGE_WINDUP,
	CHARGE_ACTIVE,
	CHARGE_RECOVERY,
	FRENZY_ROAR,
	POISE_STUN,
}

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var soft_shadow: Sprite2D = $SoftShadow
@onready var floor_ray: RayCast2D = $FloorRayCast
@onready var cleave_area: Area2D = $CleaveHitbox
@onready var charge_area: Area2D = $ChargeHitbox
@onready var aura_light: PointLight2D = $AuraLight
@onready var frenzy_particles: CPUParticles2D = $FrenzyParticles

@export var arena_x_min_override: float = -1.0

var is_active: bool = false
var is_frenzy: bool = false

var _ai_state: int = AIState.IDLE
var _state_timer: float = 0.0
var _attack_cooldown: float = 0.5
var _charge_cooldown: float = 1.5
var _poise_counter: int = 0
var _poise_decay_timer: float = 0.0
var _hit_player_this_pattern: bool = false
var _charge_hit_wall: bool = false
var _frenzy_roar_done: bool = false


func _on_enemy_ready() -> void:
	enemy_id = "faceless_warden"
	_load_enemy_stats()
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
		{"name": "cleave", "row": 2, "cols": 6, "fps": 0.0, "loop": false},
		{"name": "charge", "row": 3, "cols": 4, "fps": 0.0, "loop": false},
		{"name": "hurt", "row": 4, "col_start": 0, "cols": 2, "fps": 6.0, "loop": false},
		{"name": "frenzy_roar", "row": 4, "col_start": 2, "cols": 2, "fps": 6.0, "loop": true},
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

	# Check Frenzy condition: HP < 40% OR Torch == 0% (force_frenzy)
	var hp_frenzy := float(hp) < float(max_hp) * float(_stats.get("frenzy_hp_threshold", 0.40))
	var want_frenzy := hp_frenzy or bool(ctx.get("force_frenzy", false))
	if want_frenzy and not is_frenzy and is_active:
		_trigger_frenzy()

	if _poise_decay_timer > 0.0:
		_poise_decay_timer = maxf(0.0, _poise_decay_timer - delta)
		if _poise_decay_timer <= 0.0:
			_poise_counter = 0

	_state_timer += delta
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_charge_cooldown = maxf(0.0, _charge_cooldown - delta)

	match _ai_state:
		AIState.IDLE:
			velocity.x = 0.0
			_play_anim("idle")
			var detect_r := float(_stats.get("detect_range", 464.0))
			var arena_x_min := _get_arena_x_min()
			if player != null and player.global_position.x >= arena_x_min and global_position.distance_to(player.global_position) <= detect_r and absf(player.global_position.y - global_position.y) <= 140.0:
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
				var cleave_range := float(_stats.get("cleave_range", 58.0))
				var charge_min := float(_stats.get("charge_min_range", 90.0))
				var charge_max := float(_stats.get("charge_max_range", 160.0))

				if _attack_cooldown <= 0.0 and dx <= cleave_range and dy <= 44.0:
					_enter_state(AIState.CLEAVE_WINDUP)
				elif _attack_cooldown <= 0.0 and _charge_cooldown <= 0.0 and dx >= charge_min and dx <= charge_max and dy <= 40.0:
					_enter_state(AIState.CHARGE_WINDUP)
				else:
					var base_spd := float(_stats.get("frenzy_speed", 76.0)) if is_frenzy else float(_stats.get("move_speed", 52.0))
					if not is_frenzy and bool(ctx.get("is_lit_weakened", false)):
						base_spd *= float(ctx.get("speed_mult", 0.85))
					if dx > 28.0:
						velocity.x = float(facing) * base_spd
						_play_anim("move")
					else:
						velocity.x = 0.0
						_play_anim("idle")

		AIState.CLEAVE_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			var w_dur := float(_stats.get("cleave_windup_frenzy", 0.44)) if is_frenzy else float(_stats.get("cleave_windup", 0.55))
			sprite.animation = "cleave"
			sprite.pause()
			sprite.frame = 0 if _state_timer < w_dur * 0.5 else 1
			if int(_state_timer * 18.0) % 2 == 0:
				sprite.modulate = Color(1.4, 0.65, 0.45, 1.0)
			if _state_timer >= w_dur:
				_hit_player_this_pattern = false
				if is_frenzy:
					_spawn_frenzy_shockwaves(ctx)
				_enter_state(AIState.CLEAVE_ACTIVE)

		AIState.CLEAVE_ACTIVE:
			velocity.x = float(facing) * 45.0
			sprite.animation = "cleave"
			sprite.pause()
			sprite.frame = 2
			_check_area_hit(cleave_area, int(_stats.get("cleave_damage", 24)), 180.0)
			if _state_timer >= float(_stats.get("cleave_active", 0.15)):
				_enter_state(AIState.CLEAVE_RECOVERY)

		AIState.CLEAVE_RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			sprite.animation = "cleave"
			sprite.pause()
			var rec_dur := float(_stats.get("cleave_recovery", 0.55))
			if _state_timer < rec_dur * 0.45:
				sprite.frame = 3
			elif _state_timer < rec_dur * 0.75:
				sprite.frame = 4
			else:
				sprite.frame = 5
			if _state_timer >= rec_dur:
				_attack_cooldown = float(_stats.get("frenzy_attack_cooldown", 0.40)) if is_frenzy else 0.75
				_enter_state(AIState.STALK)

		AIState.CHARGE_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if player != null and _state_timer < 0.18:
				_face_player(player)
			sprite.animation = "charge"
			sprite.pause()
			sprite.frame = 0
			if int(_state_timer * 18.0) % 2 == 0:
				sprite.modulate = Color(1.35, 0.6, 0.4, 1.0)
			var cw_dur := float(_stats.get("charge_windup_frenzy", 0.40)) if is_frenzy else float(_stats.get("charge_windup", 0.50))
			if _state_timer >= cw_dur:
				_hit_player_this_pattern = false
				_charge_hit_wall = false
				_enter_state(AIState.CHARGE_ACTIVE)

		AIState.CHARGE_ACTIVE:
			var c_spd := float(_stats.get("charge_speed", 220.0))
			if is_frenzy:
				c_spd *= 1.12
			velocity.x = float(facing) * c_spd
			sprite.animation = "charge"
			sprite.pause()
			sprite.frame = 1 if int(_state_timer * 16.0) % 2 == 0 else 2
			_check_area_hit(charge_area, int(_stats.get("charge_damage", 20)), 160.0)
			if is_on_wall() or (global_position.x <= _get_arena_x_min() and facing < 0):
				_charge_hit_wall = true
				_enter_state(AIState.CHARGE_RECOVERY)
			elif _state_timer >= float(_stats.get("charge_active", 0.45)):
				_enter_state(AIState.CHARGE_RECOVERY)

		AIState.CHARGE_RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
			sprite.animation = "charge"
			sprite.pause()
			sprite.frame = 3
			var c_rec := float(_stats.get("charge_wall_stun", 0.70)) if _charge_hit_wall else float(_stats.get("charge_recovery", 0.50))
			if _state_timer >= c_rec:
				_charge_cooldown = float(_stats.get("charge_cooldown", 3.5))
				_attack_cooldown = float(_stats.get("frenzy_attack_cooldown", 0.40)) if is_frenzy else 0.70
				_enter_state(AIState.STALK)

		AIState.FRENZY_ROAR:
			velocity.x = 0.0
			_play_anim("frenzy_roar")
			if _state_timer >= 0.45:
				_enter_state(AIState.STALK)

		AIState.POISE_STUN:
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
			_play_anim("hurt")
			if _state_timer >= float(_stats.get("poise_stun_duration", 0.30)):
				_enter_state(AIState.STALK)

	var arena_min_x := _get_arena_x_min()
	if is_active and global_position.x <= arena_min_x + 2.0 and velocity.x < 0.0:
		velocity.x = 0.0

	move_and_slide()
	if is_active and global_position.x < arena_min_x:
		global_position.x = arena_min_x
	_update_ground_shadow(soft_shadow, floor_ray, 1.5)


func _get_arena_x_min() -> float:
	if arena_x_min_override >= 0.0:
		return arena_x_min_override
	return float(_stats.get("arena_x_min", 1904.0))


func _enter_state(new_state: int) -> void:
	_ai_state = new_state
	_state_timer = 0.0


func _trigger_frenzy() -> void:
	is_frenzy = true
	frenzy_changed.emit(true)
	if frenzy_particles != null:
		frenzy_particles.emitting = true
	if aura_light != null:
		aura_light.color = Color(1.0, 0.541, 0.165, 1.0)
		aura_light.energy = 0.75
		aura_light.texture_scale = 1.25
	if not _frenzy_roar_done:
		_frenzy_roar_done = true
		_enter_state(AIState.FRENZY_ROAR)


func _on_hit_received(hit_info: Dictionary, _final_dmg: int, _ctx: Dictionary) -> void:
	if not is_active:
		is_active = true
		activated.emit()

	# Poise system: regular hits do NOT interrupt Warden; only 2 heavy Cleaver / finisher hits stun!
	var poise_dmg := int(hit_info.get("poise_damage", 0))
	if poise_dmg > 0:
		_poise_counter += poise_dmg
		_poise_decay_timer = 3.5
		var thresh := int(_stats.get("poise_threshold", 2))
		if _poise_counter >= thresh:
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


func _spawn_frenzy_shockwaves(ctx: Dictionary) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var base_dmg := int(_stats.get("shockwave_damage", 18))
	var dmg := maxi(1, roundi(float(base_dmg) * float(ctx.get("damage_mult", 1.0))))
	var spd := float(_stats.get("shockwave_speed", 160.0))
	var rng := float(_stats.get("shockwave_range", 180.0))

	for dir_x in [-1, 1]:
		var wave := _WardenShockwaveScene.instantiate()
		wave.global_position = global_position + Vector2(float(dir_x) * 14.0, 0.0)
		parent.add_child(wave)
		if wave.has_method("configure"):
			wave.call("configure", dir_x, dmg, spd, rng)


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
		cleave_area.position.x = float(facing) * 28.0
	if charge_area != null:
		charge_area.position.x = float(facing) * 12.0


func _play_anim(anim_name: String) -> void:
	if sprite == null:
		return
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)
