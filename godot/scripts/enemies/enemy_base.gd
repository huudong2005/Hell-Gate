class_name EnemyBase
extends CharacterBody2D

## Shared base class for Hell Gate Biome 1 enemies & Elite.
## Handles HP, RunManager torch-light interactions, hit-stop, hit-flash,
## floating DamageNumbers, sparks, and kill registration.

const _GameData := preload("res://scripts/run/game_data.gd")
const _SpriteSheetLoader := preload("res://scripts/art/sprite_sheet_loader.gd")
const _AtmosphereFxBuilder := preload("res://scripts/art/atmosphere_fx_builder.gd")
const _DamageNumberScene := preload("res://scenes/combat/DamageNumber.tscn")
const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")
const _CellPickupScene := preload("res://scenes/items/CellPickup.tscn")

const TORCH_STRONG_RADIUS_PX := 112.0
const FX_SOUL_RISE_JSON := "res://fx/soul-rise.json"

signal hp_changed(current_hp: int, max_hp: int)
signal died(enemy_id: String, is_elite: bool)

@export var enemy_id: String = ""

var max_hp: int = 40
var hp: int = 40
var is_elite: bool = false
var facing: int = -1
var is_dead: bool = false

var _stats: Dictionary = {}
var _hit_stop_timer: float = 0.0
var _hit_flash_timer: float = 0.0
var _knockback_vel: Vector2 = Vector2.ZERO
var _knockback_timer: float = 0.0
var _gravity: float = 950.0
var _burn_timer: float = 0.0
var _burn_dps: float = 0.0
var _burn_tick_accum: float = 0.0
var _illuminated_timer: float = 0.0
var _illuminated_mult: float = 1.25
var _external_stun_timer: float = 0.0
var riposte_stun_timer: float = 0.0
var _riposte_blink_accum: float = 0.0


func _ready() -> void:
	add_to_group("enemies")
	_load_enemy_stats()
	_on_enemy_ready()


func _load_enemy_stats() -> void:
	if enemy_id.is_empty():
		return
	_stats = _GameData.get_enemy(enemy_id)
	if _stats.is_empty():
		return
	max_hp = int(_stats.get("max_hp", max_hp))
	hp = max_hp
	is_elite = bool(_stats.get("is_elite", false))


func _on_enemy_ready() -> void:
	pass


func _get_player() -> Node2D:
	for node in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			return node as Node2D
	return null


func _get_torch_context() -> Dictionary:
	var mods := RunManager.get_torch_light_modifiers()
	var tier := int(mods.get("tier", RunManager.TorchTier.STRONG))
	var player := _get_player()
	var dist_to_player := INF
	if player != null:
		dist_to_player = global_position.distance_to(player.global_position)

	var is_lit_weakened := (tier == RunManager.TorchTier.STRONG) and (dist_to_player <= TORCH_STRONG_RADIUS_PX)
	var is_dark_empowered := (tier == RunManager.TorchTier.EXTINGUISHED)

	var incoming_mult := 1.0
	if is_lit_weakened:
		if is_elite:
			incoming_mult = float(mods.get("elite_damage_mult", 1.20))
		else:
			incoming_mult = float(mods.get("player_damage_mult", 1.25))
	elif _illuminated_timer > 0.0 and tier != RunManager.TorchTier.EXTINGUISHED:
		# Chói Sáng from Hellfire Greatsword keeps +25% dmg even at DIM (1-49%) torch!
		incoming_mult = maxf(incoming_mult, _illuminated_mult)

	var speed_mult := 1.0
	if is_lit_weakened:
		speed_mult = float(mods.get("enemy_speed_mult", 0.85))
	elif is_dark_empowered:
		speed_mult = float(mods.get("enemy_speed_mult", 1.20))

	var damage_mult := float(mods.get("enemy_damage_mult", 1.25)) if is_dark_empowered else 1.0
	var detect_mult := float(mods.get("enemy_detect_mult", 1.30)) if is_dark_empowered else 1.0

	return {
		"tier": tier,
		"dist_to_player": dist_to_player,
		"is_lit_weakened": is_lit_weakened,
		"is_dark_empowered": is_dark_empowered,
		"incoming_damage_mult": incoming_mult,
		"speed_mult": speed_mult,
		"damage_mult": damage_mult,
		"detect_mult": detect_mult,
		"force_frenzy": bool(mods.get("force_frenzy", false)),
	}


