extends EnemyBase

## Boss Biome 1: Đại Cai Ngục Malakor (650 HP, 3 phases).
## Uses BossPhaseMachine (Seam 6) for patterns:
## CHAIN_SWEEP, GROUND_SLAM, FIERY_DASH, DOUBLE_WAVE.
## Extinguishes the 2 boss arena Braziers on phase transitions.

const _BossMachine := preload("res://scripts/enemies/boss_phase_machine.gd")
const _WardenShockwaveScene := preload("res://scenes/enemies/WardenShockwave.tscn")
const _EmberTrailScene := preload("res://scenes/enemies/EmberTrail.tscn")
const _PixelfxBurstScene := preload("res://scenes/combat/PixelfxBurst.tscn")
const BOSS_SHEET_PATH := "res://art/boss_malakor_sheet.png"
const BOSS_SHEET_JSON_PATH := "res://art/boss_malakor_sheet.json"
const FX_HEAVY_CLEAVE_JSON := "res://fx/heavy-cleave.json"
const FX_GROUND_SLAM_JSON := "res://fx/ground-slam.json"
const FX_FIRE_RING_JSON := "res://fx/fire-ring.json"

signal activated()
signal boss_hp_changed(current_hp: int, max_hp: int, phase: int)
signal boss_phase_changed(new_phase: int, max_phases: int)
signal boss_defeated(enemy_id: String)

@export var arena_x_min: float = -INF
@export var arena_x_max: float = INF

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var soft_shadow: Sprite2D = $SoftShadow
@onready var floor_ray: RayCast2D = $FloorRayCast
@onready var sweep_area: Area2D = $SweepHitbox
@onready var slam_area: Area2D = $SlamHitbox
@onready var dash_area: Area2D = $DashHitbox
@onready var aura_light: PointLight2D = $AuraLight
@onready var frenzy_particles: CPUParticles2D = $FrenzyParticles

var _machine_state: _BossMachine.StateSnapshot = _BossMachine.StateSnapshot.new()
var _hit_player_this_stage: bool = false
var _trail_spawn_accum: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _current_phase: int = 1


func _on_enemy_ready() -> void:
	_rng.randomize()
	enemy_id = "malakor"
	_load_enemy_stats()
	is_elite = true
	add_to_group("elite")
	add_to_group("bosses")
	_setup_animations()
	_update_facing_nodes()
	if frenzy_particles != null:
		frenzy_particles.emitting = false


func _setup_animations() -> void:
	if sprite == null:
		return
	if _load_frames_from_json(sprite, BOSS_SHEET_JSON_PATH):
		sprite.scale = Vector2.ONE
		sprite.play("idle")
		return
	var frames := _build_sheet_frames(BOSS_SHEET_PATH, Vector2i(96, 96), [
		{"name": "idle", "row": 0, "cols": 4, "fps": 6.0, "loop": true},
		{"name": "walk", "row": 1, "cols": 4, "fps": 8.0, "loop": true},
		{"name": "windup", "row": 2, "cols": 4, "fps": 0.0, "loop": false},
		{"name": "cleave", "row": 3, "cols": 5, "fps": 12.0, "loop": false},
		{"name": "slam", "row": 4, "cols": 5, "fps": 12.0, "loop": false},
		{"name": "chain", "row": 5, "cols": 5, "fps": 12.0, "loop": false},
		{"name": "phase", "row": 6, "cols": 4, "fps": 8.0, "loop": false},
		{"name": "hurt", "row": 7, "cols": 2, "fps": 6.0, "loop": false},
		{"name": "death", "row": 8, "cols": 6, "fps": 10.0, "loop": false},
	])
	if frames != null:
		sprite.sprite_frames = frames
		sprite.centered = true
		sprite.offset = Vector2(0, -46)
		sprite.scale = Vector2.ONE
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
	var p_dx := 0.0
	var p_dy := 0.0
	var in_arena := false
	if player != null:
		p_dx = player.global_position.x - global_position.x
		p_dy = player.global_position.y - global_position.y
		var min_ok := (player.global_position.x >= arena_x_min) if arena_x_min > -100000.0 else true
		var max_ok := (player.global_position.x <= arena_x_max) if arena_x_max < 100000.0 else true
		in_arena = min_ok and max_ok and absf(p_dx) <= 520.0 and absf(p_dy) <= 160.0

	var hit_wall := is_on_wall() or (arena_x_min > -100000.0 and global_position.x <= arena_x_min + 12.0 and facing < 0) or (arena_x_max < 100000.0 and global_position.x >= arena_x_max - 12.0 and facing > 0)
	var torch_tier := int(ctx.get("tier", 2))
	var input := _BossMachine.InputSnapshot.create(hp, max_hp, torch_tier, p_dx, p_dy, in_arena, hit_wall, _rng.randf())
	var res := _BossMachine.step(input, _machine_state, delta)
	_machine_state = res.next_snapshot

	facing = res.next_facing
	_update_facing_nodes()
	velocity.x = res.next_velocity_x

	if arena_x_min > -100000.0 and global_position.x <= arena_x_min + 6.0 and velocity.x < 0.0:
		velocity.x = 0.0
	if arena_x_max < 100000.0 and global_position.x >= arena_x_max - 6.0 and velocity.x > 0.0:
		velocity.x = 0.0

	_handle_machine_events(res, delta)
	_process_active_hitbox(res, ctx)
	_update_visual_state(res)

	move_and_slide()
	if arena_x_min > -100000.0 and global_position.x < arena_x_min:
		global_position.x = arena_x_min
	if arena_x_max < 100000.0 and global_position.x > arena_x_max:
		global_position.x = arena_x_max

	_update_ground_shadow(soft_shadow, floor_ray, 1.8)


