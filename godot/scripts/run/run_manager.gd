extends Node

## Central GD1 + GD2 run state, torch lifecycle, weapon selection, biome flow,
## run-scoped economy/mutations/shop, and SaveManager meta bridge.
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
signal player_healed(amount: int, current_hp: int, max_hp: int)
signal torch_changed(fuel: float, max_fuel: float, tier: int)
signal weapon_changed(weapon_index: int, weapon_data: Dictionary)
signal elite_defeated_changed(defeated: bool)
signal boss_defeated_changed(defeated: bool)
signal run_state_changed(new_state: int, prev_state: int)
signal banner_requested(title: String, body: String, duration: float, banner_type: String)
signal cells_changed(run_cells: int, meta_cells: int)
signal biome_changed(biome_id: int)
signal mutations_changed(active_mutations: Array[String], modifiers: Dictionary)
signal shop_purchases_changed(shop_purchases: Dictionary)
signal pause_changed(paused: bool)
signal rune_key_changed(has_key: bool)

var run_state: int = RunState.TITLE
var current_biome: int = 1
var biomes_cleared: int = 0
var max_hp: int = _GameData.PLAYER_MAX_HP
var player_hp: int = _GameData.PLAYER_MAX_HP
var max_torch_fuel: float = _GameData.TORCH_MAX_FUEL
var torch_fuel: float = _GameData.TORCH_MAX_FUEL
var current_weapon_index: int = 0
var elite_defeated: bool = false
var boss_defeated: bool = false
var has_rune_key: bool = false
var enemies_killed: int = 0
var run_time: float = 0.0
var is_near_lit_brazier: bool = false
var is_paused: bool = false

var torch_drain_override: float = -1.0
var debug_torch_frozen: bool = false
var debug_god_mode: bool = false

var run_cells: int = 0
var active_mutations: Array[String] = []
var run_seed: int = 0
var layout_signature: String = ""
var shop_purchases: Dictionary = {}
var shop_purchases_biome: Dictionary = {}
var shop_torch_drain_mult: float = 1.0
var shop_damage_bonus_pct: float = 0.0

var _lit_braziers: Dictionary = {}
var _low_torch_warned: bool = false
var _out_torch_warned: bool = false
var _run_counter: int = 0
var _save_manager_override: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	step(delta)


func _unhandled_input(event: InputEvent) -> void:
	if run_state != RunState.PLAYING or is_paused:
		return

	var weapon_actions := ["weapon_1", "weapon_2", "weapon_3", "weapon_4", "weapon_5"]
	for i in range(weapon_actions.size()):
		var action_name: String = weapon_actions[i]
		if InputMap.has_action(action_name) and event.is_action_pressed(action_name):
			if select_weapon(i):
				get_viewport().set_input_as_handled()
			return

	if InputMap.has_action("weapon_next") and event.is_action_pressed("weapon_next"):
		cycle_weapon_next()
		get_viewport().set_input_as_handled()
		return

	if InputMap.has_action("weapon_prev") and event.is_action_pressed("weapon_prev"):
		cycle_weapon_prev()
		get_viewport().set_input_as_handled()


func set_save_manager(sm: Node) -> void:
	_save_manager_override = sm


func _get_save_manager() -> Node:
	if is_instance_valid(_save_manager_override):
		return _save_manager_override
	if is_inside_tree():
		return get_node_or_null("/root/SaveManager")
	return null


func get_meta_cells() -> int:
	var sm := _get_save_manager()
	if sm != null and sm.has_method("get_cells"):
		return int(sm.call("get_cells"))
	return 0


func is_blueprint_unlocked(blueprint_id: String) -> bool:
	var sm := _get_save_manager()
	if sm != null and sm.has_method("has_blueprint"):
		return bool(sm.call("has_blueprint", blueprint_id))
	return false


func is_mutation_unlocked(mutation_id: String) -> bool:
	var sm := _get_save_manager()
	if sm != null and sm.has_method("has_mutation"):
		return bool(sm.call("has_mutation", mutation_id))
	return false


