class_name MutationSystem
extends RefCounted

## Pure passive Mutation logic for Hell Gate GĐ2 (Seam 8).
## Synchronized with GameData.MUTATIONS ("ember_heart", "blood_ignite", "shadow_step")
## and RunManager.active_mutations (max 3 slots).

const _GameData := preload("res://scripts/run/game_data.gd")

const MAX_ACTIVE_MUTATIONS: int = _GameData.MAX_ACTIVE_MUTATIONS


static func get_catalog() -> Dictionary:
	return _GameData.MUTATIONS.duplicate(true)


static func get_all_mutations() -> Array[Dictionary]:
	return _GameData.get_all_mutations()


static func get_mutation(mutation_id: String) -> Dictionary:
	return _GameData.get_mutation(mutation_id)


static func equip_mutation(active_mutations: Array[String], mutation_id: String, max_slots: int = MAX_ACTIVE_MUTATIONS) -> Dictionary:
	var next: Array[String] = active_mutations.duplicate()
	var cat := get_catalog()
	if not cat.has(mutation_id):
		return {"ok": false, "reason": "UNKNOWN_MUTATION", "active_mutations": next}
	if mutation_id in next:
		return {"ok": false, "reason": "ALREADY_EQUIPPED", "active_mutations": next}
	if next.size() >= maxi(1, max_slots):
		return {"ok": false, "reason": "SLOTS_FULL", "active_mutations": next}
	next.append(mutation_id)
	return {"ok": true, "reason": "", "active_mutations": next}


static func unequip_mutation(active_mutations: Array[String], mutation_id: String) -> Array[String]:
	var next: Array[String] = []
	for m in active_mutations:
		if m != mutation_id:
			next.append(m)
	return next


static func roll_choices(unlocked_mutations: Array[String], active_mutations: Array[String], seed: int, count: int = MAX_ACTIVE_MUTATIONS) -> Array[Dictionary]:
	var cat := get_catalog()
	var candidates: Array[String] = []
	for m_id in unlocked_mutations:
		if cat.has(m_id) and not (m_id in active_mutations):
			candidates.append(m_id)
	if candidates.is_empty():
		for m_id in _GameData.MUTATION_ORDER:
			if not (m_id in active_mutations):
				candidates.append(m_id)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in range(candidates.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	var out: Array[Dictionary] = []
	for i in range(mini(count, candidates.size())):
		out.append(get_mutation(candidates[i]))
	return out


static func compute_stat_modifiers(active_mutations: Array[String], catalog: Dictionary = {}) -> Dictionary:
	var cat := catalog if not catalog.is_empty() else _GameData.MUTATIONS
	var mods := {
		"torch_drain_mult": 1.0,
		"kill_torch_restore": 0.0,
		"elite_kill_torch_restore": 0.0,
		"heal_on_crit_or_post_dodge_kill": 0,
		"heal_cooldown": 1.5,
		"post_dodge_kill_window": 0.0,
		"move_speed_mult": 1.0,
		"move_speed_duration": 0.0,
		"nova_damage": 0,
		"nova_radius": 0.0,
		"nova_stun": 0.0,
		"retaliation_dmg_mult": 1.0,
		"retaliation_window": 0.0,
		"retaliation_cooldown": 0.0,
	}

	var seen: Dictionary = {}
	for m_id in active_mutations:
		if seen.has(m_id) or not cat.has(m_id):
			continue
		seen[m_id] = true
		var spec: Dictionary = cat[m_id]
		if spec.has("torch_drain_mult"):
			mods["torch_drain_mult"] = float(mods["torch_drain_mult"]) * float(spec.get("torch_drain_mult", 1.0))
		if spec.has("kill_torch_restore"):
			mods["kill_torch_restore"] = float(mods["kill_torch_restore"]) + float(spec.get("kill_torch_restore", 0.0))
		if spec.has("elite_kill_torch_restore"):
			mods["elite_kill_torch_restore"] = float(mods["elite_kill_torch_restore"]) + float(spec.get("elite_kill_torch_restore", 0.0))
		if spec.has("heal_on_crit_or_post_dodge_kill"):
			mods["heal_on_crit_or_post_dodge_kill"] = int(mods["heal_on_crit_or_post_dodge_kill"]) + int(spec.get("heal_on_crit_or_post_dodge_kill", 0))
			mods["heal_cooldown"] = float(spec.get("heal_cooldown", 1.5))
			mods["post_dodge_kill_window"] = maxf(float(mods["post_dodge_kill_window"]), float(spec.get("post_dodge_kill_window", 2.0)))
			mods["move_speed_mult"] = maxf(float(mods["move_speed_mult"]), float(spec.get("move_speed_mult", 1.15)))
			mods["move_speed_duration"] = maxf(float(mods["move_speed_duration"]), float(spec.get("move_speed_duration", 2.0)))
		if spec.has("nova_damage"):
			mods["nova_damage"] = int(mods["nova_damage"]) + int(spec.get("nova_damage", 0))
			mods["nova_radius"] = maxf(float(mods["nova_radius"]), float(spec.get("nova_radius", 44.0)))
			mods["nova_stun"] = maxf(float(mods["nova_stun"]), float(spec.get("nova_stun", 0.40)))
			mods["retaliation_dmg_mult"] = maxf(float(mods["retaliation_dmg_mult"]), float(spec.get("retaliation_dmg_mult", 1.35)))
			mods["retaliation_window"] = maxf(float(mods["retaliation_window"]), float(spec.get("retaliation_window", 1.5)))
			mods["retaliation_cooldown"] = maxf(float(mods["retaliation_cooldown"]), float(spec.get("cooldown", 3.0)))

	return mods
