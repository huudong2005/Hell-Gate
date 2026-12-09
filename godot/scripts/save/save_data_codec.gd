extends RefCounted

## Pure JSON codec, schema validator, and GĐ5 save migration for Hell Gate
## persistent meta save (`user://hell_gate_save.json`).
## No SceneTree or FileAccess dependencies — tested directly in headless unit tests (Seam 9).

const _GameData := preload("res://scripts/run/game_data.gd")

const SAVE_VERSION: int = 3
const SCHEMA_VERSION: int = SAVE_VERSION
const LEGACY_BLUEPRINT_ID: String = "hellfire_greatsword"
const LEGACY_BLUEPRINT_REFUND_CELLS: int = 60

const DEFAULT_MASTER_VOLUME: float = 0.85
const DEFAULT_SFX_VOLUME: float = 0.90
const DEFAULT_MUSIC_VOLUME: float = 0.75
const DEFAULT_FULLSCREEN: bool = false


static func create_default() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"schema_version": SAVE_VERSION,
		"gd5_migrated": true,
		"migration_refund_cells": 0,
		"cells": 0,
		"meta_upgrades": {},
		"unlocked_blueprints": [],
		"found_blueprints": [],
		"blueprint_contributions": {},
		"unlocked_mutations": [],
		"mutation_contributions": {},
		"unlocked_skill_pool": [],
		"run_skills": {},
		"unlocked_prayers": [],
		"equipped_prayer": "",
		"unlocked_beads": [],
		"equipped_beads": [],
		"equipped_heart": "",
		"max_flasks": _GameData.BASE_MAX_FLASKS,
		"flasks": _GameData.BASE_MAX_FLASKS,
		"fervour": 0.0,
		"discovered_lore": [],
		"settings": {
			"master_volume": DEFAULT_MASTER_VOLUME,
			"sfx_volume": DEFAULT_SFX_VOLUME,
			"music_volume": DEFAULT_MUSIC_VOLUME,
			"fullscreen": DEFAULT_FULLSCREEN,
		},
		"best_run": {
			"best_time": 0.0,
			"best_kills": 0,
			"biomes_cleared": 0,
			"best_biome": 0,
			"runs_won": 0,
			"runs_played": 0,
		},
		"last_layout_signature": "",
	}