func get_available_weapon_count() -> int:
	if is_blueprint_unlocked("hellfire_greatsword"):
		return _GameData.WEAPON_COUNT + 1
	return _GameData.WEAPON_COUNT


## Starts a fresh run in Biome 1 and enters RunState.PLAYING.
func start_run(seed_override: int = 0) -> void:
	_reset_stats()
	_run_counter += 1
	if seed_override != 0:
		run_seed = seed_override
	else:
		run_seed = int(Time.get_unix_time_from_system()) + _run_counter * 7919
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
func reset_run(auto_play: bool = true, seed_override: int = 0) -> void:
	if auto_play:
		start_run(seed_override)
		return
	_reset_stats()
	_set_run_state(RunState.TITLE)
	_emit_full_sync()


func set_paused(paused: bool) -> void:
	if run_state != RunState.PLAYING and paused:
		return
	if is_paused == paused:
		return
	is_paused = paused
	if is_inside_tree():
		get_tree().paused = is_paused
	pause_changed.emit(is_paused)


func toggle_pause() -> bool:
	set_paused(not is_paused)
	return is_paused


func set_layout_signature(sig: String) -> void:
	layout_signature = sig
	var sm := _get_save_manager()
	if sm != null and sm.has_method("set_last_layout_signature"):
		sm.call("set_last_layout_signature", sig)


## Deterministic per-frame simulation step for run_time and torch_fuel.
func step(delta: float) -> void:
	if run_state != RunState.PLAYING or is_paused:
		return

	var safe_dt := maxf(0.0, delta)
	if safe_dt <= 0.0:
		return

	run_time += safe_dt

	var old_fuel := torch_fuel
	var old_tier := get_torch_tier()

	if is_near_lit_brazier:
		torch_fuel = minf(max_torch_fuel, torch_fuel + _GameData.BRAZIER_AURA_REFILL_PER_SEC * safe_dt)
	elif not debug_torch_frozen and not _is_god_mode_active():
		var mut_mods := get_mutation_modifiers()
		var drain_mult := shop_torch_drain_mult * float(mut_mods.get("torch_drain_mult", 1.0))
		var base_drain := torch_drain_override if torch_drain_override >= 0.0 else _GameData.get_torch_drain_per_sec(current_biome)
		var effective_drain := base_drain * drain_mult
		torch_fuel = maxf(0.0, torch_fuel - effective_drain * safe_dt)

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


func _is_god_mode_active() -> bool:
	if debug_god_mode:
		return true
	if is_inside_tree():
		var dm := get_node_or_null("/root/DebugManager")
		if dm != null and dm.has_method("is_god_mode") and bool(dm.call("is_god_mode")):
			return true
	return false


## Applies damage to the player; transitions to GAME_OVER if HP reaches 0.
## On death, unsubmitted run_cells, active_mutations, and shop_purchases are cleared
## while persistent meta in SaveManager stays intact.
func apply_damage(amount: int) -> int:
	if run_state != RunState.PLAYING or amount <= 0:
		return player_hp
	if _is_god_mode_active():
		return player_hp

	player_hp = maxi(0, player_hp - amount)
	hp_changed.emit(player_hp, max_hp)

	if player_hp <= 0:
		_on_player_death()
		_set_run_state(RunState.GAME_OVER)

	return player_hp


func _on_player_death() -> void:
	is_paused = false
	if is_inside_tree():
		get_tree().paused = false
	run_cells = 0
	active_mutations.clear()
	shop_purchases.clear()
	shop_purchases_biome.clear()
	shop_torch_drain_mult = 1.0
	shop_damage_bonus_pct = 0.0
	has_rune_key = false

	var sm := _get_save_manager()
	if sm != null and sm.has_method("record_run_end"):
		sm.call("record_run_end", {
			"victory": false,
			"run_time": run_time,
			"enemies_killed": enemies_killed,
			"biomes_cleared": biomes_cleared,
			"biome_reached": current_biome,
			"layout_signature": layout_signature,
			"bank_cells": 0,
		})

	cells_changed.emit(run_cells, get_meta_cells())
	mutations_changed.emit(active_mutations.duplicate(), get_mutation_modifiers())
	shop_purchases_changed.emit(shop_purchases.duplicate())
	rune_key_changed.emit(has_rune_key)


