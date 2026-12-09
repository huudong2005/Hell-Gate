extends RefCounted

## Pure JSON codec & schema validator for Hell Gate persistent meta save (`user://hell_gate_save.json`).
## No SceneTree or FileAccess dependencies — tested directly in headless unit tests (Seam 9).

const _GameData := preload("res://scripts/run/game_data.gd")

const SCHEMA_VERSION: int = 1
const DEFAULT_MASTER_VOLUME: float = 0.85
const DEFAULT_SFX_VOLUME: float = 0.90
const DEFAULT_MUSIC_VOLUME: float = 0.75
const DEFAULT_FULLSCREEN: bool = false


static func create_default() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"cells": 0,
		"unlocked_blueprints": [],
		"found_blueprints": [],
		"blueprint_contributions": {},
		"unlocked_mutations": [],
		"mutation_contributions": {},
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
	out["schema_version"] = maxi(1, int(src.get("schema_version", SCHEMA_VERSION)))
	out["cells"] = maxi(0, int(src.get("cells", 0)))
	out["unlocked_blueprints"] = _sanitize_string_array(src.get("unlocked_blueprints", []))
	out["found_blueprints"] = _sanitize_string_array(src.get("found_blueprints", []))
	out["blueprint_contributions"] = _sanitize_int_dict(src.get("blueprint_contributions", {}))
	out["unlocked_mutations"] = _sanitize_string_array(src.get("unlocked_mutations", []))
	out["mutation_contributions"] = _sanitize_int_dict(src.get("mutation_contributions", {}))
	out["discovered_lore"] = _sanitize_string_array(src.get("discovered_lore", []))
	out["last_layout_signature"] = str(src.get("last_layout_signature", ""))

	var raw_settings: Variant = src.get("settings", {})
	if raw_settings is Dictionary:
		var s: Dictionary = raw_settings
		var out_settings: Dictionary = out["settings"]
		out_settings["master_volume"] = clampf(float(s.get("master_volume", DEFAULT_MASTER_VOLUME)), 0.0, 1.0)
		out_settings["sfx_volume"] = clampf(float(s.get("sfx_volume", DEFAULT_SFX_VOLUME)), 0.0, 1.0)
		out_settings["music_volume"] = clampf(float(s.get("music_volume", DEFAULT_MUSIC_VOLUME)), 0.0, 1.0)
		out_settings["fullscreen"] = bool(s.get("fullscreen", DEFAULT_FULLSCREEN))

	var raw_best: Variant = src.get("best_run", {})
	if raw_best is Dictionary:
		var b: Dictionary = raw_best
		var out_best: Dictionary = out["best_run"]
		var max_biome := _GameData.MAX_BIOME
		var cleared := clampi(int(b.get("biomes_cleared", 0)), 0, max_biome)
		var best_biome := clampi(int(b.get("best_biome", cleared)), 0, max_biome)
		out_best["best_time"] = maxf(0.0, float(b.get("best_time", 0.0)))
		out_best["best_kills"] = maxi(0, int(b.get("best_kills", 0)))
		out_best["biomes_cleared"] = cleared
		out_best["best_biome"] = maxi(cleared, best_biome)
		out_best["runs_won"] = maxi(0, int(b.get("runs_won", 0)))
		out_best["runs_played"] = maxi(0, int(b.get("runs_played", 0)))

	return out


static func decode(json_text: String) -> Dictionary:
	var trimmed := json_text.strip_edges()
	if trimmed.is_empty():
		return {
			"ok": false,
			"data": create_default(),
			"error": "empty_json",
		}

	var parser := JSON.new()
	var err := parser.parse(trimmed)
	if err != OK:
		return {
			"ok": false,
			"data": create_default(),
			"error": "json_parse_error:%s" % parser.get_error_message(),
		}

	if not (parser.data is Dictionary):
		return {
			"ok": false,
			"data": create_default(),
			"error": "invalid_root_type",
		}

	return {
		"ok": true,
		"data": sanitize(parser.data),
		"error": "",
	}


static func encode(data: Dictionary) -> String:
	var normalized := sanitize(data)
	return JSON.stringify(normalized, "\t")


static func update_best_run(save_data: Dictionary, run_summary: Dictionary) -> Dictionary:
	var next_data := sanitize(save_data)
	var best: Dictionary = next_data["best_run"]
	var max_biome := _GameData.MAX_BIOME

	var victory := bool(run_summary.get("victory", false))
	var run_time := maxf(0.0, float(run_summary.get("run_time", 0.0)))
	var kills := maxi(0, int(run_summary.get("enemies_killed", run_summary.get("kills", 0))))
	var biomes := clampi(int(run_summary.get("biomes_cleared", 0)), 0, max_biome)
	var biome_reached := clampi(int(run_summary.get("biome_reached", run_summary.get("current_biome", biomes))), 0, max_biome)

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


static func _sanitize_int_dict(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not (raw is Dictionary):
		return out
	var src: Dictionary = raw
	for k in src.keys():
		var key_str := str(k).strip_edges()
		if key_str.is_empty():
			continue
		out[key_str] = maxi(0, int(src[k]))
	return out
