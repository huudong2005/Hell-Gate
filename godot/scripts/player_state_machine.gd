class_name PlayerStateMachine
extends RefCounted

## Pure locomotion & multi-weapon combat state machine (Seam 1).
## Zero SceneTree/Node dependencies; deterministic under unit tests.
## Preserves 100% GĐ0 single-slash compatibility when Config.weapon_steps is empty.

const _CombatTimingData := preload("res://scripts/combat_timing_data.gd")

enum State {
	IDLE,
	RUN,
	JUMP,
	FALL,
	DODGE,
	ATTACK,
	HURT,
	AIR_DASH,
}


class Config extends RefCounted:
	var max_run_speed: float = 118.0
	var ground_accel: float = 1200.0
	var ground_decel: float = 1600.0
	var air_accel: float = 720.0
	var air_decel: float = 420.0
	var jump_velocity: float = -318.0
	var double_jump_velocity: float = -286.0
	var gravity_up: float = 1020.0
	var gravity_fall: float = 1550.0
	var jump_cut_gravity_multiplier: float = 2.6
	var max_fall_speed: float = 480.0
	var coyote_time: float = 0.10
	var jump_buffer_time: float = 0.10
	var air_jumps_max: int = 1
	var dodge_speed: float = 265.0
	var dodge_duration: float = 0.30
	var dodge_recovery: float = 0.06
	var dodge_cooldown: float = 0.45
	var dodge_iframes: float = 0.22
	var air_dash_speed: float = 265.0
	var air_dash_duration: float = 0.25
	var air_dash_iframes: float = 0.20
	var hurt_iframes: float = 0.65
	var hurt_knockback_speed: float = 110.0
	var hurt_knockback_duration: float = 0.12
	var post_dodge_crit_window: float = 0.60
	var attack_lunge_speed: float = 55.0
	var combat_timing: _CombatTimingData = _CombatTimingData.new()

	# GĐ1 multi-weapon fields (empty weapon_steps falls back to GĐ0 combat_timing)
	var weapon_index: int = 0
	var weapon_type: String = "melee"
	var weapon_steps: Array[Dictionary] = []
	var combo_window: float = 0.30
	var attack_cooldown: float = 0.0
	var air_stall_duration: float = 0.0

	func apply_weapon(weapon_data: Dictionary) -> void:
		weapon_index = int(weapon_data.get("index", 0))
		weapon_type = str(weapon_data.get("type", "melee"))
		combo_window = float(weapon_data.get("combo_window", 0.30))
		attack_cooldown = float(weapon_data.get("cooldown", 0.0))
		air_stall_duration = float(weapon_data.get("air_stall_duration", 0.0))
		weapon_steps.clear()
		var raw_steps: Variant = weapon_data.get("steps", [])
		if raw_steps is Array:
			for s in raw_steps:
				if s is Dictionary:
					weapon_steps.append((s as Dictionary).duplicate(true))


class InputSnapshot extends RefCounted:
	var move_x: float = 0.0
	var jump_just_pressed: bool = false
	var jump_held: bool = true
	var dodge_just_pressed: bool = false
	var attack_just_pressed: bool = false

	static func create(
		p_move_x: float = 0.0,
		p_jump_just_pressed: bool = false,
		p_jump_held: bool = true,
		p_dodge_just_pressed: bool = false,
		p_attack_just_pressed: bool = false
	) -> InputSnapshot:
		var s := InputSnapshot.new()
		s.move_x = clampf(p_move_x, -1.0, 1.0)
		s.jump_just_pressed = p_jump_just_pressed
		s.jump_held = p_jump_held
		s.dodge_just_pressed = p_dodge_just_pressed
		s.attack_just_pressed = p_attack_just_pressed
		return s


class PhysicsSensors extends RefCounted:
	var is_on_floor: bool = false
	var velocity: Vector2 = Vector2.ZERO

	static func create(p_is_on_floor: bool = false, p_velocity: Vector2 = Vector2.ZERO) -> PhysicsSensors:
		var s := PhysicsSensors.new()
		s.is_on_floor = p_is_on_floor
		s.velocity = p_velocity
		return s


