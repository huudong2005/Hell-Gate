class_name DebugCommands
extends RefCounted

## Pure debug warp coordinate & room lookup helper (no SceneTree dependencies).
## Used by DebugManager to resolve room keys ("START", "COMBAT_0", "RUNE_LOCK",
## "SHOP", "SECRET", "BOSS", "ELITE", "EXIT") from MapGenerator layouts.

const TILE_SIZE: float = 16.0
const FLOOR_ROW: int = 16


static func normalize_room_key(room_key: String) -> String:
	var clean := room_key.strip_edges().to_upper().replace(" ", "_")
	match clean:
		"RUNE", "RUNELOCK":
			return "RUNE_LOCK"
		"COMBAT":
			return "COMBAT_0"
		"BOSS/ELITE", "BOSS_ELITE", "FINAL":
			return "BOSS_OR_ELITE"
		_:
			return clean


static func find_room_in_layout(layout: Dictionary, room_key: String) -> Dictionary:
	var rooms: Variant = layout.get("rooms", [])
	if not (rooms is Array):
		return {}

	var key := normalize_room_key(room_key)
	if key.is_empty():
		return {}

	# 1. Exact room_id match (e.g. "room_combat_1" or "COMBAT_0" -> "room_combat_0")
	for r in rooms:
		if not (r is Dictionary):
			continue
		var rd: Dictionary = r
		var rid := str(rd.get("room_id", "")).to_upper()
		if rid == key or rid == ("ROOM_" + key):
			return rd

	# 2. Match by room_type_name ("START", "RUNE_LOCK", "SHOP", "SECRET", "BOSS", "ELITE", "EXIT")
	# "BOSS_OR_ELITE" prefers BOSS first (e.g. Azrael in Biome 3) and falls back to ELITE in Biome 2.
	var target_type := "BOSS" if key == "BOSS_OR_ELITE" else key
	for r in rooms:
		if not (r is Dictionary):
			continue
		var rd: Dictionary = r
		var rtype := str(rd.get("room_type_name", "")).to_upper()
		if rtype == target_type:
			return rd

	# 3. Fallback: if "BOSS" / "BOSS_OR_ELITE" requested in Biome 2 (only ELITE exists) or vice versa
	if target_type == "BOSS":
		for r in rooms:
			if r is Dictionary and str((r as Dictionary).get("room_type_name", "")).to_upper() == "ELITE":
				return r as Dictionary
	elif target_type == "ELITE":
		for r in rooms:
			if r is Dictionary and str((r as Dictionary).get("room_type_name", "")).to_upper() == "BOSS":
				return r as Dictionary

	return {}


static func compute_room_warp_position(layout: Dictionary, room_key: String) -> Dictionary:
	var room := find_room_in_layout(layout, room_key)
	if room.is_empty():
		return {
			"ok": false,
			"reason": "room_not_found",
			"room_type": normalize_room_key(room_key),
			"pos": Vector2.ZERO,
			"room": {},
		}

	var rtype := str(room.get("room_type_name", "")).to_upper()
	var rect: Rect2i = room.get("tile_rect", Rect2i(0, 0, 20, 20))
	var safe_y := float(FLOOR_ROW) * TILE_SIZE
	var pos := Vector2(float(rect.position.x + 3) * TILE_SIZE, safe_y)
	var spawns_var: Variant = layout.get("spawns", {})
	var spawns: Dictionary = spawns_var if spawns_var is Dictionary else {}

	if rtype == "START":
		var sp: Variant = spawns.get("player_spawn", Vector2.ZERO)
		if not (sp is Vector2) or (sp as Vector2) == Vector2.ZERO:
			sp = layout.get("player_spawn", Vector2.ZERO)
		if sp is Vector2 and (sp as Vector2) != Vector2.ZERO:
			pos = sp
	elif (rtype == "BOSS" or rtype == "ELITE") and room.has("trigger_x"):
		pos = Vector2(float(room.get("trigger_x", pos.x)) + 8.0, safe_y)
	elif rtype == "SECRET":
		pos = Vector2(float(rect.position.x + int(rect.size.x / 2)) * TILE_SIZE, safe_y)
	elif rtype == "EXIT":
		var eg: Variant = spawns.get("exit_gate", Vector2.ZERO)
		if not (eg is Vector2) or (eg as Vector2) == Vector2.ZERO:
			eg = layout.get("exit_gate_pos", layout.get("exit_gate", Vector2.ZERO))
		if eg is Vector2 and (eg as Vector2) != Vector2.ZERO:
			pos = Vector2((eg as Vector2).x - 24.0, safe_y)

	return {
		"ok": true,
		"reason": "",
		"room_type": rtype,
		"pos": pos,
		"room": room.duplicate(true),
	}