## Heals the player while alive during PLAYING.
func heal_player(amount: int) -> int:
	if run_state != RunState.PLAYING or amount <= 0 or player_hp <= 0:
		return player_hp

	var prev_hp := player_hp
	player_hp = mini(max_hp, player_hp + amount)
	if player_hp != prev_hp:
		hp_changed.emit(player_hp, max_hp)
		player_healed.emit(player_hp - prev_hp, player_hp, max_hp)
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


func add_run_cells(amount: int) -> int:
	if run_state != RunState.PLAYING or amount <= 0:
		return run_cells
	run_cells += amount
	cells_changed.emit(run_cells, get_meta_cells())
	return run_cells


func spend_run_cells(amount: int) -> bool:
	if run_state != RunState.PLAYING or amount <= 0:
		return amount == 0
	if run_cells < amount:
		return false
	run_cells -= amount
	cells_changed.emit(run_cells, get_meta_cells())
	return true


## Deposits unspent run_cells into persistent SaveManager meta cells (at Soul Forge or Victory).
func bank_run_cells(amount: int = -1) -> int:
	var to_bank := run_cells if amount < 0 else mini(run_cells, amount)
	if to_bank <= 0:
		return 0
	var sm := _get_save_manager()
	if sm == null or not sm.has_method("add_cells"):
		return 0
	run_cells -= to_bank
	sm.call("add_cells", to_bank)
	cells_changed.emit(run_cells, get_meta_cells())
	return to_bank


func grant_rune_key() -> void:
	if run_state != RunState.PLAYING or has_rune_key:
		return
	has_rune_key = true
	rune_key_changed.emit(true)


## Buys an item from the in-run Shop using run_cells.
func buy_shop_item(item_id: String) -> Dictionary:
	if run_state != RunState.PLAYING:
		return {"ok": false, "reason": "not_playing"}

	var item := _GameData.get_shop_item(item_id)
	if item.is_empty():
		return {"ok": false, "reason": "unknown_item"}

	var allowed_biomes: Array = item.get("biomes", [1, 2])
	if not (current_biome in allowed_biomes):
		return {"ok": false, "reason": "wrong_biome"}

	var limit_shop := int(item.get("limit_per_shop", 1))
	var bought_shop := int(shop_purchases_biome.get(item_id, 0))
	if limit_shop > 0 and bought_shop >= limit_shop:
		return {"ok": false, "reason": "shop_limit_reached"}

	var limit_run := int(item.get("limit_per_run", -1))
	var bought_run := int(shop_purchases.get(item_id, 0))
	if limit_run > 0 and bought_run >= limit_run:
		return {"ok": false, "reason": "run_limit_reached"}

	var cost := int(item.get("cost", 0))
	if run_cells < cost:
		return {"ok": false, "reason": "insufficient_cells"}

	run_cells -= cost
	shop_purchases[item_id] = bought_run + 1
	shop_purchases_biome[item_id] = bought_shop + 1

	if item.has("max_hp_bonus"):
		max_hp += int(item.get("max_hp_bonus", 0))
		hp_changed.emit(player_hp, max_hp)

	if bool(item.get("full_heal", false)):
		heal_player(max_hp)
	elif item.has("heal_hp"):
		heal_player(int(item.get("heal_hp", 0)))

	if bool(item.get("refill_torch", false)):
		refill_torch("", false)

	if item.has("torch_drain_mult"):
		shop_torch_drain_mult *= float(item.get("torch_drain_mult", 1.0))

	if item.has("damage_bonus_pct"):
		shop_damage_bonus_pct += float(item.get("damage_bonus_pct", 0.0))

	cells_changed.emit(run_cells, get_meta_cells())
	shop_purchases_changed.emit(shop_purchases.duplicate())
	return {"ok": true, "item": item}


