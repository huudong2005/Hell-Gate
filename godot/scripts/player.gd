extends CharacterBody2D

## CharacterBody2D adapter for PlayerStateMachine (Seam 1), PixelfxLoader (Seam 2/3),
## GD1 4-weapon combat, i-frames, player torch thresholds, and combat feedback.

const _PlayerStateMachine := preload("res://scripts/player_state_machine.gd")
const _PixelfxLoader := preload("res://scripts/pixelfx_loader.gd")
const _CombatTimingData := preload("res://scripts/combat_timing_data.gd")
const _GameData := preload("res://scripts/run/game_data.gd")
const _SpriteSheetLoader := preload("res://scripts/art/sprite_sheet_loader.gd")
const _JuiceEffects := preload("res://scripts/art/juice_effects.gd")
const _AtmosphereFxBuilder := preload("res://scripts/art/atmosphere_fx_builder.gd")
const _PlayerBoltScene := preload("res://scenes/combat/PlayerBolt.tscn")
const _DamageNumberScene := preload("res://scenes/combat/DamageNumber.tscn")
const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")
const _PixelfxBurstScene := preload("res://scenes/combat/PixelfxBurst.tscn")

const PLAYER_KNIGHT_JSON_PATH := "res://art/knight/knight_red_cape.json"
const PLAYER_ARTPASS_JSON_PATH := "res://art/player_sheet_artpass.json"
const PLAYER_SHEET_PATH := "res://art/player_sheet.png"
const SLASH_JSON_PATH := "res://fx/sword-slash.json"
const SLASH_PNG_PATH := "res://fx/sword-slash.png"
const HEAVY_CLEAVE_JSON_PATH := "res://fx/heavy-cleave.json"
const HEAVY_CLEAVE_PNG_PATH := "res://fx/heavy-cleave.png"
const FIRE_RING_JSON_PATH := "res://fx/fire-ring.json"
const HEAL_FX_JSON_PATH := "res://fx/heal.json"
const SWORD_COMBO_FX_JSON_PATH := "res://fx/sword-combo.json"
const DAGGER_FX_PATH := "res://art/fx_dagger_slash.png"
const AXE_FX_PATH := "res://art/fx_axe_cleave.png"

@export var camera_limit_left: int = 0
@export var camera_limit_right: int = 768
@export var camera_limit_top: int = 0
@export var camera_limit_bottom: int = 270
@export var show_debug_hud: bool = true

@onready var visual_pivot: Node2D = $VisualPivot
@onready var animated_sprite: AnimatedSprite2D = $VisualPivot/AnimatedSprite2D
@onready var lantern_sprite: Sprite2D = get_node_or_null("VisualPivot/LanternSprite") as Sprite2D
@onready var cape_trail: Line2D = $VisualPivot/CapeTrail
@onready var soft_shadow: Sprite2D = $SoftShadow
@onready var floor_ray: RayCast2D = $FloorRayCast
@onready var slash_fx_sprite: AnimatedSprite2D = $SlashFxSprite
@onready var melee_hitbox: Area2D = $MeleeHitbox
@onready var melee_hitbox_shape: CollisionShape2D = $MeleeHitbox/CollisionShape2D
@onready var player_hurtbox: Area2D = $PlayerHurtbox
@onready var torch_light: PointLight2D = $TorchLight
@onready var eye_glow_light: PointLight2D = $EyeGlowLight
@onready var camera: Camera2D = $Camera2D
@onready var debug_hud: CanvasLayer = $DebugHud
@onready var state_label: Label = $DebugHud/PanelContainer/MarginContainer/VBoxContainer/StateLabel

var _config: _PlayerStateMachine.Config = _PlayerStateMachine.Config.new()
var _state: _PlayerStateMachine.StateSnapshot = _PlayerStateMachine.StateSnapshot.new()
var _weapon_data: Dictionary = {}
var _slash_spec: Dictionary = {}
var _heavy_cleave_spec: Dictionary = {}
var _slash_anim_name: String = "sword-slash"
var _was_frozen: bool = false
var _is_dead: bool = false

var _hit_targets_this_swing: Array[Node] = []
var _swing_triggered_feedback: bool = false
var _combo_had_hit: bool = false
var _active_step_cfg: Dictionary = {}
var _hurt_flash_timer: float = 0.0

var _shake_time_left: float = 0.0
var _shake_duration: float = 0.18
var _shake_amp: float = 2.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# GĐ2 Mutations runtime timers
var _base_max_run_speed: float = 135.0
var _post_dodge_kill_timer: float = 0.0
var _bloodlust_heal_cd: float = 0.0
var _bloodlust_speed_timer: float = 0.0
var _retaliation_cd: float = 0.0
var _retaliation_empower_timer: float = 0.0

# GĐ3 Art Pass & Juice state
var _visual_squash: Vector2 = Vector2.ONE
var _was_on_floor: bool = true
var _prev_vy: float = 0.0
var _prev_facing: int = 1
var _land_anim_timer: float = 0.0
var _jump_anticipation_timer: float = 0.0
var _run_dust_timer: float = 0.0
var _dodge_afterimage_timer: float = 0.0
var _cape_elapsed: float = 0.0
var _attack_squash_phase: String = ""
var _last_torch_tier: int = 2
var _torch_tier_ready: bool = false
var _active_attack_anim: String = ""
var _paused_by_freeze: bool = false
var _override_anim_name: String = ""
var _override_anim_timer: float = 0.0
var _played_first_heal_recover: bool = false


func _ready() -> void:
	_rng.randomize()
	_base_max_run_speed = _config.max_run_speed
	_was_on_floor = is_on_floor()
	_prev_facing = _state.facing
	add_to_group("player")
	_setup_player_animations()
	_setup_weapon_fx()
	_setup_hurtbox()
	_apply_camera_limits()
	_bind_torch_light()
	_sync_debug_hud_visibility()

	_apply_weapon(RunManager.get_current_weapon())
	_on_torch_changed(RunManager.torch_fuel, RunManager.max_torch_fuel, RunManager.get_torch_tier())
	_last_torch_tier = RunManager.get_torch_tier()
	_torch_tier_ready = true

	if not RunManager.weapon_changed.is_connected(_on_weapon_changed):
		RunManager.weapon_changed.connect(_on_weapon_changed)
	if not RunManager.torch_changed.is_connected(_on_torch_changed):
		RunManager.torch_changed.connect(_on_torch_changed)
	if not RunManager.run_state_changed.is_connected(_on_run_state_changed):
		RunManager.run_state_changed.connect(_on_run_state_changed)
	if RunManager.has_signal("player_healed") and not RunManager.is_connected("player_healed", _on_player_healed):
		RunManager.connect("player_healed", _on_player_healed)
	if not RunManager.biome_changed.is_connected(_on_biome_changed):
		RunManager.biome_changed.connect(_on_biome_changed)

	_reset_run_anim_flags()
	_update_visuals(_PlayerStateMachine.StepResult.new())
	_update_debug_hud(_PlayerStateMachine.StepResult.new())