static func sanitize(raw: Variant) -> Dictionary:
	var out := create_default()
	if not (raw is Dictionary):
		return out

	var src: Dictionary = raw
	var base_cells := maxi(0, _safe_int(src.get("cells", src.get("meta_cells", 0)), 0))
	var already_migrated := bool(src.get("gd5_migrated", false))
	var refund_cells := 0

	if not already_migrated:
		var legacy_unlocked := _sanitize_string_array(src.get("unlocked_blueprints", []))
		if LEGACY_BLUEPRINT_ID in legacy_unlocked:
			refund_cells = LEGACY_BLUEPRINT_REFUND_CELLS
		else:
			var contribs := _sanitize_int_dict(src.get("blueprint_contributions", {}))
			var progress := _sanitize_int_dict(src.get("blueprint_progress", {}))
			var contrib_val := maxi(
				int(contribs.get(LEGACY_BLUEPRINT_ID, 0)),
				int(progress.get(LEGACY_BLUEPRINT_ID, 0))
			)
			if contrib_val > 0:
				refund_cells = clampi(contrib_val, 0, LEGACY_BLUEPRINT_REFUND_CELLS)
	else:
		refund_cells = maxi(0, _safe_int(src.get("migration_refund_cells", 0), 0))

	out["save_version"] = SAVE_VERSION
	out["schema_version"] = SAVE_VERSION
	out["gd5_migrated"] = true
	out["migration_refund_cells"] = refund_cells
	out["cells"] = base_cells + (refund_cells if not already_migrated else 0)

	# Preserve meta_upgrades if present
	var raw_meta_upgrades: Variant = src.get("meta_upgrades", {})
	if raw_meta_upgrades is Dictionary:
		out["meta_upgrades"] = (raw_meta_upgrades as Dictionary).duplicate(true)

	# Legacy blueprint & mutation fields are always cleared in GĐ5
	out["unlocked_blueprints"] = []
	out["found_blueprints"] = []
	out["blueprint_contributions"] = {}
	out["unlocked_mutations"] = []
	out["mutation_contributions"] = {}

	# GĐ5 fields with safe defaults & validation
	out["unlocked_skill_pool"] = _sanitize_valid_keys(src.get("unlocked_skill_pool", []), _GameData.SWORD_SKILLS)
	out["run_skills"] = _sanitize_run_skills(src.get("run_skills", {}))
	out["unlocked_prayers"] = _sanitize_valid_keys(src.get("unlocked_prayers", []), _GameData.PRAYERS)

	var eq_prayer := str(src.get("equipped_prayer", "")).strip_edges()
	out["equipped_prayer"] = eq_prayer if _GameData.PRAYERS.has(eq_prayer) else ""

	out["unlocked_beads"] = _sanitize_valid_keys(src.get("unlocked_beads", []), _GameData.ROSARY_BEADS)
	var eq_beads := _sanitize_valid_keys(src.get("equipped_beads", []), _GameData.ROSARY_BEADS)
	if eq_beads.size() > _GameData.MAX_ROSARY_BEADS:
		eq_beads = eq_beads.slice(0, _GameData.MAX_ROSARY_BEADS)
	out["equipped_beads"] = eq_beads

	var eq_heart := str(src.get("equipped_heart", "")).strip_edges()
	out["equipped_heart"] = eq_heart if _GameData.SWORD_HEARTS.has(eq_heart) else ""

	var max_fl := clampi(
		_safe_int(src.get("max_flasks", _GameData.BASE_MAX_FLASKS), _GameData.BASE_MAX_FLASKS),
		_GameData.BASE_MAX_FLASKS,
		_GameData.HARD_MAX_FLASKS
	)
	out["max_flasks"] = max_fl
	out["flasks"] = clampi(_safe_int(src.get("flasks", max_fl), max_fl), 0, max_fl)
	out["fervour"] = clampf(_safe_float(src.get("fervour", 0.0), 0.0), 0.0, _GameData.MAX_FERVOUR)

	out["discovered_lore"] = _sanitize_string_array(src.get("discovered_lore", []))
	out["last_layout_signature"] = str(src.get("last_layout_signature", ""))

	var raw_settings: Variant = src.get("settings", {})
	if raw_settings is Dictionary:
		var s: Dictionary = raw_settings
		var out_settings: Dictionary = out["settings"]
		out_settings["master_volume"] = clampf(_safe_float(s.get("master_volume", DEFAULT_MASTER_VOLUME), DEFAULT_MASTER_VOLUME), 0.0, 1.0)
		out_settings["sfx_volume"] = clampf(_safe_float(s.get("sfx_volume", DEFAULT_SFX_VOLUME), DEFAULT_SFX_VOLUME), 0.0, 1.0)
		out_settings["music_volume"] = clampf(_safe_float(s.get("music_volume", DEFAULT_MUSIC_VOLUME), DEFAULT_MUSIC_VOLUME), 0.0, 1.0)
		out_settings["fullscreen"] = bool(s.get("fullscreen", DEFAULT_FULLSCREEN))

	var raw_best: Variant = src.get("best_run", {})
	var max_biome := _GameData.MAX_BIOME
	var top_cleared := clampi(_safe_int(src.get("best_biome_cleared", 0), 0), 0, max_biome)
	if raw_best is Dictionary:
		var b: Dictionary = raw_best
		var out_best: Dictionary = out["best_run"]
		var cleared := clampi(maxi(_safe_int(b.get("biomes_cleared", 0), 0), top_cleared), 0, max_biome)
		var best_biome := clampi(_safe_int(b.get("best_biome", cleared), cleared), 0, max_biome)
		out_best["best_time"] = maxf(0.0, _safe_float(b.get("best_time", 0.0), 0.0))
		out_best["best_kills"] = maxi(0, _safe_int(b.get("best_kills", 0), 0))
		out_best["biomes_cleared"] = cleared
		out_best["best_biome"] = maxi(cleared, best_biome)
		out_best["runs_won"] = maxi(0, _safe_int(b.get("runs_won", 0), 0))
		out_best["runs_played"] = maxi(0, _safe_int(b.get("runs_played", 0), 0))
	elif top_cleared > 0:
		var out_best: Dictionary = out["best_run"]
		out_best["biomes_cleared"] = top_cleared
		out_best["best_biome"] = top_cleared

	return out