func equip_mutation(mutation_id: String, require_unlocked: bool = true) -> bool:
	if run_state != RunState.PLAYING:
		return false
	var spec := _GameData.get_mutation(mutation_id)
	if spec.is_empty():
		return false
	if mutation_id in active_mutations:
		return false
	if active_mutations.size() >= _GameData.MAX_ACTIVE_MUTATIONS:
		return false
	if require_unlocked and _get_save_manager() != null and not is_mutation_unlocked(mutation_id):
		return false

	active_mutations.append(mutation_id)
	mutations_changed.emit(active_mutations.duplicate(), get_mutation_modifiers())
	return true


func replace_mutation(slot_index: int, mutation_id: String, require_unlocked: bool = true) -> bool:
	if run_state != RunState.PLAYING:
		return false
	if slot_index < 0 or slot_index >= active_mutations.size():
		return false
	var spec := _GameData.get_mutation(mutation_id)
	if spec.is_empty():
		return false
	if mutation_id in active_mutations:
		return false
	if require_unlocked and _get_save_manager() != null and not is_mutation_unlocked(mutation_id):
		return false

	active_mutations[slot_index] = mutation_id
	mutations_changed.emit(active_mutations.duplicate(), get_mutation_modifiers())
	return true


func clear_mutations() -> void:
	active_mutations.clear()
	mutations_changed.emit(active_mutations.duplicate(), get_mutation_modifiers())


func get_mutation_modifiers() -> Dictionary:
	var mods := {
		"torch_drain_mult": 1.0,
		"kill_torch_restore": 0.0,
		"elite_kill_torch_restore": 0.0,
		"heal_on_crit_or_post_dodge_kill": 0,
		"move_speed_mult": 1.0,
		"perfect_dodge_nova_damage": 0,
		"retaliation_dmg_mult": 1.0,
	}
	for mut_id in active_mutations:
		var spec := _GameData.get_mutation(mut_id)
		if spec.is_empty():
			continue
		if spec.has("torch_drain_mult"):
			mods["torch_drain_mult"] = float(mods["torch_drain_mult"]) * float(spec.get("torch_drain_mult", 1.0))
		if spec.has("kill_torch_restore"):
			mods["kill_torch_restore"] = float(mods["kill_torch_restore"]) + float(spec.get("kill_torch_restore", 0.0))
		if spec.has("elite_kill_torch_restore"):
			mods["elite_kill_torch_restore"] = float(mods["elite_kill_torch_restore"]) + float(spec.get("elite_kill_torch_restore", 0.0))
		if spec.has("heal_on_crit_or_post_dodge_kill"):
			mods["heal_on_crit_or_post_dodge_kill"] = int(mods["heal_on_crit_or_post_dodge_kill"]) + int(spec.get("heal_on_crit_or_post_dodge_kill", 0))
		if spec.has("move_speed_mult"):
			mods["move_speed_mult"] = maxf(float(mods["move_speed_mult"]), float(spec.get("move_speed_mult", 1.0)))
		if spec.has("nova_damage"):
			mods["perfect_dodge_nova_damage"] = int(mods["perfect_dodge_nova_damage"]) + int(spec.get("nova_damage", 0))
		if spec.has("retaliation_dmg_mult"):
			mods["retaliation_dmg_mult"] = maxf(float(mods["retaliation_dmg_mult"]), float(spec.get("retaliation_dmg_mult", 1.0)))
	return mods


func get_player_damage_multiplier() -> float:
	var torch_mult := float(get_torch_light_modifiers().get("player_damage_mult", 1.0))
	return torch_mult * (1.0 + shop_damage_bonus_pct)