func _unhandled_input(event: InputEvent) -> void:
	# Allow KEY_5 shortcut for Hellfire Greatsword when unlocked during PLAYING or TITLE
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_5:
		if RunManager.run_state == RunManager.RunState.PLAYING or RunManager.run_state == RunManager.RunState.TITLE:
			if RunManager.select_weapon(4):
				get_viewport().set_input_as_handled()
				return

	# In MainTest (RunState.TITLE), RunManager._unhandled_input skips weapon hotkeys;
	# allow switching weapons in MainTest too for standalone playtesting.
	if RunManager.run_state != RunManager.RunState.TITLE:
		return
	var weapon_actions := ["weapon_1", "weapon_2", "weapon_3", "weapon_4"]
	for i in range(weapon_actions.size()):
		if InputMap.has_action(weapon_actions[i]) and event.is_action_pressed(weapon_actions[i]):
			RunManager.select_weapon(i)
			get_viewport().set_input_as_handled()
			return
	if InputMap.has_action("weapon_next") and event.is_action_pressed("weapon_next"):
		RunManager.cycle_weapon_next()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	_tick_mutation_timers(delta)

	if _is_dead or RunManager.run_state == RunManager.RunState.GAME_OVER or RunManager.run_state == RunManager.RunState.VICTORY:
		velocity = Vector2(0.0, velocity.y)
		if not is_on_floor():
			velocity.y = minf(_config.max_fall_speed, velocity.y + _config.gravity_fall * delta)
			move_and_slide()
		_update_soft_shadow()
		_update_camera_shake(delta)
		return

	var move_x := Input.get_axis("move_left", "move_right")
	var input := _PlayerStateMachine.InputSnapshot.create(
		move_x,
		Input.is_action_just_pressed("jump"),
		Input.is_action_pressed("jump"),
		Input.is_action_just_pressed("dodge"),
		Input.is_action_just_pressed("attack")
	)
	var sensors := _PlayerStateMachine.PhysicsSensors.create(is_on_floor(), velocity)

	var res := _PlayerStateMachine.step(input, sensors, _state, delta, _config)
	_state = res.next_snapshot

	velocity = res.next_velocity
	var pre_move_vy := velocity.y
	if not res.is_frozen:
		move_and_slide()
		if is_on_floor() and velocity.y > 0.0:
			velocity.y = 0.0

	_update_juice_timers(delta, res, pre_move_vy)
	_handle_events(res)
	_process_melee_hitbox(res)
	_update_visuals(res)
	_update_soft_shadow()
	_update_camera_shake(delta)
	_update_hurt_and_invuln_visuals(delta)
	_update_debug_hud(res)


func _is_god_mode_active() -> bool:
	if is_instance_valid(RunManager) and bool(RunManager.get("debug_god_mode")):
		return true
	if is_inside_tree():
		var dm := get_node_or_null("/root/DebugManager")
		if dm != null and dm.has_method("is_god_mode") and bool(dm.call("is_god_mode")):
			return true
	return false


func is_invulnerable() -> bool:
	return _is_dead or _is_god_mode_active() or _state.invuln_timer > 0.0


func get_facing() -> int:
	return _state.facing


func receive_hit(damage: int, source_pos: Vector2, knockback_speed: float = -1.0) -> bool:
	if _is_god_mode_active():
		return false
	if is_invulnerable():
		if not _is_dead and _state.state == _PlayerStateMachine.State.DODGE and _state.invuln_timer > 0.0:
			_try_trigger_ashen_retaliation()
		return false
	if RunManager.run_state == RunManager.RunState.GAME_OVER or RunManager.run_state == RunManager.RunState.VICTORY:
		return false
	if damage <= 0:
		return false

	var kb_dir := -1 if global_position.x < source_pos.x else 1
	if knockback_speed > 0.0:
		_config.hurt_knockback_speed = knockback_speed
	else:
		_config.hurt_knockback_speed = _GameData.PLAYER_HURT_KNOCKBACK_SPEED

	_hide_slash_fx()
	_PlayerStateMachine.enter_hurt(_state, kb_dir, _config)
	_hurt_flash_timer = 0.16
	_visual_squash = _JuiceEffects.compute_squash_target("hurt")
	_trigger_camera_shake(2.2, 0.15)
	_spawn_damage_number(damage, false, true, false)
	_spawn_sparks("blood", float(kb_dir))
	_play_sfx("player_hurt")

	if RunManager.run_state == RunManager.RunState.PLAYING:
		RunManager.apply_damage(damage)
		if RunManager.player_hp <= 0:
			_enter_dead_state()

	return true


func _enter_dead_state() -> void:
	_is_dead = true
	_active_attack_anim = ""
	_override_anim_name = ""
	_override_anim_timer = 0.0
	_paused_by_freeze = false
	_hide_slash_fx()
	if cape_trail != null:
		cape_trail.visible = false
	if animated_sprite != null:
		animated_sprite.modulate = Color(0.85, 0.35, 0.35, 0.90)
		if animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation("death"):
			animated_sprite.play("death")
		elif animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation("die"):
			animated_sprite.play("die")
		else:
			animated_sprite.animation = "dodge"
			animated_sprite.frame = 0
			animated_sprite.pause()


func _setup_player_animations() -> void:
	if animated_sprite == null:
		return
	var loaded := _SpriteSheetLoader.apply_to_animated_sprite(animated_sprite, PLAYER_KNIGHT_JSON_PATH)
	if bool(loaded.get("ok", false)):
		animated_sprite.play("idle")
		return

	var artpass_loaded := _SpriteSheetLoader.apply_to_animated_sprite(animated_sprite, PLAYER_ARTPASS_JSON_PATH)
	if bool(artpass_loaded.get("ok", false)):
		animated_sprite.play("idle")
		return

	var sheet := load(PLAYER_SHEET_PATH) as Texture2D
	if sheet == null:
		push_warning("Player sheet texture not found: %s" % PLAYER_SHEET_PATH)
		return

	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")

	var defs := [
		{"name": "idle", "row": 0, "cols": 4, "fps": 8.0, "loop": true},
		{"name": "run", "row": 1, "cols": 6, "fps": 12.0, "loop": true},
		{"name": "jump", "row": 2, "cols": 2, "fps": 10.0, "loop": false},
		{"name": "fall", "row": 3, "cols": 2, "fps": 10.0, "loop": true},
		{"name": "dodge", "row": 4, "cols": 4, "fps": 16.0, "loop": false},
		{"name": "attack", "row": 5, "cols": 4, "fps": 0.0, "loop": false},
	]

	for def in defs:
		var anim_name: String = def["name"]
		var row: int = def["row"]
		var cols: int = def["cols"]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, def["fps"])
		frames.set_animation_loop(anim_name, def["loop"])
		for col in range(cols):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(col * 48, row * 48, 48, 48)
			frames.add_frame(anim_name, atlas)

	animated_sprite.sprite_frames = frames
	animated_sprite.centered = true
	animated_sprite.offset = Vector2(0, -23)
	animated_sprite.play("idle")


