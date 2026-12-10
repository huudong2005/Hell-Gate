extends CharacterBody2D

## CharacterBody2D adapter for GĐ5 Blasphemous-inspired gameplay:
## - 1 Sword (Warden's Rusted Blade, 6-hit combo) + 4 Sword Skill branches (T1/T2)
## - Fervour, 3 Prayers (Pillar of Light, Twin Lightning, Aegis 3s invuln), Beads/Hearts modifiers, Bile Flasks
## - Parry -> Riposte Stun -> Execution (+25 Fervour, bonus Cells, Bead heal)
## - Heavy/crisp Blasphemous movement + double-jump + low Slide (16px hitbox) + Ledge Grab + Wall Climb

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
const PURPLE_IMPACT_JSON_PATH := "res://art/fx/purple_impact.json"
const PURPLE_IMPACT_PNG_PATH := "res://art/fx/purple_impact.png"
const FIRE_RING_JSON_PATH := "res://fx/fire-ring.json"
const FLAME_PILLAR_JSON_PATH := "res://fx/flame-pillar.json"
const HEAL_FX_JSON_PATH := "res://fx/heal.json"
const SOUL_RISE_FX_JSON_PATH := "res://fx/soul-rise.json"
const SWORD_COMBO_FX_JSON_PATH := "res://fx/sword-combo.json"

const BODY_SIZE_NORMAL := Vector2(14.0, 30.0)
const BODY_POS_NORMAL := Vector2(0.0, -15.0)
const HURTBOX_SIZE_NORMAL := Vector2(14.0, 34.0)
const HURTBOX_POS_NORMAL := Vector2(0.0, -17.0)
const SLIDE_BOX_SIZE := Vector2(14.0, 16.0)
const SLIDE_BOX_POS := Vector2(0.0, -8.0)

const PARRY_WINDOW_DURATION := 0.22
const PARRY_RECOVERY_DURATION := 0.25
const PARRY_COOLDOWN_DURATION := 0.45
const PARRY_SUCCESS_COOLDOWN := 0.15
const EXECUTION_RANGE_PX := 56.0
const RIPOSTE_RANGE_PX := 64.0
const WALL_CLIMB_SPEED := 75.0
const WALL_JUMP_VX := 205.0
const WALL_JUMP_VY := -342.0
const LEDGE_GRAB_CANCEL_VX_AWAY := 165.0
const LEDGE_GRAB_CANCEL_VX_NEUTRAL := 95.0
const LEDGE_GRAB_CANCEL_VY := -318.0
const CHARGE_HOLD_START_SEC := 0.14

@export var camera_limit_left: int = 0
@export var camera_limit_right: int = 768
@export var camera_limit_top: int = 0
@export var camera_limit_bottom: int = 270
@export var show_debug_hud: bool = true

@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var visual_pivot: Node2D = $VisualPivot
@onready var animated_sprite: AnimatedSprite2D = $VisualPivot/AnimatedSprite2D
@onready var cape_trail: Line2D = $VisualPivot/CapeTrail
@onready var soft_shadow: Sprite2D = $SoftShadow
@onready var floor_ray: RayCast2D = $FloorRayCast
@onready var ledge_chest_ray: RayCast2D = get_node_or_null("LedgeChestRay") as RayCast2D
@onready var ledge_head_ray: RayCast2D = get_node_or_null("LedgeHeadRay") as RayCast2D
@onready var climb_detector: Area2D = get_node_or_null("ClimbDetector") as Area2D
@onready var slash_fx_sprite: AnimatedSprite2D = $SlashFxSprite
@onready var melee_hitbox: Area2D = $MeleeHitbox
@onready var melee_hitbox_shape: CollisionShape2D = $MeleeHitbox/CollisionShape2D
@onready var player_hurtbox: Area2D = $PlayerHurtbox
@onready var player_hurtbox_shape: CollisionShape2D = $PlayerHurtbox/CollisionShape2D
@onready var torch_light: PointLight2D = $TorchLight
@onready var eye_glow_light: PointLight2D = $EyeGlowLight
@onready var camera: Camera2D = $Camera2D
@onready var debug_hud: CanvasLayer = $DebugHud
@onready var state_label: Label = $DebugHud/PanelContainer/MarginContainer/VBoxContainer/StateLabel

var _config: _PlayerStateMachine.Config = _PlayerStateMachine.Config.new()
var _state: _PlayerStateMachine.StateSnapshot = _PlayerStateMachine.StateSnapshot.new()
var _weapon_data: Dictionary = {}
var _slash_spec: Dictionary = {}
var _slash_anim_name: String = "sword-slash"
var _using_purple_impact_fx: bool = false
var _was_frozen: bool = false
var _is_dead: bool = false

var _hit_targets_this_swing: Array[Node] = []
var _swing_triggered_feedback: bool = false
var _combo_had_hit: bool = false
var _fervour_gained_this_swing: float = 0.0
var _active_step_cfg: Dictionary = {}
var _hurt_flash_timer: float = 0.0

var _shake_time_left: float = 0.0
var _shake_duration: float = 0.18
var _shake_amp: float = 2.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _base_max_run_speed: float = 118.0
var _is_slide_hitbox_active: bool = false

# GĐ5 Movement: Ledge Grab & Wall Climb
var is_ledge_grabbing: bool = false
var _ledge_wall_dir: int = 1
var _ledge_grab_cooldown: float = 0.0
var is_wall_climbing: bool = false
var _wall_climb_dir: int = -1
var _wall_climb_cooldown: float = 0.0

# GĐ5 Combat: Parry / Execution / Prayers / 4 Sword Skills
var _parry_window_timer: float = 0.0
var _parry_recovery_timer: float = 0.0
var _parry_cooldown: float = 0.0
var _execution_timer: float = 0.0
var _prayer_cooldown: float = 0.0
var _prayer_cast_timer: float = 0.0
var _prayer_aegis_timer: float = 0.0
var _blood_proj_cooldown: float = 0.0

var is_charging: bool = false
var _attack_hold_time: float = 0.0
var _charge_elapsed: float = 0.0
var _charged_slash_timer: float = 0.0

var is_plunging: bool = false
var _plunge_start_y: float = 0.0
var _plunge_recovery_timer: float = 0.0
var _plunge_hit_targets: Array[Node] = []

var is_dash_striking: bool = false
var _dash_strike_timer: float = 0.0
var _dash_strike_tier: int = 1

# GĐ3 Art Pass & Juice state
var _visual_squash: Vector2 = Vector2.ONE
var _was_on_floor: bool = true
var _prev_vy: float = 0.0
var _prev_facing: int = 1
var _land_anim_timer: float = 0.0
var _jump_anticipation_timer: float = 0.0
var _wall_jump_anim_timer: float = 0.0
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
	_duplicate_dynamic_shapes()
	_setup_player_animations()
	_setup_weapon_fx()
	_setup_hurtbox()
	_apply_camera_limits()
	_bind_torch_light()
	_sync_debug_hud_visibility()

	_apply_weapon(_GameData.get_weapon(0))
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


func _duplicate_dynamic_shapes() -> void:
	if body_collider != null and body_collider.shape != null:
		body_collider.shape = body_collider.shape.duplicate()
	if player_hurtbox_shape != null and player_hurtbox_shape.shape != null:
		player_hurtbox_shape.shape = player_hurtbox_shape.shape.duplicate()
	if melee_hitbox_shape != null and melee_hitbox_shape.shape != null:
		melee_hitbox_shape.shape = melee_hitbox_shape.shape.duplicate()