## Records an enemy kill; defeating an Elite or Boss unlocks the current biome's exit gate.
func register_enemy_killed(enemy_id: String = "", is_elite: bool = false) -> void:
	if run_state != RunState.PLAYING:
		return

	enemies_killed += 1

	var mut_mods := get_mutation_modifiers()
	var is_boss := enemy_id == "malakor" or enemy_id == "azrael"
	var elite_flag := is_elite or is_boss or enemy_id == "faceless_warden" or enemy_id == "ashen_inquisitor" or enemy_id == "obsidian_gatekeeper"

	var restore_pct := float(mut_mods.get("elite_kill_torch_restore", 0.0)) if elite_flag else float(mut_mods.get("kill_torch_restore", 0.0))
	if restore_pct > 0.0 and torch_fuel < max_torch_fuel:
		var old_tier := get_torch_tier()
		torch_fuel = minf(max_torch_fuel, torch_fuel + restore_pct)
		torch_changed.emit(torch_fuel, max_torch_fuel, get_torch_tier())
		if get_torch_tier() != old_tier and torch_fuel >= _GameData.TORCH_LOW_WARNING:
			_low_torch_warned = false
			_out_torch_warned = false

	if is_boss:
		if not boss_defeated:
			boss_defeated = true
			boss_defeated_changed.emit(true)
		if not elite_defeated:
			elite_defeated = true
			elite_defeated_changed.emit(true)
		grant_rune_key()
		if enemy_id == "azrael":
			banner_requested.emit(
				_GameData.get_copy("boss_azrael_defeated_title"),
				_GameData.get_copy("boss_azrael_defeated_body"),
				3.0,
				"elite_defeated"
			)
		else:
			var sm := _get_save_manager()
			if sm != null and sm.has_method("mark_blueprint_found"):
				sm.call("mark_blueprint_found", "hellfire_greatsword")
			banner_requested.emit(
				_GameData.get_copy("boss_malakor_defeated_title"),
				_GameData.get_copy("boss_malakor_defeated_body"),
				2.8,
				"elite_defeated"
			)
	elif elite_flag and not elite_defeated:
		elite_defeated = true
		elite_defeated_changed.emit(true)
		var is_biome3_elite := enemy_id == "obsidian_gatekeeper" or (current_biome >= 3 and enemy_id != "faceless_warden" and enemy_id != "ashen_inquisitor")
		var is_biome2_elite := not is_biome3_elite and (enemy_id == "ashen_inquisitor" or (current_biome == 2 and enemy_id != "faceless_warden"))
		var elite_title := _GameData.get_copy("elite_defeated_title")
		var elite_body := _GameData.get_copy("elite_defeated_body")
		if is_biome3_elite:
			elite_title = _GameData.get_copy("elite_biome3_defeated_title")
			elite_body = _GameData.get_copy("elite_biome3_defeated_body")
		elif is_biome2_elite:
			elite_title = _GameData.get_copy("elite_biome2_defeated_title")
			elite_body = _GameData.get_copy("elite_biome2_defeated_body")
		banner_requested.emit(
			elite_title,
			elite_body,
			2.5,
			"elite_defeated"
		)


func _get_exit_locked_copy() -> String:
	if current_biome >= 3:
		return _GameData.get_copy(
			"elite_biome3_exit_locked",
			"Lối vào điện thờ vẫn bị phong ấn — hãy hạ Kẻ Gác Cổng Hắc Diện."
		)
	if current_biome == 2:
		return _GameData.get_copy(
			"elite_biome2_exit_locked",
			"Cánh cổng vẫn bị phong ấn — hãy hạ Thẩm Phán Tro Tàn."
		)
	return _GameData.get_copy("exit_locked")