func _handle_machine_events(res: _BossMachine.StepResult, delta: float) -> void:
	for ev in res.events:
		match ev:
			"boss_activated":
				activated.emit()
				boss_hp_changed.emit(hp, max_hp, res.next_phase)
				_play_boss_music()
				_play_boss_sfx("boss_roar")
			"phase_changed":
				_current_phase = res.next_phase
				boss_phase_changed.emit(_current_phase, 3)
				boss_hp_changed.emit(hp, max_hp, _current_phase)
				_spawn_pixelfx_burst(FX_FIRE_RING_JSON, 1, 1.0)
				_play_boss_sfx("boss_roar")
				if frenzy_particles != null:
					frenzy_particles.emitting = (_current_phase >= 2)
				if aura_light != null:
					aura_light.energy = 0.75 if _current_phase == 2 else 1.05
					aura_light.color = Color(1.0, 0.35, 0.15, 1.0)
			"extinguish_arena_braziers":
				_extinguish_arena_braziers()
			"phase_roar_pushback":
				_push_player_from_roar()
			"telegraph_started":
				_hit_player_this_stage = false
				_trail_spawn_accum = 0.0
			"attack_active":
				_hit_player_this_stage = false
				_trail_spawn_accum = 0.0
				_play_boss_sfx("boss_attack")
				if res.active_pattern == _BossMachine.Pattern.CHAIN_SWEEP or (res.active_pattern == _BossMachine.Pattern.DOUBLE_WAVE and _machine_state.double_wave_stage == 0):
					_spawn_pixelfx_burst(FX_HEAVY_CLEAVE_JSON, facing, 0.85)
			"spawn_shockwaves":
				_spawn_pixelfx_burst(FX_GROUND_SLAM_JSON, facing, 0.85)
				_spawn_boss_shockwaves(res.next_phase)
				_play_boss_sfx("boss_slam")
			"spawn_ember_trail":
				_trail_spawn_accum += delta
				if _trail_spawn_accum >= 0.15:
					_trail_spawn_accum = 0.0
					_spawn_ember_trail()


func _process_active_hitbox(res: _BossMachine.StepResult, ctx: Dictionary) -> void:
	if _hit_player_this_stage or res.active_hitbox_id.is_empty():
		return
	var area_node: Area2D = null
	var base_dmg := 22
	var kb_speed := 175.0
	match res.active_hitbox_id:
		"chain_sweep":
			area_node = sweep_area
			base_dmg = int(_stats.get("chain_sweep_damage", 22))
			kb_speed = 165.0
		"ground_slam":
			area_node = slam_area
			base_dmg = int(_stats.get("ground_slam_damage", 26))
			kb_speed = 195.0
		"fiery_dash":
			area_node = dash_area
			base_dmg = int(_stats.get("fiery_dash_damage", 22))
			kb_speed = 180.0
	if area_node == null:
		return

	var dmg_mult := 1.20 if int(ctx.get("tier", 2)) == 0 else 1.0
	var final_dmg := maxi(1, roundi(float(base_dmg) * dmg_mult))

	for area in area_node.get_overlapping_areas():
		var p := area.get_parent() as Node2D
		if p != null and p.is_in_group("player") and p.has_method("receive_hit"):
			if bool(p.call("receive_hit", final_dmg, global_position, kb_speed)):
				_hit_player_this_stage = true
				return
	for body in area_node.get_overlapping_bodies():
		if body is Node2D and body.is_in_group("player") and body.has_method("receive_hit"):
			if bool(body.call("receive_hit", final_dmg, global_position, kb_speed)):
				_hit_player_this_stage = true
				return


func _extinguish_arena_braziers() -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("braziers"):
		if node == null:
			continue
		var in_boss_group := node.is_in_group("boss_arena_braziers")
		var in_arena_bounds := false
		if node is Node2D and arena_x_min > -100000.0 and arena_x_max < 100000.0:
			var bx := (node as Node2D).global_position.x
			in_arena_bounds = (bx >= arena_x_min - 32.0 and bx <= arena_x_max + 32.0)
		if (in_boss_group or in_arena_bounds) and node.has_method("extinguish"):
			node.call("extinguish")