func _physics_process(delta: float) -> void:
	_tick_gd5_timers(delta)

	if _is_dead or RunManager.run_state == RunManager.RunState.GAME_OVER or RunManager.run_state == RunManager.RunState.VICTORY:
		_set_slide_hitbox(false)
		velocity = Vector2(0.0, velocity.y)
		if not is_on_floor():
			velocity.y = minf(_config.max_fall_speed, velocity.y + _config.gravity_fall * delta)
			move_and_slide()
		_update_soft_shadow()
		_update_camera_shake(delta)
		return

	# GĐ5: Active Bile Flask (F/H)
	if InputMap.has_action("heal_flask") and Input.is_action_just_pressed("heal_flask"):
		use_bile_flask()

	# GĐ5: Active Prayer (U)
	if InputMap.has_action("prayer") and Input.is_action_just_pressed("prayer"):
		if _execution_timer <= 0.0 and not is_plunging:
			cast_equipped_prayer()

	# GĐ5: Active Blood Projectile (I)
	if InputMap.has_action("blood_projectile") and Input.is_action_just_pressed("blood_projectile"):
		if _execution_timer <= 0.0 and not is_plunging and _parry_window_timer <= 0.0:
			cast_blood_projectile()

	# Execution freeze / animation lock
	if _execution_timer > 0.0:
		_set_slide_hitbox(false)
		velocity = Vector2(0.0, 0.0 if is_on_floor() else minf(_config.max_fall_speed, velocity.y + _config.gravity_fall * delta))
		if not is_on_floor():
			move_and_slide()
		_play_if_needed("execution")
		_update_soft_shadow()
		_update_camera_shake(delta)
		_update_hurt_and_invuln_visuals(delta)
		return

	# Prayer cast brief animation lock
	if _prayer_cast_timer > 0.0:
		_set_slide_hitbox(false)
		velocity.x = move_toward(velocity.x, 0.0, _config.ground_decel * delta)
		if not is_on_floor():
			velocity.y = minf(_config.max_fall_speed, velocity.y + _config.gravity_fall * delta)
		move_and_slide()
		_play_if_needed("prayer_cast")
		_update_soft_shadow()
		_update_camera_shake(delta)
		_update_hurt_and_invuln_visuals(delta)
		return

	# Parry window / miss recovery
	if _parry_window_timer > 0.0 or _parry_recovery_timer > 0.0:
		_set_slide_hitbox(false)
		velocity.x = move_toward(velocity.x, 0.0, _config.ground_decel * delta)
		if not is_on_floor():
			velocity.y = minf(_config.max_fall_speed, velocity.y + _config.gravity_fall * delta)
		move_and_slide()
		_play_if_needed("parry")
		_update_soft_shadow()
		_update_camera_shake(delta)
		_update_hurt_and_invuln_visuals(delta)
		return

	# Charged Slash release animation lock
	if _charged_slash_timer > 0.0:
		_set_slide_hitbox(false)
		velocity.x = move_toward(velocity.x, 0.0, _config.ground_decel * delta)
		move_and_slide()
		_update_soft_shadow()
		_update_camera_shake(delta)
		_update_hurt_and_invuln_visuals(delta)
		return

	# Dash Strike lunge
	if is_dash_striking:
		_step_dash_strike(delta)
		return

	# Plunge Attack dive / landing recovery
	if is_plunging or _plunge_recovery_timer > 0.0:
		_step_plunge_attack(delta)
		return

	# Ledge Grab state
	if is_ledge_grabbing:
		_step_ledge_grab(delta)
		return

	# Wall Climb state
	if is_wall_climbing:
		_step_wall_climb(delta)
		return

	var move_x := Input.get_axis("move_left", "move_right")
	var move_up_pressed := InputMap.has_action("move_up") and Input.is_action_pressed("move_up")
	var move_down_pressed := InputMap.has_action("move_down") and Input.is_action_pressed("move_down")
	var attack_just_pressed := Input.is_action_just_pressed("attack")
	var attack_held := Input.is_action_pressed("attack")

	# GĐ5: Parry initiation (K / RMB) on ground
	if InputMap.has_action("parry") and Input.is_action_just_pressed("parry"):
		if start_parry():
			return

	# GĐ5: Execution priority when pressing attack near a Riposte-stunned enemy
	if attack_just_pressed and _state.state != _PlayerStateMachine.State.HURT:
		var exec_res := try_execute_nearby_enemy()
		if bool(exec_res.get("ok", false)):
			return

	# GĐ5: Dash Strike when pressing attack during Slide (DODGE)
	if attack_just_pressed and _state.state == _PlayerStateMachine.State.DODGE:
		if trigger_dash_strike():
			return

	# GĐ5: Plunge Attack when airborne + move_down + attack
	if attack_just_pressed and not is_on_floor() and move_down_pressed:
		if start_plunge_attack():
			return

	# GĐ5: Charged Slash hold / release on ground
	if _step_charged_slash_input(delta, attack_held, move_x):
		return

	# GĐ5: Enter Wall Climb when touching climbable wall + pressing up/down
	if _wall_climb_cooldown <= 0.0 and (move_up_pressed or (move_down_pressed and not is_on_floor())):
		if try_enter_wall_climb():
			return

	var input := _PlayerStateMachine.InputSnapshot.create(
		move_x,
		Input.is_action_just_pressed("jump"),
		Input.is_action_pressed("jump"),
		Input.is_action_just_pressed("dodge"),
		attack_just_pressed
	)
	var sensors := _PlayerStateMachine.PhysicsSensors.create(is_on_floor(), velocity)

	var res := _PlayerStateMachine.step(input, sensors, _state, delta, _config)
	_state = res.next_snapshot

	_set_slide_hitbox(_state.state == _PlayerStateMachine.State.DODGE)

	velocity = res.next_velocity
	var pre_move_vy := velocity.y
	if not res.is_frozen:
		move_and_slide()
		if is_on_floor() and velocity.y > 0.0:
			velocity.y = 0.0

	# Check Ledge Grab after moving in air
	if not is_on_floor() and velocity.y > -60.0 and _ledge_grab_cooldown <= 0.0:
		if _state.state == _PlayerStateMachine.State.FALL or _state.state == _PlayerStateMachine.State.JUMP:
			if _try_enter_ledge_grab():
				return

	_update_juice_timers(delta, res, pre_move_vy)
	_handle_events(res)
	_process_melee_hitbox(res)
	_update_visuals(res)
	_update_soft_shadow()
	_update_camera_shake(delta)
	_update_hurt_and_invuln_visuals(delta)
	_update_debug_hud(res)


func _tick_gd5_timers(delta: float) -> void:
	_parry_cooldown = maxf(0.0, _parry_cooldown - delta)
	_prayer_cooldown = maxf(0.0, _prayer_cooldown - delta)
	_prayer_cast_timer = maxf(0.0, _prayer_cast_timer - delta)
	_prayer_aegis_timer = maxf(0.0, _prayer_aegis_timer - delta)
	_blood_proj_cooldown = maxf(0.0, _blood_proj_cooldown - delta)
	_execution_timer = maxf(0.0, _execution_timer - delta)
	_charged_slash_timer = maxf(0.0, _charged_slash_timer - delta)
	_ledge_grab_cooldown = maxf(0.0, _ledge_grab_cooldown - delta)
	_wall_climb_cooldown = maxf(0.0, _wall_climb_cooldown - delta)

	if _parry_window_timer > 0.0:
		_parry_window_timer = maxf(0.0, _parry_window_timer - delta)
	elif _parry_recovery_timer > 0.0:
		_parry_recovery_timer = maxf(0.0, _parry_recovery_timer - delta)

	var speed_mult := 1.0
	if is_instance_valid(RunManager) and RunManager.has_method("get_move_speed_multiplier"):
		speed_mult = float(RunManager.call("get_move_speed_multiplier"))
	_config.max_run_speed = _base_max_run_speed * speed_mult


func _set_slide_hitbox(sliding: bool) -> void:
	if _is_slide_hitbox_active == sliding:
		return
	_is_slide_hitbox_active = sliding
	if body_collider != null:
		var b_rect := body_collider.shape as RectangleShape2D
		if b_rect != null:
			b_rect.size = SLIDE_BOX_SIZE if sliding else BODY_SIZE_NORMAL
		body_collider.position = SLIDE_BOX_POS if sliding else BODY_POS_NORMAL
	if player_hurtbox_shape != null:
		var h_rect := player_hurtbox_shape.shape as RectangleShape2D
		if h_rect != null:
			h_rect.size = SLIDE_BOX_SIZE if sliding else HURTBOX_SIZE_NORMAL
		player_hurtbox_shape.position = SLIDE_BOX_POS if sliding else HURTBOX_POS_NORMAL