## Advances to the next Biome (1 -> 2 -> 3) while preserving run HP (+40% max HP heal),
## torch (refilled 100%), active_mutations, run_cells, weapons, and run_seed.
func advance_to_next_biome() -> bool:
	if run_state != RunState.PLAYING:
		return false
	if not (elite_defeated or boss_defeated):
		banner_requested.emit(_get_exit_locked_copy(), "", 2.0, "warning")
		return false
	if current_biome >= _GameData.MAX_BIOME:
		return false

	biomes_cleared = maxi(biomes_cleared, current_biome)
	current_biome += 1

	elite_defeated = false
	boss_defeated = false
	has_rune_key = false
	is_near_lit_brazier = false
	_lit_braziers.clear()
	shop_purchases_biome.clear()

	var heal_amt := roundi(float(max_hp) * _GameData.BIOME_TRANSITION_HEAL_RATIO)
	player_hp = mini(max_hp, player_hp + heal_amt)
	torch_fuel = max_torch_fuel
	_low_torch_warned = false
	_out_torch_warned = false

	var sm := _get_save_manager()
	if sm != null and sm.has_method("record_biome_reached"):
		sm.call("record_biome_reached", current_biome)

	biome_changed.emit(current_biome)
	elite_defeated_changed.emit(false)
	boss_defeated_changed.emit(false)
	rune_key_changed.emit(false)
	hp_changed.emit(player_hp, max_hp)
	torch_changed.emit(torch_fuel, max_torch_fuel, get_torch_tier())

	var biome_info := _GameData.get_biome_info(current_biome)
	var title_key := "biome%d_title" % current_biome
	var intro_key := "biome%d_intro" % current_biome
	banner_requested.emit(
		_GameData.get_copy(title_key, str(biome_info.get("name_vi", "")).to_upper()),
		_GameData.get_copy(intro_key, ""),
		3.5,
		"biome_intro"
	)
	return true


## Attempts to trigger the Exit Gate.
## gate_mode:
##   "NEXT_BIOME" -> advances Biome 1 -> Biome 2
##   "AUTO" / "VICTORY" -> completes the run in RunState.VICTORY
func reach_exit_gate(gate_mode: String = "AUTO") -> bool:
	if run_state != RunState.PLAYING:
		return false

	if not (elite_defeated or boss_defeated):
		banner_requested.emit(_get_exit_locked_copy(), "", 2.0, "warning")
		return false

	if gate_mode == "NEXT_BIOME":
		return advance_to_next_biome()

	biomes_cleared = maxi(biomes_cleared, current_biome)
	var banked := bank_run_cells()
	var sm := _get_save_manager()
	if sm != null and sm.has_method("record_run_end"):
		sm.call("record_run_end", {
			"victory": true,
			"run_time": run_time,
			"enemies_killed": enemies_killed,
			"biomes_cleared": biomes_cleared,
			"biome_reached": current_biome,
			"layout_signature": layout_signature,
			"bank_cells": 0 if banked > 0 else run_cells,
		})
	if banked == 0 and run_cells > 0 and sm != null:
		run_cells = 0
		cells_changed.emit(run_cells, get_meta_cells())

	_set_run_state(RunState.VICTORY)
	return true


## Selects weapon slot 0..(available_count-1). Returns false if index is out of range or locked.
func select_weapon(index: int) -> bool:
	var count := get_available_weapon_count()
	if index < 0 or index >= count:
		return false

	if index != current_weapon_index:
		current_weapon_index = index
		weapon_changed.emit(current_weapon_index, get_current_weapon())
	return true


## Cycles to the next weapon (wraps across available weapons).
func cycle_weapon_next() -> int:
	var count := get_available_weapon_count()
	var next_idx := (current_weapon_index + 1) % count
	select_weapon(next_idx)
	return current_weapon_index


## Cycles to the previous weapon (wraps across available weapons).
func cycle_weapon_prev() -> int:
	var count := get_available_weapon_count()
	var prev_idx := (current_weapon_index - 1 + count) % count
	select_weapon(prev_idx)
	return current_weapon_index


func get_current_weapon() -> Dictionary:
	if current_weapon_index == 4 and is_blueprint_unlocked("hellfire_greatsword"):
		return _GameData.get_blueprint_weapon("hellfire_greatsword")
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


