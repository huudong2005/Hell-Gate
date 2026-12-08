extends Node

## Central GD1 run state, torch lifecycle, weapon selection, and win/loss manager.
## Registered as Autoload singleton `RunManager`. Pure step(delta) allows deterministic
## headless testing without waiting on frame timers.

const _GameData := preload("res://scripts/run/game_data.gd")

enum RunState {
	TITLE,
	PLAYING,
	VICTORY,
	GAME_OVER,
}

enum TorchTier {
	EXTINGUISHED = 0,
	DIM = 1,
	STRONG = 2,
}

signal hp_changed(current_hp: int, max_hp: int)
signal torch_changed(fuel: float, max_fuel: float, tier: int)
signal weapon_changed(weapon_index: int, weapon_data: Dictionary)
signal elite_defeated_changed(defeated: bool)
signal run_state_changed(new_state: int, prev_state: int)
signal banner_requested(title: String, body: String, duration: float, banner_type: String)

var run_state: int = RunState.TITLE
var max_hp: int = _GameData.PLAYER_MAX_HP
var player_hp: int = _GameData.PLAYER_MAX_HP
var max_torch_fuel: float = _GameData.TORCH_MAX_FUEL
var torch_fuel: float = _GameData.TORCH_MAX_FUEL
var current_weapon_index: int = 0
var elite_defeated: bool = false
var enemies_killed: int = 0
var run_time: float = 0.0
var is_near_lit_brazier: bool = false

var _lit_braziers: Dictionary = {}
var _low_torch_warned: bool = false
var _out_torch_warned: bool = false


func _process(delta: float) -> void:
	step(delta)


func _unhandled_input(event: InputEvent) -> void:
	if run_state != RunState.PLAYING:
		return

	var weapon_actions := ["weapon_1", "weapon_2", "weapon_3", "weapon_4"]
	for i in range(weapon_actions.size()):
		var action_name: String = weapon_actions[i]
		if InputMap.has_action(action_name) and event.is_action_pressed(action_name):
			select_weapon(i)
			get_viewport().set_input_as_handled()
			return

	if InputMap.has_action("weapon_next") and event.is_action_pressed("weapon_next"):
		cycle_weapon_next()
		get_viewport().set_input_as_handled()


## Starts a fresh GD1 run and enters RunState.PLAYING.
func start_run() -> void:
	_reset_stats()
	_set_run_state(RunState.PLAYING)
	_emit_full_sync()
	banner_requested.emit(
		_GameData.get_copy("biome1_title"),
		_GameData.get_copy("biome1_intro"),
		3.5,
		"biome_intro"
	)


## Resets the run. By default starts immediately in PLAYING (retry flow);
## pass auto_play=false to return to TITLE.
func reset_run(auto_play: bool = true) -> void:
	if auto_play:
		start_run()
		return
	_reset_stats()
	_set_run_state(RunState.TITLE)
	_emit_full_sync()


## Deterministic per-frame simulation step for run_time and torch_fuel.
func step(delta: float) -> void:
	if run_state != RunState.PLAYING:
		return

	var safe_dt := maxf(0.0, delta)
	if safe_dt <= 0.0:
		return

	run_time += safe_dt

	var old_fuel := torch_fuel
	var old_tier := get_torch_tier()

	if is_near_lit_brazier:
		torch_fuel = minf(max_torch_fuel, torch_fuel + _GameData.BRAZIER_AURA_REFILL_PER_SEC * safe_dt)
	else:
		torch_fuel = maxf(0.0, torch_fuel - _GameData.TORCH_DRAIN_PER_SEC * safe_dt)

	if torch_fuel >= _GameData.TORCH_LOW_WARNING:
		_low_torch_warned = false
	if torch_fuel > 0.0:
		_out_torch_warned = false

	if torch_fuel <= 0.0 and not _out_torch_warned:
		_out_torch_warned = true
		banner_requested.emit(_GameData.get_copy("torch_out"), "", 2.5, "torch_out")
	elif torch_fuel > 0.0 and torch_fuel < _GameData.TORCH_LOW_WARNING and not _low_torch_warned:
		_low_torch_warned = true
		banner_requested.emit(_GameData.get_copy("torch_low"), "", 2.0, "torch_low")

	var new_tier := get_torch_tier()
	if not is_equal_approx(torch_fuel, old_fuel) or new_tier != old_tier:
		torch_changed.emit(torch_fuel, max_torch_fuel, new_tier)


## Applies damage to the player; transitions to GAME_OVER if HP reaches 0.
func apply_damage(amount: int) -> int:
	if run_state != RunState.PLAYING or amount <= 0:
		return player_hp

	player_hp = maxi(0, player_hp - amount)
	hp_changed.emit(player_hp, max_hp)

	if player_hp <= 0:
		_set_run_state(RunState.GAME_OVER)

	return player_hp


## Heals the player while alive during PLAYING.
func heal_player(amount: int) -> int:
	if run_state != RunState.PLAYING or amount <= 0 or player_hp <= 0:
		return player_hp

	var prev_hp := player_hp
	player_hp = mini(max_hp, player_hp + amount)
	if player_hp != prev_hp:
		hp_changed.emit(player_hp, max_hp)
	return player_hp