func is_sliding() -> bool:
	return _state.state == _PlayerStateMachine.State.DODGE


func get_body_collider_size() -> Vector2:
	if body_collider != null and body_collider.shape is RectangleShape2D:
		return (body_collider.shape as RectangleShape2D).size
	return BODY_SIZE_NORMAL


func get_hurtbox_size() -> Vector2:
	if player_hurtbox_shape != null and player_hurtbox_shape.shape is RectangleShape2D:
		return (player_hurtbox_shape.shape as RectangleShape2D).size
	return HURTBOX_SIZE_NORMAL


func is_parrying() -> bool:
	return _parry_window_timer > 0.0


func is_aegis_active() -> bool:
	return _prayer_aegis_timer > 0.0


# ==============================================================================
# GĐ5 MOVEMENT: LEDGE GRAB & WALL CLIMB
# ==============================================================================

func _play_ledge_hang_anim() -> void:
	if animated_sprite != null and animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation("ledge_hang"):
		_play_if_needed("ledge_hang")
	else:
		_play_if_needed("ledge_grab")


func _play_wall_jump_anim() -> void:
	_wall_jump_anim_timer = 0.16
	if animated_sprite != null and animated_sprite.sprite_frames != null:
		if animated_sprite.sprite_frames.has_animation("wall_jump"):
			_play_if_needed("wall_jump")
			return
		if animated_sprite.sprite_frames.has_animation("jump_up"):
			_play_if_needed("jump_up")
			return
	_play_if_needed("jump")


func _try_enter_ledge_grab() -> bool:
	if ledge_chest_ray == null or ledge_head_ray == null:
		return false
	ledge_chest_ray.target_position = Vector2(float(_state.facing) * 12.0, 0.0)
	ledge_head_ray.target_position = Vector2(float(_state.facing) * 14.0, 0.0)
	ledge_chest_ray.force_raycast_update()
	ledge_head_ray.force_raycast_update()
	if ledge_chest_ray.is_colliding() and not ledge_head_ray.is_colliding():
		is_ledge_grabbing = true
		_ledge_wall_dir = _state.facing
		velocity = Vector2.ZERO
		_play_ledge_hang_anim()
		return true
	return false


func _step_ledge_grab(delta: float) -> void:
	_set_slide_hitbox(false)
	velocity = Vector2.ZERO
	animated_sprite.flip_h = _ledge_wall_dir < 0
	_play_ledge_hang_anim()

	var move_x := Input.get_axis("move_left", "move_right")
	var jump_pressed := Input.is_action_just_pressed("jump")
	var up_pressed := InputMap.has_action("move_up") and Input.is_action_just_pressed("move_up")
	var down_pressed := InputMap.has_action("move_down") and Input.is_action_just_pressed("move_down")

	if down_pressed:
		release_ledge_grab()
	elif jump_pressed:
		grab_cancel_from_ledge(move_x)
	elif up_pressed:
		climb_up_from_ledge()

	_update_soft_shadow()
	_update_camera_shake(delta)
	_update_hurt_and_invuln_visuals(delta)


func release_ledge_grab() -> void:
	is_ledge_grabbing = false
	_ledge_grab_cooldown = 0.22
	_state.coyote_timer = 0.0
	_state.state = _PlayerStateMachine.State.FALL


func grab_cancel_from_ledge(move_x: float = 0.0) -> void:
	is_ledge_grabbing = false
	_ledge_grab_cooldown = 0.22
	_state.facing = -_ledge_wall_dir
	var holding_away := (move_x * float(_ledge_wall_dir)) < -0.1
	var launch_vx := LEDGE_GRAB_CANCEL_VX_AWAY if holding_away else LEDGE_GRAB_CANCEL_VX_NEUTRAL
	velocity = Vector2(float(-_ledge_wall_dir) * launch_vx, LEDGE_GRAB_CANCEL_VY)
	_state.coyote_timer = 0.0
	_state.state = _PlayerStateMachine.State.JUMP
	animated_sprite.flip_h = _state.facing < 0
	_play_wall_jump_anim()
	_play_sfx("jump")


func climb_up_from_ledge() -> void:
	is_ledge_grabbing = false
	_ledge_grab_cooldown = 0.16
	global_position += Vector2(float(_ledge_wall_dir) * 12.0, -28.0)
	velocity = Vector2.ZERO
	_state.air_jumps_left = _config.air_jumps_max
	_state.state = _PlayerStateMachine.State.IDLE
	if animated_sprite != null and animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation("ledge_climb"):
		_start_override_anim("ledge_climb")
	_play_sfx("jump")


func _find_touching_climbable_wall() -> Area2D:
	if climb_detector != null:
		for area in climb_detector.get_overlapping_areas():
			if area != null and area.is_in_group("climbable_walls"):
				return area
	if not is_inside_tree():
		return null
	for node in get_tree().get_nodes_in_group("climbable_walls"):
		var area := node as Area2D
		if area == null or not is_instance_valid(area):
			continue
		var cs := area.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cs == null:
			for ch in area.get_children():
				if ch is CollisionShape2D:
					cs = ch as CollisionShape2D
					break
		if cs != null and cs.shape is RectangleShape2D:
			var half := (cs.shape as RectangleShape2D).size * 0.5 + Vector2(10.0, 14.0)
			var d := (global_position + Vector2(0.0, -15.0)) - area.global_position
			if absf(d.x) <= half.x and absf(d.y) <= half.y:
				return area
	return null


func try_enter_wall_climb() -> bool:
	if _is_dead or _wall_climb_cooldown > 0.0:
		return false
	var wall := _find_touching_climbable_wall()
	if wall == null:
		return false
	is_wall_climbing = true
	_wall_climb_dir = int(wall.get_meta("wall_dir", -1))
	_state.facing = _wall_climb_dir
	velocity = Vector2.ZERO
	_state.air_jumps_left = _config.air_jumps_max
	_play_if_needed("wall_climb")
	return true


func _step_wall_climb(delta: float) -> void:
	_set_slide_hitbox(false)
	var wall := _find_touching_climbable_wall()
	if wall == null:
		is_wall_climbing = false
		_state.state = _PlayerStateMachine.State.FALL
		return

	var move_y := 0.0
	if InputMap.has_action("move_up") and Input.is_action_pressed("move_up"):
		move_y -= 1.0
	if InputMap.has_action("move_down") and Input.is_action_pressed("move_down"):
		move_y += 1.0

	var speed_mult := float(RunManager.call("get_move_speed_multiplier")) if RunManager.has_method("get_move_speed_multiplier") else 1.0
	velocity = Vector2(0.0, move_y * WALL_CLIMB_SPEED * speed_mult)
	move_and_slide()
	animated_sprite.flip_h = _wall_climb_dir < 0
	_play_if_needed("wall_climb")

	if Input.is_action_just_pressed("jump"):
		wall_jump_from_climb()
	elif is_on_floor() and move_y > 0.0:
		is_wall_climbing = false
		_state.state = _PlayerStateMachine.State.IDLE

	_update_soft_shadow()
	_update_camera_shake(delta)
	_update_hurt_and_invuln_visuals(delta)


func wall_jump_from_climb() -> void:
	is_wall_climbing = false
	_wall_climb_cooldown = 0.18
	_state.facing = -_wall_climb_dir
	velocity = Vector2(float(-_wall_climb_dir) * WALL_JUMP_VX, WALL_JUMP_VY)
	_state.coyote_timer = 0.0
	_state.state = _PlayerStateMachine.State.JUMP
	animated_sprite.flip_h = _state.facing < 0
	_play_wall_jump_anim()
	_play_sfx("jump")


