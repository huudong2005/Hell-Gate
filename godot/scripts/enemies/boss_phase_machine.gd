class_name BossPhaseMachine
extends RefCounted

## Pure state & 3-phase pattern machine for Boss Biome 1 "Đại Cai Ngục Malakor" (Seam 6).
## Zero SceneTree/Node dependencies; deterministic under headless unit tests.

enum AIState {
	IDLE,
	STALK,
	PATTERN_WINDUP,
	PATTERN_ACTIVE,
	PATTERN_RECOVERY,
	PHASE_TRANSITION,
	POISE_STUN,
}

enum Pattern {
	NONE,
	CHAIN_SWEEP,
	GROUND_SLAM,
	FIERY_DASH,
	DOUBLE_WAVE,
}

const PHASE2_THRESHOLD: float = 0.65
const PHASE3_THRESHOLD: float = 0.30
const POISE_THRESHOLD: int = 3


class InputSnapshot extends RefCounted:
	var hp: int = 650
	var max_hp: int = 650
	var torch_tier: int = 2 # 0=EXTINGUISHED, 1=DIM, 2=STRONG
	var player_dx: float = 0.0 # player.x - boss.x
	var player_dy: float = 0.0 # player.y - boss.y
	var player_in_arena: bool = false
	var hit_wall: bool = false
	var dist_to_player: float = 999.0
	var rng_roll: float = 0.5

	static func create(
		p_hp: int = 650,
		p_max_hp: int = 650,
		p_torch_tier: int = 2,
		p_player_dx: float = -80.0,
		p_player_dy: float = 0.0,
		p_in_arena: bool = true,
		p_hit_wall: bool = false,
		p_rng_roll: float = 0.5
	) -> InputSnapshot:
		var s := InputSnapshot.new()
		s.hp = p_hp
		s.max_hp = maxi(1, p_max_hp)
		s.torch_tier = p_torch_tier
		s.player_dx = p_player_dx
		s.player_dy = p_player_dy
		s.player_in_arena = p_in_arena
		s.hit_wall = p_hit_wall
		s.dist_to_player = sqrt(p_player_dx * p_player_dx + p_player_dy * p_player_dy)
		s.rng_roll = clampf(p_rng_roll, 0.0, 1.0)
		return s


class StateSnapshot extends RefCounted:
	var phase: int = 1
	var ai_state: int = AIState.IDLE
	var active_pattern: int = Pattern.NONE
	var double_wave_stage: int = 0 # 0=sweep, 1=slam_windup, 2=slam_active
	var facing: int = -1
	var state_timer: float = 0.0
	var attack_cooldown: float = 0.4
	var dash_cooldown: float = 1.5
	var double_wave_cooldown: float = 0.5
	var is_active: bool = false
	var is_invulnerable: bool = false
	var poise_counter: int = 0
	var poise_decay_timer: float = 0.0
	var dash_hit_wall: bool = false

	func duplicate_snapshot() -> StateSnapshot:
		var c := StateSnapshot.new()
		c.phase = phase
		c.ai_state = ai_state
		c.active_pattern = active_pattern
		c.double_wave_stage = double_wave_stage
		c.facing = facing
		c.state_timer = state_timer
		c.attack_cooldown = attack_cooldown
		c.dash_cooldown = dash_cooldown
		c.double_wave_cooldown = double_wave_cooldown
		c.is_active = is_active
		c.is_invulnerable = is_invulnerable
		c.poise_counter = poise_counter
		c.poise_decay_timer = poise_decay_timer
		c.dash_hit_wall = dash_hit_wall
		return c


class StepResult extends RefCounted:
	var next_phase: int = 1
	var next_ai_state: int = AIState.IDLE
	var active_pattern: int = Pattern.NONE
	var next_velocity_x: float = 0.0
	var next_facing: int = -1
	var is_invulnerable: bool = false
	var active_hitbox_id: String = ""
	var events: Array[String] = []
	var next_snapshot: StateSnapshot = StateSnapshot.new()