func _setup_weapon_fx() -> void:
	_slash_spec = _PixelfxLoader.load_into_animated_sprite(
		slash_fx_sprite,
		SLASH_JSON_PATH,
		SLASH_PNG_PATH
	)
	var frames := slash_fx_sprite.sprite_frames
	if frames == null:
		frames = SpriteFrames.new()
		slash_fx_sprite.sprite_frames = frames

	if bool(_slash_spec.get("ok", false)):
		_slash_anim_name = str(_slash_spec.get("anim_name", "sword-slash"))
		_config.combat_timing = _CombatTimingData.from_pixelfx_spec(_slash_spec)
	else:
		push_warning("Failed to load sword-slash pixelfx: %s" % str(_slash_spec.get("error", "")))

	# Add Twin Shadowfangs FX (192x48, 4x1 of 48x48)
	var dagger_tex := load(DAGGER_FX_PATH) as Texture2D
	if dagger_tex != null:
		frames.add_animation("dagger_slash")
		frames.set_animation_speed("dagger_slash", 22.0)
		frames.set_animation_loop("dagger_slash", false)
		for col in range(4):
			var atlas := AtlasTexture.new()
			atlas.atlas = dagger_tex
			atlas.region = Rect2(col * 48, 0, 48, 48)
			frames.add_frame("dagger_slash", atlas)

	# Add Executioner's Cleaver FX (320x64, 5x1 of 64x64)
	var axe_tex := load(AXE_FX_PATH) as Texture2D
	if axe_tex != null:
		frames.add_animation("axe_cleave")
		frames.set_animation_speed("axe_cleave", 15.0)
		frames.set_animation_loop("axe_cleave", false)
		for col in range(5):
			var atlas := AtlasTexture.new()
			atlas.atlas = axe_tex
			atlas.region = Rect2(col * 64, 0, 64, 64)
			frames.add_frame("axe_cleave", atlas)

	# Add Hellfire Greatsword heavy-cleave pixelfx (208x116, pivot 68,96)
	_heavy_cleave_spec = _PixelfxLoader.load_spec_from_file(HEAVY_CLEAVE_JSON_PATH)
	var hc_tex := load(HEAVY_CLEAVE_PNG_PATH) as Texture2D
	if bool(_heavy_cleave_spec.get("ok", false)) and hc_tex != null:
		var hc_frames := _PixelfxLoader.build_sprite_frames(_heavy_cleave_spec, hc_tex, "heavy_cleave")
		if hc_frames != null:
			frames.add_animation("heavy_cleave")
			frames.set_animation_speed("heavy_cleave", hc_frames.get_animation_speed("heavy_cleave"))
			frames.set_animation_loop("heavy_cleave", false)
			for fi in range(hc_frames.get_frame_count("heavy_cleave")):
				frames.add_frame("heavy_cleave", hc_frames.get_frame_texture("heavy_cleave", fi), hc_frames.get_frame_duration("heavy_cleave", fi))

	slash_fx_sprite.position = Vector2(18.0, -16.0)
	slash_fx_sprite.offset = Vector2(4.0, -4.0)
	slash_fx_sprite.visible = false
	if not slash_fx_sprite.animation_finished.is_connected(_on_slash_fx_finished):
		slash_fx_sprite.animation_finished.connect(_on_slash_fx_finished)


func _setup_hurtbox() -> void:
	if player_hurtbox != null:
		player_hurtbox.add_to_group("player_hurtbox")


func _bind_torch_light() -> void:
	if torch_light == null:
		return
	torch_light.use_resource_thresholds = true
	var cm := _find_canvas_modulate()
	if cm != null:
		torch_light.canvas_modulate_path = torch_light.get_path_to(cm)
		torch_light.set("_canvas_modulate", cm)
	if eye_glow_light != null:
		torch_light.eye_glow_light_path = torch_light.get_path_to(eye_glow_light)
		torch_light.set("_eye_glow_light", eye_glow_light)


func _find_canvas_modulate() -> CanvasModulate:
	var root := get_tree().current_scene
	if root == null:
		root = get_parent()
	if root == null:
		return null
	var found := root.find_children("", "CanvasModulate", true, false)
	if not found.is_empty():
		return found[0] as CanvasModulate
	return null


func _sync_debug_hud_visibility() -> void:
	if debug_hud == null:
		return
	if not show_debug_hud:
		debug_hud.visible = false
		return
	var root := get_tree().current_scene
	if root != null and (root.find_child("HUD", true, false) != null or not get_tree().get_nodes_in_group("hud").is_empty()):
		debug_hud.visible = false


func set_camera_limits(left: int, right: int, top: int, bottom: int) -> void:
	camera_limit_left = left
	camera_limit_right = right
	camera_limit_top = top
	camera_limit_bottom = bottom
	_apply_camera_limits()


func _apply_camera_limits() -> void:
	if camera == null:
		camera = get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		return
	camera.enabled = true
	if camera.is_inside_tree():
		camera.make_current()
	camera.limit_left = camera_limit_left
	camera.limit_right = camera_limit_right
	camera.limit_top = camera_limit_top
	camera.limit_bottom = camera_limit_bottom


func _on_weapon_changed(_idx: int, weapon_data: Dictionary) -> void:
	_apply_weapon(weapon_data)


func _apply_weapon(weapon_data: Dictionary) -> void:
	if weapon_data.is_empty():
		return
	_weapon_data = weapon_data.duplicate(true)
	_config.apply_weapon(_weapon_data)
	_state.combo_step = 0
	_state.combo_reset_timer = 0.0
	_state.combo_queued = false
	_combo_had_hit = false


func _on_torch_changed(fuel: float, max_fuel: float, tier: int) -> void:
	if _torch_tier_ready and RunManager.run_state == RunManager.RunState.PLAYING:
		if tier < _last_torch_tier:
			if tier == RunManager.TorchTier.EXTINGUISHED:
				_play_sfx("torch_extinguish", 0.03)
			elif tier == RunManager.TorchTier.DIM:
				_play_sfx("torch_low", 0.03)
	_last_torch_tier = tier
	_update_lantern_visual()
	if torch_light == null:
		return
	var pct := (fuel / maxf(1.0, max_fuel)) * 100.0
	if torch_light.has_method("set_torch_percent"):
		torch_light.call("set_torch_percent", pct)


func _on_run_state_changed(new_state: int, _prev_state: int) -> void:
	if new_state == RunManager.RunState.PLAYING:
		_is_dead = false
		_reset_run_anim_flags()
		if cape_trail != null:
			cape_trail.visible = true
		if animated_sprite != null:
			animated_sprite.modulate = Color.WHITE
		_apply_weapon(RunManager.get_current_weapon())
		_on_torch_changed(RunManager.torch_fuel, RunManager.max_torch_fuel, RunManager.get_torch_tier())
	elif new_state == RunManager.RunState.GAME_OVER:
		_enter_dead_state()


func _on_biome_changed(biome_id: int) -> void:
	if biome_id == 1 and RunManager.enemies_killed == 0 and RunManager.run_time <= 0.05:
		_reset_run_anim_flags()


func _on_player_healed(amount: int, _current_hp: int, _max_hp: int) -> void:
	if amount <= 0 or _is_dead or RunManager.run_state != RunManager.RunState.PLAYING:
		return
	var parent := get_parent()
	if parent != null:
		_AtmosphereFxBuilder.spawn_burst(parent, HEAL_FX_JSON_PATH, global_position, _state.facing, 0.58, 4, Color(0.90, 1.0, 0.85, 0.92))
	if not _played_first_heal_recover:
		_played_first_heal_recover = true
		play_injured_recover_anim()