func get_hp_ratio() -> float:
	if max_hp <= 0:
		return 0.0
	return clampf(float(hp) / float(max_hp), 0.0, 1.0)


func take_hit(hit_info: Dictionary) -> Dictionary:
	if is_dead:
		return {"hit": false, "damage": 0, "killed": false}

	var ctx := _get_torch_context()
	var raw_dmg := int(hit_info.get("damage", 10))
	var mult := float(ctx.get("incoming_damage_mult", 1.0))
	var final_dmg := maxi(1, roundi(float(raw_dmg) * mult))

	if bool(hit_info.get("applies_burn", false)) or float(hit_info.get("burn_duration", 0.0)) > 0.0:
		_burn_dps = float(hit_info.get("burn_dps", hit_info.get("burn_damage_per_sec", 4.0)))
		_burn_timer = maxf(_burn_timer, float(hit_info.get("burn_duration", 3.0)))
		_illuminated_timer = maxf(_illuminated_timer, float(hit_info.get("burn_lit_duration", hit_info.get("illuminated_duration", 2.0))))
		_illuminated_mult = maxf(_illuminated_mult, float(hit_info.get("burn_lit_dmg_mult", hit_info.get("illuminated_bonus_mult", 1.25))))
	elif float(hit_info.get("illuminated_duration", 0.0)) > 0.0 or float(hit_info.get("burn_lit_duration", 0.0)) > 0.0:
		_illuminated_timer = maxf(_illuminated_timer, float(hit_info.get("illuminated_duration", hit_info.get("burn_lit_duration", 2.0))))
		_illuminated_mult = maxf(_illuminated_mult, float(hit_info.get("burn_lit_dmg_mult", hit_info.get("illuminated_bonus_mult", 1.25))))

	hp = maxi(0, hp - final_dmg)
	hp_changed.emit(hp, max_hp)

	var is_crit := bool(hit_info.get("is_crit", false))
	var is_lit := bool(ctx.get("is_lit_weakened", false))
	_spawn_damage_number(final_dmg, is_crit, is_lit)

	var source_pos: Vector2 = hit_info.get("source_pos", global_position)
	var kb_dir := 1.0 if global_position.x >= source_pos.x else -1.0
	_spawn_sparks("crit" if is_crit else "blood", kb_dir)

	var hit_stop := float(hit_info.get("hit_stop", 0.05))
	_hit_stop_timer = maxf(_hit_stop_timer, hit_stop)
	_hit_flash_timer = 0.14

	_on_hit_received(hit_info, final_dmg, ctx)

	if hp <= 0:
		_die(kb_dir)
		return {"hit": true, "damage": final_dmg, "killed": true}

	return {"hit": true, "damage": final_dmg, "killed": false}


func _on_hit_received(_hit_info: Dictionary, _final_dmg: int, _ctx: Dictionary) -> void:
	pass


func _apply_knockback(source_pos: Vector2, knockback_px: float, pop_up_vy: float = 0.0, duration: float = 0.14) -> void:
	if knockback_px <= 0.0 and is_zero_approx(pop_up_vy):
		return
	var dir_x := 1.0 if global_position.x >= source_pos.x else -1.0
	var kb_speed := knockback_px / maxf(0.05, duration)
	_knockback_vel = Vector2(dir_x * kb_speed, pop_up_vy)
	_knockback_timer = duration
	velocity = _knockback_vel


func _deal_damage_to_player(player: Node2D, base_damage: int, knockback_speed: float = 110.0) -> bool:
	if player == null or not player.has_method("receive_hit"):
		return false
	var ctx := _get_torch_context()
	var dmg := maxi(1, roundi(float(base_damage) * float(ctx.get("damage_mult", 1.0))))
	return bool(player.call("receive_hit", dmg, global_position, knockback_speed, self))