# ==============================================================================
# GĐ5 COMBAT: 4 SWORD SKILLS, FERVOUR, 3 PRAYERS, BILE FLASKS, PARRY, EXECUTION
# ==============================================================================

func _get_player_dmg_mult() -> float:
	if is_instance_valid(RunManager) and RunManager.has_method("get_damage_multiplier"):
		return float(RunManager.call("get_damage_multiplier"))
	return 1.0


func _award_melee_fervour() -> void:
	if not is_instance_valid(RunManager) or not RunManager.has_method("add_fervour"):
		return
	var rem := _GameData.FERVOUR_MAX_PER_SWING - _fervour_gained_this_swing
	if rem <= 0.0:
		return
	var grant := minf(_GameData.FERVOUR_ON_HIT, rem)
	_fervour_gained_this_swing += grant
	RunManager.call("add_fervour", grant)


func _step_charged_slash_input(delta: float, attack_held: bool, move_x: float) -> bool:
	var tier := RunManager.get_skill_tier("charged_slash") if RunManager.has_method("get_skill_tier") else 0
	if tier <= 0 or not is_on_floor() or _state.state == _PlayerStateMachine.State.DODGE or _state.state == _PlayerStateMachine.State.HURT:
		if is_charging:
			is_charging = false
			_charge_elapsed = 0.0
		_attack_hold_time = 0.0
		return false

	if attack_held:
		_attack_hold_time += delta
		if not is_charging and _attack_hold_time >= CHARGE_HOLD_START_SEC and _state.state != _PlayerStateMachine.State.ATTACK:
			is_charging = true
			_charge_elapsed = 0.0
		if is_charging:
			if absf(move_x) > 0.01:
				_state.facing = 1 if move_x > 0.0 else -1
			_charge_elapsed += delta
			velocity.x = move_toward(velocity.x, 0.0, _config.ground_decel * delta)
			move_and_slide()
			animated_sprite.flip_h = _state.facing < 0
			_play_if_needed("charge")
			var spec := _GameData.get_skill_tier("charged_slash", tier)
			var req_time := float(spec.get("charge_time", 0.55))
			if _charge_elapsed >= req_time:
				animated_sprite.modulate = Color(1.35, 1.15, 0.72, 1.0)
			_update_soft_shadow()
			_update_camera_shake(delta)
			return true
	else:
		if is_charging:
			var released := release_charged_slash()
			_attack_hold_time = 0.0
			return released
		_attack_hold_time = 0.0
	return false


func release_charged_slash(force_ready: bool = false) -> bool:
	var tier := RunManager.get_skill_tier("charged_slash") if RunManager.has_method("get_skill_tier") else 0
	if tier <= 0:
		is_charging = false
		_charge_elapsed = 0.0
		return false
	var spec := _GameData.get_skill_tier("charged_slash", tier)
	var req_time := float(spec.get("charge_time", 0.55))
	var ready := force_ready or _charge_elapsed >= req_time
	is_charging = false
	_charge_elapsed = 0.0
	if not ready:
		return false

	_charged_slash_timer = float(spec.get("active", 0.10)) + float(spec.get("recovery", 0.24)) * 0.5
	_fervour_gained_this_swing = 0.0
	_hit_targets_this_swing.clear()

	var dmg := maxi(1, roundi(float(spec.get("damage", 36)) * _get_player_dmg_mult()))
	var box_size: Vector2 = spec.get("hitbox_size", Vector2(60.0, 38.0))
	var hit_stop := float(spec.get("hit_stop", 0.14))
	var poise := int(spec.get("poise_damage", 2))

	_play_if_needed("combo6")
	_trigger_weapon_slash_fx(_state.facing, 5)
	_play_sfx("attack_sword")
	_trigger_camera_shake(float(spec.get("shake_amp", 2.8)), 0.18)

	_apply_box_attack(box_size, Vector2(float(_state.facing) * (box_size.x * 0.5 + 4.0), -18.0), dmg, 28.0, hit_stop, true, true, poise, true)

	if tier >= 2 and bool(spec.get("fires_beam", true)):
		_fire_charged_sword_beam(spec)
	return true


func _fire_charged_sword_beam(spec: Dictionary) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var beam := _PlayerBoltScene.instantiate()
	beam.global_position = global_position + Vector2(float(_state.facing) * 18.0, -18.0)
	parent.add_child(beam)
	var b_dmg := maxi(1, roundi(float(spec.get("beam_damage", 20)) * _get_player_dmg_mult()))
	if beam.has_method("configure_sword_beam"):
		beam.call(
			"configure_sword_beam",
			_state.facing,
			b_dmg,
			float(spec.get("beam_speed", 340.0)),
			float(spec.get("beam_range", 220.0)),
			float(spec.get("beam_blind_duration", 2.0))
		)


func start_plunge_attack() -> bool:
	var tier := RunManager.get_skill_tier("plunge_attack") if RunManager.has_method("get_skill_tier") else 0
	if tier <= 0 or is_on_floor() or is_plunging:
		return false
	is_plunging = true
	_plunge_start_y = global_position.y
	_plunge_hit_targets.clear()
	_fervour_gained_this_swing = 0.0
	velocity = Vector2(0.0, 480.0)
	_play_if_needed("plunge")
	_play_sfx("attack_sword")
	return true


func _step_plunge_attack(delta: float) -> void:
	_set_slide_hitbox(false)
	if _plunge_recovery_timer > 0.0:
		_plunge_recovery_timer = maxf(0.0, _plunge_recovery_timer - delta)
		velocity = Vector2.ZERO
		_update_soft_shadow()
		_update_camera_shake(delta)
		_update_hurt_and_invuln_visuals(delta)
		return

	var tier := RunManager.get_skill_tier("plunge_attack") if RunManager.has_method("get_skill_tier") else 1
	var spec := _GameData.get_skill_tier("plunge_attack", maxi(1, tier))
	var dive_spd := float(spec.get("dive_speed", 480.0))
	velocity = Vector2(0.0, dive_spd)
	move_and_slide()
	_play_if_needed("plunge")

	var fall_h := maxf(0.0, global_position.y - _plunge_start_y)
	var base_dmg := compute_plunge_damage(fall_h)
	var final_dmg := maxi(1, roundi(float(base_dmg) * _get_player_dmg_mult()))
	var box_size: Vector2 = spec.get("hitbox_size", Vector2(30.0, 38.0))
	_apply_box_attack(box_size, Vector2(0.0, -14.0), final_dmg, 20.0, float(spec.get("hit_stop", 0.10)), false, true, int(spec.get("poise_damage", 1)), true, _plunge_hit_targets)

	if is_on_floor():
		is_plunging = false
		_plunge_recovery_timer = float(spec.get("recovery", 0.22))
		_spawn_sparks("dust", 0.0, Vector2(0.0, -2.0), 1.5)
		_trigger_camera_shake(2.6, 0.16)
		_play_sfx("land")
		if tier >= 2:
			_trigger_plunge_shockwave(spec)

	_update_soft_shadow()
	_update_camera_shake(delta)
	_update_hurt_and_invuln_visuals(delta)


static func compute_plunge_damage(fall_height_px: float) -> int:
	return roundi(clampf(18.0 + (fall_height_px - 32.0) * 0.25, 18.0, 42.0))