func _reset_run_anim_flags() -> void:
	_played_first_heal_recover = false
	_override_anim_name = ""
	_override_anim_timer = 0.0
	_active_attack_anim = ""
	_paused_by_freeze = false


func play_interact_anim() -> void:
	if _is_dead or animated_sprite == null or animated_sprite.sprite_frames == null:
		return
	if not animated_sprite.sprite_frames.has_animation("interact"):
		return
	if _state.state != _PlayerStateMachine.State.IDLE and _state.state != _PlayerStateMachine.State.RUN:
		return
	_start_override_anim("interact")


func play_injured_recover_anim() -> void:
	if _is_dead or animated_sprite == null or animated_sprite.sprite_frames == null:
		return
	if not animated_sprite.sprite_frames.has_animation("injured_recover"):
		return
	if _state.state != _PlayerStateMachine.State.IDLE and _state.state != _PlayerStateMachine.State.RUN:
		return
	_start_override_anim("injured_recover")


func _start_override_anim(anim_name: String) -> void:
	var frames := animated_sprite.sprite_frames
	if frames == null or not frames.has_animation(anim_name):
		return
	var count := maxi(1, frames.get_frame_count(anim_name))
	var fps := maxf(1.0, frames.get_animation_speed(anim_name))
	_override_anim_name = anim_name
	_override_anim_timer = float(count) / fps
	animated_sprite.animation = anim_name
	animated_sprite.frame = 0
	animated_sprite.play(anim_name)


func _handle_events(res: _PlayerStateMachine.StepResult) -> void:
	for ev in res.events:
		match ev:
			"jumped":
				_land_anim_timer = 0.0
				_jump_anticipation_timer = 0.055
				_visual_squash = _JuiceEffects.compute_squash_target("jumped")
				_spawn_sparks("dust", 0.0, Vector2(0.0, -2.0))
				_play_sfx("jump")
			"double_jumped":
				_land_anim_timer = 0.0
				_jump_anticipation_timer = 0.0
				_visual_squash = _JuiceEffects.compute_squash_target("double_jumped")
				_spawn_sparks("dust", 0.0, Vector2(0.0, -2.0))
				_play_sfx("double_jump")
			"dodged":
				_land_anim_timer = 0.0
				_dodge_afterimage_timer = 0.0
				_visual_squash = _JuiceEffects.compute_squash_target("dodged")
				_spawn_sparks("dust", float(res.next_facing), Vector2(0.0, -2.0))
				_play_sfx("dodge")
			"dodge_finished":
				var mut_mods: Dictionary = RunManager.get_mutation_modifiers() if RunManager.has_method("get_mutation_modifiers") else {}
				if int(mut_mods.get("heal_on_crit_or_post_dodge_kill", 0)) > 0:
					_post_dodge_kill_timer = 2.0
			"attack_started":
				_land_anim_timer = 0.0
				_override_anim_name = ""
				_override_anim_timer = 0.0
				_attack_squash_phase = "windup"
				_visual_squash = _JuiceEffects.compute_squash_target("attack_windup")
				_hit_targets_this_swing.clear()
				_swing_triggered_feedback = false
				var step_idx := res.attack_step_index
				if step_idx == 0:
					_combo_had_hit = false
				if step_idx >= 0 and step_idx < _config.weapon_steps.size():
					_active_step_cfg = _config.weapon_steps[step_idx]
				else:
					_active_step_cfg = {}
				_active_attack_anim = _resolve_attack_anim_name(step_idx)
				if not _active_attack_anim.is_empty():
					animated_sprite.animation = _active_attack_anim
					animated_sprite.frame = 0
					animated_sprite.play(_active_attack_anim)
				elif animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation("attack_windup"):
					animated_sprite.play("attack_windup")
				elif animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation("attack"):
					animated_sprite.animation = "attack"
					animated_sprite.frame = 0
					animated_sprite.pause()
			"attack_fx_started":
				_attack_squash_phase = "active"
				_visual_squash = _JuiceEffects.compute_squash_target("attack_active")
				if _config.weapon_type != "ranged":
					_trigger_weapon_slash_fx(res.next_facing, res.attack_step_index)
					_play_weapon_attack_sfx()
			"ranged_fire":
				_fire_crossbow_bolt(res.next_facing)
				_play_sfx("attack_ranged")
			"attack_hit":
				# GĐ0 fallback if weapon_steps empty
				if _config.weapon_steps.is_empty():
					_trigger_camera_shake(
						_config.combat_timing.shake_amp,
						_config.combat_timing.shake_duration
					)
			"attack_finished":
				_attack_squash_phase = ""
				_active_attack_anim = ""
				_hide_slash_fx()


func _process_melee_hitbox(res: _PlayerStateMachine.StepResult) -> void:
	if melee_hitbox == null or melee_hitbox_shape == null:
		return
	if _state.state != _PlayerStateMachine.State.ATTACK or res.attack_phase != "active" or _config.weapon_type == "ranged":
		return
	if res.is_frozen:
		return

	var box_size: Vector2 = _active_step_cfg.get("hitbox_size", _weapon_data.get("hitbox_size", Vector2(44.0, 32.0)))
	var rect_shape := melee_hitbox_shape.shape as RectangleShape2D
	if rect_shape != null:
		rect_shape.size = box_size
	melee_hitbox.position = Vector2(float(_state.facing) * (box_size.x * 0.5 + 4.0), -18.0)

	var candidates: Array[Node] = []
	for area in melee_hitbox.get_overlapping_areas():
		if area.is_in_group("breakable_in_strong_torch") and area.has_method("shatter_by_player"):
			if RunManager.get_torch_tier() == RunManager.TorchTier.STRONG:
				area.call("shatter_by_player")
		var enemy := _resolve_enemy_from_node(area)
		if enemy != null and not (enemy in candidates):
			candidates.append(enemy)
	for body in melee_hitbox.get_overlapping_bodies():
		var enemy := _resolve_enemy_from_node(body)
		if enemy != null and not (enemy in candidates):
			candidates.append(enemy)

	for enemy in candidates:
		if enemy in _hit_targets_this_swing:
			continue
		_hit_targets_this_swing.append(enemy)
		_apply_melee_hit_to_enemy(enemy)