class StateSnapshot extends RefCounted:
	var state: int = State.IDLE
	var facing: int = 1
	var air_jumps_left: int = 1
	var air_dash_available: bool = true
	var state_elapsed: float = 0.0
	var dodge_cooldown: float = 0.0
	var coyote_timer: float = 0.0
	var jump_buffer_timer: float = 0.0
	var hit_stop_timer: float = 0.0
	var attack_fx_emitted: bool = false
	var attack_hit_emitted: bool = false
	var combo_step: int = 0
	var combo_reset_timer: float = 0.0
	var combo_queued: bool = false
	var attack_cooldown_timer: float = 0.0
	var invuln_timer: float = 0.0
	var post_dodge_crit_timer: float = 0.0
	var hurt_knockback_dir: int = 0
	var air_stall_timer: float = 0.0

	func duplicate_snapshot() -> StateSnapshot:
		var c := StateSnapshot.new()
		c.state = state
		c.facing = facing
		c.air_jumps_left = air_jumps_left
		c.air_dash_available = air_dash_available
		c.state_elapsed = state_elapsed
		c.dodge_cooldown = dodge_cooldown
		c.coyote_timer = coyote_timer
		c.jump_buffer_timer = jump_buffer_timer
		c.hit_stop_timer = hit_stop_timer
		c.attack_fx_emitted = attack_fx_emitted
		c.attack_hit_emitted = attack_hit_emitted
		c.combo_step = combo_step
		c.combo_reset_timer = combo_reset_timer
		c.combo_queued = combo_queued
		c.attack_cooldown_timer = attack_cooldown_timer
		c.invuln_timer = invuln_timer
		c.post_dodge_crit_timer = post_dodge_crit_timer
		c.hurt_knockback_dir = hurt_knockback_dir
		c.air_stall_timer = air_stall_timer
		return c


class StepResult extends RefCounted:
	var next_state: int = State.IDLE
	var next_velocity: Vector2 = Vector2.ZERO
	var next_facing: int = 1
	var next_air_jumps_left: int = 1
	var next_state_elapsed: float = 0.0
	var next_dodge_cooldown: float = 0.0
	var next_coyote_timer: float = 0.0
	var next_jump_buffer_timer: float = 0.0
	var next_hit_stop_timer: float = 0.0
	var attack_phase: String = ""
	var attack_frame: int = 0
	var attack_step_index: int = 0
	var is_frozen: bool = false
	var events: Array[String] = []
	var next_snapshot: StateSnapshot = StateSnapshot.new()


static func state_name(s: int) -> String:
	match s:
		State.IDLE:
			return "IDLE"
		State.RUN:
			return "RUN"
		State.JUMP:
			return "JUMP"
		State.FALL:
			return "FALL"
		State.DODGE:
			return "DODGE"
		State.AIR_DASH:
			return "AIR_DASH"
		State.ATTACK:
			return "ATTACK"
		State.HURT:
			return "HURT"
		_:
			return "UNKNOWN"


static func enter_hurt(snap: StateSnapshot, knockback_dir: int, cfg: Config) -> void:
	snap.state = State.HURT
	snap.state_elapsed = 0.0
	snap.hurt_knockback_dir = -1 if knockback_dir < 0 else 1
	snap.invuln_timer = maxf(snap.invuln_timer, cfg.hurt_iframes)
	snap.hit_stop_timer = 0.0
	snap.attack_fx_emitted = false
	snap.attack_hit_emitted = false
	snap.combo_queued = false
	snap.combo_step = 0
	snap.combo_reset_timer = 0.0