func _tick_hit_stop_and_flash(delta: float, sprite: AnimatedSprite2D) -> bool:
	_tick_status_effects(delta)

	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if sprite != null:
			sprite.modulate = Color(2.0, 0.75, 0.75, 1.0)
	elif sprite != null:
		var ctx := _get_torch_context()
		if _burn_timer > 0.0:
			sprite.modulate = Color(1.25, 0.80, 0.45, 1.0)
		elif bool(ctx.get("is_dark_empowered", false)):
			sprite.modulate = Color(1.12, 0.85, 0.95, 1.0)
		elif bool(ctx.get("is_lit_weakened", false)):
			sprite.modulate = Color(1.0, 0.92, 0.76, 1.0)
		else:
			sprite.modulate = Color.WHITE

	if _hit_stop_timer > 0.0:
		_hit_stop_timer = maxf(0.0, _hit_stop_timer - delta)
		if sprite != null:
			sprite.pause()
		return true

	if riposte_stun_timer > 0.0:
		riposte_stun_timer = maxf(0.0, riposte_stun_timer - delta)
		_riposte_blink_accum += delta
		if sprite != null:
			var flash_on := (int(_riposte_blink_accum * 10.0) % 2) == 0
			sprite.modulate = Color(2.0, 0.25, 0.25, 1.0) if flash_on else Color(1.0, 0.48, 0.48, 1.0)
			if sprite.is_playing():
				sprite.pause()
		velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
		move_and_slide()
		return true

	if _external_stun_timer > 0.0:
		_external_stun_timer = maxf(0.0, _external_stun_timer - delta)
		if sprite != null:
			sprite.modulate = Color(0.85, 0.70, 1.15, 1.0)
		velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
		move_and_slide()
		return true

	return false


func enter_riposte_stun(duration: float = 2.5) -> void:
	if is_dead:
		return
	riposte_stun_timer = maxf(riposte_stun_timer, duration)
	_riposte_blink_accum = 0.0
	velocity = Vector2.ZERO


func is_execution_ready() -> bool:
	return not is_dead and riposte_stun_timer > 0.0


func execute_by_player(player_node: Node2D) -> Dictionary:
	if is_dead:
		return {"ok": false, "damage": 0, "killed": false, "base_cells": 0}
	riposte_stun_timer = 0.0
	var biome_id := int(RunManager.get("current_biome")) if RunManager.get("current_biome") != null else 1
	var drop_cfg: Dictionary = _GameData.get_cells_drop_for_enemy(enemy_id, biome_id)
	var base_cells := int(drop_cfg.get("max", drop_cfg.get("min", 4)))
	var is_boss_or_elite := is_elite or is_in_group("bosses")
	var exec_dmg := maxi(80, roundi(float(max_hp) * 0.18)) if is_boss_or_elite else (hp + 999)
	var src_pos := player_node.global_position if player_node != null else global_position
	var res := take_hit({
		"damage": exec_dmg,
		"source_pos": src_pos,
		"knockback_px": 24.0,
		"hit_stop": 0.16,
		"is_crit": true,
		"interrupts_windup": true,
		"poise_damage": 3,
	})
	return {
		"ok": true,
		"damage": int(res.get("damage", exec_dmg)),
		"killed": bool(res.get("killed", is_dead or hp <= 0)),
		"base_cells": base_cells,
	}


func apply_stun(duration: float) -> void:
	if is_dead or is_elite:
		return
	_external_stun_timer = maxf(_external_stun_timer, duration)


func _tick_status_effects(delta: float) -> void:
	if is_dead:
		return
	if _illuminated_timer > 0.0:
		_illuminated_timer = maxf(0.0, _illuminated_timer - delta)
	if _burn_timer > 0.0:
		_burn_timer = maxf(0.0, _burn_timer - delta)
		_burn_tick_accum += delta
		while _burn_tick_accum >= 0.5 and not is_dead:
			_burn_tick_accum -= 0.5
			var tick_dmg := maxi(1, roundi(_burn_dps * 0.5))
			hp = maxi(0, hp - tick_dmg)
			hp_changed.emit(hp, max_hp)
			_spawn_damage_number(tick_dmg, false, true)
			_spawn_sparks("fire", 0.0)
			if hp <= 0:
				_die(float(-facing))
				return


