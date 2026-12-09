extends Node

## Central GĐ5 run state, torch lifecycle, 1-sword Blasphemous combat progression
## (Sword Skills, Fervour, Prayers, Rosary Beads, Sword Hearts, Bile Flasks),
## 3-biome flow, Shop, and SaveManager meta bridge.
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

## GĐ5 Signals
signal fervour_changed(current: float, max_val: float)
signal skills_changed()
signal prayer_changed(prayer_id: String)
signal beads_changed(beads: Array[String])
signal heart_changed(heart_id: String)
signal flasks_changed(current: int, max_val: int)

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
var active_mutations: Array[String] = [] # Deprecated stub kept empty in GĐ5
var run_seed: int = 0
var layout_signature: String = ""
var shop_purchases: Dictionary = {}
var shop_purchases_biome: Dictionary = {}
var shop_torch_drain_mult: float = 1.0
var shop_damage_bonus_pct: float = 0.0

## GĐ5 Run State
var fervour: float = 0.0
var max_fervour: float = _GameData.MAX_FERVOUR
var skill_tiers: Dictionary = {}
var owned_prayers: Array[String] = []
var equipped_prayer: String = ""
var equipped_beads: Array[String] = []
var equipped_heart: String = ""
var max_flasks: int = _GameData.BASE_MAX_FLASKS
var flasks: int = _GameData.BASE_MAX_FLASKS

var _bead_max_hp_healed: bool = false
var _lit_braziers: Dictionary = {}
var _low_torch_warned: bool = false
var _out_torch_warned: bool = false
var _run_counter: int = 0
var _save_manager_override: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	step(delta)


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


func is_blueprint_unlocked(_blueprint_id: String) -> bool:
	return false


func is_mutation_unlocked(_mutation_id: String) -> bool:
	return false


func get_available_weapon_count() -> int:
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
		var base_drain := torch_drain_override if torch_drain_override >= 0.0 else _GameData.get_torch_drain_per_sec(current_biome)
		var effective_drain := base_drain * shop_torch_drain_mult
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
## On death, run-scoped state (cells, skills, prayers, beads, heart, flasks, fervour)
## is cleared while persistent meta in SaveManager stays intact.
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

	fervour = 0.0
	skill_tiers.clear()
	owned_prayers.clear()
	equipped_prayer = ""
	equipped_beads.clear()
	_bead_max_hp_healed = false
	equipped_heart = ""
	max_flasks = _GameData.BASE_MAX_FLASKS
	flasks = _GameData.BASE_MAX_FLASKS
	max_hp = _GameData.PLAYER_MAX_HP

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
	fervour_changed.emit(fervour, max_fervour)
	skills_changed.emit()
	prayer_changed.emit(equipped_prayer)
	beads_changed.emit(equipped_beads.duplicate())
	heart_changed.emit(equipped_heart)
	flasks_changed.emit(flasks, max_flasks)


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


## Refills torch to 100% (e.g. interacting [E] with a brazier) and automatically
## refills Bile Flasks (GĐ5 §25.7 — replaces old +20 HP first-light heal).
func refill_torch(brazier_id: String = "", _heal_on_first_light: bool = false, refill_flasks_too: bool = true) -> void:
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

	if refill_flasks_too:
		refill_flasks()


func is_brazier_lit(brazier_id: String) -> bool:
	return _lit_braziers.has(brazier_id)


func set_near_lit_brazier(near: bool) -> void:
	is_near_lit_brazier = near


# ==============================================================================
# GĐ5: FERVOUR
# ==============================================================================

func get_fervour_gain_multiplier() -> float:
	var bonus := 0.0
	if has_bead("bead_fervour_gain"):
		bonus += 0.25
	if equipped_heart == "heart_blood":
		bonus += 0.50
	return 1.0 + bonus


func add_fervour(base_amount: float) -> float:
	if run_state != RunState.PLAYING or base_amount <= 0.0:
		return fervour
	var gain := floorf(base_amount * get_fervour_gain_multiplier())
	if gain <= 0.0:
		return fervour
	var prev := fervour
	fervour = minf(max_fervour, fervour + gain)
	if not is_equal_approx(fervour, prev):
		fervour_changed.emit(fervour, max_fervour)
	return fervour


func can_spend_fervour(amount: float) -> bool:
	if amount <= 0.0:
		return true
	return fervour >= amount