static func step(
	input: InputSnapshot,
	sensors: PhysicsSensors,
	state: StateSnapshot,
	dt: float,
	config: Config = null
) -> StepResult:
	var cfg := config if config != null else Config.new()
	var timing: _CombatTimingData = cfg.combat_timing if cfg.combat_timing != null else _CombatTimingData.new()
	var safe_dt := maxf(0.0, dt)

	var snap := state.duplicate_snapshot()
	snap.dodge_cooldown = maxf(0.0, snap.dodge_cooldown - safe_dt)
	snap.attack_cooldown_timer = maxf(0.0, snap.attack_cooldown_timer - safe_dt)
	snap.invuln_timer = maxf(0.0, snap.invuln_timer - safe_dt)
	snap.post_dodge_crit_timer = maxf(0.0, snap.post_dodge_crit_timer - safe_dt)
	snap.air_stall_timer = maxf(0.0, snap.air_stall_timer - safe_dt)

	if snap.state != State.ATTACK and snap.combo_reset_timer > 0.0:
		snap.combo_reset_timer = maxf(0.0, snap.combo_reset_timer - safe_dt)
		if snap.combo_reset_timer <= 0.0:
			snap.combo_step = 0

	var events: Array[String] = []
	var next_vel := sensors.velocity

	# 1. Hit-stop freeze during ATTACK
	if snap.state == State.ATTACK and snap.hit_stop_timer > 0.0:
		if safe_dt + 0.00001 < snap.hit_stop_timer:
			snap.hit_stop_timer = snap.hit_stop_timer - safe_dt
			return _make_result(snap, Vector2.ZERO, "hit_stop", 2, true, events)
		safe_dt = maxf(0.0, safe_dt - snap.hit_stop_timer)
		snap.hit_stop_timer = 0.0

	# 2. Floor / coyote & jump buffer updates
	if sensors.is_on_floor:
		snap.air_jumps_left = cfg.air_jumps_max
		snap.air_dash_available = true
		snap.coyote_timer = cfg.coyote_time
	else:
		snap.coyote_timer = maxf(0.0, snap.coyote_timer - safe_dt)

	if input.jump_just_pressed:
		snap.jump_buffer_timer = cfg.jump_buffer_time
	else:
		snap.jump_buffer_timer = maxf(0.0, snap.jump_buffer_timer - safe_dt)

	# 3. HURT knockback state
	if snap.state == State.HURT:
		snap.state_elapsed += safe_dt
		next_vel.x = float(snap.hurt_knockback_dir) * cfg.hurt_knockback_speed
		if sensors.is_on_floor:
			next_vel.y = 0.0
		else:
			next_vel.y = minf(cfg.max_fall_speed, sensors.velocity.y + cfg.gravity_fall * safe_dt)
		if snap.state_elapsed >= cfg.hurt_knockback_duration:
			snap.state_elapsed = 0.0
			if not sensors.is_on_floor:
				snap.state = State.FALL
			elif absf(input.move_x) > 0.01:
				snap.state = State.RUN
			else:
				snap.state = State.IDLE
		return _make_result(snap, next_vel, "", 0, false, events)

	# 4. Active DODGE state (ground-only slide, §25.12)
	if snap.state == State.DODGE:
		if not sensors.is_on_floor:
			events.append("dodge_finished")
			snap.state = State.FALL
			snap.state_elapsed = 0.0
			snap.coyote_timer = 0.0
			next_vel.x = float(snap.facing) * cfg.max_run_speed * 0.85
			next_vel.y = minf(cfg.max_fall_speed, sensors.velocity.y + cfg.gravity_fall * safe_dt)
			return _make_result(snap, next_vel, "", 0, false, events)

		snap.state_elapsed += safe_dt
		var active_duration := maxf(0.0, cfg.dodge_duration - cfg.dodge_recovery)
		if snap.state_elapsed >= cfg.dodge_duration:
			events.append("dodge_finished")
			snap.post_dodge_crit_timer = cfg.post_dodge_crit_window
			next_vel = Vector2(float(snap.facing) * cfg.max_run_speed * 0.35, 0.0)
			snap.state_elapsed = 0.0
			if absf(input.move_x) > 0.01:
				snap.state = State.RUN
			else:
				snap.state = State.IDLE
		elif snap.state_elapsed >= active_duration:
			next_vel = Vector2(float(snap.facing) * cfg.max_run_speed * 0.35, 0.0)
		else:
			next_vel = Vector2(float(snap.facing) * cfg.dodge_speed, 0.0)
		return _make_result(snap, next_vel, "", 0, false, events)

	# 4b. Active AIR_DASH state (air-only horizontal dash, preserves current vy)
	if snap.state == State.AIR_DASH:
		snap.state_elapsed += safe_dt
		if sensors.is_on_floor or snap.state_elapsed >= cfg.air_dash_duration:
			events.append("air_dash_finished")
			snap.state_elapsed = 0.0
			if sensors.is_on_floor:
				snap.air_dash_available = true
				next_vel = Vector2(float(snap.facing) * cfg.max_run_speed * 0.35, 0.0)
				if absf(input.move_x) > 0.01:
					snap.state = State.RUN
				else:
					snap.state = State.IDLE
			else:
				snap.state = State.FALL
				next_vel = Vector2(float(snap.facing) * cfg.max_run_speed * 0.85, sensors.velocity.y)
		else:
			next_vel = Vector2(float(snap.facing) * cfg.air_dash_speed, sensors.velocity.y)
		return _make_result(snap, next_vel, "", 0, false, events)

	# 5. Active ATTACK state (GĐ1 multi-step or GĐ0 fallback)
	if snap.state == State.ATTACK:
		# Allow responsive dodge-cancel out of ATTACK ONLY on floor (when not in hit-stop)
		if sensors.is_on_floor and input.dodge_just_pressed and snap.dodge_cooldown <= 0.0:
			if absf(input.move_x) > 0.01:
				snap.facing = 1 if input.move_x > 0.0 else -1
			events.append("attack_finished")
			snap.state = State.DODGE
			snap.state_elapsed = 0.0
			snap.dodge_cooldown = cfg.dodge_cooldown
			snap.invuln_timer = maxf(snap.invuln_timer, cfg.dodge_iframes)
			snap.attack_fx_emitted = false
			snap.attack_hit_emitted = false
			snap.combo_queued = false
			snap.combo_step = 0
			snap.combo_reset_timer = 0.0
			next_vel = Vector2(float(snap.facing) * cfg.dodge_speed, 0.0)
			events.append("dodged")
			return _make_result(snap, next_vel, "", 0, false, events)

		if not cfg.weapon_steps.is_empty():
			return _step_gd1_attack(input, sensors, snap, safe_dt, cfg, events)

		# GĐ0 single-slash compatibility path (tested by test_seams.gd)
		snap.state_elapsed += safe_dt
		if sensors.is_on_floor:
			next_vel.y = 0.0
		else:
			next_vel.y = minf(cfg.max_fall_speed, sensors.velocity.y + cfg.gravity_fall * safe_dt)
		next_vel.x = move_toward(sensors.velocity.x, 0.0, cfg.ground_decel * 0.85 * safe_dt)

		var t_windup := timing.windup
		var t_hit := timing.hit_timestamp_from_start()
		var t_recovery := timing.recovery_timestamp_from_start()
		var t_end := timing.total_timeline_duration()

		if not snap.attack_fx_emitted and snap.state_elapsed >= t_windup:
			snap.attack_fx_emitted = true
			events.append("attack_fx_started")
			next_vel.x = float(snap.facing) * cfg.attack_lunge_speed

		if not snap.attack_hit_emitted and snap.state_elapsed >= t_hit:
			snap.attack_hit_emitted = true
			events.append("attack_hit")
			snap.hit_stop_timer = timing.hit_stop
			if snap.hit_stop_timer > 0.0:
				return _make_result(snap, Vector2.ZERO, "hit_stop", 2, true, events)

		if snap.state_elapsed >= t_end:
			events.append("attack_finished")
			snap.state_elapsed = 0.0
			snap.attack_fx_emitted = false
			snap.attack_hit_emitted = false
			if not sensors.is_on_floor:
				snap.state = State.FALL
			elif absf(input.move_x) > 0.01:
				snap.state = State.RUN
			else:
				snap.state = State.IDLE
			return _make_result(snap, next_vel, "", 0, false, events)

		var phase := _compute_attack_phase(snap.state_elapsed, t_windup, t_hit, t_recovery)
		var frame := _compute_attack_frame(snap.state_elapsed, t_windup, t_hit, t_recovery)
		return _make_result(snap, next_vel, phase, frame, false, events)

	# 6. Free states: IDLE / RUN / JUMP / FALL
	if absf(input.move_x) > 0.01:
		snap.facing = 1 if input.move_x > 0.0 else -1

	if sensors.is_on_floor and input.dodge_just_pressed and snap.dodge_cooldown <= 0.0:
		snap.state = State.DODGE
		snap.state_elapsed = 0.0
		snap.dodge_cooldown = cfg.dodge_cooldown
		snap.invuln_timer = maxf(snap.invuln_timer, cfg.dodge_iframes)
		snap.jump_buffer_timer = 0.0
		next_vel = Vector2(float(snap.facing) * cfg.dodge_speed, 0.0)
		events.append("dodged")
		return _make_result(snap, next_vel, "", 0, false, events)

	if not sensors.is_on_floor and input.dodge_just_pressed and snap.air_dash_available:
		snap.state = State.AIR_DASH
		snap.state_elapsed = 0.0
		snap.air_dash_available = false
		snap.invuln_timer = maxf(snap.invuln_timer, cfg.air_dash_iframes)
		snap.jump_buffer_timer = 0.0
		next_vel = Vector2(float(snap.facing) * cfg.air_dash_speed, sensors.velocity.y)
		events.append("air_dashed")
		return _make_result(snap, next_vel, "", 0, false, events)

	if input.attack_just_pressed and (cfg.weapon_steps.is_empty() or snap.attack_cooldown_timer <= 0.0):
		snap.state = State.ATTACK
		snap.state_elapsed = 0.0
		snap.attack_fx_emitted = false
		snap.attack_hit_emitted = false
		snap.combo_queued = false
		snap.hit_stop_timer = 0.0
		snap.jump_buffer_timer = 0.0
		if not cfg.weapon_steps.is_empty():
			snap.combo_step = clampi(snap.combo_step, 0, cfg.weapon_steps.size() - 1)
		else:
			snap.combo_step = 0
		next_vel.x = sensors.velocity.x * 0.35
		next_vel.y = 0.0 if sensors.is_on_floor else sensors.velocity.y * 0.5
		events.append("attack_started")
		return _make_result(snap, next_vel, "windup", 0, false, events)

	# Horizontal acceleration / deceleration
	var target_vx := input.move_x * cfg.max_run_speed
	if sensors.is_on_floor:
		if absf(input.move_x) > 0.01:
			var reversing := (next_vel.x * input.move_x) < 0.0
			var accel := cfg.ground_accel + (cfg.ground_decel if reversing else 0.0)
			next_vel.x = move_toward(next_vel.x, target_vx, accel * safe_dt)
		else:
			next_vel.x = move_toward(next_vel.x, 0.0, cfg.ground_decel * safe_dt)
	else:
		if absf(input.move_x) > 0.01:
			next_vel.x = move_toward(next_vel.x, target_vx, cfg.air_accel * safe_dt)
		else:
			next_vel.x = move_toward(next_vel.x, 0.0, cfg.air_decel * safe_dt)

	# Jump / Coyote / Double Jump
	var jumped_this_step := false
	if snap.jump_buffer_timer > 0.0:
		if snap.coyote_timer > 0.0:
			next_vel.y = cfg.jump_velocity
			snap.jump_buffer_timer = 0.0
			snap.coyote_timer = 0.0
			jumped_this_step = true
			events.append("jumped")
		elif snap.air_jumps_left > 0:
			snap.air_jumps_left -= 1
			next_vel.y = cfg.double_jump_velocity
			snap.jump_buffer_timer = 0.0
			jumped_this_step = true
			events.append("double_jumped")

	# Gravity
	if not jumped_this_step:
		if sensors.is_on_floor:
			next_vel.y = 0.0
		else:
			var grav := cfg.gravity_up if next_vel.y < 0.0 else cfg.gravity_fall
			if next_vel.y < 0.0 and not input.jump_held:
				grav *= cfg.jump_cut_gravity_multiplier
			next_vel.y = minf(cfg.max_fall_speed, next_vel.y + grav * safe_dt)

	# Next locomotion state
	var prev_state := snap.state
	if jumped_this_step:
		snap.state = State.JUMP
	elif not sensors.is_on_floor:
		snap.state = State.JUMP if next_vel.y < 0.0 else State.FALL
	elif absf(input.move_x) > 0.01:
		snap.state = State.RUN
	else:
		snap.state = State.IDLE

	if snap.state == prev_state:
		snap.state_elapsed += safe_dt
	else:
		snap.state_elapsed = 0.0

	return _make_result(snap, next_vel, "", 0, false, events)


