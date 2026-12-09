class_name AzraelPhaseMachine
extends RefCounted

## Pure state & 3-phase pattern machine for Final Boss "Vua Nguyền Azrael" (Biome 3, 950 HP).
## Thresholds: 70% (Phase 2) and 35% (Phase 3). Zero SceneTree dependencies.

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
	DUAL_BLADE_COMBO,
	ECLIPSE_CRESCENT,
	ABYSSAL_LUNGE,
	INFERNAL_PILLARS,
	SHADOW_ORBS,
	APOCALYPSE_SLAM,
	ECLIPSE_BEAM,
}

const PHASE2_THRESHOLD: float = 0.70
const PHASE3_THRESHOLD: float = 0.35
const POISE_THRESHOLD: int = 3


class InputSnapshot extends RefCounted:
	var hp: int = 950
	var max_hp: int = 950
	var torch_tier: int = 2
	var lit_arena_braziers: int = 2
	var player_dx: float = 0.0
	var player_dy: float = 0.0
	var player_in_arena: bool = false
	var hit_wall: bool = false
	var dist_to_player: float = 999.0
	var rng_roll: float = 0.5

	static func create(
		p_hp: int = 950,
		p_max_hp: int = 950,
		p_torch_tier: int = 2,
		p_player_dx: float = -80.0,
		p_player_dy: float = 0.0,
		p_in_arena: bool = true,
		p_hit_wall: bool = false,
		p_lit_braziers: int = 2,
		p_rng_roll: float = 0.5
	) -> InputSnapshot:
		var s := InputSnapshot.new()
		s.hp = p_hp
		s.max_hp = maxi(1, p_max_hp)
		s.torch_tier = p_torch_tier
		s.lit_arena_braziers = maxi(0, p_lit_braziers)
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
	var combo_stage: int = 0
	var facing: int = -1
	var state_timer: float = 0.0
	var attack_cooldown: float = 0.4
	var crescent_cooldown: float = 1.2
	var lunge_cooldown: float = 2.0
	var pillars_cooldown: float = 1.5
	var orbs_cooldown: float = 2.5
	var slam_cooldown: float = 1.0
	var beam_cooldown: float = 2.5
	var is_active: bool = false
	var is_invulnerable: bool = false
	var poise_counter: int = 0
	var poise_decay_timer: float = 0.0
	var stun_duration: float = 0.50

	func duplicate_snapshot() -> StateSnapshot:
		var c := StateSnapshot.new()
		c.phase = phase
		c.ai_state = ai_state
		c.active_pattern = active_pattern
		c.combo_stage = combo_stage
		c.facing = facing
		c.state_timer = state_timer
		c.attack_cooldown = attack_cooldown
		c.crescent_cooldown = crescent_cooldown
		c.lunge_cooldown = lunge_cooldown
		c.pillars_cooldown = pillars_cooldown
		c.orbs_cooldown = orbs_cooldown
		c.slam_cooldown = slam_cooldown
		c.beam_cooldown = beam_cooldown
		c.is_active = is_active
		c.is_invulnerable = is_invulnerable
		c.poise_counter = poise_counter
		c.poise_decay_timer = poise_decay_timer
		c.stun_duration = stun_duration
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
	if ratio <= PHASE3_THRESHOLD:
		return 3
	if ratio <= PHASE2_THRESHOLD:
		return 2
	return 1


static func pattern_name(p: int) -> String:
	match p:
		Pattern.DUAL_BLADE_COMBO:
			return "DUAL_BLADE_COMBO"
		Pattern.ECLIPSE_CRESCENT:
			return "ECLIPSE_CRESCENT"
		Pattern.ABYSSAL_LUNGE:
			return "ABYSSAL_LUNGE"
		Pattern.INFERNAL_PILLARS:
			return "INFERNAL_PILLARS"
		Pattern.SHADOW_ORBS:
			return "SHADOW_ORBS"
		Pattern.APOCALYPSE_SLAM:
			return "APOCALYPSE_SLAM"
		Pattern.ECLIPSE_BEAM:
			return "ECLIPSE_BEAM"
		_:
			return "NONE"


