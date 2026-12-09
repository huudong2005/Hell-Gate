extends EnemyBase

## Vua Nguyền Azrael (Azrael, Sovereign of the Hell Gate) — Final Boss Biome 3 (950 HP, 3 Phases).
## Uses AzraelPhaseMachine (70% / 35% thresholds) + VFX double-slash, flame-pillar, scythe-reap.
## Extinguishes 2 arena Braziers on phase transitions; 2 lit Braziers grant +10% armor break.

const _AzraelMachine := preload("res://scripts/enemies/azrael_phase_machine.gd")
const _ProjectileScene := preload("res://scenes/enemies/EnemyProjectile.tscn")
const _PillarScene := preload("res://scenes/enemies/InfernalPillar.tscn")
const _WardenShockwaveScene := preload("res://scenes/enemies/WardenShockwave.tscn")
const _PixelfxBurstScene := preload("res://scenes/combat/PixelfxBurst.tscn")

const BOSS_SHEET_JSON := "res://art/boss_azrael_sheet.json"
const CRESCENT_JSON := "res://art/projectile_eclipse_crescent.json"
const SHADOW_ORB_JSON := "res://art/projectile_shadow_orb.json"
const FX_DOUBLE_SLASH_JSON := "res://fx/double-slash.json"
const FX_SCYTHE_REAP_JSON := "res://fx/scythe-reap.json"

signal activated()
signal boss_hp_changed(current_hp: int, max_hp: int, phase: int)
signal boss_phase_changed(new_phase: int, max_phases: int)
signal boss_defeated(enemy_id: String)

@export var arena_x_min: float = -INF
@export var arena_x_max: float = INF

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var soft_shadow: Sprite2D = $SoftShadow
@onready var floor_ray: RayCast2D = $FloorRayCast
@onready var blade_area: Area2D = $BladeHitbox
@onready var slam_area: Area2D = $SlamHitbox
@onready var lunge_area: Area2D = $LungeHitbox
@onready var beam_line: Line2D = $BeamLine
@onready var aura_light: PointLight2D = $AuraLight
@onready var frenzy_particles: CPUParticles2D = $FrenzyParticles

var _machine_state: _AzraelMachine.StateSnapshot = _AzraelMachine.StateSnapshot.new()
var _hit_player_this_stage: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _current_phase: int = 1
var _beam_angle: float = 0.0


func _on_enemy_ready() -> void:
	_rng.randomize()
	enemy_id = "azrael"
	_load_enemy_stats()
	is_elite = true
	add_to_group("elite")
	add_to_group("bosses")
	_load_frames_from_json(sprite, BOSS_SHEET_JSON)
	if sprite != null:
		sprite.play("idle")
	_update_facing_nodes()
	if frenzy_particles != null:
		frenzy_particles.emitting = false
	if beam_line != null:
		beam_line.visible = false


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
		in_arena = min_ok and max_ok and absf(p_dx) <= 560.0 and absf(p_dy) <= 180.0

	var hit_wall := is_on_wall() or (arena_x_min > -100000.0 and global_position.x <= arena_x_min + 12.0 and facing < 0) or (arena_x_max < 100000.0 and global_position.x >= arena_x_max - 12.0 and facing > 0)
	var torch_tier := int(ctx.get("tier", 2))
	var lit_braziers := _count_lit_arena_braziers()
	var input := _AzraelMachine.InputSnapshot.create(hp, max_hp, torch_tier, p_dx, p_dy, in_arena, hit_wall, lit_braziers, _rng.randf())
	var res := _AzraelMachine.step(input, _machine_state, delta)
	_machine_state = res.next_snapshot

	facing = res.next_facing
	_update_facing_nodes()
	velocity.x = res.next_velocity_x

	if arena_x_min > -100000.0 and global_position.x <= arena_x_min + 6.0 and velocity.x < 0.0:
		velocity.x = 0.0
	if arena_x_max < 100000.0 and global_position.x >= arena_x_max - 6.0 and velocity.x > 0.0:
		velocity.x = 0.0

	_handle_machine_events(res, ctx)
	_process_active_hitbox(res, ctx, player)
	_update_beam_visual(res)
	_update_visual_state(res)

	move_and_slide()
	if arena_x_min > -100000.0 and global_position.x < arena_x_min:
		global_position.x = arena_x_min
	if arena_x_max < 100000.0 and global_position.x > arena_x_max:
		global_position.x = arena_x_max

	_update_ground_shadow(soft_shadow, floor_ray, 1.85)