func _push_player_from_roar() -> void:
	var player := _get_player()
	if player == null:
		return
	if global_position.distance_to(player.global_position) <= 120.0 and player.has_method("receive_hit"):
		player.call("receive_hit", 10, global_position, 190.0)


func _spawn_boss_shockwaves(phase: int) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var dmg := 18 if phase >= 3 else 16
	var spd := 200.0 if phase >= 3 else 170.0
	for dir_x in [-1, 1]:
		var wave := _WardenShockwaveScene.instantiate()
		wave.global_position = global_position + Vector2(float(dir_x) * 16.0, 0.0)
		parent.add_child(wave)
		if wave.has_method("configure"):
			wave.call("configure", dir_x, dmg, spd, 220.0)


func _spawn_pixelfx_burst(json_path: String, fx_facing: int, fx_scale: float = 1.0) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := _PixelfxBurstScene.instantiate()
	fx.global_position = global_position
	parent.add_child(fx)
	if fx.has_method("play_fx"):
		fx.call("play_fx", json_path, fx_facing, fx_scale)


func _spawn_ember_trail() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var trail := _EmberTrailScene.instantiate()
	trail.global_position = global_position
	parent.add_child(trail)
	if trail.has_method("configure_trail"):
		trail.call("configure_trail", 8, 2.0)


func take_hit(hit_info: Dictionary) -> Dictionary:
	if is_dead:
		return {"hit": false, "damage": 0, "killed": false}
	if _machine_state.is_invulnerable and not bool(hit_info.get("ignore_invuln", false)):
		_spawn_sparks("dust", 0.0)
		return {"hit": false, "damage": 0, "killed": false}

	var res := super.take_hit(hit_info)
	boss_hp_changed.emit(hp, max_hp, _machine_state.phase)
	return res


func _on_hit_received(hit_info: Dictionary, _final_dmg: int, _ctx: Dictionary) -> void:
	if not _machine_state.is_active:
		_machine_state.is_active = true
		activated.emit()
		boss_hp_changed.emit(hp, max_hp, _machine_state.phase)
		_play_boss_music()
	var poise_dmg := int(hit_info.get("poise_damage", 0))
	if poise_dmg > 0:
		_BossMachine.apply_poise_hit(_machine_state, poise_dmg)


func _die(kb_dir: float) -> void:
	if is_dead:
		return
	_play_boss_sfx("boss_defeat")
	_restore_biome_music()
	boss_defeated.emit(enemy_id)
	super._die(kb_dir)


func _play_boss_sfx(sfx_id: String) -> void:
	if not is_inside_tree():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_id)


func _play_boss_music() -> void:
	if not is_inside_tree():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_music"):
		am.call("play_music", "boss")


func _restore_biome_music() -> void:
	if not is_inside_tree():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_biome_music"):
		var b_id := int(RunManager.get("current_biome")) if RunManager.get("current_biome") != null else 1
		am.call("play_biome_music", b_id)


func _update_visual_state(res: _BossMachine.StepResult) -> void:
	if sprite == null:
		return
	if _hit_flash_timer <= 0.0:
		sprite.modulate = Color(1.12, 0.82, 0.82, 1.0) if res.next_phase >= 2 else Color.WHITE

	match res.next_ai_state:
		_BossMachine.AIState.IDLE:
			_play_anim("idle")
		_BossMachine.AIState.STALK:
			_play_anim("walk" if absf(res.next_velocity_x) > 5.0 else "idle")
		_BossMachine.AIState.PHASE_TRANSITION:
			_play_anim("phase")
		_BossMachine.AIState.POISE_STUN:
			_play_anim("hurt")
		_BossMachine.AIState.PATTERN_WINDUP:
			sprite.animation = "windup"
			sprite.pause()
			sprite.frame = 0 if _machine_state.state_timer < 0.25 else 2
		_BossMachine.AIState.PATTERN_ACTIVE:
			match res.active_pattern:
				_BossMachine.Pattern.GROUND_SLAM:
					_play_anim("slam")
				_BossMachine.Pattern.FIERY_DASH:
					_play_anim("chain")
				_BossMachine.Pattern.DOUBLE_WAVE:
					_play_anim("slam" if _machine_state.double_wave_stage > 0 else "cleave")
				_:
					_play_anim("cleave")
		_BossMachine.AIState.PATTERN_RECOVERY:
			if sprite.animation == "cleave" or sprite.animation == "slam" or sprite.animation == "chain":
				sprite.pause()
				sprite.frame = 4


func _update_facing_nodes() -> void:
	if sprite != null:
		sprite.flip_h = facing < 0
	if sweep_area != null:
		sweep_area.position.x = float(facing) * 44.0
	if slam_area != null:
		slam_area.position.x = float(facing) * 16.0
	if dash_area != null:
		dash_area.position.x = float(facing) * 14.0


func _play_anim(anim_name: String) -> void:
	if sprite == null:
		return
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)