func _trigger_plunge_shockwave(spec: Dictionary) -> void:
	var radius := float(spec.get("shockwave_radius", 56.0))
	var sw_dmg := maxi(1, roundi(float(spec.get("shockwave_damage", 18)) * _get_player_dmg_mult()))
	var kb_px := float(spec.get("knockback_px", 38.0))
	var poise := int(spec.get("poise_damage", 2))
	var parent := get_parent()
	if parent != null:
		var ring_fx := _PixelfxBurstScene.instantiate()
		ring_fx.global_position = global_position
		parent.add_child(ring_fx)
		if ring_fx.has_method("play_fx"):
			ring_fx.call("play_fx", FIRE_RING_JSON_PATH, 1, 0.65)
	_trigger_camera_shake(3.2, 0.20)
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var e2d := node as Node2D
		if e2d != null and absf(e2d.global_position.x - global_position.x) <= radius and absf(e2d.global_position.y - global_position.y) <= 36.0:
			if e2d.has_method("take_hit"):
				e2d.call("take_hit", {
					"damage": sw_dmg,
					"source_pos": global_position,
					"knockback_px": kb_px,
					"hit_stop": 0.08,
					"is_crit": true,
					"interrupts_windup": true,
					"poise_damage": poise,
				})


func trigger_dash_strike() -> bool:
	var tier := RunManager.get_skill_tier("dash_strike") if RunManager.has_method("get_skill_tier") else 0
	if tier <= 0:
		return false
	var spec := _GameData.get_skill_tier("dash_strike", tier)
	_set_slide_hitbox(false)
	_state.state = _PlayerStateMachine.State.IDLE
	_state.invuln_timer = maxf(_state.invuln_timer, float(spec.get("iframes", 0.08)))
	is_dash_striking = true
	_dash_strike_tier = tier
	_dash_strike_timer = float(spec.get("lunge_duration", 0.14))
	_fervour_gained_this_swing = 0.0
	_hit_targets_this_swing.clear()
	velocity = Vector2(float(_state.facing) * float(spec.get("lunge_speed", 260.0)), 0.0)
	_play_if_needed("combo3")
	_trigger_weapon_slash_fx(_state.facing, 2)
	_play_sfx("attack_sword")
	if tier >= 2:
		var parent := get_parent()
		if parent != null:
			_AtmosphereFxBuilder.spawn_burst(parent, SWORD_COMBO_FX_JSON_PATH, global_position + Vector2(float(_state.facing) * 24.0, -18.0), _state.facing, 0.55, 3, Color(1.0, 0.86, 0.68, 0.92))
	return true


func _step_dash_strike(delta: float) -> void:
	var spec := _GameData.get_skill_tier("dash_strike", maxi(1, _dash_strike_tier))
	_dash_strike_timer = maxf(0.0, _dash_strike_timer - delta)
	velocity = Vector2(float(_state.facing) * float(spec.get("lunge_speed", 260.0)), 0.0)
	move_and_slide()

	var dmg := maxi(1, roundi(float(spec.get("damage", 24)) * _get_player_dmg_mult()))
	var box_size: Vector2 = spec.get("hitbox_size", Vector2(58.0, 26.0))
	_apply_box_attack(box_size, Vector2(float(_state.facing) * (box_size.x * 0.5 + 4.0), -18.0), dmg, 20.0, float(spec.get("hit_stop", 0.07)), _dash_strike_tier >= 2, false, 1 if _dash_strike_tier >= 2 else 0, true)

	if _dash_strike_timer <= 0.0:
		is_dash_striking = false
		velocity.x *= 0.4
		_state.state = _PlayerStateMachine.State.IDLE if is_on_floor() else _PlayerStateMachine.State.FALL

	_update_soft_shadow()
	_update_camera_shake(delta)
	_update_hurt_and_invuln_visuals(delta)


func cast_blood_projectile() -> bool:
	var tier := RunManager.get_skill_tier("blood_projectile") if RunManager.has_method("get_skill_tier") else 0
	if tier <= 0 or _blood_proj_cooldown > 0.0 or _is_dead:
		return false
	var spec := _GameData.get_skill_tier("blood_projectile", tier)
	var cost := float(spec.get("fervour_cost", _GameData.BLOOD_PROJ_FERVOUR_COST))
	if not RunManager.spend_fervour(cost):
		_spawn_callout(_GameData.get_copy("callout_no_fervour", "KHÔNG ĐỦ NHIỆT HUYẾT"), Color("#7efce3"))
		return false

	_blood_proj_cooldown = float(spec.get("cooldown", 0.45))
	var parent := get_parent()
	if parent != null:
		var bolt := _PlayerBoltScene.instantiate()
		bolt.global_position = global_position + Vector2(float(_state.facing) * 14.0, -18.0)
		parent.add_child(bolt)
		var dmg := maxi(1, roundi(float(spec.get("damage", 22)) * _get_player_dmg_mult()))
		var ret_dmg := maxi(1, roundi(float(spec.get("return_damage", 16)) * _get_player_dmg_mult()))
		if bolt.has_method("configure_blood_projectile"):
			bolt.call(
				"configure_blood_projectile",
				_state.facing,
				dmg,
				float(spec.get("speed", 320.0)),
				float(spec.get("range", 240.0)),
				bool(spec.get("boomerang", tier >= 2)),
				float(spec.get("return_speed", 360.0)),
				ret_dmg,
				int(spec.get("max_pierce", 2)),
				self
			)
	_play_sfx("attack_ranged")
	_trigger_camera_shake(1.1, 0.08)
	return true


func cast_equipped_prayer() -> Dictionary:
	if _is_dead:
		return {"ok": false, "reason": "dead"}
	if _prayer_cooldown > 0.0:
		return {"ok": false, "reason": "cooldown"}
	var res: Dictionary = RunManager.try_cast_prayer()
	if not bool(res.get("ok", false)):
		if str(res.get("reason", "")) == "insufficient_fervour":
			_spawn_callout(_GameData.get_copy("callout_no_fervour", "KHÔNG ĐỦ NHIỆT HUYẾT"), Color("#7efce3"))
		return res

	var pid := str(res.get("prayer_id", ""))
	var spec: Dictionary = res.get("prayer", {})
	_prayer_cooldown = float(spec.get("cooldown", 1.5))
	_prayer_cast_timer = 0.25
	_play_if_needed("prayer_cast")
	_play_sfx("torch_relight", 0.05)

	var dmg_mult := _get_player_dmg_mult()
	match pid:
		"prayer_light_pillar":
			var dmg := maxi(1, roundi(float(spec.get("damage", 55)) * dmg_mult))
			var offset_x := float(spec.get("pillar_offset_x", 44.0))
			var p_size: Vector2 = spec.get("pillar_size", Vector2(28.0, 140.0))
			var poise := int(spec.get("poise_damage", 2))
			var blind_dur := float(spec.get("blind_duration", 2.5))
			var pillar_xs := [global_position.x - offset_x, global_position.x, global_position.x + offset_x]
			var parent := get_parent()
			for px in pillar_xs:
				if parent != null:
					var p_fx := _PixelfxBurstScene.instantiate()
					p_fx.global_position = Vector2(px, global_position.y)
					parent.add_child(p_fx)
					if p_fx.has_method("play_fx"):
						p_fx.call("play_fx", FLAME_PILLAR_JSON_PATH, 1, 0.75)
			if is_inside_tree():
				var hit_set: Array[Node] = []
				for node in get_tree().get_nodes_in_group("enemies"):
					var e2d := node as Node2D
					if e2d == null or not is_instance_valid(e2d) or e2d.is_queued_for_deletion() or e2d in hit_set:
						continue
					for px in pillar_xs:
						if absf(e2d.global_position.x - px) <= p_size.x * 0.75 and absf(e2d.global_position.y - global_position.y) <= p_size.y:
							hit_set.append(e2d)
							if e2d.has_method("take_hit"):
								e2d.call("take_hit", {
									"damage": dmg,
									"source_pos": global_position,
									"knockback_px": 22.0,
									"hit_stop": 0.08,
									"is_crit": true,
									"interrupts_windup": true,
									"poise_damage": poise,
									"illuminated_duration": blind_dur,
									"burn_lit_dmg_mult": 1.25,
								})
							break
			_trigger_camera_shake(3.0, 0.22)
		"prayer_twin_lightning":
			var dmg := maxi(1, roundi(float(spec.get("damage", 65)) * dmg_mult))
			var rng_x := float(spec.get("range", 180.0))
			var h_y := float(spec.get("height", 36.0))
			var poise := int(spec.get("poise_damage", 1))
			var stun_dur := float(spec.get("stun_duration", 0.35))
			_spawn_sparks("crit", 1.0, Vector2(24.0, -18.0), 1.6)
			_spawn_sparks("crit", -1.0, Vector2(-24.0, -18.0), 1.6)
			if is_inside_tree():
				for node in get_tree().get_nodes_in_group("enemies"):
					var e2d := node as Node2D
					if e2d == null or not is_instance_valid(e2d) or e2d.is_queued_for_deletion():
						continue
					if absf(e2d.global_position.x - global_position.x) <= rng_x and absf(e2d.global_position.y - global_position.y) <= h_y:
						if e2d.has_method("take_hit"):
							e2d.call("take_hit", {
								"damage": dmg,
								"source_pos": global_position,
								"knockback_px": 26.0,
								"hit_stop": 0.08,
								"is_crit": true,
								"interrupts_windup": true,
								"poise_damage": poise,
							})
						if e2d.has_method("apply_stun"):
							e2d.call("apply_stun", stun_dur)
			_trigger_camera_shake(2.8, 0.18)
		"prayer_aegis":
			_prayer_aegis_timer = float(spec.get("duration", 3.0))
			var parent := get_parent()
			if parent != null:
				_AtmosphereFxBuilder.spawn_burst(parent, HEAL_FX_JSON_PATH, global_position, _state.facing, 0.72, 4, Color(1.0, 0.92, 0.55, 0.95))
			_trigger_camera_shake(1.6, 0.12)

	return res