func _count_lit_arena_braziers() -> int:
	if not is_inside_tree():
		return 0
	var count := 0
	for node in get_tree().get_nodes_in_group("braziers"):
		if node == null or not is_instance_valid(node):
			continue
		var in_boss := node.is_in_group("boss_arena_braziers")
		var in_bounds := false
		if node is Node2D and arena_x_min > -100000.0 and arena_x_max < 100000.0:
			var bx := (node as Node2D).global_position.x
			in_bounds = (bx >= arena_x_min - 32.0 and bx <= arena_x_max + 32.0)
		if (in_boss or in_bounds) and bool(node.get("is_lit")):
			count += 1
	return count


func _handle_machine_events(res: _AzraelMachine.StepResult, ctx: Dictionary) -> void:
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
				_spawn_pixelfx_burst(FX_SCYTHE_REAP_JSON, facing, 1.0)
				_play_boss_sfx("boss_roar")
				if frenzy_particles != null:
					frenzy_particles.emitting = (_current_phase >= 2)
				if aura_light != null:
					aura_light.energy = 0.85 if _current_phase == 2 else 1.15
					aura_light.color = Color(0.95, 0.24, 0.32, 1.0)
			"extinguish_arena_braziers":
				_extinguish_arena_braziers()
			"phase_roar_pushback":
				_push_player_from_roar()
			"telegraph_started":
				_hit_player_this_stage = false
			"attack_active":
				_hit_player_this_stage = false
				_play_boss_sfx("boss_attack")
				if res.active_pattern == _AzraelMachine.Pattern.DUAL_BLADE_COMBO:
					_spawn_pixelfx_burst(FX_DOUBLE_SLASH_JSON, facing, 0.72)
			"fire_eclipse_crescent":
				_fire_eclipse_crescent(ctx)
				_play_boss_sfx("boss_attack")
			"spawn_infernal_pillars":
				_spawn_infernal_pillars(ctx)
				_play_boss_sfx("boss_slam")
			"spawn_shadow_orbs":
				_spawn_shadow_orbs(ctx)
			"spawn_apocalypse_waves":
				_spawn_pixelfx_burst(FX_SCYTHE_REAP_JSON, facing, 0.85)
				_spawn_apocalypse_waves(ctx)
				_play_boss_sfx("boss_slam")
			"fire_eclipse_beam":
				_hit_player_this_stage = false
				_play_boss_sfx("boss_roar")
			"recovery_started":
				if beam_line != null:
					beam_line.visible = false


func _process_active_hitbox(res: _AzraelMachine.StepResult, ctx: Dictionary, player: Node2D) -> void:
	if _hit_player_this_stage or res.active_hitbox_id.is_empty():
		return
	var dmg_mult := 1.20 if int(ctx.get("tier", 2)) == 0 else 1.0

	if res.active_hitbox_id == "eclipse_beam":
		if player != null:
			var beam_origin := global_position + Vector2(0.0, -36.0)
			var beam_dir := Vector2(float(facing) * cos(_beam_angle), sin(_beam_angle)).normalized()
			var to_p := (player.global_position + Vector2(0.0, -14.0)) - beam_origin
			var proj := to_p.dot(beam_dir)
			if proj >= 0.0 and proj <= 280.0:
				var perp := absf(to_p.cross(beam_dir))
				if perp <= 16.0:
					var bdmg := maxi(1, roundi(24.0 * dmg_mult))
					if bool(player.call("receive_hit", bdmg, global_position, 170.0)):
						_hit_player_this_stage = true
		return

	var area_node: Area2D = null
	var base_dmg := 26
	var kb_speed := 175.0
	match res.active_hitbox_id:
		"dual_blade_1":
			area_node = blade_area
			base_dmg = 26
			kb_speed = 155.0
		"dual_blade_2":
			area_node = blade_area
			base_dmg = 28
			kb_speed = 185.0
		"abyssal_lunge":
			area_node = lunge_area
			base_dmg = 24
			kb_speed = 180.0
		"apocalypse_slam":
			area_node = slam_area
			base_dmg = 32
			kb_speed = 210.0

	if area_node == null:
		return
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