func drain_torch_direct(amount: float) -> float:
	if run_state != RunState.PLAYING or amount <= 0.0:
		return torch_fuel
	if debug_torch_frozen or _is_god_mode_active():
		return torch_fuel

	var old_fuel := torch_fuel
	var old_tier := get_torch_tier()
	torch_fuel = maxf(0.0, torch_fuel - amount)

	if torch_fuel <= 0.0 and not _out_torch_warned:
		_out_torch_warned = true
		banner_requested.emit(_GameData.get_copy("torch_out"), "", 2.5, "torch_out")
	elif torch_fuel > 0.0 and torch_fuel < _GameData.TORCH_LOW_WARNING and not _low_torch_warned:
		_low_torch_warned = true
		banner_requested.emit(_GameData.get_copy("torch_low"), "", 2.0, "torch_low")

	var new_tier := get_torch_tier()
	if not is_equal_approx(torch_fuel, old_fuel) or new_tier != old_tier:
		torch_changed.emit(torch_fuel, max_torch_fuel, new_tier)
	return torch_fuel


func debug_set_biome(biome_id: int) -> bool:
	var safe_biome := clampi(biome_id, 1, _GameData.MAX_BIOME)
	if run_state != RunState.PLAYING:
		start_run()
	current_biome = safe_biome
	biomes_cleared = maxi(biomes_cleared, safe_biome - 1)
	elite_defeated = false
	boss_defeated = false
	has_rune_key = false
	is_near_lit_brazier = false
	_lit_braziers.clear()
	shop_purchases_biome.clear()
	var sm := _get_save_manager()
	if sm != null and sm.has_method("record_biome_reached"):
		sm.call("record_biome_reached", safe_biome)
	biome_changed.emit(current_biome)
	elite_defeated_changed.emit(false)
	boss_defeated_changed.emit(false)
	rune_key_changed.emit(false)
	return true


func debug_set_torch(pct: float) -> float:
	var old_fuel := torch_fuel
	var old_tier := get_torch_tier()
	torch_fuel = clampf(pct, 0.0, max_torch_fuel)
	_low_torch_warned = torch_fuel < _GameData.TORCH_LOW_WARNING and torch_fuel > 0.0
	_out_torch_warned = torch_fuel <= 0.0
	if not is_equal_approx(torch_fuel, old_fuel) or get_torch_tier() != old_tier:
		torch_changed.emit(torch_fuel, max_torch_fuel, get_torch_tier())
	return torch_fuel


func debug_set_hp(val: int) -> int:
	if run_state != RunState.PLAYING:
		start_run()
	player_hp = clampi(val, 0, max_hp)
	hp_changed.emit(player_hp, max_hp)
	if player_hp <= 0:
		_on_player_death()
		_set_run_state(RunState.GAME_OVER)
	return player_hp


func debug_set_run_cells(amount: int) -> int:
	run_cells = maxi(0, amount)
	cells_changed.emit(run_cells, get_meta_cells())
	return run_cells


func _reset_stats() -> void:
	current_biome = 1
	biomes_cleared = 0
	max_hp = _GameData.PLAYER_MAX_HP
	player_hp = max_hp
	max_torch_fuel = _GameData.TORCH_MAX_FUEL
	torch_fuel = max_torch_fuel
	current_weapon_index = 0
	elite_defeated = false
	boss_defeated = false
	has_rune_key = false
	enemies_killed = 0
	run_time = 0.0
	is_near_lit_brazier = false
	is_paused = false
	if is_inside_tree():
		get_tree().paused = false
	run_cells = 0
	active_mutations.clear()
	layout_signature = ""
	shop_purchases.clear()
	shop_purchases_biome.clear()
	shop_torch_drain_mult = 1.0
	shop_damage_bonus_pct = 0.0
	torch_drain_override = -1.0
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
	boss_defeated_changed.emit(boss_defeated)
	biome_changed.emit(current_biome)
	cells_changed.emit(run_cells, get_meta_cells())
	mutations_changed.emit(active_mutations.duplicate(), get_mutation_modifiers())
	shop_purchases_changed.emit(shop_purchases.duplicate())
	rune_key_changed.emit(has_rune_key)
	pause_changed.emit(is_paused)
