extends Node

## Persistent Meta Save & Settings Manager (Seam 9 Adapter — GĐ5).
## Registered as Autoload `SaveManager`. Loads `user://hell_gate_save.json` at boot,
## runs GĐ5 Save Migration if needed, applies AudioServer & DisplayServer settings,
## and auto-saves on meta/settings changes.

const _Codec := preload("res://scripts/save/save_data_codec.gd")
const _GameData := preload("res://scripts/run/game_data.gd")

const DEFAULT_SAVE_PATH: String = "user://hell_gate_save.json"

signal save_loaded(data: Dictionary)
signal save_written(path: String, ok: bool)
signal settings_changed(settings: Dictionary)
signal meta_changed(data: Dictionary)
signal migration_refund_ready(refund_cells: int)

var save_path: String = DEFAULT_SAVE_PATH
var _data: Dictionary = _Codec.create_default()
var _last_applied_fullscreen: bool = false


func _ready() -> void:
	load_from_disk()
	apply_settings()


func set_save_path(path: String) -> void:
	if not path.strip_edges().is_empty():
		save_path = path.strip_edges()


func load_from_disk(path_override: String = "") -> Dictionary:
	var target_path := path_override if not path_override.is_empty() else save_path
	if not FileAccess.file_exists(target_path):
		_data = _Codec.create_default()
		save_loaded.emit(get_data())
		return get_data()

	var file := FileAccess.open(target_path, FileAccess.READ)
	if file == null:
		_data = _Codec.create_default()
		save_loaded.emit(get_data())
		return get_data()

	var text := file.get_as_text()
	file.close()

	var decoded := _Codec.decode(text)
	_data = decoded["data"]
	var was_migrated := bool(decoded.get("migrated", false))
	var refund := int(_data.get("migration_refund_cells", 0))

	if was_migrated and bool(decoded.get("ok", false)):
		save_to_disk(target_path)

	save_loaded.emit(get_data())
	if refund > 0:
		migration_refund_ready.emit(refund)
	return get_data()


func save_to_disk(path_override: String = "") -> bool:
	var target_path := path_override if not path_override.is_empty() else save_path
	var encoded := _Codec.encode(_data)
	var file := FileAccess.open(target_path, FileAccess.WRITE)
	if file == null:
		save_written.emit(target_path, false)
		return false
	file.store_string(encoded)
	file.flush()
	file.close()
	save_written.emit(target_path, true)
	return true


func reset_to_defaults(auto_save: bool = true) -> void:
	_data = _Codec.create_default()
	apply_settings()
	settings_changed.emit(get_settings())
	meta_changed.emit(get_data())
	if auto_save:
		save_to_disk()


func get_data() -> Dictionary:
	return _data.duplicate(true)


func get_migration_refund_cells() -> int:
	return maxi(0, int(_data.get("migration_refund_cells", 0)))


func consume_migration_refund(auto_save: bool = true) -> int:
	var refund := get_migration_refund_cells()
	if refund <= 0:
		return 0
	_data["migration_refund_cells"] = 0
	meta_changed.emit(get_data())
	if auto_save:
		save_to_disk()
	return refund


func get_settings() -> Dictionary:
	var s: Dictionary = _data.get("settings", {})
	return s.duplicate(true)


func set_settings(new_settings: Dictionary, auto_save: bool = true) -> Dictionary:
	var current: Dictionary = _data.get("settings", {}).duplicate(true)
	for k in ["master_volume", "sfx_volume", "music_volume", "fullscreen"]:
		if new_settings.has(k):
			current[k] = new_settings[k]
	_data["settings"] = current
	_data = _Codec.sanitize(_data)
	apply_settings()
	var updated := get_settings()
	settings_changed.emit(updated)
	if auto_save:
		save_to_disk()
	return updated