func _update_beam_visual(res: _AzraelMachine.StepResult) -> void:
	if beam_line == null:
		return
	if res.active_pattern != _AzraelMachine.Pattern.ECLIPSE_BEAM:
		beam_line.visible = false
		return
	if res.next_ai_state == _AzraelMachine.AIState.PATTERN_WINDUP:
		_beam_angle = deg_to_rad(32.0)
		beam_line.visible = true
		beam_line.width = 1.5
		beam_line.default_color = Color(0.95, 0.25, 0.35, 0.65)
	elif res.next_ai_state == _AzraelMachine.AIState.PATTERN_ACTIVE:
		var t := clampf(_machine_state.state_timer / 0.55, 0.0, 1.0)
		_beam_angle = lerpf(deg_to_rad(32.0), deg_to_rad(-13.0), t)
		beam_line.visible = true
		beam_line.width = 6.0
		beam_line.default_color = Color(0.18, 0.90, 0.77, 0.92)
	else:
		beam_line.visible = false
		return

	var start_pt := Vector2(0.0, -36.0)
	var dir := Vector2(float(facing) * cos(_beam_angle), sin(_beam_angle)).normalized()
	beam_line.clear_points()
	beam_line.add_point(start_pt)
	beam_line.add_point(start_pt + dir * 280.0)


func _fire_eclipse_crescent(ctx: Dictionary) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var wave := _ProjectileScene.instantiate()
	wave.global_position = global_position + Vector2(float(facing) * 20.0, -24.0)
	parent.add_child(wave)
	var dmg := maxi(1, roundi(22.0 * (1.20 if int(ctx.get("tier", 2)) == 0 else 1.0)))
	if wave.has_method("configure"):
		wave.call("configure", {
			"direction": Vector2(float(facing), 0.0),
			"damage": dmg,
			"speed": 230.0,
			"max_range": 360.0,
			"hitbox_size": Vector2(20.0, 44.0),
			"json_path": CRESCENT_JSON,
			"flip_with_dir": true,
			"rotate_with_dir": false,
		})


func _spawn_infernal_pillars(ctx: Dictionary) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var dmg := maxi(1, roundi(26.0 * (1.20 if int(ctx.get("tier", 2)) == 0 else 1.0)))
	var min_x := arena_x_min + 48.0 if arena_x_min > -100000.0 else global_position.x - 220.0
	var max_x := arena_x_max - 48.0 if arena_x_max < 100000.0 else global_position.x + 220.0
	var span := maxf(120.0, max_x - min_x)
	for i in range(4):
		var px := min_x + span * (float(i) + 0.5) / 4.0
		var p := _PillarScene.instantiate()
		p.global_position = Vector2(px, global_position.y)
		parent.add_child(p)
		if p.has_method("configure"):
			p.call("configure", dmg, 0.60, 0.35, Vector2(28.0, 110.0), 0.60)


func _spawn_shadow_orbs(ctx: Dictionary) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var player := _get_player()
	var dmg := maxi(1, roundi(18.0 * (1.20 if int(ctx.get("tier", 2)) == 0 else 1.0)))
	var base_dir := Vector2(float(facing), 0.0)
	if player != null:
		base_dir = ((player.global_position + Vector2(0.0, -16.0)) - (global_position + Vector2(0.0, -34.0))).normalized()
	for i in range(3):
		var orb := _ProjectileScene.instantiate()
		var offset_ang := deg_to_rad(float(i - 1) * 18.0)
		orb.global_position = global_position + Vector2(float(i - 1) * 16.0, -38.0)
		parent.add_child(orb)
		if orb.has_method("configure"):
			orb.call("configure", {
				"direction": base_dir.rotated(offset_ang),
				"damage": dmg,
				"speed": 175.0,
				"max_range": 420.0,
				"torch_drain": 6.0,
				"breakable_in_strong_torch": true,
				"homing_strength": 1.6,
				"ignore_walls": true,
				"hitbox_size": Vector2(12.0, 12.0),
				"json_path": SHADOW_ORB_JSON,
			})


func _spawn_apocalypse_waves(ctx: Dictionary) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var dmg := maxi(1, roundi(20.0 * (1.20 if int(ctx.get("tier", 2)) == 0 else 1.0)))
	for dir_x in [-1, 1]:
		var wave := _WardenShockwaveScene.instantiate()
		wave.global_position = global_position + Vector2(float(dir_x) * 18.0, 0.0)
		parent.add_child(wave)
		if wave.has_method("configure"):
			wave.call("configure", dir_x, dmg, 210.0, 280.0)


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


func _is_god_mode_active() -> bool:
	if is_instance_valid(RunManager) and bool(RunManager.get("debug_god_mode")):
		return true
	if is_inside_tree():
		var dm := get_node_or_null("/root/DebugManager")
		if dm != null and dm.has_method("is_god_mode") and bool(dm.call("is_god_mode")):
			return true
	return false