func use_bile_flask() -> bool:
	if _is_dead or RunManager.run_state != RunManager.RunState.PLAYING:
		return false
	var ok: bool = RunManager.use_flask()
	if ok:
		_play_sfx("torch_relight", 0.04)
	return ok


func start_parry() -> bool:
	if _is_dead or not is_on_floor() or _parry_cooldown > 0.0 or _parry_window_timer > 0.0:
		return false
	if _state.state == _PlayerStateMachine.State.HURT:
		return false
	is_charging = false
	_charge_elapsed = 0.0
	_set_slide_hitbox(false)
	_parry_window_timer = PARRY_WINDOW_DURATION
	_parry_recovery_timer = PARRY_RECOVERY_DURATION
	_parry_cooldown = PARRY_COOLDOWN_DURATION
	_play_if_needed("parry")
	_play_sfx("attack_sword", 0.08)
	return true


func _on_parry_success(source_pos: Vector2, attacker: Node = null) -> void:
	_parry_window_timer = 0.0
	_parry_recovery_timer = 0.0
	_parry_cooldown = PARRY_SUCCESS_COOLDOWN
	_state.invuln_timer = maxf(_state.invuln_timer, 0.25)
	_state.hit_stop_timer = 0.12
	_trigger_camera_shake(2.5, 0.15)
	_spawn_sparks("crit", float(_state.facing), Vector2(float(_state.facing) * 14.0, -18.0), 1.5)
	_spawn_sparks("fire", float(_state.facing), Vector2(float(_state.facing) * 14.0, -18.0), 1.2)
	_play_sfx("hit_blocked", 0.04)
	_spawn_callout(_GameData.get_copy("callout_parry", "PHẢN ĐÒN!"), Color(1.0, 0.82, 0.28, 1.0))

	var target: Node = attacker
	if target == null or not is_instance_valid(target) or not target.has_method("enter_riposte_stun"):
		target = _find_nearest_riposte_target(source_pos)
	if target != null and target.has_method("enter_riposte_stun"):
		target.call("enter_riposte_stun", 2.5)


func _find_nearest_riposte_target(source_pos: Vector2) -> Node:
	if not is_inside_tree():
		return null
	var best: Node = null
	var best_dist := RIPOSTE_RANGE_PX + 1.0
	for node in get_tree().get_nodes_in_group("enemies"):
		var e2d := node as Node2D
		if e2d == null or not is_instance_valid(e2d) or e2d.is_queued_for_deletion():
			continue
		if not e2d.has_method("enter_riposte_stun"):
			continue
		var d_player := global_position.distance_to(e2d.global_position)
		var d_src := source_pos.distance_to(e2d.global_position)
		var d := minf(d_player, d_src)
		if d <= RIPOSTE_RANGE_PX and d < best_dist:
			best_dist = d
			best = e2d
	return best


func try_execute_nearby_enemy() -> Dictionary:
	if _is_dead or not is_inside_tree():
		return {"ok": false}
	var best: Node2D = null
	var best_dist := EXECUTION_RANGE_PX + 1.0
	for node in get_tree().get_nodes_in_group("enemies"):
		var e2d := node as Node2D
		if e2d == null or not is_instance_valid(e2d) or e2d.is_queued_for_deletion():
			continue
		if not e2d.has_method("is_execution_ready") or not bool(e2d.call("is_execution_ready")):
			continue
		var d := global_position.distance_to(e2d.global_position)
		if d <= EXECUTION_RANGE_PX and d < best_dist:
			best_dist = d
			best = e2d
	if best == null or not best.has_method("execute_by_player"):
		return {"ok": false}

	_state.facing = 1 if best.global_position.x >= global_position.x else -1
	animated_sprite.flip_h = _state.facing < 0
	_execution_timer = 0.45
	_state.invuln_timer = maxf(_state.invuln_timer, 0.55)
	_play_if_needed("execution")

	var exec_res: Dictionary = best.call("execute_by_player", self)
	var base_cells := int(exec_res.get("base_cells", 0))
	var rm_res: Dictionary = RunManager.on_enemy_executed(base_cells)

	_trigger_camera_shake(3.5, 0.22)
	_spawn_sparks("crit", float(_state.facing), (best.global_position - global_position) + Vector2(0.0, -16.0), 1.8)
	var parent := get_parent()
	if parent != null:
		_AtmosphereFxBuilder.spawn_burst(parent, SOUL_RISE_FX_JSON_PATH, best.global_position, _state.facing, 0.85, 4, Color(1.0, 0.45, 0.45, 0.92))
	_play_sfx("hit_crit", 0.03)
	_spawn_callout(_GameData.get_copy("callout_execution", "KẾT LIỄU!"), Color(1.0, 0.32, 0.38, 1.0))

	return {"ok": true, "enemy": best, "exec_res": exec_res, "run_res": rm_res}


func _apply_box_attack(
	box_size: Vector2,
	local_center: Vector2,
	dmg: int,
	knockback_px: float,
	hit_stop: float,
	is_crit: bool,
	interrupts_windup: bool,
	poise_dmg: int,
	grants_fervour: bool,
	hit_list: Array[Node] = _hit_targets_this_swing
) -> int:
	var hits := 0
	if not is_inside_tree():
		return 0
	var world_center := global_position + local_center
	var half := box_size * 0.5
	for node in get_tree().get_nodes_in_group("enemies"):
		var e2d := node as Node2D
		if e2d == null or not is_instance_valid(e2d) or e2d.is_queued_for_deletion() or e2d in hit_list:
			continue
		var d := (e2d.global_position + Vector2(0.0, -16.0)) - world_center
		if absf(d.x) <= half.x + 12.0 and absf(d.y) <= half.y + 16.0:
			hit_list.append(e2d)
			if e2d.has_method("take_hit"):
				e2d.call("take_hit", {
					"damage": dmg,
					"source_pos": global_position,
					"knockback_px": knockback_px,
					"pop_up_vy": 0.0,
					"hit_stop": hit_stop,
					"is_crit": is_crit,
					"interrupts_windup": interrupts_windup,
					"poise_damage": poise_dmg,
				})
				hits += 1
				if grants_fervour:
					_award_melee_fervour()
	if hits > 0:
		_play_sfx("hit_crit" if is_crit else "hit_enemy")
	return hits


# ==============================================================================
# DAMAGE / INVULNERABILITY / DEATH
# ==============================================================================

