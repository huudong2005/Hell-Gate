extends Node

## Persistent Meta Save & Settings Manager (Seam 9 Adapter).
## Registered as Autoload `SaveManager`. Loads `user://hell_gate_save.json` at boot,
## applies AudioServer & DisplayServer settings, and auto-saves on meta/settings changes.

const _Codec := preload("res://scripts/save/save_data_codec.gd")
const _GameData := preload("res://scripts/run/game_data.gd")

const DEFAULT_SAVE_PATH: String = "user://hell_gate_save.json"

signal save_loaded(data: Dictionary)
signal save_written(path: String, ok: bool)
signal settings_changed(settings: Dictionary)
signal meta_changed(data: Dictionary)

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
	save_loaded.emit(get_data())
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


func get_unlocked_blueprints() -> Array[String]:
	var out: Array[String] = []
	for item in _data.get("unlocked_blueprints", []):
		out.append(str(item))
	return out


func has_blueprint(blueprint_id: String) -> bool:
	return blueprint_id in _data.get("unlocked_blueprints", [])


func is_blueprint_found(blueprint_id: String) -> bool:
	return has_blueprint(blueprint_id) or (blueprint_id in _data.get("found_blueprints", []))


func mark_blueprint_found(blueprint_id: String, auto_save: bool = true) -> bool:
	if blueprint_id.strip_edges().is_empty():
		return false
	var found: Array = _data.get("found_blueprints", [])
	if blueprint_id in found:
		return false
	found.append(blueprint_id)
	_data["found_blueprints"] = found
	_data = _Codec.sanitize(_data)
	meta_changed.emit(get_data())
	if auto_save:
		save_to_disk()
	return true


func get_blueprint_contribution(blueprint_id: String) -> int:
	var contribs: Dictionary = _data.get("blueprint_contributions", {})
	return int(contribs.get(blueprint_id, 0))


func unlock_blueprint(blueprint_id: String, auto_save: bool = true) -> bool:
	var clean_id := blueprint_id.strip_edges()
	if clean_id.is_empty():
		return false
	var unlocked: Array = _data.get("unlocked_blueprints", [])
	if clean_id in unlocked:
		return false
	unlocked.append(clean_id)
	_data["unlocked_blueprints"] = unlocked
	var found: Array = _data.get("found_blueprints", [])
	if not (clean_id in found):
		found.append(clean_id)
		_data["found_blueprints"] = found
	_data = _Codec.sanitize(_data)
	meta_changed.emit(get_data())
	if auto_save:
		save_to_disk()
	return true


func contribute_blueprint(blueprint_id: String, amount: int, total_cost: int, auto_save: bool = true) -> Dictionary:
	var clean_id := blueprint_id.strip_edges()
	if clean_id.is_empty() or amount <= 0:
		return {"ok": false, "unlocked": has_blueprint(clean_id), "spent": 0}
	if has_blueprint(clean_id):
		return {"ok": false, "unlocked": true, "spent": 0}

	var contribs: Dictionary = _data.get("blueprint_contributions", {})
	var cur_prog := int(contribs.get(clean_id, 0))
	var remaining := maxi(0, total_cost - cur_prog)
	var to_spend := mini(amount, remaining)
	if to_spend <= 0:
		unlock_blueprint(clean_id, auto_save)
		return {"ok": true, "unlocked": true, "spent": 0}

	if get_cells() < to_spend:
		return {"ok": false, "unlocked": false, "spent": 0}

	_data["cells"] = get_cells() - to_spend
	var next_prog := cur_prog + to_spend
	contribs[clean_id] = next_prog
	_data["blueprint_contributions"] = contribs

	var now_unlocked := next_prog >= total_cost
	if now_unlocked:
		unlock_blueprint(clean_id, false)
	else:
		_data = _Codec.sanitize(_data)
		meta_changed.emit(get_data())

	if auto_save:
		save_to_disk()
	return {"ok": true, "unlocked": now_unlocked, "spent": to_spend, "progress": next_prog}


func purchase_blueprint(blueprint_id: String, cost: int, auto_save: bool = true) -> bool:
	if has_blueprint(blueprint_id):
		return false
	if cost > 0 and not spend_cells(cost, false):
		return false
	return unlock_blueprint(blueprint_id, auto_save)


func get_unlocked_mutations() -> Array[String]:
	var out: Array[String] = []
	for item in _data.get("unlocked_mutations", []):
		out.append(str(item))
	return out


func has_mutation(mutation_id: String) -> bool:
	return mutation_id in _data.get("unlocked_mutations", [])


func get_mutation_contribution(mutation_id: String) -> int:
	var contribs: Dictionary = _data.get("mutation_contributions", {})
	return int(contribs.get(mutation_id, 0))


func unlock_mutation(mutation_id: String, auto_save: bool = true) -> bool:
	var clean_id := mutation_id.strip_edges()
	if clean_id.is_empty():
		return false
	var unlocked: Array = _data.get("unlocked_mutations", [])
	if clean_id in unlocked:
		return false
	unlocked.append(clean_id)
	_data["unlocked_mutations"] = unlocked
	_data = _Codec.sanitize(_data)
	meta_changed.emit(get_data())
	if auto_save:
		save_to_disk()
	return true


func contribute_mutation(mutation_id: String, amount: int, total_cost: int, auto_save: bool = true) -> Dictionary:
	var clean_id := mutation_id.strip_edges()
	if clean_id.is_empty() or amount <= 0:
		return {"ok": false, "unlocked": has_mutation(clean_id), "spent": 0}
	if has_mutation(clean_id):
		return {"ok": false, "unlocked": true, "spent": 0}

	var contribs: Dictionary = _data.get("mutation_contributions", {})
	var cur_prog := int(contribs.get(clean_id, 0))
	var remaining := maxi(0, total_cost - cur_prog)
	var to_spend := mini(amount, remaining)
	if to_spend <= 0:
		unlock_mutation(clean_id, auto_save)
		return {"ok": true, "unlocked": true, "spent": 0}

	if get_cells() < to_spend:
		return {"ok": false, "unlocked": false, "spent": 0}

	_data["cells"] = get_cells() - to_spend
	var next_prog := cur_prog + to_spend
	contribs[clean_id] = next_prog
	_data["mutation_contributions"] = contribs

	var now_unlocked := next_prog >= total_cost
	if now_unlocked:
		unlock_mutation(clean_id, false)
	else:
		_data = _Codec.sanitize(_data)
		meta_changed.emit(get_data())

	if auto_save:
		save_to_disk()
	return {"ok": true, "unlocked": now_unlocked, "spent": to_spend, "progress": next_prog}


func purchase_mutation(mutation_id: String, cost: int, auto_save: bool = true) -> bool:
	if has_mutation(mutation_id):
		return false
	if cost > 0 and not spend_cells(cost, false):
		return false
	return unlock_mutation(mutation_id, auto_save)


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