static func compute_target_phase(hp: int, max_hp: int, torch_tier: int) -> int:
	if torch_tier == 0:
		return 3
	var ratio := float(hp) / float(maxi(1, max_hp))
	if ratio < PHASE3_THRESHOLD:
		return 3
	if ratio <= PHASE2_THRESHOLD:
		return 2
	return 1


static func pattern_name(p: int) -> String:
	match p:
		Pattern.CHAIN_SWEEP:
			return "CHAIN_SWEEP"
		Pattern.GROUND_SLAM:
			return "GROUND_SLAM"
		Pattern.FIERY_DASH:
			return "FIERY_DASH"
		Pattern.DOUBLE_WAVE:
			return "DOUBLE_WAVE"
		_:
			return "NONE"


static func get_torch_combat_modifiers(torch_tier: int, dist_to_player: float) -> Dictionary:
	var boss_incoming_mult := 1.0
	if torch_tier == 2 and dist_to_player <= 112.0:
		boss_incoming_mult = 1.15
	var boss_damage_mult := 1.20 if torch_tier == 0 else 1.0
	var windup_mult := 0.85 if torch_tier == 0 else 1.0
	return {
		"incoming_damage_mult": boss_incoming_mult,
		"boss_damage_mult": boss_damage_mult,
		"windup_mult": windup_mult,
	}