func _is_god_mode_active() -> bool:
	if is_instance_valid(RunManager) and bool(RunManager.get("debug_god_mode")):
		return true
	if is_inside_tree():
		var dm := get_node_or_null("/root/DebugManager")
		if dm != null and dm.has_method("is_god_mode") and bool(dm.call("is_god_mode")):
			return true
	return false


func is_invulnerable() -> bool:
	return _is_dead or _is_god_mode_active() or _prayer_aegis_timer > 0.0 or _state.invuln_timer > 0.0


func get_facing() -> int:
	return _state.facing


func receive_hit(damage: int, source_pos: Vector2, knockback_speed: float = -1.0, attacker: Node = null, damage_type: String = "physical") -> bool:
	if _is_god_mode_active():
		return false
	if _prayer_aegis_timer > 0.0:
		_spawn_sparks("crit", 0.0, Vector2(0.0, -18.0))
		return false
	if _parry_window_timer > 0.0 and damage_type != "hazard":
		_on_parry_success(source_pos, attacker)
		return false
	if is_invulnerable():
		return false
	if RunManager.run_state == RunManager.RunState.GAME_OVER or RunManager.run_state == RunManager.RunState.VICTORY:
		return false
	if damage <= 0:
		return false

	var taken_mult := 1.0
	if is_instance_valid(RunManager) and RunManager.has_method("get_damage_taken_multiplier"):
		taken_mult = float(RunManager.call("get_damage_taken_multiplier", damage_type))
	var final_dmg := maxi(1, roundi(float(damage) * taken_mult))

	is_charging = false
	_charge_elapsed = 0.0
	is_plunging = false
	is_dash_striking = false
	is_ledge_grabbing = false
	is_wall_climbing = false
	_wall_climb_cooldown = 0.0
	_set_slide_hitbox(false)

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
	_spawn_damage_number(final_dmg, false, true, false)
	_spawn_sparks("blood", float(kb_dir))
	_play_sfx("player_hurt")

	if RunManager.run_state == RunManager.RunState.PLAYING:
		RunManager.apply_damage(final_dmg)
		if RunManager.player_hp <= 0:
			_enter_dead_state()

	return true


func _enter_dead_state() -> void:
	_is_dead = true
	_active_attack_anim = ""
	_override_anim_name = ""
	_override_anim_timer = 0.0
	_paused_by_freeze = false
	is_charging = false
	is_plunging = false
	is_dash_striking = false
	is_ledge_grabbing = false
	is_wall_climbing = false
	_set_slide_hitbox(false)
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


# ==============================================================================
# SETUP & SIGNALS
# ==============================================================================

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
	_using_purple_impact_fx = false
	_slash_spec = _PixelfxLoader.load_into_animated_sprite(
		slash_fx_sprite,
		SLASH_JSON_PATH,
		SLASH_PNG_PATH
	)
	if bool(_slash_spec.get("ok", false)):
		_slash_anim_name = str(_slash_spec.get("anim_name", "sword-slash"))
		_config.combat_timing = _CombatTimingData.from_pixelfx_spec(_slash_spec)
	else:
		push_warning("Failed to load sword-slash pixelfx: %s" % str(_slash_spec.get("error", "")))

	_try_load_purple_impact_fx()

	slash_fx_sprite.position = Vector2(18.0, -16.0)
	slash_fx_sprite.offset = Vector2(4.0, -4.0)
	slash_fx_sprite.visible = false
	if not slash_fx_sprite.animation_finished.is_connected(_on_slash_fx_finished):
		slash_fx_sprite.animation_finished.connect(_on_slash_fx_finished)


func _try_load_purple_impact_fx() -> bool:
	if slash_fx_sprite == null:
		return false
	if not FileAccess.file_exists(PURPLE_IMPACT_JSON_PATH) or not ResourceLoader.exists(PURPLE_IMPACT_PNG_PATH):
		return false
	var tex := load(PURPLE_IMPACT_PNG_PATH) as Texture2D
	if tex == null:
		return false

	var ss_res := _SpriteSheetLoader.build_sprite_frames_from_json(PURPLE_IMPACT_JSON_PATH, tex)
	if bool(ss_res.get("ok", false)) and ss_res.get("frames") is SpriteFrames:
		var ss_frames := ss_res["frames"] as SpriteFrames
		if ss_frames.has_animation("purple_impact"):
			slash_fx_sprite.sprite_frames = ss_frames
			slash_fx_sprite.centered = true
			_slash_anim_name = "purple_impact"
			_using_purple_impact_fx = true
			return true
		var anim_names := ss_frames.get_animation_names()
		if not anim_names.is_empty():
			slash_fx_sprite.sprite_frames = ss_frames
			slash_fx_sprite.centered = true
			_slash_anim_name = str(anim_names[0])
			_using_purple_impact_fx = true
			return true

	# Fallback for flat JSON format: { frame_size, frames, fps, loop, columns? }
	var raw_loaded := _SpriteSheetLoader.load_json_dict(PURPLE_IMPACT_JSON_PATH)
	if not bool(raw_loaded.get("ok", false)):
		return false
	var data: Dictionary = raw_loaded["data"]
	var fs_raw: Variant = data.get("frame_size", [64, 64])
	var frame_size := Vector2i(64, 64)
	if fs_raw is Array and (fs_raw as Array).size() >= 2:
		frame_size = Vector2i(maxi(1, int(fs_raw[0])), maxi(1, int(fs_raw[1])))

	var sheet_cols := maxi(1, int(floorf(float(tex.get_width()) / float(frame_size.x))))
	var columns := maxi(1, int(data.get("columns", data.get("cols", sheet_cols))))
	var frame_count := maxi(1, int(data.get("frames", data.get("frame_count", sheet_cols))))
	var fps := maxf(1.0, float(data.get("fps", 24.0)))
	var loop := bool(data.get("loop", false))

	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	frames.add_animation("purple_impact")
	frames.set_animation_speed("purple_impact", fps)
	frames.set_animation_loop("purple_impact", loop)
	for i in range(frame_count):
		var col := i % columns
		var row := int(floorf(float(i) / float(columns)))
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(col * frame_size.x, row * frame_size.y, frame_size.x, frame_size.y)
		frames.add_frame("purple_impact", atlas)

	slash_fx_sprite.sprite_frames = frames
	slash_fx_sprite.centered = true
	_slash_anim_name = "purple_impact"
	_using_purple_impact_fx = true
	return true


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
		_apply_weapon(_GameData.get_weapon(0))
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
	_parry_window_timer = 0.0
	_parry_recovery_timer = 0.0
	_parry_cooldown = 0.0
	_prayer_cooldown = 0.0
	_prayer_cast_timer = 0.0
	_prayer_aegis_timer = 0.0
	_blood_proj_cooldown = 0.0
	_execution_timer = 0.0
	is_charging = false
	_charge_elapsed = 0.0
	is_plunging = false
	is_dash_striking = false
	is_ledge_grabbing = false
	is_wall_climbing = false
	_wall_jump_anim_timer = 0.0
	_set_slide_hitbox(false)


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