static func decode(json_text: String) -> Dictionary:
	var trimmed := json_text.strip_edges()
	if trimmed.is_empty():
		return {
			"ok": false,
			"data": create_default(),
			"error": "empty_json",
			"migrated": false,
			"refund_cells": 0,
		}

	var parser := JSON.new()
	var err := parser.parse(trimmed)
	if err != OK:
		return {
			"ok": false,
			"data": create_default(),
			"error": "json_parse_error:%s" % parser.get_error_message(),
			"migrated": false,
			"refund_cells": 0,
		}

	if not (parser.data is Dictionary):
		return {
			"ok": false,
			"data": create_default(),
			"error": "invalid_root_type",
			"migrated": false,
			"refund_cells": 0,
		}

	var raw_dict: Dictionary = parser.data
	var was_migrated := not bool(raw_dict.get("gd5_migrated", false))
	var sanitized := sanitize(raw_dict)
	return {
		"ok": true,
		"data": sanitized,
		"error": "",
		"migrated": was_migrated,
		"refund_cells": int(sanitized.get("migration_refund_cells", 0)) if was_migrated else 0,
	}


static func encode(data: Dictionary) -> String:
	var normalized := sanitize(data)
	return JSON.stringify(normalized, "\t")


static func update_best_run(save_data: Dictionary, run_summary: Dictionary) -> Dictionary:
	var next_data := sanitize(save_data)
	var best: Dictionary = next_data["best_run"]
	var max_biome := _GameData.MAX_BIOME

	var victory := bool(run_summary.get("victory", false))
	var run_time := maxf(0.0, _safe_float(run_summary.get("run_time", 0.0), 0.0))
	var kills := maxi(0, _safe_int(run_summary.get("enemies_killed", run_summary.get("kills", 0)), 0))
	var biomes := clampi(_safe_int(run_summary.get("biomes_cleared", 0), 0), 0, max_biome)
	var biome_reached := clampi(_safe_int(run_summary.get("biome_reached", run_summary.get("current_biome", biomes)), biomes), 0, max_biome)

	best["best_kills"] = maxi(int(best.get("best_kills", 0)), kills)
	best["biomes_cleared"] = maxi(int(best.get("biomes_cleared", 0)), biomes)
	best["best_biome"] = maxi(int(best.get("best_biome", 0)), maxi(biome_reached, biomes))
	best["runs_played"] = maxi(0, int(best.get("runs_played", 0))) + 1

	if victory:
		best["runs_won"] = maxi(0, int(best.get("runs_won", 0))) + 1
		var prev_time := float(best.get("best_time", 0.0))
		if prev_time <= 0.0:
			best["best_time"] = run_time
		elif run_time > 0.0 and run_time < prev_time:
			best["best_time"] = run_time

	if run_summary.has("layout_signature"):
		var sig := str(run_summary.get("layout_signature", ""))
		if not sig.is_empty():
			next_data["last_layout_signature"] = sig

	return next_data


static func _safe_int(val: Variant, fallback: int) -> int:
	if val is int:
		return val
	if val is float:
		return int(val)
	if val is String and (val as String).is_valid_int():
		return int(val)
	return fallback


static func _safe_float(val: Variant, fallback: float) -> float:
	if val is float:
		return val
	if val is int:
		return float(val)
	if val is String and (val as String).is_valid_float():
		return float(val)
	return fallback


static func _sanitize_string_array(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if not (raw is Array):
		return out
	var seen: Dictionary = {}
	for item in raw:
		var s := str(item).strip_edges()
		if s.is_empty() or seen.has(s):
			continue
		seen[s] = true
		out.append(s)
	return out


static func _sanitize_valid_keys(raw: Variant, valid_dict: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var arr := _sanitize_string_array(raw)
	for item in arr:
		if valid_dict.has(item):
			out.append(item)
	return out


static func _sanitize_run_skills(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not (raw is Dictionary):
		return out
	var src: Dictionary = raw
	for k in src.keys():
		var branch_id := str(k).strip_edges()
		if not _GameData.SWORD_SKILLS.has(branch_id):
			continue
		out[branch_id] = clampi(_safe_int(src[k], 0), 0, 2)
	return out


static func _sanitize_int_dict(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not (raw is Dictionary):
		return out
	var src: Dictionary = raw
	for k in src.keys():
		var key_str := str(k).strip_edges()
		if key_str.is_empty():
			continue
		out[key_str] = maxi(0, _safe_int(src[k], 0))
	return out