func _apply_melee_hit_to_enemy(enemy: Node) -> void:
	var base_dmg := int(_active_step_cfg.get("damage", 14))
	var step_idx := _state.combo_step
	var is_finisher := _config.weapon_steps.size() > 1 and step_idx == _config.weapon_steps.size() - 1
	var is_crit := false

	# Song Đao Bóng Tối (index 2): Crit x1.75 on backstab, within 0.6s after dodge, or finisher after combo hit
	if _config.weapon_index == 2:
		var enemy_2d := enemy as Node2D
		var is_backstab := false
		if enemy_2d != null and "facing" in enemy:
			var e_facing := int(enemy.get("facing"))
			is_backstab = ((enemy_2d.global_position.x - global_position.x) * float(e_facing) > 0.0) and (_state.facing == e_facing)
		var is_post_dodge := _state.post_dodge_crit_timer > 0.0
		var is_combo_crit := bool(_active_step_cfg.get("auto_crit_on_combo_hit", false)) and _combo_had_hit
		if is_backstab or is_post_dodge or is_combo_crit:
			is_crit = true
			base_dmg = roundi(float(base_dmg) * float(_weapon_data.get("crit_multiplier", 1.75)))
			if is_post_dodge:
				_state.post_dodge_crit_timer = 0.0

	var is_real_enemy := enemy.is_in_group("enemies")
	var dmg_mult := 1.0 + float(RunManager.get("shop_damage_bonus_pct")) if RunManager.get("shop_damage_bonus_pct") != null else 1.0
	if is_real_enemy and _retaliation_empower_timer > 0.0:
		var mut_mods: Dictionary = RunManager.get_mutation_modifiers() if RunManager.has_method("get_mutation_modifiers") else {}
		dmg_mult *= float(mut_mods.get("retaliation_dmg_mult", 1.35))
		_retaliation_empower_timer = 0.0
	base_dmg = maxi(1, roundi(float(base_dmg) * dmg_mult))

	var knockback_px := float(_active_step_cfg.get("knockback_px", float(_active_step_cfg.get("push", 1.2)) * 10.0))
	var pop_up_vy := float(_active_step_cfg.get("pop_up_vy", 0.0))
	var hit_stop := float(_active_step_cfg.get("hit_stop", 0.05))
	var interrupts_windup := bool(_active_step_cfg.get("interrupts_windup", _weapon_data.get("interrupts_windup", false))) or is_finisher
	var poise_dmg := int(_active_step_cfg.get("poise_damage", 1 if (_config.weapon_index == 3 or _config.weapon_index == 4 or is_finisher) else 0))

	var hit_payload := {
		"damage": base_dmg,
		"source_pos": global_position,
		"knockback_px": knockback_px,
		"pop_up_vy": pop_up_vy,
		"hit_stop": hit_stop,
		"is_crit": is_crit,
		"interrupts_windup": interrupts_windup,
		"poise_damage": poise_dmg,
	}
	if float(_active_step_cfg.get("burn_duration", 0.0)) > 0.0:
		hit_payload["applies_burn"] = true
		hit_payload["burn_dps"] = float(_active_step_cfg.get("burn_damage_per_sec", 4.0))
		hit_payload["burn_duration"] = float(_active_step_cfg.get("burn_duration", 3.0))
		hit_payload["burn_lit_duration"] = float(_active_step_cfg.get("burn_lit_duration", 2.0))
		hit_payload["burn_lit_dmg_mult"] = float(_active_step_cfg.get("burn_lit_dmg_mult", 1.25))

	var hit_res: Variant = enemy.call("take_hit", hit_payload)
	var hit_accepted := not (hit_res is Dictionary and not bool((hit_res as Dictionary).get("hit", true)))
	if not hit_accepted:
		_play_sfx("hit_blocked")
	elif enemy.is_in_group("bosses") or enemy.get("is_elite") == true:
		_play_sfx("hit_boss")
	elif is_crit:
		_play_sfx("hit_crit")
	else:
		_play_sfx("hit_enemy")
	if is_real_enemy and hit_res is Dictionary:
		var killed := bool((hit_res as Dictionary).get("killed", false))
		if is_crit or (killed and _post_dodge_kill_timer > 0.0):
			_try_trigger_bloodlust_pact()

	if _config.weapon_index == 0 and is_finisher and hit_accepted:
		var impact_offset := Vector2(float(_state.facing) * 26.0, -16.0)
		var impact_node := enemy as Node2D
		if impact_node != null:
			impact_offset = (impact_node.global_position - global_position) + Vector2(0.0, -16.0)
		_spawn_sparks("crit", float(_state.facing), impact_offset, 1.5)
		_spawn_sparks("fire", float(_state.facing), impact_offset, 1.5)

	_combo_had_hit = true

	if not _swing_triggered_feedback:
		_swing_triggered_feedback = true
		var target_only := bool(_active_step_cfg.get("hit_stop_target_only", false))
		if hit_stop > 0.0 and not target_only:
			_state.hit_stop_timer = hit_stop
		var shake_amp := float(_active_step_cfg.get("shake_amp", 1.5))
		var shake_dur := float(_active_step_cfg.get("shake_duration", 0.12))
		if is_crit:
			shake_amp = maxf(shake_amp, 2.2)
		_trigger_camera_shake(shake_amp, shake_dur)


func _fire_crossbow_bolt(facing: int) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var bolt := _PlayerBoltScene.instantiate()
	bolt.global_position = global_position + Vector2(float(facing) * 12.0, -20.0)
	parent.add_child(bolt)
	var dmg := int(_active_step_cfg.get("damage", 22))
	var shop_bonus := float(RunManager.get("shop_damage_bonus_pct")) if RunManager.get("shop_damage_bonus_pct") != null else 0.0
	var dmg_mult := 1.0 + shop_bonus
	if _retaliation_empower_timer > 0.0:
		var mut_mods: Dictionary = RunManager.get_mutation_modifiers() if RunManager.has_method("get_mutation_modifiers") else {}
		dmg_mult *= float(mut_mods.get("retaliation_dmg_mult", 1.35))
		_retaliation_empower_timer = 0.0
	dmg = maxi(1, roundi(float(dmg) * dmg_mult))
	var spd := float(_weapon_data.get("projectile_speed", 380.0))
	var rng := float(_weapon_data.get("projectile_range", 360.0))
	var hstop := float(_active_step_cfg.get("hit_stop", 0.04))
	if bolt.has_method("configure"):
		bolt.call("configure", facing, dmg, spd, rng, hstop)
	_trigger_camera_shake(
		float(_active_step_cfg.get("shake_amp", 1.0)),
		float(_active_step_cfg.get("shake_duration", 0.08))
	)


func _resolve_enemy_from_node(node: Node) -> Node:
	if node == null:
		return null
	if (node.is_in_group("enemies") or node.is_in_group("hittables")) and node.has_method("take_hit"):
		return node
	var p := node.get_parent()
	if p != null and (p.is_in_group("enemies") or p.is_in_group("hittables")) and p.has_method("take_hit"):
		return p
	return null


func _tick_mutation_timers(delta: float) -> void:
	_post_dodge_kill_timer = maxf(0.0, _post_dodge_kill_timer - delta)
	_bloodlust_heal_cd = maxf(0.0, _bloodlust_heal_cd - delta)
	_bloodlust_speed_timer = maxf(0.0, _bloodlust_speed_timer - delta)
	_retaliation_cd = maxf(0.0, _retaliation_cd - delta)
	_retaliation_empower_timer = maxf(0.0, _retaliation_empower_timer - delta)

	if _bloodlust_speed_timer > 0.0:
		var mut_mods: Dictionary = RunManager.get_mutation_modifiers() if RunManager.has_method("get_mutation_modifiers") else {}
		_config.max_run_speed = _base_max_run_speed * float(mut_mods.get("move_speed_mult", 1.15))
	else:
		_config.max_run_speed = _base_max_run_speed


func _try_trigger_bloodlust_pact() -> void:
	if not RunManager.has_method("get_mutation_modifiers"):
		return
	var mut_mods: Dictionary = RunManager.get_mutation_modifiers()
	var heal_amt := int(mut_mods.get("heal_on_crit_or_post_dodge_kill", 0))
	if heal_amt <= 0:
		return
	_bloodlust_speed_timer = 2.0
	if _bloodlust_heal_cd <= 0.0:
		_bloodlust_heal_cd = 1.5
		if RunManager.has_method("heal_player"):
			RunManager.call("heal_player", heal_amt)
		_spawn_sparks("fire", 0.0)