# ==============================================================================
# STATE MACHINE EVENTS & MELEE HITBOX
# ==============================================================================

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
			"air_dashed":
				_land_anim_timer = 0.0
				_dodge_afterimage_timer = 0.0
				_visual_squash = _JuiceEffects.compute_squash_target("dodged")
				_play_sfx("dodge")
			"attack_started":
				_land_anim_timer = 0.0
				_override_anim_name = ""
				_override_anim_timer = 0.0
				_attack_squash_phase = "windup"
				_visual_squash = _JuiceEffects.compute_squash_target("attack_windup")
				_hit_targets_this_swing.clear()
				_swing_triggered_feedback = false
				_fervour_gained_this_swing = 0.0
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
				_trigger_weapon_slash_fx(res.next_facing, res.attack_step_index)
				_play_sfx("attack_sword")
			"attack_hit":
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
	if _state.state != _PlayerStateMachine.State.ATTACK or res.attack_phase != "active":
		return
	if res.is_frozen:
		return

	var box_size: Vector2 = _active_step_cfg.get("hitbox_size", _weapon_data.get("hitbox_size", Vector2(44.0, 30.0)))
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

	var is_real_enemy := enemy.is_in_group("enemies")
	var dmg_mult := _get_player_dmg_mult()
	base_dmg = maxi(1, roundi(float(base_dmg) * dmg_mult))

	var knockback_px := float(_active_step_cfg.get("knockback_px", float(_active_step_cfg.get("push", 1.2)) * 10.0))
	var pop_up_vy := float(_active_step_cfg.get("pop_up_vy", 0.0))
	var hit_stop := float(_active_step_cfg.get("hit_stop", 0.05))
	var interrupts_windup := bool(_active_step_cfg.get("interrupts_windup", false)) or is_finisher
	var poise_dmg := int(_active_step_cfg.get("poise_damage", 1 if is_finisher else 0))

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

	if is_real_enemy and hit_accepted:
		_award_melee_fervour()

	if is_finisher and hit_accepted:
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
		_trigger_camera_shake(shake_amp, shake_dur)


func _resolve_enemy_from_node(node: Node) -> Node:
	if node == null:
		return null
	if (node.is_in_group("enemies") or node.is_in_group("hittables")) and node.has_method("take_hit"):
		return node
	var p := node.get_parent()
	if p != null and (p.is_in_group("enemies") or p.is_in_group("hittables")) and p.has_method("take_hit"):
		return p
	return null


# ==============================================================================
# SLASH FX & VISUALS
# ==============================================================================

func _trigger_weapon_slash_fx(facing: int, step_idx: int) -> void:
	slash_fx_sprite.flip_h = facing < 0
	slash_fx_sprite.flip_v = false
	slash_fx_sprite.modulate = Color.WHITE
	slash_fx_sprite.scale = Vector2.ONE
	slash_fx_sprite.rotation = 0.0
	slash_fx_sprite.speed_scale = 1.0

	var dir_x := -1.0 if facing < 0 else 1.0
	if not _using_purple_impact_fx and not bool(_slash_spec.get("ok", false)):
		return
	slash_fx_sprite.position = Vector2(dir_x * 18.0, -16.0)
	slash_fx_sprite.offset = Vector2(dir_x * 4.0, -4.0)
	if not _config.weapon_steps.is_empty():
		match step_idx:
			0:
				slash_fx_sprite.position = Vector2(dir_x * 18.0, -16.0)
				slash_fx_sprite.offset = Vector2(dir_x * 4.0, -4.0)
				slash_fx_sprite.scale = Vector2(0.80, 0.80)
				slash_fx_sprite.speed_scale = 1.15 if _using_purple_impact_fx else 2.5
			1:
				slash_fx_sprite.position = Vector2(dir_x * 18.0, -16.0)
				slash_fx_sprite.offset = Vector2(dir_x * 4.0, 4.0)
				slash_fx_sprite.flip_v = true
				slash_fx_sprite.scale = Vector2(0.84, 0.84)
				slash_fx_sprite.speed_scale = 1.15 if _using_purple_impact_fx else 2.5
			2:
				slash_fx_sprite.position = Vector2(dir_x * 22.0, -16.0)
				slash_fx_sprite.offset = Vector2(dir_x * 4.0, -4.0)
				slash_fx_sprite.scale = Vector2(0.92, 0.58)
				slash_fx_sprite.speed_scale = 1.20 if _using_purple_impact_fx else 2.6
			3:
				slash_fx_sprite.position = Vector2(dir_x * 18.0, -18.0)
				slash_fx_sprite.offset = Vector2(dir_x * 4.0, -4.0)
				slash_fx_sprite.rotation = dir_x * 0.22
				slash_fx_sprite.scale = Vector2(0.88, 1.05)
				slash_fx_sprite.speed_scale = 1.05 if _using_purple_impact_fx else 2.2
			4:
				slash_fx_sprite.position = Vector2(dir_x * 20.0, -16.0)
				slash_fx_sprite.offset = Vector2(dir_x * 4.0, -4.0)
				slash_fx_sprite.rotation = dir_x * 0.14
				slash_fx_sprite.scale = Vector2(0.96, 0.96)
				slash_fx_sprite.modulate = Color("#ffd2a6")
				slash_fx_sprite.speed_scale = 1.00 if _using_purple_impact_fx else 1.8
			5:
				slash_fx_sprite.position = Vector2(dir_x * 24.0, -17.0)
				slash_fx_sprite.offset = Vector2(dir_x * 4.0, -4.0)
				slash_fx_sprite.scale = Vector2(1.22, 1.22)
				slash_fx_sprite.modulate = Color("#ffcf86")
				slash_fx_sprite.speed_scale = 0.85 if _using_purple_impact_fx else 0.95
				if not _using_purple_impact_fx:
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
	if slash_fx_sprite.sprite_frames != null and slash_fx_sprite.sprite_frames.has_animation(_slash_anim_name):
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
			if _wall_jump_anim_timer > 0.0 and frames != null and frames.has_animation("wall_jump"):
				_play_if_needed("wall_jump")
			elif _jump_anticipation_timer > 0.0 and frames != null and frames.has_animation("jump_anticipation"):
				_play_if_needed("jump_anticipation")
			elif frames != null and frames.has_animation("jump_up"):
				_play_if_needed("jump_up")
			else:
				_play_if_needed("jump")
		_PlayerStateMachine.State.FALL:
			_play_if_needed("fall")
		_PlayerStateMachine.State.DODGE:
			if frames != null and frames.has_animation("slide"):
				_play_if_needed("slide")
			elif frames != null and frames.has_animation("dodge"):
				_play_if_needed("dodge")
			else:
				_play_if_needed("dash")
		_PlayerStateMachine.State.AIR_DASH:
			_play_if_needed("air_dash")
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


func _update_juice_timers(delta: float, _res: _PlayerStateMachine.StepResult, pre_move_vy: float) -> void:
	_cape_elapsed += delta
	_land_anim_timer = maxf(0.0, _land_anim_timer - delta)
	_jump_anticipation_timer = maxf(0.0, _jump_anticipation_timer - delta)
	_wall_jump_anim_timer = maxf(0.0, _wall_jump_anim_timer - delta)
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

	if _state.state == _PlayerStateMachine.State.DODGE or _state.state == _PlayerStateMachine.State.AIR_DASH:
		_dodge_afterimage_timer += delta
		if _dodge_afterimage_timer >= 0.055:
			_dodge_afterimage_timer = 0.0
			_spawn_dodge_afterimage()

	_visual_squash = _JuiceEffects.step_squash(_visual_squash, delta, 14.0)
	if visual_pivot != null:
		visual_pivot.scale = _visual_squash
	if cape_trail != null:
		cape_trail.points = _JuiceEffects.compute_cape_points(_state.facing, velocity, _cape_elapsed)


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
	elif _prayer_aegis_timer > 0.0:
		animated_sprite.modulate = Color(1.35, 1.18, 0.65, 0.95)
	elif _parry_window_timer > 0.0:
		animated_sprite.modulate = Color(1.15, 1.25, 1.45, 1.0)
	elif _state.invuln_timer > 0.0:
		if _state.state == _PlayerStateMachine.State.DODGE or _state.state == _PlayerStateMachine.State.AIR_DASH:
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


func _spawn_callout(text_str: String, col: Color = Color(1.0, 0.761, 0.239, 1.0)) -> void:
	var root := get_parent()
	if root == null:
		return
	var num := _DamageNumberScene.instantiate()
	num.global_position = global_position + Vector2(0, -40)
	root.add_child(num)
	if num.has_method("setup_text"):
		num.call("setup_text", text_str, col, 9)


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


func _play_sfx(sfx_id: String, pitch_jitter: float = 0.06) -> void:
	if not is_inside_tree():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_id, pitch_jitter)