func _die(kb_dir: float) -> void:
	if is_dead:
		return
	is_dead = true
	if not is_in_group("bosses") and is_inside_tree():
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_sfx"):
			am.call("play_sfx", "enemy_die")
	_spawn_sparks("death", kb_dir)
	var soul_scale := 0.90 if (is_elite or is_in_group("bosses")) else 0.60
	_AtmosphereFxBuilder.spawn_burst(get_parent(), FX_SOUL_RISE_JSON, global_position, int(signf(kb_dir)) if kb_dir != 0.0 else 1, soul_scale, 4, Color(0.85, 0.98, 1.0, 0.90))
	_spawn_cell_drops()
	RunManager.register_enemy_killed(enemy_id, is_elite)
	died.emit(enemy_id, is_elite)
	queue_free()


func _spawn_cell_drops() -> void:
	var parent := get_parent()
	if parent == null or enemy_id.is_empty():
		return
	var biome_id := int(RunManager.get("current_biome")) if RunManager.get("current_biome") != null else 1
	var drop_cfg: Dictionary = _GameData.get_cells_drop_for_enemy(enemy_id, biome_id)
	var min_c := int(drop_cfg.get("min", 0))
	var max_c := int(drop_cfg.get("max", 0))
	if max_c <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var total := rng.randi_range(min_c, max_c)
	if total <= 0:
		return
	var orb_count := mini(total, 10 if is_elite else 4)
	var base_v := total / orb_count
	var rem := total % orb_count
	for i in range(orb_count):
		var orb := _CellPickupScene.instantiate()
		var val := base_v + (1 if i < rem else 0)
		orb.global_position = global_position + Vector2(0.0, -14.0)
		parent.add_child(orb)
		if orb.has_method("configure"):
			var vx := rng.randf_range(-58.0, 58.0)
			var vy := rng.randf_range(-125.0, -70.0)
			orb.call("configure", val, Vector2(vx, vy), global_position.y)


func _spawn_damage_number(amount: int, is_crit: bool, is_lit_bonus: bool) -> void:
	var root := get_parent()
	if root == null:
		return
	var num := _DamageNumberScene.instantiate()
	num.global_position = global_position + Vector2(0.0, -34.0 if not is_elite else -52.0)
	root.add_child(num)
	if num.has_method("setup"):
		num.call("setup", amount, is_crit, false, is_lit_bonus)


func _spawn_sparks(preset: String, dir_x: float) -> void:
	var root := get_parent()
	if root == null:
		return
	var fx := _HitSparksScene.instantiate()
	fx.global_position = global_position + Vector2(0.0, -16.0 if not is_elite else -26.0)
	root.add_child(fx)
	if fx.has_method("burst"):
		fx.call("burst", preset, dir_x)


func _load_frames_from_json(sprite_node: AnimatedSprite2D, json_path: String) -> bool:
	if sprite_node == null:
		return false
	var res := _SpriteSheetLoader.apply_to_animated_sprite(sprite_node, json_path)
	return bool(res.get("ok", false))


func _build_sheet_frames(tex_path: String, cell_size: Vector2i, anim_defs: Array) -> SpriteFrames:
	var tex := load(tex_path) as Texture2D
	if tex == null:
		push_warning("Enemy sheet texture not found: %s" % tex_path)
		return null
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")

	for def in anim_defs:
		var anim_name: String = def["name"]
		var row: int = def["row"]
		var col_start: int = int(def.get("col_start", 0))
		var cols: int = def["cols"]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, float(def.get("fps", 8.0)))
		frames.set_animation_loop(anim_name, bool(def.get("loop", true)))
		for c in range(col_start, col_start + cols):
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(c * cell_size.x, row * cell_size.y, cell_size.x, cell_size.y)
			frames.add_frame(anim_name, atlas)

	return frames


func _update_ground_shadow(shadow: Sprite2D, ray: RayCast2D, base_scale: float = 1.0) -> void:
	if shadow == null or ray == null:
		return
	ray.force_raycast_update()
	if not ray.is_colliding():
		shadow.visible = false
		return
	var hit_pt := ray.get_collision_point()
	var h := maxf(0.0, hit_pt.y - global_position.y)
	var t := clampf(h / 96.0, 0.0, 1.0)
	var s := lerpf(base_scale, base_scale * 0.45, t)
	shadow.visible = true
	shadow.global_position = Vector2(global_position.x, hit_pt.y - 1.0)
	shadow.scale = Vector2(s, s)
	shadow.modulate = Color(1.0, 1.0, 1.0, lerpf(0.85, 0.25, t))