## Refills torch to 100% (e.g. interacting [E] with a brazier).
## Optionally heals +20 HP on first interaction per brazier_id.
func refill_torch(brazier_id: String = "", heal_on_first_light: bool = true) -> void:
	if run_state != RunState.PLAYING:
		return

	var old_fuel := torch_fuel
	var old_tier := get_torch_tier()

	torch_fuel = max_torch_fuel
	_low_torch_warned = false
	_out_torch_warned = false

	if not is_equal_approx(torch_fuel, old_fuel) or get_torch_tier() != old_tier:
		torch_changed.emit(torch_fuel, max_torch_fuel, get_torch_tier())

	banner_requested.emit(_GameData.get_copy("torch_refilled"), "", 1.5, "torch_refilled")

	if not brazier_id.is_empty() and not _lit_braziers.has(brazier_id):
		_lit_braziers[brazier_id] = true
		if heal_on_first_light:
			heal_player(_GameData.BRAZIER_FIRST_LIGHT_HEAL)


func is_brazier_lit(brazier_id: String) -> bool:
	return _lit_braziers.has(brazier_id)


func set_near_lit_brazier(near: bool) -> void:
	is_near_lit_brazier = near


## Records an enemy kill; defeating the Elite unlocks the exit gate.
func register_enemy_killed(enemy_id: String = "", is_elite: bool = false) -> void:
	if run_state != RunState.PLAYING:
		return

	enemies_killed += 1
	var elite_flag := is_elite or enemy_id == "faceless_warden"
	if elite_flag and not elite_defeated:
		elite_defeated = true
		elite_defeated_changed.emit(true)
		banner_requested.emit(
			_GameData.get_copy("elite_defeated_title"),
			_GameData.get_copy("elite_defeated_body"),
			2.5,
			"elite_defeated"
		)


## Attempts to complete the run at the Exit Gate. Requires elite_defeated == true.
func reach_exit_gate() -> bool:
	if run_state != RunState.PLAYING:
		return false

	if not elite_defeated:
		banner_requested.emit(_GameData.get_copy("exit_locked"), "", 2.0, "warning")
		return false

	_set_run_state(RunState.VICTORY)
	return true


## Selects weapon slot 0..3. Returns false if index is out of range.
func select_weapon(index: int) -> bool:
	if index < 0 or index >= _GameData.WEAPON_COUNT:
		return false

	if index != current_weapon_index:
		current_weapon_index = index
		weapon_changed.emit(current_weapon_index, get_current_weapon())
	return true


## Cycles to the next weapon (0 -> 1 -> 2 -> 3 -> 0).
func cycle_weapon_next() -> int:
	var next_idx := (current_weapon_index + 1) % _GameData.WEAPON_COUNT
	select_weapon(next_idx)
	return current_weapon_index


func get_current_weapon() -> Dictionary:
	return _GameData.get_weapon(current_weapon_index)


func get_torch_tier() -> int:
	if torch_fuel <= 0.0:
		return TorchTier.EXTINGUISHED
	if torch_fuel < _GameData.TORCH_STRONG_MIN:
		return TorchTier.DIM
	return TorchTier.STRONG


## Returns active gameplay multipliers based on current torch tier (GAME-DESIGN.md §6.2).
func get_torch_light_modifiers() -> Dictionary:
	match get_torch_tier():
		TorchTier.STRONG:
			return {
				"tier": TorchTier.STRONG,
				"player_damage_mult": 1.25,
				"elite_damage_mult": 1.20,
				"enemy_speed_mult": 0.85,
				"enemy_damage_mult": 1.0,
				"enemy_detect_mult": 1.0,
				"force_frenzy": false,
			}
		TorchTier.EXTINGUISHED:
			return {
				"tier": TorchTier.EXTINGUISHED,
				"player_damage_mult": 1.0,
				"elite_damage_mult": 1.0,
				"enemy_speed_mult": 1.20,
				"enemy_damage_mult": 1.25,
				"enemy_detect_mult": 1.30,
				"force_frenzy": true,
			}
		_:
			return {
				"tier": TorchTier.DIM,
				"player_damage_mult": 1.0,
				"elite_damage_mult": 1.0,
				"enemy_speed_mult": 1.0,
				"enemy_damage_mult": 1.0,
				"enemy_detect_mult": 1.0,
				"force_frenzy": false,
			}


static func run_state_name(state: int) -> String:
	match state:
		RunState.TITLE:
			return "TITLE"
		RunState.PLAYING:
			return "PLAYING"
		RunState.VICTORY:
			return "VICTORY"
		RunState.GAME_OVER:
			return "GAME_OVER"
		_:
			return "UNKNOWN"


func _reset_stats() -> void:
	max_hp = _GameData.PLAYER_MAX_HP
	player_hp = max_hp
	max_torch_fuel = _GameData.TORCH_MAX_FUEL
	torch_fuel = max_torch_fuel
	current_weapon_index = 0
	elite_defeated = false
	enemies_killed = 0
	run_time = 0.0
	is_near_lit_brazier = false
	_lit_braziers.clear()
	_low_torch_warned = false
	_out_torch_warned = false


func _set_run_state(new_state: int) -> void:
	if run_state == new_state:
		return
	var prev_state := run_state
	run_state = new_state
	run_state_changed.emit(new_state, prev_state)


func _emit_full_sync() -> void:
	hp_changed.emit(player_hp, max_hp)
	torch_changed.emit(torch_fuel, max_torch_fuel, get_torch_tier())
	weapon_changed.emit(current_weapon_index, get_current_weapon())
	elite_defeated_changed.emit(elite_defeated)