static func _step_gd1_attack(
	input: InputSnapshot,
	sensors: PhysicsSensors,
	snap: StateSnapshot,
	safe_dt: float,
	cfg: Config,
	events: Array[String]
) -> StepResult:
	var step_idx := clampi(snap.combo_step, 0, cfg.weapon_steps.size() - 1)
	var step_cfg: Dictionary = cfg.weapon_steps[step_idx]
	var t_windup := maxf(0.01, float(step_cfg.get("windup", 0.10)))
	var t_active := maxf(0.01, float(step_cfg.get("active", 0.08)))
	var t_recovery := maxf(0.01, float(step_cfg.get("recovery", 0.14)))
	var t_active_end := t_windup + t_active
	var t_end := t_active_end + t_recovery

	snap.state_elapsed += safe_dt

	# Queue next combo step if attack pressed during active/recovery (or after windup starts)
	if input.attack_just_pressed and step_idx + 1 < cfg.weapon_steps.size():
		if snap.state_elapsed >= t_windup * 0.4:
			snap.combo_queued = true

	var next_vel := sensors.velocity
	if sensors.is_on_floor:
		next_vel.y = 0.0
	elif snap.air_stall_timer > 0.0:
		next_vel.y = 0.0
	else:
		next_vel.y = minf(cfg.max_fall_speed, sensors.velocity.y + cfg.gravity_fall * safe_dt * 0.65)
	next_vel.x = move_toward(sensors.velocity.x, 0.0, cfg.ground_decel * 0.85 * safe_dt)

	if not snap.attack_fx_emitted and snap.state_elapsed >= t_windup:
		snap.attack_fx_emitted = true
		events.append("attack_fx_started")
		var lunge := float(step_cfg.get("lunge_speed", 30.0))
		if cfg.weapon_type == "ranged":
			snap.attack_cooldown_timer = cfg.attack_cooldown
			if not sensors.is_on_floor and cfg.air_stall_duration > 0.0:
				snap.air_stall_timer = cfg.air_stall_duration
				next_vel.y = 0.0
			events.append("ranged_fire")
		elif lunge > 0.0:
			next_vel.x = float(snap.facing) * lunge

	# Chain immediately into next combo step once active phase ends if queued
	if snap.combo_queued and snap.state_elapsed >= t_active_end:
		if absf(input.move_x) > 0.01:
			snap.facing = 1 if input.move_x > 0.0 else -1
		events.append("attack_finished")
		snap.combo_step = step_idx + 1
		snap.state_elapsed = 0.0
		snap.attack_fx_emitted = false
		snap.attack_hit_emitted = false
		snap.combo_queued = false
		events.append("attack_started")
		return _make_result(snap, next_vel, "windup", 0, false, events)

	if snap.state_elapsed >= t_end:
		events.append("attack_finished")
		snap.state_elapsed = 0.0
		snap.attack_fx_emitted = false
		snap.attack_hit_emitted = false
		snap.combo_queued = false
		if step_idx + 1 < cfg.weapon_steps.size():
			snap.combo_step = step_idx + 1
			snap.combo_reset_timer = float(step_cfg.get("combo_window", cfg.combo_window))
		else:
			snap.combo_step = 0
			snap.combo_reset_timer = 0.0

		if not sensors.is_on_floor:
			snap.state = State.FALL
		elif absf(input.move_x) > 0.01:
			snap.state = State.RUN
		else:
			snap.state = State.IDLE
		return _make_result(snap, next_vel, "", 0, false, events)

	var phase := "windup"
	var frame := 0
	if snap.state_elapsed >= t_active_end:
		var rec_progress := (snap.state_elapsed - t_active_end) / t_recovery
		phase = "recovery"
		frame = 2 if rec_progress < 0.45 else 3
	elif snap.state_elapsed >= t_windup:
		phase = "active"
		frame = 1

	return _make_result(snap, next_vel, phase, frame, false, events)