func _try_trigger_ashen_retaliation() -> void:
	if _retaliation_cd > 0.0 or not RunManager.has_method("get_mutation_modifiers"):
		return
	var mut_mods: Dictionary = RunManager.get_mutation_modifiers()
	var nova_dmg := int(mut_mods.get("perfect_dodge_nova_damage", 0))
	if nova_dmg <= 0:
		return
	_retaliation_cd = 3.0
	_retaliation_empower_timer = 1.5
	_spawn_sparks("fire", 0.0)
	var parent := get_parent()
	if parent != null:
		var ring_fx := _PixelfxBurstScene.instantiate()
		ring_fx.global_position = global_position
		parent.add_child(ring_fx)
		if ring_fx.has_method("play_fx"):
			ring_fx.call("play_fx", FIRE_RING_JSON_PATH, 1, 0.55)
	_trigger_camera_shake(2.4, 0.14)
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var e2d := node as Node2D
		if e2d != null and global_position.distance_to(e2d.global_position) <= 44.0:
			if e2d.has_method("take_hit"):
				e2d.call("take_hit", {
					"damage": nova_dmg,
					"source_pos": global_position,
					"knockback_px": 18.0,
					"hit_stop": 0.04,
					"is_crit": false,
					"interrupts_windup": false,
					"poise_damage": 0,
				})
			if e2d.has_method("apply_stun"):
				e2d.call("apply_stun", 0.40)


func _trigger_weapon_slash_fx(facing: int, step_idx: int) -> void:
	slash_fx_sprite.flip_h = facing < 0
	slash_fx_sprite.flip_v = false
	slash_fx_sprite.modulate = Color.WHITE
	slash_fx_sprite.scale = Vector2.ONE
	slash_fx_sprite.rotation = 0.0
	slash_fx_sprite.speed_scale = 1.0

	var dir_x := -1.0 if facing < 0 else 1.0

	match _config.weapon_index:
		2:
			# Song Đao Bóng Tối: fx_dagger_slash.png (48x48, pivot 12,24)
			if slash_fx_sprite.sprite_frames != null and slash_fx_sprite.sprite_frames.has_animation("dagger_slash"):
				slash_fx_sprite.offset = _PixelfxLoader.compute_offset_for_pivot(Vector2i(48, 48), Vector2(12, 24), facing, true)
				slash_fx_sprite.position = Vector2(0.0, -18.0)
				slash_fx_sprite.flip_v = (step_idx == 1)
				if step_idx == 3:
					slash_fx_sprite.scale = Vector2(1.25, 1.25)
					slash_fx_sprite.speed_scale = 0.85
				else:
					slash_fx_sprite.scale = Vector2(0.95, 0.95)
					slash_fx_sprite.speed_scale = 1.25
				slash_fx_sprite.visible = true
				slash_fx_sprite.frame = 0
				slash_fx_sprite.play("dagger_slash")
				return
		3:
			# Rìu Phán Xử: fx_axe_cleave.png (64x64, pivot 16,48)
			if slash_fx_sprite.sprite_frames != null and slash_fx_sprite.sprite_frames.has_animation("axe_cleave"):
				slash_fx_sprite.offset = _PixelfxLoader.compute_offset_for_pivot(Vector2i(64, 64), Vector2(16, 48), facing, true)
				slash_fx_sprite.position = Vector2.ZERO
				slash_fx_sprite.scale = Vector2(1.15, 1.15) if step_idx == 1 else Vector2(0.95, 0.95)
				slash_fx_sprite.speed_scale = 0.95 if step_idx == 1 else 1.15
				slash_fx_sprite.visible = true
				slash_fx_sprite.frame = 0
				slash_fx_sprite.play("axe_cleave")
				return
		4:
			# Đại Kiếm Lửa Ngục (Blueprint #1): pixelfx heavy-cleave.json/.png (208x116, weighted arc center dy=+22.2)
			if slash_fx_sprite.sprite_frames != null and slash_fx_sprite.sprite_frames.has_animation("heavy_cleave") and bool(_heavy_cleave_spec.get("ok", false)):
				slash_fx_sprite.offset = Vector2(dir_x * 26.0, 0.0)
				if step_idx == 0:
					slash_fx_sprite.position = Vector2(dir_x * 10.0, -2.0)
					slash_fx_sprite.scale = Vector2(0.66, 0.66)
					slash_fx_sprite.flip_v = true
					slash_fx_sprite.speed_scale = 1.8
				else:
					slash_fx_sprite.position = Vector2(dir_x * 10.0, -32.0)
					slash_fx_sprite.scale = Vector2(0.78, 0.78)
					slash_fx_sprite.flip_v = false
					slash_fx_sprite.speed_scale = 1.5
				slash_fx_sprite.modulate = Color.WHITE
				slash_fx_sprite.visible = true
				slash_fx_sprite.frame = 0
				slash_fx_sprite.play("heavy_cleave")
				return

	# Default / Kiếm Gác Ngục (0): sword-slash pixelfx (136x104, arc weighted center +6.3, +5.9 from frame center)
	# Position the sprite around sword/chest height (y ≈ -18..-16) with small local offset so neither
	# unflipped nor flip_v arcs get double-offset above the head (y < -35).
	if not bool(_slash_spec.get("ok", false)):
		return
	slash_fx_sprite.position = Vector2(dir_x * 18.0, -16.0)
	slash_fx_sprite.offset = Vector2(dir_x * 4.0, -4.0)
	if not _config.weapon_steps.is_empty():
		match step_idx:
			0:
				# combo1: Hoành Trảm (chém ngang)
				slash_fx_sprite.position = Vector2(dir_x * 18.0, -16.0)
				slash_fx_sprite.offset = Vector2(dir_x * 4.0, -4.0)
				slash_fx_sprite.scale = Vector2(0.80, 0.80)
				slash_fx_sprite.speed_scale = 2.5
			1:
				# combo2: Nghịch Thăng (chém chéo từ dưới lên -> flip_v với offset.y dương để không bị đẩy lên đầu)
				slash_fx_sprite.position = Vector2(dir_x * 18.0, -16.0)
				slash_fx_sprite.offset = Vector2(dir_x * 4.0, 4.0)
				slash_fx_sprite.flip_v = true
				slash_fx_sprite.scale = Vector2(0.84, 0.84)
				slash_fx_sprite.speed_scale = 2.5
			2:
				# combo3: Tật Đột (đâm thẳng kéo dẹt ngang)
				slash_fx_sprite.position = Vector2(dir_x * 22.0, -16.0)
				slash_fx_sprite.offset = Vector2(dir_x * 4.0, -4.0)
				slash_fx_sprite.scale = Vector2(0.92, 0.58)
				slash_fx_sprite.speed_scale = 2.6
			3:
				# combo4: Trực Phách (chém dọc từ trên xuống)
				slash_fx_sprite.position = Vector2(dir_x * 18.0, -18.0)
				slash_fx_sprite.offset = Vector2(dir_x * 4.0, -4.0)
				slash_fx_sprite.rotation = dir_x * 0.22
				slash_fx_sprite.scale = Vector2(0.88, 1.05)
				slash_fx_sprite.speed_scale = 2.2
			4:
				# combo5: Tà Liệt (bổ chéo nặng 45°)
				slash_fx_sprite.position = Vector2(dir_x * 20.0, -16.0)
				slash_fx_sprite.offset = Vector2(dir_x * 4.0, -4.0)
				slash_fx_sprite.rotation = dir_x * 0.14
				slash_fx_sprite.scale = Vector2(0.96, 0.96)
				slash_fx_sprite.modulate = Color("#ffd2a6")
				slash_fx_sprite.speed_scale = 1.8
			5:
				# combo6: Tuyệt Mệnh Trảm (đòn kết liễu toàn lực)
				slash_fx_sprite.position = Vector2(dir_x * 24.0, -17.0)
				slash_fx_sprite.offset = Vector2(dir_x * 4.0, -4.0)
				slash_fx_sprite.scale = Vector2(1.22, 1.22)
				slash_fx_sprite.modulate = Color("#ffcf86")
				slash_fx_sprite.speed_scale = 0.95
				if _config.weapon_index == 0:
					var fx_parent := get_parent()
					if fx_parent != null:
						_AtmosphereFxBuilder.spawn_burst(
							fx_parent,
							SWORD_COMBO_FX_JSON_PATH,
							global_position + Vector2(dir_x * 20.0, -16.0),
							facing,
							0.44,
							3,
							Color(1.0, 0.92, 0.78, 0.92)
						)
			_:
				slash_fx_sprite.scale = Vector2(1.0, 1.0)
				slash_fx_sprite.speed_scale = 1.0
	slash_fx_sprite.visible = true
	slash_fx_sprite.frame = 0
	slash_fx_sprite.play(_slash_anim_name)