func apply_settings() -> void:
	var s: Dictionary = _data.get("settings", {})
	var master_vol := clampf(float(s.get("master_volume", _Codec.DEFAULT_MASTER_VOLUME)), 0.0, 1.0)
	var sfx_vol := clampf(float(s.get("sfx_volume", _Codec.DEFAULT_SFX_VOLUME)), 0.0, 1.0)
	var music_vol := clampf(float(s.get("music_volume", _Codec.DEFAULT_MUSIC_VOLUME)), 0.0, 1.0)
	var fullscreen := bool(s.get("fullscreen", _Codec.DEFAULT_FULLSCREEN))

	_apply_bus_volume("Master", master_vol)
	_apply_bus_volume("SFX", sfx_vol)
	_apply_bus_volume("Music", music_vol)

	_last_applied_fullscreen = fullscreen
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		DisplayServer.window_set_mode(mode)


func _apply_bus_volume(bus_name: String, linear_vol: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped := clampf(linear_vol, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.0001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.0001, clamped)))


func is_fullscreen_applied() -> bool:
	return _last_applied_fullscreen


func get_cells() -> int:
	return int(_data.get("cells", 0))


func add_cells(amount: int, auto_save: bool = true) -> int:
	if amount <= 0:
		return get_cells()
	_data["cells"] = maxi(0, int(_data.get("cells", 0)) + amount)
	meta_changed.emit(get_data())
	if auto_save:
		save_to_disk()
	return get_cells()


func spend_cells(amount: int, auto_save: bool = true) -> bool:
	if amount <= 0:
		return true
	var cur := get_cells()
	if cur < amount:
		return false
	_data["cells"] = cur - amount
	meta_changed.emit(get_data())
	if auto_save:
		save_to_disk()
	return true


## GĐ5 Meta Pool: Sword Skills, Prayers, Rosary Beads
func get_unlocked_skill_pool() -> Array[String]:
	var out: Array[String] = []
	for item in _data.get("unlocked_skill_pool", []):
		out.append(str(item))
	return out


func has_skill_in_pool(branch_id: String) -> bool:
	return branch_id in _data.get("unlocked_skill_pool", [])


func unlock_skill_pool(branch_id: String, auto_save: bool = true) -> bool:
	var clean_id := branch_id.strip_edges()
	if not _GameData.SWORD_SKILLS.has(clean_id):
		return false
	var pool: Array = _data.get("unlocked_skill_pool", [])
	if clean_id in pool:
		return false
	pool.append(clean_id)
	_data["unlocked_skill_pool"] = pool
	_data = _Codec.sanitize(_data)
	meta_changed.emit(get_data())
	if auto_save:
		save_to_disk()
	return true


func purchase_skill_pool(branch_id: String, cost: int = _GameData.SKILL_META_POOL_COST, auto_save: bool = true) -> bool:
	if has_skill_in_pool(branch_id) or not _GameData.SWORD_SKILLS.has(branch_id):
		return false
	if cost > 0 and not spend_cells(cost, false):
		return false
	return unlock_skill_pool(branch_id, auto_save)


func get_unlocked_prayers() -> Array[String]:
	var out: Array[String] = []
	for item in _data.get("unlocked_prayers", []):
		out.append(str(item))
	return out


func has_unlocked_prayer(prayer_id: String) -> bool:
	return prayer_id in _data.get("unlocked_prayers", [])


func unlock_prayer(prayer_id: String, auto_save: bool = true) -> bool:
	var clean_id := prayer_id.strip_edges()
	if not _GameData.PRAYERS.has(clean_id):
		return false
	var unlocked: Array = _data.get("unlocked_prayers", [])
	if clean_id in unlocked:
		return false
	unlocked.append(clean_id)
	_data["unlocked_prayers"] = unlocked
	_data = _Codec.sanitize(_data)
	meta_changed.emit(get_data())
	if auto_save:
		save_to_disk()
	return true


func get_unlocked_beads() -> Array[String]:
	var out: Array[String] = []
	for item in _data.get("unlocked_beads", []):
		out.append(str(item))
	return out


func has_unlocked_bead(bead_id: String) -> bool:
	return bead_id in _data.get("unlocked_beads", [])