func _push_player_from_roar() -> void:
	if _is_god_mode_active():
		return
	var player := _get_player()
	if player == null:
		return
	if global_position.distance_to(player.global_position) <= 140.0 and absf(player.global_position.y - global_position.y) <= 44.0:
		if player.has_method("move_and_collide"):
			var dir := -1.0 if player.global_position.x < global_position.x else 1.0
			player.call("move_and_collide", Vector2(dir * 36.0, 0.0))


func _spawn_pixelfx_burst(json_path: String, fx_facing: int, fx_scale: float = 1.0) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := _PixelfxBurstScene.instantiate()
	fx.global_position = global_position
	parent.add_child(fx)
	if fx.has_method("play_fx"):
		fx.call("play_fx", json_path, fx_facing, fx_scale)


func take_hit(hit_info: Dictionary) -> Dictionary:
	if is_dead:
		return {"hit": false, "damage": 0, "killed": false}
	if _machine_state.is_invulnerable and not bool(hit_info.get("ignore_invuln", false)):
		_spawn_sparks("dust", 0.0)
		return {"hit": false, "damage": 0, "killed": false}

	# Apply 2-brazier Light Armor Break (+10%) on top of EnemyBase torch bonus
	var modified_info := hit_info.duplicate(true)
	if _count_lit_arena_braziers() >= 2:
		modified_info["damage"] = maxi(1, roundi(float(hit_info.get("damage", 10)) * 1.10))

	var res := super.take_hit(modified_info)
	boss_hp_changed.emit(hp, max_hp, _machine_state.phase)
	return res


func _on_hit_received(hit_info: Dictionary, _final_dmg: int, ctx: Dictionary) -> void:
	if not _machine_state.is_active:
		_machine_state.is_active = true
		activated.emit()
		boss_hp_changed.emit(hp, max_hp, _machine_state.phase)
		_play_boss_music()
	var poise_dmg := int(hit_info.get("poise_damage", 0))
	if poise_dmg > 0:
		_AzraelMachine.apply_poise_hit(
			_machine_state,
			poise_dmg,
			int(ctx.get("tier", 2)),
			float(ctx.get("dist_to_player", 999.0))
		)


func _die(kb_dir: float) -> void:
	if is_dead:
		return
	if beam_line != null:
		beam_line.visible = false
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
		var b_id := int(RunManager.get("current_biome")) if RunManager.get("current_biome") != null else 3
		am.call("play_biome_music", b_id)


func _update_visual_state(res: _AzraelMachine.StepResult) -> void:
	if sprite == null:
		return
	if _hit_flash_timer <= 0.0:
		sprite.modulate = Color(1.16, 0.78, 0.85, 1.0) if res.next_phase >= 2 else Color.WHITE

	match res.next_ai_state:
		_AzraelMachine.AIState.IDLE:
			_play_anim("idle")
		_AzraelMachine.AIState.STALK:
			_play_anim("walk" if absf(res.next_velocity_x) > 5.0 else "idle")
		_AzraelMachine.AIState.PHASE_TRANSITION:
			_play_anim("phase_roar")
		_AzraelMachine.AIState.POISE_STUN:
			_play_anim("hurt")
		_AzraelMachine.AIState.PATTERN_WINDUP, _AzraelMachine.AIState.PATTERN_ACTIVE, _AzraelMachine.AIState.PATTERN_RECOVERY:
			match res.active_pattern:
				_AzraelMachine.Pattern.DUAL_BLADE_COMBO:
					_play_anim("dual_blade_combo")
				_AzraelMachine.Pattern.ECLIPSE_CRESCENT:
					_play_anim("eclipse_crescent")
				_AzraelMachine.Pattern.ABYSSAL_LUNGE:
					_play_anim("abyssal_lunge")
				_AzraelMachine.Pattern.INFERNAL_PILLARS:
					_play_anim("infernal_pillars")
				_AzraelMachine.Pattern.APOCALYPSE_SLAM:
					_play_anim("apocalypse_slam")
				_AzraelMachine.Pattern.ECLIPSE_BEAM:
					_play_anim("eclipse_beam")
				_:
					_play_anim("infernal_pillars")


func _update_facing_nodes() -> void:
	if sprite != null:
		sprite.flip_h = facing < 0
	if blade_area != null:
		blade_area.position.x = float(facing) * 42.0
	if slam_area != null:
		slam_area.position.x = float(facing) * 14.0
	if lunge_area != null:
		lunge_area.position.x = float(facing) * 16.0


func _play_anim(anim_name: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation(anim_name) and (sprite.animation != anim_name or not sprite.is_playing()):
		sprite.play(anim_name)