func _hide_slash_fx() -> void:
	if slash_fx_sprite == null:
		return
	slash_fx_sprite.stop()
	slash_fx_sprite.visible = false


func _on_slash_fx_finished() -> void:
	slash_fx_sprite.visible = false


func _resolve_attack_anim_name(step_idx: int) -> String:
	if animated_sprite == null or animated_sprite.sprite_frames == null:
		return ""
	var frames := animated_sprite.sprite_frames
	if not is_on_floor() and frames.has_animation("air_attack"):
		return "air_attack"
	var combo_names := ["combo1", "combo2", "combo3", "combo4", "combo5", "combo6"]
	var candidate: String = combo_names[clampi(step_idx, 0, combo_names.size() - 1)]
	if frames.has_animation(candidate):
		return candidate
	for fallback in ["combo3", "combo1"]:
		if frames.has_animation(fallback):
			return fallback
	return ""


func _update_visuals(res: _PlayerStateMachine.StepResult) -> void:
	animated_sprite.flip_h = _state.facing < 0
	_update_lantern_visual()
	var frames := animated_sprite.sprite_frames

	if res.is_frozen:
		if animated_sprite.is_playing():
			animated_sprite.pause()
			_paused_by_freeze = true
		if slash_fx_sprite.visible:
			slash_fx_sprite.pause()
		_was_frozen = true
		return
	elif _was_frozen:
		_was_frozen = false
		if _paused_by_freeze:
			_paused_by_freeze = false
			if not _is_dead and _state.state == _PlayerStateMachine.State.ATTACK:
				animated_sprite.play()
		if slash_fx_sprite.visible:
			slash_fx_sprite.play()

	if _state.state != _PlayerStateMachine.State.IDLE:
		_override_anim_name = ""
		_override_anim_timer = 0.0

	match _state.state:
		_PlayerStateMachine.State.IDLE:
			if not _override_anim_name.is_empty() and _override_anim_timer > 0.0 and frames != null and frames.has_animation(_override_anim_name):
				_play_if_needed(_override_anim_name)
			elif _land_anim_timer > 0.0 and frames != null and frames.has_animation("land"):
				_play_if_needed("land")
			else:
				_play_if_needed("idle")
		_PlayerStateMachine.State.RUN:
			_land_anim_timer = 0.0
			if frames != null and frames.has_animation("walk") and absf(velocity.x) < _config.max_run_speed * 0.55:
				_play_if_needed("walk")
			else:
				_play_if_needed("run")
		_PlayerStateMachine.State.JUMP:
			if _jump_anticipation_timer > 0.0 and frames != null and frames.has_animation("jump_anticipation"):
				_play_if_needed("jump_anticipation")
			elif frames != null and frames.has_animation("jump_up"):
				_play_if_needed("jump_up")
			else:
				_play_if_needed("jump")
		_PlayerStateMachine.State.FALL:
			_play_if_needed("fall")
		_PlayerStateMachine.State.DODGE:
			if frames != null and frames.has_animation("dodge"):
				_play_if_needed("dodge")
			else:
				_play_if_needed("dash")
		_PlayerStateMachine.State.HURT:
			if frames != null and frames.has_animation("hurt"):
				_play_if_needed("hurt")
			else:
				if animated_sprite.animation != "dodge":
					animated_sprite.animation = "dodge"
				animated_sprite.pause()
				animated_sprite.frame = 0
		_PlayerStateMachine.State.ATTACK:
			if not _active_attack_anim.is_empty() and frames != null and frames.has_animation(_active_attack_anim):
				_play_if_needed(_active_attack_anim)
			elif frames != null and frames.has_animation("attack_windup"):
				match res.attack_phase:
					"windup":
						_play_if_needed("attack_windup")
					"active", "hit_stop":
						_play_if_needed("attack_strike")
					_:
						_play_if_needed("attack_recovery")
			else:
				if animated_sprite.animation != "attack":
					animated_sprite.animation = "attack"
				animated_sprite.pause()
				animated_sprite.frame = res.attack_frame


func _play_if_needed(anim_name: String) -> void:
	if animated_sprite == null or animated_sprite.sprite_frames == null:
		return
	if not animated_sprite.sprite_frames.has_animation(anim_name):
		return
	if animated_sprite.animation != anim_name or (animated_sprite.sprite_frames.get_animation_loop(anim_name) and not animated_sprite.is_playing()):
		animated_sprite.play(anim_name)