func unlock_bead(bead_id: String, auto_save: bool = true) -> bool:
	var clean_id := bead_id.strip_edges()
	if not _GameData.ROSARY_BEADS.has(clean_id):
		return false
	var unlocked: Array = _data.get("unlocked_beads", [])
	if clean_id in unlocked:
		return false
	unlocked.append(clean_id)
	_data["unlocked_beads"] = unlocked
	_data = _Codec.sanitize(_data)
	meta_changed.emit(get_data())
	if auto_save:
		save_to_disk()
	return true


## Deprecated GĐ2–GĐ4 blueprint & mutation stubs (safe no-ops for caller compatibility)
func get_unlocked_blueprints() -> Array[String]:
	return []


func has_blueprint(_blueprint_id: String) -> bool:
	return false


func is_blueprint_found(_blueprint_id: String) -> bool:
	return false


func mark_blueprint_found(_blueprint_id: String, _auto_save: bool = true) -> bool:
	return false


func get_blueprint_contribution(_blueprint_id: String) -> int:
	return 0


func unlock_blueprint(_blueprint_id: String, _auto_save: bool = true) -> bool:
	return false


func contribute_blueprint(_blueprint_id: String, _amount: int, _total_cost: int, _auto_save: bool = true) -> Dictionary:
	return {"ok": false, "unlocked": false, "spent": 0}


func purchase_blueprint(_blueprint_id: String, _cost: int, _auto_save: bool = true) -> bool:
	return false


func get_unlocked_mutations() -> Array[String]:
	return []


func has_mutation(_mutation_id: String) -> bool:
	return false


func get_mutation_contribution(_mutation_id: String) -> int:
	return 0


func unlock_mutation(_mutation_id: String, _auto_save: bool = true) -> bool:
	return false


func contribute_mutation(_mutation_id: String, _amount: int, _total_cost: int, _auto_save: bool = true) -> Dictionary:
	return {"ok": false, "unlocked": false, "spent": 0}


func purchase_mutation(_mutation_id: String, _cost: int, _auto_save: bool = true) -> bool:
	return false


func get_best_run() -> Dictionary:
	var b: Dictionary = _data.get("best_run", {})
	return b.duplicate(true)


func get_discovered_lore() -> Array[String]:
	var out: Array[String] = []
	for item in _data.get("discovered_lore", []):
		out.append(str(item))
	return out


func has_discovered_lore(lore_id: String) -> bool:
	return lore_id in _data.get("discovered_lore", [])


func mark_lore_discovered(lore_id: String, auto_save: bool = true) -> bool:
	var clean_id := lore_id.strip_edges()
	if clean_id.is_empty():
		return false
	var discovered: Array = _data.get("discovered_lore", [])
	if clean_id in discovered:
		return false
	discovered.append(clean_id)
	_data["discovered_lore"] = discovered
	_data = _Codec.sanitize(_data)
	meta_changed.emit(get_data())
	if auto_save:
		save_to_disk()
	return true


func record_biome_reached(biome_id: int, auto_save: bool = true) -> int:
	var clamped := clampi(biome_id, 0, _GameData.MAX_BIOME)
	var best: Dictionary = _data.get("best_run", {})
	var prev := int(best.get("best_biome", 0))
	if clamped > prev:
		best["best_biome"] = clamped
		_data["best_run"] = best
		_data = _Codec.sanitize(_data)
		meta_changed.emit(get_data())
		if auto_save:
			save_to_disk()
	return int((_data.get("best_run", {}) as Dictionary).get("best_biome", 0))


func get_last_layout_signature() -> String:
	return str(_data.get("last_layout_signature", ""))


func set_last_layout_signature(sig: String, auto_save: bool = true) -> void:
	_data["last_layout_signature"] = sig
	if auto_save:
		save_to_disk()


func record_run_end(run_summary: Dictionary, auto_save: bool = true) -> Dictionary:
	_data = _Codec.update_best_run(_data, run_summary)
	var bank_cells := maxi(0, int(run_summary.get("bank_cells", 0)))
	if bank_cells > 0:
		_data["cells"] = maxi(0, int(_data.get("cells", 0)) + bank_cells)
	_data = _Codec.sanitize(_data)
	meta_changed.emit(get_data())
	if auto_save:
		save_to_disk()
	return get_data()