static func step(input: InputSnapshot, state: StateSnapshot, dt: float) -> StepResult:
	var safe_dt := maxf(0.0, dt)
	var snap := state.duplicate_snapshot()
	var events: Array[String] = []
	var vx := 0.0
	var hitbox_id := ""

	snap.attack_cooldown = maxf(0.0, snap.attack_cooldown - safe_dt)
	snap.dash_cooldown = maxf(0.0, snap.dash_cooldown - safe_dt)
	snap.double_wave_cooldown = maxf(0.0, snap.double_wave_cooldown - safe_dt)
	if snap.poise_decay_timer > 0.0:
		snap.poise_decay_timer = maxf(0.0, snap.poise_decay_timer - safe_dt)
		if snap.poise_decay_timer <= 0.0:
			snap.poise_counter = 0

	var desired_phase := compute_target_phase(input.hp, input.max_hp, input.torch_tier)
	if snap.is_active and desired_phase > snap.phase and snap.ai_state != AIState.PHASE_TRANSITION:
		snap.phase = desired_phase
		snap.ai_state = AIState.PHASE_TRANSITION
		snap.active_pattern = Pattern.NONE
		snap.double_wave_stage = 0
		snap.state_timer = 0.0
		snap.is_invulnerable = true
		events.append("phase_changed")
		events.append("extinguish_arena_braziers")
		events.append("phase_roar_pushback")
		return _make_result(snap, 0.0, "", events)

	snap.state_timer += safe_dt
	var cd_scale := 0.85 if snap.phase >= 2 else 1.0
	var windup_scale := 0.85 if (snap.phase >= 3 or input.torch_tier == 0) else 1.0

	match snap.ai_state:
		AIState.IDLE:
			snap.is_invulnerable = false
			if input.player_in_arena:
				snap.is_active = true
				snap.facing = 1 if input.player_dx >= 0.0 else -1
				events.append("boss_activated")
				if desired_phase > snap.phase:
					snap.phase = desired_phase
					snap.ai_state = AIState.PHASE_TRANSITION
					snap.state_timer = 0.0
					snap.is_invulnerable = true
					events.append("phase_changed")
					events.append("extinguish_arena_braziers")
				else:
					snap.ai_state = AIState.STALK
					snap.state_timer = 0.0

		AIState.PHASE_TRANSITION:
			snap.is_invulnerable = true
			var trans_dur := 1.2 if snap.phase == 3 else 1.0
			if snap.state_timer >= trans_dur:
				snap.is_invulnerable = false
				snap.ai_state = AIState.STALK
				snap.state_timer = 0.0
				snap.attack_cooldown = 0.35

		AIState.POISE_STUN:
			snap.is_invulnerable = false
			if snap.state_timer >= 0.45:
				snap.ai_state = AIState.STALK
				snap.state_timer = 0.0

		AIState.STALK:
			snap.is_invulnerable = false
			if absf(input.player_dx) > 4.0:
				snap.facing = 1 if input.player_dx >= 0.0 else -1
			var abs_dx := absf(input.player_dx)
			var abs_dy := absf(input.player_dy)

			if snap.attack_cooldown <= 0.0:
				if snap.phase >= 3 and snap.double_wave_cooldown <= 0.0 and abs_dx <= 116.0 and abs_dy <= 56.0:
					_start_pattern(snap, Pattern.DOUBLE_WAVE, events)
				elif snap.phase >= 2 and snap.dash_cooldown <= 0.0 and abs_dx >= 90.0 and abs_dx <= 230.0 and abs_dy <= 48.0:
					_start_pattern(snap, Pattern.FIERY_DASH, events)
				elif abs_dx <= 64.0 and abs_dy <= 44.0 and input.rng_roll >= 0.45:
					_start_pattern(snap, Pattern.GROUND_SLAM, events)
				elif abs_dx <= 96.0 and abs_dy <= 48.0:
					_start_pattern(snap, Pattern.CHAIN_SWEEP, events)
				elif abs_dx > 36.0:
					var walk_spd := 72.0 if snap.phase >= 3 else (62.0 if snap.phase == 2 else 54.0)
					vx = float(snap.facing) * walk_spd
			elif abs_dx > 40.0:
				var walk_spd := 64.0 if snap.phase >= 2 else 52.0
				vx = float(snap.facing) * walk_spd

		AIState.PATTERN_WINDUP:
			snap.is_invulnerable = false
			if snap.state_timer < 0.14 and absf(input.player_dx) > 4.0:
				snap.facing = 1 if input.player_dx >= 0.0 else -1
			var w_dur := _get_windup_duration(snap.active_pattern, snap.double_wave_stage, windup_scale)
			if snap.state_timer >= w_dur:
				snap.ai_state = AIState.PATTERN_ACTIVE
				snap.state_timer = 0.0
				snap.dash_hit_wall = false
				events.append("attack_active")
				if snap.active_pattern == Pattern.GROUND_SLAM or (snap.active_pattern == Pattern.DOUBLE_WAVE and snap.double_wave_stage == 1):
					events.append("spawn_shockwaves")
				elif snap.active_pattern == Pattern.FIERY_DASH:
					events.append("dash_started")

		AIState.PATTERN_ACTIVE:
			snap.is_invulnerable = false
			match snap.active_pattern:
				Pattern.CHAIN_SWEEP:
					hitbox_id = "chain_sweep"
					vx = float(snap.facing) * 38.0
					if snap.state_timer >= 0.16:
						snap.ai_state = AIState.PATTERN_RECOVERY
						snap.state_timer = 0.0
						events.append("recovery_started")
				Pattern.GROUND_SLAM:
					hitbox_id = "ground_slam"
					if snap.state_timer >= 0.15:
						snap.ai_state = AIState.PATTERN_RECOVERY
						snap.state_timer = 0.0
						events.append("recovery_started")
				Pattern.FIERY_DASH:
					hitbox_id = "fiery_dash"
					vx = float(snap.facing) * 260.0
					events.append("spawn_ember_trail")
					if input.hit_wall:
						snap.dash_hit_wall = true
						snap.ai_state = AIState.PATTERN_RECOVERY
						snap.state_timer = 0.0
						events.append("dash_wall_stun")
						events.append("recovery_started")
					elif snap.state_timer >= 0.50:
						snap.ai_state = AIState.PATTERN_RECOVERY
						snap.state_timer = 0.0
						events.append("recovery_started")
				Pattern.DOUBLE_WAVE:
					if snap.double_wave_stage == 0:
						hitbox_id = "chain_sweep"
						vx = float(snap.facing) * 42.0
						if snap.state_timer >= 0.14:
							snap.double_wave_stage = 1
							snap.ai_state = AIState.PATTERN_WINDUP
							snap.state_timer = 0.0
							events.append("telegraph_started")
					else:
						hitbox_id = "ground_slam"
						if snap.state_timer >= 0.15:
							snap.ai_state = AIState.PATTERN_RECOVERY
							snap.state_timer = 0.0
							events.append("recovery_started")

		AIState.PATTERN_RECOVERY:
			snap.is_invulnerable = false
			var r_dur := _get_recovery_duration(snap.active_pattern, snap.dash_hit_wall)
			if snap.state_timer >= r_dur:
				if snap.active_pattern == Pattern.FIERY_DASH:
					snap.dash_cooldown = 4.5 * cd_scale
				elif snap.active_pattern == Pattern.DOUBLE_WAVE:
					snap.double_wave_cooldown = 3.5
				snap.attack_cooldown = 0.50 * cd_scale
				snap.active_pattern = Pattern.NONE
				snap.double_wave_stage = 0
				snap.dash_hit_wall = false
				snap.ai_state = AIState.STALK
				snap.state_timer = 0.0

	return _make_result(snap, vx, hitbox_id, events)