func _update_juice_timers(delta: float, res: _PlayerStateMachine.StepResult, pre_move_vy: float) -> void:
	_cape_elapsed += delta
	_land_anim_timer = maxf(0.0, _land_anim_timer - delta)
	_jump_anticipation_timer = maxf(0.0, _jump_anticipation_timer - delta)
	if _override_anim_timer > 0.0:
		_override_anim_timer = maxf(0.0, _override_anim_timer - delta)
		if _override_anim_timer <= 0.0:
			_override_anim_name = ""

	var on_floor := is_on_floor()
	if not _was_on_floor and on_floor:
		var impact_vy := maxf(pre_move_vy, _prev_vy)
		_visual_squash = _JuiceEffects.compute_squash_target("landed", impact_vy)
		_land_anim_timer = 0.12
		_spawn_sparks("dust", 0.0, Vector2(0.0, -1.0))
		if impact_vy >= 130.0:
			_play_sfx("land")
	_was_on_floor = on_floor
	_prev_vy = pre_move_vy

	if _state.state == _PlayerStateMachine.State.RUN and on_floor:
		if _prev_facing != _state.facing:
			_spawn_sparks("dust", float(-_state.facing), Vector2(0.0, -1.0))
		_run_dust_timer += delta
		if _run_dust_timer >= 0.22:
			_run_dust_timer = 0.0
			_spawn_sparks("dust", float(_state.facing), Vector2(0.0, -1.0))
	else:
		_run_dust_timer = 0.12
	_prev_facing = _state.facing

	if _state.state == _PlayerStateMachine.State.DODGE:
		_dodge_afterimage_timer += delta
		if _dodge_afterimage_timer >= 0.055:
			_dodge_afterimage_timer = 0.0
			_spawn_dodge_afterimage()

	_visual_squash = _JuiceEffects.step_squash(_visual_squash, delta, 14.0)
	if visual_pivot != null:
		visual_pivot.scale = _visual_squash
	if cape_trail != null:
		cape_trail.points = _JuiceEffects.compute_cape_points(_state.facing, velocity, _cape_elapsed)
	_update_lantern_visual()


func _update_lantern_visual() -> void:
	if lantern_sprite == null:
		return
	var dir_x := -1.0 if _state.facing < 0 else 1.0
	lantern_sprite.flip_h = _state.facing < 0
	var bob := sin(_cape_elapsed * 6.5) * 0.45
	lantern_sprite.position = Vector2(-dir_x * 5.0, -13.0 + bob)

	var tier := _last_torch_tier
	if is_instance_valid(RunManager) and RunManager.has_method("get_torch_tier"):
		tier = int(RunManager.call("get_torch_tier"))

	var flicker := 1.0 + sin(_cape_elapsed * 13.0) * 0.06 + cos(_cape_elapsed * 21.0) * 0.04
	match tier:
		2:
			lantern_sprite.modulate = Color(1.22 * flicker, 0.90 * flicker, 0.48 * flicker, 1.0)
		1:
			var dim_f := 0.92 + sin(_cape_elapsed * 9.0) * 0.06
			lantern_sprite.modulate = Color(0.84 * dim_f, 0.50 * dim_f, 0.24 * dim_f, 0.90)
		_:
			lantern_sprite.modulate = Color(0.24, 0.24, 0.30, 0.72)


func _spawn_dodge_afterimage() -> void:
	if animated_sprite == null or animated_sprite.sprite_frames == null:
		return
	var parent := get_parent()
	if parent == null:
		return
	var tex := animated_sprite.sprite_frames.get_frame_texture(animated_sprite.animation, animated_sprite.frame)
	if tex == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.centered = true
	ghost.offset = animated_sprite.offset
	ghost.flip_h = animated_sprite.flip_h
	ghost.global_position = global_position
	ghost.z_index = 0
	ghost.modulate = Color(0.18, 0.90, 0.77, 0.48)
	parent.add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.16)
	tw.tween_callback(ghost.queue_free)


func _update_hurt_and_invuln_visuals(delta: float) -> void:
	if _hurt_flash_timer > 0.0:
		_hurt_flash_timer = maxf(0.0, _hurt_flash_timer - delta)
		animated_sprite.modulate = Color(1.0, 0.35, 0.35, 1.0)
	elif _state.invuln_timer > 0.0:
		if _state.state == _PlayerStateMachine.State.DODGE:
			animated_sprite.modulate = Color(0.55, 0.95, 0.90, 0.72)
		else:
			var blink := 0.38 if int(_state.invuln_timer * 20.0) % 2 == 0 else 1.0
			animated_sprite.modulate = Color(1.0, 1.0, 1.0, blink)
	else:
		animated_sprite.modulate = Color.WHITE


func _update_soft_shadow() -> void:
	if soft_shadow == null or floor_ray == null:
		return
	floor_ray.force_raycast_update()
	if not floor_ray.is_colliding():
		soft_shadow.visible = false
		return

	var hit_point := floor_ray.get_collision_point()
	var height := maxf(0.0, hit_point.y - global_position.y)
	var t := clampf(height / 96.0, 0.0, 1.0)
	var shadow_scale := lerpf(1.0, 0.45, t)
	var shadow_alpha := lerpf(0.9, 0.22, t)

	soft_shadow.visible = true
	soft_shadow.global_position = Vector2(global_position.x, hit_point.y - 1.0)
	soft_shadow.scale = Vector2(shadow_scale, shadow_scale)
	soft_shadow.modulate = Color(1.0, 1.0, 1.0, shadow_alpha)


func _trigger_camera_shake(amp: float, duration: float) -> void:
	_shake_amp = maxf(_shake_amp if _shake_time_left > 0.0 else 0.0, amp)
	_shake_duration = maxf(0.01, duration)
	_shake_time_left = _shake_duration


func _update_camera_shake(delta: float) -> void:
	if camera == null:
		return
	if _shake_time_left <= 0.0:
		camera.offset = Vector2.ZERO
		return
	_shake_time_left = maxf(0.0, _shake_time_left - delta)
	var decay := _shake_time_left / _shake_duration
	var cur_amp := _shake_amp * decay
	camera.offset = Vector2(
		_rng.randf_range(-cur_amp, cur_amp),
		_rng.randf_range(-cur_amp, cur_amp)
	)


func _spawn_damage_number(amount: int, is_crit: bool, is_player_dmg: bool, is_light: bool) -> void:
	var root := get_parent()
	if root == null:
		return
	var num := _DamageNumberScene.instantiate()
	num.global_position = global_position + Vector2(0, -34)
	root.add_child(num)
	if num.has_method("setup"):
		num.call("setup", amount, is_crit, is_player_dmg, is_light)


func _spawn_sparks(preset: String, dir_x: float, local_offset: Vector2 = Vector2(0, -14), count_mult: float = 1.0) -> void:
	var root := get_parent()
	if root == null:
		return
	var fx := _HitSparksScene.instantiate()
	fx.global_position = global_position + local_offset
	root.add_child(fx)
	if fx.has_method("burst"):
		fx.call("burst", preset, dir_x, count_mult)


func _update_debug_hud(res: _PlayerStateMachine.StepResult) -> void:
	if state_label == null or (debug_hud != null and not debug_hud.visible):
		return
	var st_name := _PlayerStateMachine.state_name(_state.state)
	var dir_str := "R" if _state.facing >= 0 else "L"
	var phase_str := res.attack_phase if not res.attack_phase.is_empty() else "-"
	var freeze_tag := " [HIT-STOP]" if res.is_frozen else ""
	var w_name := str(_weapon_data.get("name_vi", "Kiếm Gác Ngục"))
	state_label.text = "%s | %s%s | Dir:%s | Step:%d | Phase:%s" % [
		w_name,
		st_name,
		freeze_tag,
		dir_str,
		_state.combo_step + 1,
		phase_str,
	]


func _play_weapon_attack_sfx() -> void:
	match _config.weapon_index:
		2:
			_play_sfx("attack_dagger")
		3:
			_play_sfx("attack_axe")
		4:
			_play_sfx("attack_heavy")
		_:
			_play_sfx("attack_sword")


func _play_sfx(sfx_id: String, pitch_jitter: float = 0.06) -> void:
	if not is_inside_tree():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_id, pitch_jitter)