static func _compute_attack_phase(elapsed: float, t_windup: float, t_hit: float, t_recovery: float) -> String:
	if elapsed < t_windup:
		return "windup"
	if elapsed < t_hit:
		return "active"
	if elapsed < t_recovery:
		return "follow_through"
	return "recovery"


static func _compute_attack_frame(elapsed: float, t_windup: float, t_hit: float, t_recovery: float) -> int:
	if elapsed < t_windup:
		return 0
	if elapsed < t_hit:
		return 1
	if elapsed < t_recovery:
		return 2
	return 3


static func _make_result(
	snap: StateSnapshot,
	velocity: Vector2,
	phase: String,
	frame: int,
	frozen: bool,
	events: Array[String]
) -> StepResult:
	var res := StepResult.new()
	res.next_state = snap.state
	res.next_velocity = velocity
	res.next_facing = snap.facing
	res.next_air_jumps_left = snap.air_jumps_left
	res.next_state_elapsed = snap.state_elapsed
	res.next_dodge_cooldown = snap.dodge_cooldown
	res.next_coyote_timer = snap.coyote_timer
	res.next_jump_buffer_timer = snap.jump_buffer_timer
	res.next_hit_stop_timer = snap.hit_stop_timer
	res.attack_phase = phase
	res.attack_frame = frame
	res.attack_step_index = snap.combo_step
	res.is_frozen = frozen
	res.events = events
	res.next_snapshot = snap
	return res