func spend_fervour(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if run_state != RunState.PLAYING or fervour < amount:
		return false
	fervour = maxf(0.0, fervour - amount)
	fervour_changed.emit(fervour, max_fervour)
	return true


# ==============================================================================
# GĐ5: SWORD SKILLS (4 branches × 2 tiers)
# ==============================================================================

func get_skill_tier(branch_id: String) -> int:
	return int(skill_tiers.get(branch_id, 0))


func has_skill(branch_id: String, min_tier: int = 1) -> bool:
	return get_skill_tier(branch_id) >= min_tier


func buy_skill(branch_id: String, tier: int) -> Dictionary:
	if run_state != RunState.PLAYING:
		return {"ok": false, "reason": "not_playing"}
	if tier != 1 and tier != 2:
		return {"ok": false, "reason": "invalid_tier"}
	var spec := _GameData.get_skill_tier(branch_id, tier)
	if spec.is_empty():
		return {"ok": false, "reason": "unknown_skill"}

	var cur_tier := get_skill_tier(branch_id)
	if cur_tier >= tier:
		return {"ok": false, "reason": "already_owned"}
	if tier == 2 and cur_tier < 1:
		return {"ok": false, "reason": "requires_tier_1"}

	var cost := int(spec.get("cost", _GameData.SKILL_T1_COST if tier == 1 else _GameData.SKILL_T2_COST))
	if run_cells < cost:
		return {"ok": false, "reason": "insufficient_cells"}

	run_cells -= cost
	skill_tiers[branch_id] = tier

	var sm := _get_save_manager()
	if sm != null and sm.has_method("unlock_skill_pool"):
		sm.call("unlock_skill_pool", branch_id)

	cells_changed.emit(run_cells, get_meta_cells())
	skills_changed.emit()
	return {"ok": true, "branch_id": branch_id, "tier": tier, "skill": spec}


# ==============================================================================
# GĐ5: PRAYERS (3 Prayers, equip 1)
# ==============================================================================

func buy_prayer(prayer_id: String) -> Dictionary:
	if run_state != RunState.PLAYING:
		return {"ok": false, "reason": "not_playing"}
	var spec := _GameData.get_prayer(prayer_id)
	if spec.is_empty():
		return {"ok": false, "reason": "unknown_prayer"}
	if prayer_id in owned_prayers:
		return {"ok": false, "reason": "already_owned"}

	var cost := int(spec.get("cost", 0))
	if run_cells < cost:
		return {"ok": false, "reason": "insufficient_cells"}

	run_cells -= cost
	owned_prayers.append(prayer_id)
	equipped_prayer = prayer_id

	var sm := _get_save_manager()
	if sm != null and sm.has_method("unlock_prayer"):
		sm.call("unlock_prayer", prayer_id)

	cells_changed.emit(run_cells, get_meta_cells())
	prayer_changed.emit(equipped_prayer)
	return {"ok": true, "prayer_id": prayer_id, "prayer": spec}


func equip_prayer(prayer_id: String) -> bool:
	if run_state != RunState.PLAYING:
		return false
	if prayer_id.is_empty():
		if not equipped_prayer.is_empty():
			equipped_prayer = ""
			prayer_changed.emit("")
		return true
	if _GameData.get_prayer(prayer_id).is_empty():
		return false
	if not (prayer_id in owned_prayers):
		return false
	if equipped_prayer != prayer_id:
		equipped_prayer = prayer_id
		prayer_changed.emit(equipped_prayer)
	return true


func get_equipped_prayer_spec() -> Dictionary:
	if equipped_prayer.is_empty():
		return {}
	return _GameData.get_prayer(equipped_prayer)


func try_cast_prayer() -> Dictionary:
	if run_state != RunState.PLAYING:
		return {"ok": false, "reason": "not_playing"}
	if equipped_prayer.is_empty():
		return {"ok": false, "reason": "no_prayer_equipped"}
	var spec := _GameData.get_prayer(equipped_prayer)
	if spec.is_empty():
		return {"ok": false, "reason": "unknown_prayer"}
	var cost := float(spec.get("fervour_cost", 0.0))
	if not can_spend_fervour(cost):
		return {"ok": false, "reason": "insufficient_fervour", "required": cost, "current": fervour}
	spend_fervour(cost)
	return {"ok": true, "prayer_id": equipped_prayer, "prayer": spec}


# ==============================================================================
# GĐ5: ROSARY BEADS (8 Beads, max 4 equipped)
# ==============================================================================

func has_bead(bead_id: String) -> bool:
	return bead_id in equipped_beads


func equip_bead(bead_id: String) -> bool:
	if run_state != RunState.PLAYING:
		return false
	if _GameData.get_rosary_bead(bead_id).is_empty():
		return false
	if bead_id in equipped_beads:
		return false
	if equipped_beads.size() >= _GameData.MAX_ROSARY_BEADS:
		return false

	equipped_beads.append(bead_id)
	if bead_id == "bead_max_hp":
		var should_heal := not _bead_max_hp_healed
		_bead_max_hp_healed = true
		_recalculate_max_hp(should_heal)

	beads_changed.emit(equipped_beads.duplicate())
	return true


func unequip_bead(bead_id: String) -> bool:
	if not (bead_id in equipped_beads):
		return false
	equipped_beads.erase(bead_id)
	if bead_id == "bead_max_hp":
		_recalculate_max_hp(false)
	beads_changed.emit(equipped_beads.duplicate())
	return true


func get_available_bead_choices(count: int = 3) -> Array:
	var pool: Array[String] = []
	for bead_id in _GameData.ROSARY_BEAD_ORDER:
		if not (bead_id in equipped_beads):
			pool.append(bead_id)

	var rng := RandomNumberGenerator.new()
	rng.seed = int(run_seed) + equipped_beads.size() * 31 + current_biome * 97
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	var limit := mini(maxi(0, count), pool.size())
	var out: Array = []
	for i in range(limit):
		out.append(_GameData.get_rosary_bead(pool[i]))
	return out


# ==============================================================================
# GĐ5: SWORD HEARTS (3 Hearts, max 1 equipped)
# ==============================================================================

func equip_heart(heart_id: String) -> bool:
	if run_state != RunState.PLAYING:
		return false
	if heart_id.is_empty():
		if not equipped_heart.is_empty():
			equipped_heart = ""
			_recalculate_max_hp(false)
			heart_changed.emit("")
		return true
	if _GameData.get_sword_heart(heart_id).is_empty():
		return false

	equipped_heart = heart_id
	_recalculate_max_hp(false)
	heart_changed.emit(equipped_heart)
	return true


func _recalculate_max_hp(heal_delta: bool = false) -> void:
	var base := _GameData.PLAYER_MAX_HP
	if has_bead("bead_max_hp"):
		base += int(_GameData.ROSARY_BEADS["bead_max_hp"].get("max_hp_bonus", 20))
	var new_max := base
	if equipped_heart == "heart_hellfire":
		var mult := float(_GameData.SWORD_HEARTS["heart_hellfire"].get("max_hp_mult", 0.80))
		new_max = roundi(float(base) * mult)

	var prev_max := max_hp
	max_hp = maxi(1, new_max)
	if heal_delta and max_hp > prev_max:
		player_hp = mini(max_hp, player_hp + (max_hp - prev_max))
	else:
		player_hp = mini(player_hp, max_hp)

	if max_hp != prev_max:
		hp_changed.emit(player_hp, max_hp)


# ==============================================================================
# GĐ5: BILE FLASKS (Bình Huyết Lộ)
# ==============================================================================

func use_flask() -> bool:
	if run_state != RunState.PLAYING:
		return false
	if flasks <= 0 or player_hp <= 0 or player_hp >= max_hp:
		return false
	flasks -= 1
	heal_player(_GameData.FLASK_HEAL_HP)
	flasks_changed.emit(flasks, max_flasks)
	return true


func refill_flasks() -> void:
	if flasks != max_flasks:
		flasks = max_flasks
		flasks_changed.emit(flasks, max_flasks)


func grant_bonus_max_flask() -> bool:
	if run_state != RunState.PLAYING:
		return false
	if max_flasks >= _GameData.HARD_MAX_FLASKS:
		return false
	max_flasks += 1
	flasks = mini(max_flasks, flasks + 1)
	flasks_changed.emit(flasks, max_flasks)
	return true


# ==============================================================================
# GĐ5: STAT MODIFIERS & EXECUTION HOOK
# ==============================================================================

func get_damage_multiplier() -> float:
	var bonus := shop_damage_bonus_pct
	if has_bead("bead_damage_up"):
		bonus += 0.10
	if equipped_heart == "heart_hellfire":
		bonus += 0.25
	elif equipped_heart == "heart_blood":
		bonus -= 0.10
	return maxf(0.1, 1.0 + bonus)


func get_player_damage_multiplier() -> float:
	var torch_mult := float(get_torch_light_modifiers().get("player_damage_mult", 1.0))
	return torch_mult * get_damage_multiplier()


func get_damage_taken_multiplier(damage_type: String = "physical") -> float:
	var mult := 1.0
	if equipped_heart == "heart_stone":
		mult *= 0.80
	if damage_type == "fire" and has_bead("bead_fire_resist"):
		mult *= 0.75
	elif damage_type == "dark" and has_bead("bead_dark_resist"):
		mult *= 0.75
	return mult


func get_move_speed_multiplier() -> float:
	var bonus := 0.0
	if has_bead("bead_move_speed"):
		bonus += 0.10
	if equipped_heart == "heart_stone":
		bonus -= 0.10
	return maxf(0.25, 1.0 + bonus)


func get_cells_multiplier() -> float:
	return 1.20 if has_bead("bead_cells_bonus") else 1.0


func on_enemy_executed(base_cells: int = 0) -> Dictionary:
	if run_state != RunState.PLAYING:
		return {"ok": false, "fervour_gained": 0.0, "bonus_cells": 0, "healed": 0}

	var prev_fervour := fervour
	add_fervour(_GameData.FERVOUR_ON_EXECUTION)
	var fervour_gained := fervour - prev_fervour

	var raw_bonus := maxi(2, ceili(float(base_cells) * 0.30)) if base_cells > 0 else 2
	var bonus_cells := ceili(float(raw_bonus) * get_cells_multiplier())
	add_run_cells(bonus_cells)

	var healed := 0
	if has_bead("bead_exec_heal"):
		var before_hp := player_hp
		heal_player(int(_GameData.ROSARY_BEADS["bead_exec_heal"].get("exec_heal_hp", 5)))
		healed = player_hp - before_hp

	return {
		"ok": true,
		"fervour_gained": fervour_gained,
		"bonus_cells": bonus_cells,
		"healed": healed,
	}


# ==============================================================================
# ECONOMY & SHOP (GĐ5: Skills, Prayers, Hearts, Flasks, Sacred Oil — NO WEAPONS)
# ==============================================================================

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


## Buys an item from the in-run GĐ5 Shop using run_cells.
func buy_shop_item(item_id: String) -> Dictionary:
	if run_state != RunState.PLAYING:
		return {"ok": false, "reason": "not_playing"}

	var item := _GameData.get_shop_item(item_id)
	if item.is_empty():
		return {"ok": false, "reason": "unknown_item"}

	var allowed_biomes: Array = item.get("biomes", [1, 2, 3])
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

	var category := str(item.get("category", ""))
	if category == "skill":
		var branch := str(item.get("skill_branch", ""))
		var tier := int(item.get("skill_tier", 1))
		var skill_res := buy_skill(branch, tier)
		if not bool(skill_res.get("ok", false)):
			return skill_res
		shop_purchases[item_id] = bought_run + 1
		shop_purchases_biome[item_id] = bought_shop + 1
		shop_purchases_changed.emit(shop_purchases.duplicate())
		return {"ok": true, "item": item, "skill": skill_res.get("skill", {})}

	if category == "prayer":
		var prayer_id := str(item.get("prayer_id", item_id))
		var prayer_res := buy_prayer(prayer_id)
		if not bool(prayer_res.get("ok", false)):
			return prayer_res
		shop_purchases[item_id] = bought_run + 1
		shop_purchases_biome[item_id] = bought_shop + 1
		shop_purchases_changed.emit(shop_purchases.duplicate())
		return {"ok": true, "item": item, "prayer": prayer_res.get("prayer", {})}

	if category == "heart":
		var heart_id := str(item.get("heart_id", item_id))
		var heart_cost := int(item.get("cost", 0))
		if run_cells < heart_cost:
			return {"ok": false, "reason": "insufficient_cells"}
		if _GameData.get_sword_heart(heart_id).is_empty():
			return {"ok": false, "reason": "unknown_heart"}
		run_cells -= heart_cost
		shop_purchases[item_id] = bought_run + 1
		shop_purchases_biome[item_id] = bought_shop + 1
		equip_heart(heart_id)
		cells_changed.emit(run_cells, get_meta_cells())
		shop_purchases_changed.emit(shop_purchases.duplicate())
		return {"ok": true, "item": item, "heart_id": heart_id}

	if category == "flask":
		var flask_cost := int(item.get("cost", 0))
		if item.has("bonus_max_flask") and max_flasks >= _GameData.HARD_MAX_FLASKS:
			return {"ok": false, "reason": "max_flasks_reached"}
		if run_cells < flask_cost:
			return {"ok": false, "reason": "insufficient_cells"}
		run_cells -= flask_cost
		shop_purchases[item_id] = bought_run + 1
		shop_purchases_biome[item_id] = bought_shop + 1
		if item.has("bonus_max_flask"):
			grant_bonus_max_flask()
		if bool(item.get("refill_flasks", false)):
			refill_flasks()
		cells_changed.emit(run_cells, get_meta_cells())
		shop_purchases_changed.emit(shop_purchases.duplicate())
		return {"ok": true, "item": item}

	var cost := int(item.get("cost", 0))
	if run_cells < cost:
		return {"ok": false, "reason": "insufficient_cells"}

	run_cells -= cost
	shop_purchases[item_id] = bought_run + 1
	shop_purchases_biome[item_id] = bought_shop + 1

	if bool(item.get("refill_torch", false)):
		refill_torch("", false, false)

	if item.has("torch_drain_mult"):
		shop_torch_drain_mult *= float(item.get("torch_drain_mult", 1.0))

	cells_changed.emit(run_cells, get_meta_cells())
	shop_purchases_changed.emit(shop_purchases.duplicate())
	return {"ok": true, "item": item}


## Deprecated GĐ2–GĐ4 Mutation stubs (safe no-ops so unmigrated callers don't crash)
func equip_mutation(_mutation_id: String, _require_unlocked: bool = true) -> bool:
	return false


func replace_mutation(_slot_index: int, _mutation_id: String, _require_unlocked: bool = true) -> bool:
	return false


func clear_mutations() -> void:
	active_mutations.clear()
	mutations_changed.emit(active_mutations.duplicate(), get_mutation_modifiers())


func get_mutation_modifiers() -> Dictionary:
	return {
		"torch_drain_mult": 1.0,
		"kill_torch_restore": 0.0,
		"elite_kill_torch_restore": 0.0,
		"heal_on_crit_or_post_dodge_kill": 0,
		"move_speed_mult": 1.0,
		"perfect_dodge_nova_damage": 0,
		"retaliation_dmg_mult": 1.0,
	}


## Records an enemy kill; defeating an Elite or Boss unlocks the current biome's exit gate.
func register_enemy_killed(enemy_id: String = "", is_elite: bool = false) -> void:
	if run_state != RunState.PLAYING:
		return

	enemies_killed += 1

	var is_boss := enemy_id == "malakor" or enemy_id == "azrael"
	var elite_flag := is_elite or is_boss or enemy_id == "faceless_warden" or enemy_id == "ashen_inquisitor" or enemy_id == "obsidian_gatekeeper"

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
			grant_bonus_max_flask()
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
## torch (refilled 100%), flasks (refilled), skills, prayers, beads, heart, fervour, run_cells, and run_seed.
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
	refill_flasks()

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


## GĐ5 1-Sword Lock: weapon index is always 0 (Kiếm Gác Ngục).
func select_weapon(index: int) -> bool:
	current_weapon_index = 0
	return index == 0


func equip_weapon(index: int) -> bool:
	return select_weapon(index)


func cycle_weapon_next() -> int:
	current_weapon_index = 0
	return 0


func next_weapon() -> int:
	return cycle_weapon_next()


func cycle_weapon_prev() -> int:
	current_weapon_index = 0
	return 0


func prev_weapon() -> int:
	return cycle_weapon_prev()


func get_current_weapon() -> Dictionary:
	return _GameData.get_weapon(0)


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

	var effective_amount := amount * (0.75 if has_bead("bead_dark_resist") else 1.0)
	var old_fuel := torch_fuel
	var old_tier := get_torch_tier()
	torch_fuel = maxf(0.0, torch_fuel - effective_amount)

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
	fervour = 0.0
	max_fervour = _GameData.MAX_FERVOUR
	skill_tiers.clear()
	owned_prayers.clear()
	equipped_prayer = ""
	equipped_beads.clear()
	_bead_max_hp_healed = false
	equipped_heart = ""
	max_flasks = _GameData.BASE_MAX_FLASKS
	flasks = _GameData.BASE_MAX_FLASKS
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
	fervour_changed.emit(fervour, max_fervour)
	skills_changed.emit()
	prayer_changed.emit(equipped_prayer)
	beads_changed.emit(equipped_beads.duplicate())
	heart_changed.emit(equipped_heart)
	flasks_changed.emit(flasks, max_flasks)