static func get_torch_combat_modifiers(torch_tier: int, dist_to_player: float, lit_braziers: int = 0) -> Dictionary:
	var incoming_mult := 1.0
	if torch_tier == 2 and dist_to_player <= 112.0:
		incoming_mult *= 1.15
	if lit_braziers >= 2:
		incoming_mult *= 1.10
	var boss_damage_mult := 1.20 if torch_tier == 0 else 1.0
	var windup_mult := 0.85 if torch_tier == 0 else (1.15 if lit_braziers >= 2 else 1.0)
	return {
		"incoming_damage_mult": incoming_mult,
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
	snap.crescent_cooldown = maxf(0.0, snap.crescent_cooldown - safe_dt)
	snap.lunge_cooldown = maxf(0.0, snap.lunge_cooldown - safe_dt)
	snap.pillars_cooldown = maxf(0.0, snap.pillars_cooldown - safe_dt)
	snap.orbs_cooldown = maxf(0.0, snap.orbs_cooldown - safe_dt)
	snap.slam_cooldown = maxf(0.0, snap.slam_cooldown - safe_dt)
	snap.beam_cooldown = maxf(0.0, snap.beam_cooldown - safe_dt)

	if snap.poise_decay_timer > 0.0:
		snap.poise_decay_timer = maxf(0.0, snap.poise_decay_timer - safe_dt)
		if snap.poise_decay_timer <= 0.0:
			snap.poise_counter = 0

	var desired_phase := compute_target_phase(input.hp, input.max_hp, input.torch_tier)
	if snap.is_active and desired_phase > snap.phase and snap.ai_state != AIState.PHASE_TRANSITION:
		snap.phase = desired_phase
		snap.ai_state = AIState.PHASE_TRANSITION
		snap.active_pattern = Pattern.NONE
		snap.combo_stage = 0
		snap.state_timer = 0.0
		snap.is_invulnerable = true
		events.append("phase_changed")
		events.append("extinguish_arena_braziers")
		events.append("phase_roar_pushback")
		return _make_result(snap, 0.0, "", events)

	snap.state_timer += safe_dt
	var cd_scale := 0.85 if snap.phase >= 2 else 1.0
	var windup_scale := 0.85 if input.torch_tier == 0 else (1.15 if input.lit_arena_braziers >= 2 else 1.0)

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
			var trans_dur := 1.3 if snap.phase >= 3 else 1.1
			if snap.state_timer >= trans_dur:
				snap.is_invulnerable = false
				snap.ai_state = AIState.STALK
				snap.state_timer = 0.0
				snap.attack_cooldown = 0.35

		AIState.POISE_STUN:
			snap.is_invulnerable = false
			if snap.state_timer >= snap.stun_duration:
				snap.stun_duration = 0.50
				snap.ai_state = AIState.STALK
				snap.state_timer = 0.0

		AIState.STALK:
			snap.is_invulnerable = false
			if absf(input.player_dx) > 4.0:
				snap.facing = 1 if input.player_dx >= 0.0 else -1
			var abs_dx := absf(input.player_dx)
			var abs_dy := absf(input.player_dy)

			if snap.attack_cooldown <= 0.0:
				if snap.phase >= 3 and snap.beam_cooldown <= 0.0 and abs_dx <= 260.0 and input.rng_roll < 0.45:
					_start_pattern(snap, Pattern.ECLIPSE_BEAM, events)
				elif snap.phase >= 3 and snap.slam_cooldown <= 0.0 and abs_dx <= 140.0:
					_start_pattern(snap, Pattern.APOCALYPSE_SLAM, events)
				elif snap.phase >= 2 and snap.pillars_cooldown <= 0.0 and abs_dx <= 280.0 and input.rng_roll >= 0.55:
					_start_pattern(snap, Pattern.INFERNAL_PILLARS, events)
				elif snap.phase >= 2 and snap.orbs_cooldown <= 0.0 and abs_dx >= 80.0:
					_start_pattern(snap, Pattern.SHADOW_ORBS, events)
				elif abs_dx <= 88.0 and abs_dy <= 48.0:
					_start_pattern(snap, Pattern.DUAL_BLADE_COMBO, events)
				elif snap.crescent_cooldown <= 0.0 and abs_dx >= 100.0 and abs_dx <= 320.0:
					_start_pattern(snap, Pattern.ECLIPSE_CRESCENT, events)
				elif snap.lunge_cooldown <= 0.0 and abs_dx >= 90.0 and abs_dx <= 220.0 and abs_dy <= 52.0:
					_start_pattern(snap, Pattern.ABYSSAL_LUNGE, events)
				elif abs_dx > 40.0:
					var walk_spd := 78.0 if snap.phase >= 3 else (68.0 if snap.phase == 2 else 58.0)
					vx = float(snap.facing) * walk_spd
			elif abs_dx > 44.0:
				var walk_spd := 66.0 if snap.phase >= 2 else 56.0
				vx = float(snap.facing) * walk_spd

		AIState.PATTERN_WINDUP:
			snap.is_invulnerable = false
			if snap.state_timer < 0.14 and snap.combo_stage == 0 and absf(input.player_dx) > 4.0:
				snap.facing = 1 if input.player_dx >= 0.0 else -1
			var w_dur := _get_windup_duration(snap.active_pattern, snap.combo_stage, windup_scale)
			if snap.state_timer >= w_dur:
				snap.ai_state = AIState.PATTERN_ACTIVE
				snap.state_timer = 0.0
				events.append("attack_active")
				match snap.active_pattern:
					Pattern.ECLIPSE_CRESCENT:
						events.append("fire_eclipse_crescent")
					Pattern.INFERNAL_PILLARS:
						events.append("spawn_infernal_pillars")
					Pattern.SHADOW_ORBS:
						events.append("spawn_shadow_orbs")
					Pattern.APOCALYPSE_SLAM:
						events.append("spawn_apocalypse_waves")
					Pattern.ECLIPSE_BEAM:
						events.append("fire_eclipse_beam")

		AIState.PATTERN_ACTIVE:
			snap.is_invulnerable = false
			match snap.active_pattern:
				Pattern.DUAL_BLADE_COMBO:
					if snap.combo_stage == 0:
						hitbox_id = "dual_blade_1"
						vx = float(snap.facing) * 35.0
						if snap.state_timer >= 0.12:
							snap.combo_stage = 1
							snap.ai_state = AIState.PATTERN_WINDUP
							snap.state_timer = 0.0
							events.append("telegraph_started")
					else:
						hitbox_id = "dual_blade_2"
						vx = float(snap.facing) * (40.0 / 0.14)
						if snap.state_timer >= 0.14:
							snap.ai_state = AIState.PATTERN_RECOVERY
							snap.state_timer = 0.0
							events.append("recovery_started")
				Pattern.ECLIPSE_CRESCENT:
					if snap.state_timer >= 0.12:
						snap.ai_state = AIState.PATTERN_RECOVERY
						snap.state_timer = 0.0
						events.append("recovery_started")
				Pattern.ABYSSAL_LUNGE:
					hitbox_id = "abyssal_lunge"
					vx = float(snap.facing) * 280.0
					if input.hit_wall or snap.state_timer >= 0.40:
						snap.ai_state = AIState.PATTERN_RECOVERY
						snap.state_timer = 0.0
						events.append("recovery_started")
				Pattern.INFERNAL_PILLARS:
					if snap.state_timer >= 0.35:
						snap.ai_state = AIState.PATTERN_RECOVERY
						snap.state_timer = 0.0
						events.append("recovery_started")
				Pattern.SHADOW_ORBS:
					if snap.state_timer >= 0.25:
						snap.ai_state = AIState.PATTERN_RECOVERY
						snap.state_timer = 0.0
						events.append("recovery_started")
				Pattern.APOCALYPSE_SLAM:
					hitbox_id = "apocalypse_slam"
					if snap.state_timer >= 0.20:
						snap.ai_state = AIState.PATTERN_RECOVERY
						snap.state_timer = 0.0
						events.append("recovery_started")
				Pattern.ECLIPSE_BEAM:
					hitbox_id = "eclipse_beam"
					if snap.state_timer >= 0.55:
						snap.ai_state = AIState.PATTERN_RECOVERY
						snap.state_timer = 0.0
						events.append("recovery_started")

		AIState.PATTERN_RECOVERY:
			snap.is_invulnerable = false
			var r_dur := _get_recovery_duration(snap.active_pattern)
			if snap.state_timer >= r_dur:
				match snap.active_pattern:
					Pattern.ECLIPSE_CRESCENT:
						snap.crescent_cooldown = 3.8 * cd_scale
					Pattern.ABYSSAL_LUNGE:
						snap.lunge_cooldown = 4.5 * cd_scale
					Pattern.INFERNAL_PILLARS:
						snap.pillars_cooldown = 5.0
					Pattern.SHADOW_ORBS:
						snap.orbs_cooldown = 6.0
					Pattern.APOCALYPSE_SLAM:
						snap.slam_cooldown = 4.8
					Pattern.ECLIPSE_BEAM:
						snap.beam_cooldown = 6.5
				snap.attack_cooldown = 0.48 * cd_scale
				snap.active_pattern = Pattern.NONE
				snap.combo_stage = 0
				snap.ai_state = AIState.STALK
				snap.state_timer = 0.0

	return _make_result(snap, vx, hitbox_id, events)


static func apply_poise_hit(
	state: StateSnapshot,
	poise_damage: int,
	torch_tier: int = 2,
	dist_to_player: float = 999.0
) -> bool:
	if poise_damage <= 0 or state.ai_state == AIState.PHASE_TRANSITION:
		return false
	# 3C: Phản Quang Choáng interrupts ECLIPSE_BEAM windup immediately in Strong Torch <= 80px
	if state.ai_state == AIState.PATTERN_WINDUP and state.active_pattern == Pattern.ECLIPSE_BEAM:
		if torch_tier == 2 and dist_to_player <= 80.0:
			state.poise_counter = 0
			state.poise_decay_timer = 0.0
			state.ai_state = AIState.POISE_STUN
			state.active_pattern = Pattern.NONE
			state.combo_stage = 0
			state.state_timer = 0.0
			state.stun_duration = 0.65
			return true

	state.poise_counter += poise_damage
	state.poise_decay_timer = 4.0
	if state.poise_counter >= POISE_THRESHOLD:
		state.poise_counter = 0
		state.poise_decay_timer = 0.0
		state.ai_state = AIState.POISE_STUN
		state.active_pattern = Pattern.NONE
		state.combo_stage = 0
		state.state_timer = 0.0
		state.stun_duration = 0.50
		return true
	return false


static func _start_pattern(snap: StateSnapshot, p: int, events: Array[String]) -> void:
	snap.active_pattern = p
	snap.combo_stage = 0
	snap.ai_state = AIState.PATTERN_WINDUP
	snap.state_timer = 0.0
	events.append("telegraph_started")


static func _get_windup_duration(p: int, combo_stage: int, windup_scale: float) -> float:
	var base := 0.55
	match p:
		Pattern.DUAL_BLADE_COMBO:
			base = 0.50 if combo_stage == 0 else 0.25
		Pattern.ECLIPSE_CRESCENT:
			base = 0.55
		Pattern.ABYSSAL_LUNGE:
			base = 0.52
		Pattern.INFERNAL_PILLARS:
			base = 0.65
		Pattern.SHADOW_ORBS:
			base = 0.60
		Pattern.APOCALYPSE_SLAM:
			base = 0.65
		Pattern.ECLIPSE_BEAM:
			base = 0.80
	return base * windup_scale


static func _get_recovery_duration(p: int) -> float:
	match p:
		Pattern.DUAL_BLADE_COMBO:
			return 0.55
		Pattern.ECLIPSE_CRESCENT:
			return 0.45
		Pattern.ABYSSAL_LUNGE:
			return 0.60
		Pattern.INFERNAL_PILLARS:
			return 0.50
		Pattern.SHADOW_ORBS:
			return 0.45
		Pattern.APOCALYPSE_SLAM:
			return 0.75
		Pattern.ECLIPSE_BEAM:
			return 0.65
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