static func apply_poise_hit(state: StateSnapshot, poise_damage: int) -> bool:
	if poise_damage <= 0 or state.ai_state == AIState.PHASE_TRANSITION:
		return false
	state.poise_counter += poise_damage
	state.poise_decay_timer = 4.0
	if state.poise_counter >= POISE_THRESHOLD:
		state.poise_counter = 0
		state.poise_decay_timer = 0.0
		state.ai_state = AIState.POISE_STUN
		state.active_pattern = Pattern.NONE
		state.double_wave_stage = 0
		state.state_timer = 0.0
		return true
	return false


static func _start_pattern(snap: StateSnapshot, p: int, events: Array[String]) -> void:
	snap.active_pattern = p
	snap.double_wave_stage = 0
	snap.ai_state = AIState.PATTERN_WINDUP
	snap.state_timer = 0.0
	events.append("telegraph_started")


static func _get_windup_duration(p: int, double_stage: int, windup_scale: float) -> float:
	var base := 0.55
	match p:
		Pattern.CHAIN_SWEEP:
			base = 0.55
		Pattern.GROUND_SLAM:
			base = 0.60
		Pattern.FIERY_DASH:
			base = 0.55
		Pattern.DOUBLE_WAVE:
			base = 0.45 if double_stage == 0 else 0.32
	if windup_scale < 1.0:
		return maxf(0.32 if double_stage == 1 else 0.40, base * windup_scale)
	return base


static func _get_recovery_duration(p: int, dash_hit_wall: bool) -> float:
	match p:
		Pattern.CHAIN_SWEEP:
			return 0.55
		Pattern.GROUND_SLAM:
			return 0.60
		Pattern.FIERY_DASH:
			return 0.75 if dash_hit_wall else 0.55
		Pattern.DOUBLE_WAVE:
			return 0.60
		_:
			return 0.50


static func _make_result(snap: StateSnapshot, vx: float, hitbox_id: String, events: Array[String]) -> StepResult:
	var res := StepResult.new()
	res.next_phase = snap.phase
	res.next_ai_state = snap.ai_state
	res.active_pattern = snap.active_pattern
	res.next_velocity_x = vx
	res.next_facing = snap.facing
	res.is_invulnerable = snap.is_invulnerable
	res.active_hitbox_id = hitbox_id
	res.events = events
	res.next_snapshot = snap
	return res
