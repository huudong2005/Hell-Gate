class_name MapGenerator
extends RefCounted

## Pure procedural room-chain generator for Hell Gate (Seam 5).
## Zero SceneTree/Node dependencies; 100% deterministic for a given (biome_id, seed).
## Produces connected rooms: START, COMBAT (x3), RUNE_LOCK, SHOP, SECRET, BOSS/ELITE, EXIT.

const TILE_SIZE: int = 16
const ROOM_HEIGHT_TILES: int = 20
const FLOOR_ROW: int = 16

enum RoomType {
	START,
	COMBAT,
	RUNE_LOCK,
	SHOP,
	SECRET,
	BOSS,
	ELITE,
	EXIT,
}


static func room_type_name(rt: int) -> String:
	match rt:
		RoomType.START:
			return "START"
		RoomType.COMBAT:
			return "COMBAT"
		RoomType.RUNE_LOCK:
			return "RUNE_LOCK"
		RoomType.SHOP:
			return "SHOP"
		RoomType.SECRET:
			return "SECRET"
		RoomType.BOSS:
			return "BOSS"
		RoomType.ELITE:
			return "ELITE"
		RoomType.EXIT:
			return "EXIT"
		_:
			return "UNKNOWN"


static func get_combat_template_pool(biome_id: int) -> Array[Dictionary]:
	if biome_id == 3:
		return [
			{
				"template_id": "b3_combat_obsidian_nave",
				"width_tiles": 32,
				"has_pit": false,
				"platforms": [
					{"col_start": 6, "col_end": 10, "row": 13},
					{"col_start": 14, "col_end": 19, "row": 10},
					{"col_start": 23, "col_end": 27, "row": 13},
				],
				"ember_grates": [
					{"col": 14, "width": 3, "row": 16},
				],
				"enemies": [
					{"enemy_id": "cinder_knight", "col": 11, "row": 16},
					{"enemy_id": "wick_leech_imp", "col": 17, "row": 6},
					{"enemy_id": "blood_sigil_acolyte", "col": 25, "row": 13},
				],
				"brazier_col": 29,
			},
			{
				"template_id": "b3_combat_slag_pit",
				"width_tiles": 34,
				"has_pit": true,
				"pit_start": 10,
				"pit_end": 22,
				"platforms": [
					{"col_start": 11, "col_end": 15, "row": 13},
					{"col_start": 18, "col_end": 22, "row": 13},
					{"col_start": 14, "col_end": 19, "row": 9},
				],
				"ember_grates": [
					{"col": 15, "width": 4, "row": 17},
				],
				"enemies": [
					{"enemy_id": "obsidian_goliath", "col": 16, "row": 17},
					{"enemy_id": "wick_leech_imp", "col": 13, "row": 6},
					{"enemy_id": "cinder_knight", "col": 26, "row": 16},
				],
				"brazier_col": -1,
			},
			{
				"template_id": "b3_combat_blood_nave",
				"width_tiles": 34,
				"has_pit": false,
				"platforms": [
					{"col_start": 5, "col_end": 9, "row": 13},
					{"col_start": 13, "col_end": 18, "row": 10},
					{"col_start": 22, "col_end": 27, "row": 12},
				],
				"ember_grates": [
					{"col": 10, "width": 3, "row": 16},
					{"col": 21, "width": 3, "row": 16},
				],
				"enemies": [
					{"enemy_id": "cinder_knight", "col": 15, "row": 16},
					{"enemy_id": "blood_sigil_acolyte", "col": 24, "row": 12},
					{"enemy_id": "obsidian_goliath", "col": 27, "row": 16},
				],
				"brazier_col": 30,
			},
			{
				"template_id": "b3_combat_chain_walkway",
				"width_tiles": 32,
				"has_pit": false,
				"platforms": [
					{"col_start": 6, "col_end": 11, "row": 13},
					{"col_start": 13, "col_end": 18, "row": 10},
					{"col_start": 20, "col_end": 25, "row": 13},
				],
				"ember_grates": [
					{"col": 15, "width": 4, "row": 16},
				],
				"enemies": [
					{"enemy_id": "obsidian_goliath", "col": 10, "row": 16},
					{"enemy_id": "wick_leech_imp", "col": 16, "row": 6},
					{"enemy_id": "blood_sigil_acolyte", "col": 23, "row": 13},
				],
				"brazier_col": -1,
			},
			{
				"template_id": "b3_combat_cinder_forge",
				"width_tiles": 34,
				"has_pit": true,
				"pit_start": 11,
				"pit_end": 21,
				"platforms": [
					{"col_start": 6, "col_end": 10, "row": 13},
					{"col_start": 13, "col_end": 19, "row": 12},
					{"col_start": 22, "col_end": 26, "row": 13},
				],
				"ember_grates": [
					{"col": 15, "width": 3, "row": 17},
				],
				"enemies": [
					{"enemy_id": "cinder_knight", "col": 15, "row": 17},
					{"enemy_id": "obsidian_goliath", "col": 25, "row": 16},
					{"enemy_id": "wick_leech_imp", "col": 20, "row": 6},
				],
				"brazier_col": 30,
			},
		]

	if biome_id == 2:
		return [
			{
				"template_id": "b2_combat_ossuary",
				"width_tiles": 32,
				"has_pit": false,
				"platforms": [
					{"col_start": 6, "col_end": 10, "row": 13},
					{"col_start": 14, "col_end": 19, "row": 10},
					{"col_start": 23, "col_end": 27, "row": 13},
				],
				"enemies": [
					{"enemy_id": "crypt_spearman", "col": 11, "row": 16},
					{"enemy_id": "lantern_wraith", "col": 17, "row": 6},
					{"enemy_id": "crypt_spearman", "col": 24, "row": 16},
				],
				"brazier_col": 29,
			},
			{
				"template_id": "b2_combat_ash_pit",
				"width_tiles": 34,
				"has_pit": true,
				"pit_start": 10,
				"pit_end": 22,
				"platforms": [
					{"col_start": 11, "col_end": 15, "row": 13},
					{"col_start": 18, "col_end": 22, "row": 13},
					{"col_start": 14, "col_end": 19, "row": 9},
				],
				"enemies": [
					{"enemy_id": "cursed_bell_bearer", "col": 16, "row": 17},
					{"enemy_id": "lantern_wraith", "col": 14, "row": 6},
					{"enemy_id": "crypt_spearman", "col": 26, "row": 16},
				],
				"brazier_col": -1,
			},
			{
				"template_id": "b2_combat_belfry",
				"width_tiles": 32,
				"has_pit": false,
				"platforms": [
					{"col_start": 5, "col_end": 9, "row": 13},
					{"col_start": 11, "col_end": 16, "row": 10},
					{"col_start": 20, "col_end": 25, "row": 12},
				],
				"enemies": [
					{"enemy_id": "cursed_bell_bearer", "col": 14, "row": 16},
					{"enemy_id": "crypt_spearman", "col": 22, "row": 12},
					{"enemy_id": "lantern_wraith", "col": 24, "row": 6},
				],
				"brazier_col": 28,
			},
			{
				"template_id": "b2_combat_catwalk",
				"width_tiles": 30,
				"has_pit": false,
				"platforms": [
					{"col_start": 6, "col_end": 11, "row": 13},
					{"col_start": 13, "col_end": 18, "row": 10},
					{"col_start": 20, "col_end": 25, "row": 13},
				],
				"enemies": [
					{"enemy_id": "crypt_spearman", "col": 9, "row": 16},
					{"enemy_id": "lantern_wraith", "col": 15, "row": 6},
					{"enemy_id": "cursed_bell_bearer", "col": 23, "row": 16},
				],
				"brazier_col": -1,
			},
			{
				"template_id": "b2_combat_crypt_hall",
				"width_tiles": 34,
				"has_pit": true,
				"pit_start": 12,
				"pit_end": 20,
				"platforms": [
					{"col_start": 6, "col_end": 10, "row": 13},
					{"col_start": 13, "col_end": 19, "row": 12},
					{"col_start": 22, "col_end": 26, "row": 13},
				],
				"enemies": [
					{"enemy_id": "crypt_spearman", "col": 15, "row": 17},
					{"enemy_id": "cursed_bell_bearer", "col": 25, "row": 16},
					{"enemy_id": "lantern_wraith", "col": 20, "row": 6},
				],
				"brazier_col": 30,
			},
		]

	return [
		{
			"template_id": "b1_combat_chains",
			"width_tiles": 32,
			"has_pit": false,
			"platforms": [
				{"col_start": 6, "col_end": 10, "row": 13},
				{"col_start": 14, "col_end": 19, "row": 10},
				{"col_start": 22, "col_end": 27, "row": 12},
			],
			"enemies": [
				{"enemy_id": "shackled_husk", "col": 10, "row": 16},
				{"enemy_id": "nightblood_bat", "col": 16, "row": 6},
				{"enemy_id": "ashen_cultist", "col": 24, "row": 12},
			],
			"brazier_col": 28,
		},
		{
			"template_id": "b1_combat_sunken_pit",
			"width_tiles": 34,
			"has_pit": true,
			"pit_start": 9,
			"pit_end": 23,
			"platforms": [
				{"col_start": 10, "col_end": 14, "row": 13},
				{"col_start": 18, "col_end": 22, "row": 13},
				{"col_start": 13, "col_end": 19, "row": 9},
			],
			"enemies": [
				{"enemy_id": "shackled_husk", "col": 13, "row": 17},
				{"enemy_id": "shackled_husk", "col": 20, "row": 17},
				{"enemy_id": "nightblood_bat", "col": 16, "row": 5},
				{"enemy_id": "ashen_cultist", "col": 16, "row": 9},
			],
			"brazier_col": 29,
		},
		{
			"template_id": "b1_combat_gallows",
			"width_tiles": 30,
			"has_pit": false,
			"platforms": [
				{"col_start": 5, "col_end": 9, "row": 13},
				{"col_start": 12, "col_end": 17, "row": 11},
				{"col_start": 20, "col_end": 24, "row": 13},
			],
			"enemies": [
				{"enemy_id": "shackled_husk", "col": 11, "row": 16},
				{"enemy_id": "nightblood_bat", "col": 14, "row": 6},
				{"enemy_id": "shackled_husk", "col": 22, "row": 16},
			],
			"brazier_col": 26,
		},
		{
			"template_id": "b1_combat_warden_bridge",
			"width_tiles": 32,
			"has_pit": false,
			"platforms": [
				{"col_start": 7, "col_end": 12, "row": 13},
				{"col_start": 16, "col_end": 21, "row": 10},
				{"col_start": 23, "col_end": 27, "row": 13},
			],
			"enemies": [
				{"enemy_id": "shackled_husk", "col": 12, "row": 16},
				{"enemy_id": "ashen_cultist", "col": 18, "row": 10},
				{"enemy_id": "nightblood_bat", "col": 23, "row": 6},
			],
			"brazier_col": 28,
		},
		{
			"template_id": "b1_combat_cistern",
			"width_tiles": 34,
			"has_pit": true,
			"pit_start": 11,
			"pit_end": 21,
			"platforms": [
				{"col_start": 6, "col_end": 10, "row": 13},
				{"col_start": 13, "col_end": 19, "row": 12},
				{"col_start": 22, "col_end": 26, "row": 13},
			],
			"enemies": [
				{"enemy_id": "shackled_husk", "col": 15, "row": 17},
				{"enemy_id": "ashen_cultist", "col": 24, "row": 13},
				{"enemy_id": "nightblood_bat", "col": 18, "row": 5},
			],
			"brazier_col": 30,
		},
	]


static func generate_biome_layout(biome_id: int, seed: int, prev_signature: String = "") -> Dictionary:
	var safe_biome := clampi(biome_id, 1, 3)
	var attempt := 0
	var layout: Dictionary = {}

	while attempt < 16:
		var effective_seed := seed + attempt * 7919
		layout = _build_layout_for_seed(safe_biome, effective_seed)
		var sig := str(layout.get("layout_signature", ""))
		if prev_signature.is_empty() or sig != prev_signature:
			break
		attempt += 1

	return layout


static func _build_layout_for_seed(biome_id: int, seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed

	var pool := get_combat_template_pool(biome_id)
	# Deterministic Fisher-Yates shuffle using local RNG
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	var combat_count := 3
	var chosen_combats: Array[Dictionary] = []
	for i in range(combat_count):
		chosen_combats.append((pool[i] as Dictionary).duplicate(true))

	var secret_host_idx := rng.randi_range(0, combat_count - 1)
	var rune_variant := rng.randi_range(0, 1)
	var shop_before_last_combat := rng.randi_range(0, 1) == 0
	var enemy_swap_roll := rng.randi_range(0, 2)

	var rooms: Array[Dictionary] = []
	var floor_spans: Array[Dictionary] = []
	var ceiling_bridges: Array[Dictionary] = []
	var platforms: Array[Dictionary] = []
	var braziers: Array[Dictionary] = []
	var enemies: Array[Dictionary] = []
	var doors: Array[Dictionary] = []
	var rune_switches: Array[Dictionary] = []
	var secret_walls: Array[Dictionary] = []
	var chests: Array[Dictionary] = []
	var ember_grates: Array[Dictionary] = []
	var lore_tablets: Array[Dictionary] = []
	var windows: Array[Vector2i] = []

	var player_spawn := Vector2.ZERO
	var shop_npc_pos := Vector2.ZERO
	var mutation_altar_pos := Vector2.ZERO
	var has_mutation_altar := false
	var boss_spawn: Dictionary = {}
	var exit_gate_pos := Vector2.ZERO
	var arena_bounds := {"x_min": 0.0, "x_max": 0.0}
	var boss_arena_braziers: Array[String] = []

	var cursor_col: int = 1 # col 0 is left outer wall
	var sig_parts: Array[String] = ["b%d" % biome_id]

	# Sequence plan:
	# START -> COMBAT_0 -> (SECRET if host==0) -> RUNE_LOCK -> COMBAT_1 -> (SECRET if host==1)
	# -> [SHOP or COMBAT_2] -> [COMBAT_2 or SHOP] -> (SECRET if host==2) -> BOSS/ELITE -> EXIT
	var sequence: Array[Dictionary] = []
	sequence.append({"kind": "START"})
	sequence.append({"kind": "COMBAT", "idx": 0})
	if secret_host_idx == 0:
		sequence.append({"kind": "SECRET"})
	sequence.append({"kind": "RUNE_LOCK"})
	sequence.append({"kind": "COMBAT", "idx": 1})
	if secret_host_idx == 1:
		sequence.append({"kind": "SECRET"})
	if shop_before_last_combat:
		sequence.append({"kind": "SHOP"})
		sequence.append({"kind": "COMBAT", "idx": 2})
		if secret_host_idx == 2:
			sequence.append({"kind": "SECRET"})
	else:
		sequence.append({"kind": "COMBAT", "idx": 2})
		if secret_host_idx == 2:
			sequence.append({"kind": "SECRET"})
		sequence.append({"kind": "SHOP"})
	if biome_id == 3:
		sequence.append({"kind": "ELITE"})
		sequence.append({"kind": "BOSS"})
	elif biome_id == 2:
		sequence.append({"kind": "ELITE"})
	else:
		sequence.append({"kind": "BOSS"})
	sequence.append({"kind": "EXIT"})

	var brazier_counter := 0
	var door_counter := 0
	var room_counter := 0
	var grate_counter := 0
	var prev_main_had_brazier := true

	for seq_idx in range(sequence.size()):
		var step: Dictionary = sequence[seq_idx]
		var kind: String = str(step["kind"])
		room_counter += 1
		var next_main_kind := ""
		for look_i in range(seq_idx + 1, sequence.size()):
			var lk := str(sequence[look_i]["kind"])
			if lk != "SECRET":
				next_main_kind = lk
				break

		match kind:
			"START":
				var tpl_id := "b%d_start" % biome_id
				var w := 22
				var start_col := cursor_col
				var room_id := "room_start"
				rooms.append({
					"room_id": room_id,
					"room_type": RoomType.START,
					"room_type_name": "START",
					"template_id": tpl_id,
					"tile_rect": Rect2i(start_col, 0, w, ROOM_HEIGHT_TILES),
					"world_offset_px": Vector2(start_col * TILE_SIZE, 0.0),
					"locked_on_enter": false,
					"lock_mode": "",
					"rune_lock_id": "",
				})
				floor_spans.append({"col_start": start_col, "col_end": start_col + w - 1, "row": FLOOR_ROW})
				platforms.append({"col_start": start_col + 12, "col_end": start_col + 15, "row": 13})
				windows.append(Vector2i(start_col + 6, 7))
				player_spawn = Vector2((start_col + 4) * TILE_SIZE, FLOOR_ROW * TILE_SIZE)
				brazier_counter += 1
				braziers.append({
					"brazier_id": "brazier_%d" % brazier_counter,
					"pos": Vector2((start_col + 9) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
					"starts_lit": true,
					"is_boss_arena": false,
				})
				if biome_id == 2 or biome_id == 3:
					has_mutation_altar = true
					mutation_altar_pos = Vector2((start_col + 16) * TILE_SIZE, FLOOR_ROW * TILE_SIZE)
				if biome_id == 3:
					lore_tablets.append({
						"lore_id": "lore_b3_sanctum",
						"pos": Vector2((start_col + 13) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
					})
				prev_main_had_brazier = true
				sig_parts.append(tpl_id)
				cursor_col += w

			"COMBAT":
				var c_idx: int = int(step["idx"])
				var tpl: Dictionary = chosen_combats[c_idx]
				var tpl_id: String = str(tpl["template_id"])
				var w: int = int(tpl["width_tiles"])
				var start_col := cursor_col
				var room_id := "room_combat_%d" % c_idx
				var hosts_secret := (c_idx == secret_host_idx)

				rooms.append({
					"room_id": room_id,
					"room_type": RoomType.COMBAT,
					"room_type_name": "COMBAT",
					"template_id": tpl_id,
					"tile_rect": Rect2i(start_col, 0, w, ROOM_HEIGHT_TILES),
					"world_offset_px": Vector2(start_col * TILE_SIZE, 0.0),
					"locked_on_enter": true,
					"lock_mode": "COMBAT_LOCK",
					"rune_lock_id": "",
					"trigger_x": float((start_col + 3) * TILE_SIZE),
				})

				if bool(tpl.get("has_pit", false)):
					var ps := start_col + int(tpl["pit_start"])
					var pe := start_col + int(tpl["pit_end"])
					floor_spans.append({"col_start": start_col, "col_end": ps - 1, "row": FLOOR_ROW})
					floor_spans.append({"col_start": ps, "col_end": pe, "row": FLOOR_ROW + 1})
					floor_spans.append({"col_start": pe + 1, "col_end": start_col + w - 1, "row": FLOOR_ROW})
				else:
					floor_spans.append({"col_start": start_col, "col_end": start_col + w - 1, "row": FLOOR_ROW})

				for plat in tpl.get("platforms", []):
					platforms.append({
						"col_start": start_col + int(plat["col_start"]),
						"col_end": start_col + int(plat["col_end"]),
						"row": int(plat["row"]),
					})

				# Ensure easy climb up to row 10 bridge if this combat room hosts the SECRET pocket
				if hosts_secret:
					platforms.append({"col_start": start_col + w - 10, "col_end": start_col + w - 6, "row": 13})
					platforms.append({"col_start": start_col + w - 6, "col_end": start_col + w - 2, "row": 10})

				windows.append(Vector2i(start_col + 8, 7))
				if w >= 32:
					windows.append(Vector2i(start_col + 22, 7))

				# Brazier rule (GAME-DESIGN.md §18.2):
				# - Biome 1: 3/3 COMBAT rooms MUST have a Brazier (even if hosts_secret).
				# - Biome 2 & 3: Never 2 consecutive main-path rooms without a Brazier, and always a Brazier before ELITE/BOSS.
				var b_col := int(tpl.get("brazier_col", -1))
				var must_place_brazier := false
				if biome_id == 1:
					must_place_brazier = true
				else:
					if not prev_main_had_brazier:
						must_place_brazier = true
					elif next_main_kind == "ELITE" or next_main_kind == "BOSS" or next_main_kind == "RUNE_LOCK":
						must_place_brazier = true
					elif b_col > 0 and not hosts_secret:
						must_place_brazier = true

				if must_place_brazier:
					var resolved_b_col := b_col if b_col > 0 else (w - 4)
					brazier_counter += 1
					braziers.append({
						"brazier_id": "brazier_%d" % brazier_counter,
						"pos": Vector2((start_col + resolved_b_col) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
						"starts_lit": false,
						"is_boss_arena": false,
					})
					prev_main_had_brazier = true
				else:
					prev_main_had_brazier = false

				for eg in tpl.get("ember_grates", []):
					grate_counter += 1
					var eg_col := int(eg.get("col", 12))
					var eg_w := int(eg.get("width", 3))
					var eg_row := int(eg.get("row", FLOOR_ROW))
					ember_grates.append({
						"grate_id": "ember_grate_%d" % grate_counter,
						"width_tiles": eg_w,
						"phase_offset": float((grate_counter - 1) % 3) * 0.9,
						"pos": Vector2((float(start_col + eg_col) + float(eg_w) * 0.5) * float(TILE_SIZE), float(eg_row * TILE_SIZE)),
					})

				var e_list: Array = tpl.get("enemies", [])
				for e_i in range(e_list.size()):
					var ed: Dictionary = e_list[e_i]
					var offset_shift := ((e_i + enemy_swap_roll) % 3) - 1
					var ecol := clampi(start_col + int(ed["col"]) + offset_shift, start_col + 4, start_col + w - 4)
					var erow := int(ed["row"])
					enemies.append({
						"enemy_id": str(ed["enemy_id"]),
						"room_id": room_id,
						"pos": Vector2(ecol * TILE_SIZE, erow * TILE_SIZE),
					})

				# COMBAT_LOCK entry & exit gates for this combat room
				door_counter += 1
				doors.append({
					"door_id": "combat_door_l_%d" % door_counter,
					"lock_mode": "COMBAT_LOCK",
					"lock_id": room_id,
					"pos": Vector2((start_col + 1) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
					"starts_locked": false,
					"required_switches": 0,
				})
				door_counter += 1
				doors.append({
					"door_id": "combat_door_r_%d" % door_counter,
					"lock_mode": "COMBAT_LOCK",
					"lock_id": room_id,
					"pos": Vector2((start_col + w - 1) * TILE_SIZE, (10 if hosts_secret else FLOOR_ROW) * TILE_SIZE),
					"starts_locked": false,
					"required_switches": 0,
					"ceiling_row": 2,
					"floor_row": 10 if hosts_secret else FLOOR_ROW,
				})

				sig_parts.append("%s(w%d)" % [tpl_id, enemy_swap_roll])
				cursor_col += w

			"SECRET":
				# Secret chamber tucked behind a breakable SecretWall on row 16,
				# while the main upper corridor bridges across row 10 above it!
				var tpl_id := "b%d_secret_vault" % biome_id
				var w := 16
				var start_col := cursor_col
				var room_id := "room_secret"
				rooms.append({
					"room_id": room_id,
					"room_type": RoomType.SECRET,
					"room_type_name": "SECRET",
					"template_id": tpl_id,
					"tile_rect": Rect2i(start_col, 0, w, ROOM_HEIGHT_TILES),
					"world_offset_px": Vector2(start_col * TILE_SIZE, 0.0),
					"locked_on_enter": false,
					"lock_mode": "",
					"rune_lock_id": "",
				})
				# Upper bridge (main path continues safely over row 10)
				ceiling_bridges.append({"col_start": start_col, "col_end": start_col + w - 1, "row": 10})
				# Secret chamber floor on row 16
				floor_spans.append({"col_start": start_col, "col_end": start_col + w - 1, "row": FLOOR_ROW})
				# Right wall closing the secret dead-end (rows 11..15 at col start_col + w - 1)
				ceiling_bridges.append({"col_start": start_col + w - 1, "col_end": start_col + w - 1, "row": 11, "height_rows": 5})

				secret_walls.append({
					"wall_id": "secret_wall_1",
					"pos": Vector2(start_col * TILE_SIZE + 8.0, FLOOR_ROW * TILE_SIZE),
					"height_px": 80.0,
				})
				chests.append({
					"chest_id": "secret_chest_1",
					"pos": Vector2((start_col + 8) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
					"cells_min": 25 if biome_id == 3 else 18,
					"cells_max": 35 if biome_id == 3 else 25,
					"heal_hp": 25 if biome_id == 3 else 20,
					"refill_torch": true,
					"drops_blueprint_if_missing": (biome_id >= 2),
				})
				if biome_id == 3:
					lore_tablets.append({
						"lore_id": "lore_b3_azrael",
						"pos": Vector2((start_col + 4) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
					})
				brazier_counter += 1
				braziers.append({
					"brazier_id": "brazier_%d" % brazier_counter,
					"pos": Vector2((start_col + 12) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
					"starts_lit": false,
					"is_boss_arena": false,
				})
				sig_parts.append("%s@%d" % [tpl_id, secret_host_idx])
				cursor_col += w

			"RUNE_LOCK":
				var tpl_id := "b%d_rune_lock_%d" % [biome_id, rune_variant]
				var w := 28
				var start_col := cursor_col
				var room_id := "room_rune_lock"
				var rune_id := "rune_gate_1"
				rooms.append({
					"room_id": room_id,
					"room_type": RoomType.RUNE_LOCK,
					"room_type_name": "RUNE_LOCK",
					"template_id": tpl_id,
					"tile_rect": Rect2i(start_col, 0, w, ROOM_HEIGHT_TILES),
					"world_offset_px": Vector2(start_col * TILE_SIZE, 0.0),
					"locked_on_enter": false,
					"lock_mode": "RUNE_LOCK",
					"rune_lock_id": rune_id,
				})
				floor_spans.append({"col_start": start_col, "col_end": start_col + w - 1, "row": FLOOR_ROW})
				if rune_variant == 0:
					platforms.append({"col_start": start_col + 4, "col_end": start_col + 8, "row": 13})
					platforms.append({"col_start": start_col + 10, "col_end": start_col + 14, "row": 10})
					rune_switches.append({
						"switch_id": "rune_sw_1",
						"target_lock_id": rune_id,
						"pos": Vector2((start_col + 12) * TILE_SIZE, 10 * TILE_SIZE),
					})
				else:
					platforms.append({"col_start": start_col + 6, "col_end": start_col + 10, "row": 13})
					platforms.append({"col_start": start_col + 12, "col_end": start_col + 16, "row": 13})
					rune_switches.append({
						"switch_id": "rune_sw_1",
						"target_lock_id": rune_id,
						"pos": Vector2((start_col + 8) * TILE_SIZE, 13 * TILE_SIZE),
					})

				door_counter += 1
				doors.append({
					"door_id": "rune_door_%d" % door_counter,
					"lock_mode": "RUNE_LOCK",
					"lock_id": rune_id,
					"pos": Vector2((start_col + 19) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
					"starts_locked": true,
					"required_switches": 1,
				})
				# Reward chest right behind the Rune Door
				chests.append({
					"chest_id": "rune_chest_1",
					"pos": Vector2((start_col + 23) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
					"cells_min": 8,
					"cells_max": 12,
					"heal_hp": 10,
					"refill_torch": false,
					"drops_blueprint_if_missing": false,
				})
				windows.append(Vector2i(start_col + 11, 7))
				if biome_id == 3:
					lore_tablets.append({
						"lore_id": "lore_b3_grates",
						"pos": Vector2((start_col + 25) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
					})
				prev_main_had_brazier = false
				sig_parts.append(tpl_id)
				cursor_col += w

			"SHOP":
				var tpl_id := "b%d_shop_hearth" % biome_id
				var w := 24
				var start_col := cursor_col
				var room_id := "room_shop"
				rooms.append({
					"room_id": room_id,
					"room_type": RoomType.SHOP,
					"room_type_name": "SHOP",
					"template_id": tpl_id,
					"tile_rect": Rect2i(start_col, 0, w, ROOM_HEIGHT_TILES),
					"world_offset_px": Vector2(start_col * TILE_SIZE, 0.0),
					"locked_on_enter": false,
					"lock_mode": "",
					"rune_lock_id": "",
				})
				floor_spans.append({"col_start": start_col, "col_end": start_col + w - 1, "row": FLOOR_ROW})
				platforms.append({"col_start": start_col + 8, "col_end": start_col + 15, "row": 12})
				windows.append(Vector2i(start_col + 10, 7))
				brazier_counter += 1
				braziers.append({
					"brazier_id": "brazier_%d" % brazier_counter,
					"pos": Vector2((start_col + 6) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
					"starts_lit": true,
					"is_boss_arena": false,
				})
				shop_npc_pos = Vector2((start_col + 13) * TILE_SIZE, FLOOR_ROW * TILE_SIZE)
				if not has_mutation_altar:
					has_mutation_altar = true
					mutation_altar_pos = Vector2((start_col + 18) * TILE_SIZE, FLOOR_ROW * TILE_SIZE)
				prev_main_had_brazier = true
				sig_parts.append(tpl_id)
				cursor_col += w

			"BOSS", "ELITE":
				var is_boss := (kind == "BOSS")
				var tpl_id := ""
				var w := 34
				if is_boss:
					if biome_id == 3:
						tpl_id = "b3_boss_azrael"
						w = 40
					else:
						tpl_id = "b1_boss_malakor"
						w = 36
				else:
					tpl_id = "b3_elite_obsidian_gatekeeper" if biome_id == 3 else "b2_elite_ashen_judge"
					w = 34
				var start_col := cursor_col
				var room_id := "room_boss" if is_boss else "room_elite"
				var rt := RoomType.BOSS if is_boss else RoomType.ELITE
				rooms.append({
					"room_id": room_id,
					"room_type": rt,
					"room_type_name": kind,
					"template_id": tpl_id,
					"tile_rect": Rect2i(start_col, 0, w, ROOM_HEIGHT_TILES),
					"world_offset_px": Vector2(start_col * TILE_SIZE, 0.0),
					"locked_on_enter": true,
					"lock_mode": "COMBAT_LOCK",
					"rune_lock_id": "",
					"trigger_x": float((start_col + 3) * TILE_SIZE),
				})
				floor_spans.append({"col_start": start_col, "col_end": start_col + w - 1, "row": FLOOR_ROW})
				# 2 one-way platforms at y=192 (row 12) + center high platform y=144 (row 9) for Azrael
				platforms.append({"col_start": start_col + 5, "col_end": start_col + 9, "row": 12})
				platforms.append({"col_start": start_col + w - 10, "col_end": start_col + w - 6, "row": 12})
				if is_boss and biome_id == 3:
					platforms.append({"col_start": start_col + 17, "col_end": start_col + 22, "row": 9})
				windows.append(Vector2i(start_col + 16, 7))

				var room_bounds := {
					"x_min": float((start_col + 2) * TILE_SIZE),
					"x_max": float((start_col + w - 2) * TILE_SIZE),
				}
				if is_boss or biome_id == 2:
					arena_bounds = room_bounds

				# 2 edge Braziers inside Boss arena (extinguished on phase transition)
				if is_boss:
					for edge_offset in [3, w - 4]:
						brazier_counter += 1
						var b_id := "brazier_%d" % brazier_counter
						boss_arena_braziers.append(b_id)
						braziers.append({
							"brazier_id": b_id,
							"pos": Vector2((start_col + edge_offset) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
							"starts_lit": (biome_id == 3),
							"is_boss_arena": true,
						})
					prev_main_had_brazier = true
				else:
					prev_main_had_brazier = false

				if is_boss:
					boss_spawn = {
						"enemy_id": "azrael" if biome_id == 3 else "malakor",
						"room_id": room_id,
						"pos": Vector2((start_col + w - 9) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
						"arena_x_min": room_bounds["x_min"],
						"arena_x_max": room_bounds["x_max"],
					}
				elif biome_id == 2:
					boss_spawn = {
						"enemy_id": "ashen_inquisitor",
						"room_id": room_id,
						"pos": Vector2((start_col + w - 9) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
						"arena_x_min": room_bounds["x_min"],
						"arena_x_max": room_bounds["x_max"],
					}
				else:
					enemies.append({
						"enemy_id": "obsidian_gatekeeper",
						"room_id": room_id,
						"pos": Vector2((start_col + w - 9) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
						"arena_x_min": room_bounds["x_min"],
						"arena_x_max": room_bounds["x_max"],
					})

				door_counter += 1
				doors.append({
					"door_id": "boss_door_l_%d" % door_counter,
					"lock_mode": "COMBAT_LOCK",
					"lock_id": room_id,
					"pos": Vector2((start_col + 1) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
					"starts_locked": false,
					"required_switches": 0,
				})
				door_counter += 1
				doors.append({
					"door_id": "boss_door_r_%d" % door_counter,
					"lock_mode": "COMBAT_LOCK",
					"lock_id": room_id,
					"pos": Vector2((start_col + w - 1) * TILE_SIZE, FLOOR_ROW * TILE_SIZE),
					"starts_locked": true,
					"required_switches": 0,
				})
				sig_parts.append(tpl_id)
				cursor_col += w

			"EXIT":
				var tpl_id := "b%d_exit" % biome_id
				var w := 18
				var start_col := cursor_col
				var room_id := "room_exit"
				rooms.append({
					"room_id": room_id,
					"room_type": RoomType.EXIT,
					"room_type_name": "EXIT",
					"template_id": tpl_id,
					"tile_rect": Rect2i(start_col, 0, w, ROOM_HEIGHT_TILES),
					"world_offset_px": Vector2(start_col * TILE_SIZE, 0.0),
					"locked_on_enter": false,
					"lock_mode": "",
					"rune_lock_id": "",
				})
				floor_spans.append({"col_start": start_col, "col_end": start_col + w - 1, "row": FLOOR_ROW})
				exit_gate_pos = Vector2((start_col + 9) * TILE_SIZE, FLOOR_ROW * TILE_SIZE)
				sig_parts.append(tpl_id)
				cursor_col += w

	var total_width_tiles := cursor_col + 1 # +1 right boundary wall
	var layout_signature := "|".join(sig_parts)

	return {
		"seed": seed,
		"biome_id": biome_id,
		"layout_signature": layout_signature,
		"signature": layout_signature,
		"total_width_tiles": total_width_tiles,
		"total_height_tiles": ROOM_HEIGHT_TILES,
		"rooms": rooms,
		"floor_spans": floor_spans,
		"ceiling_bridges": ceiling_bridges,
		"platforms": platforms,
		"windows": windows,
		"arena_bounds": arena_bounds,
		"spawns": {
			"player_spawn": player_spawn,
			"braziers": braziers,
			"boss_arena_braziers": boss_arena_braziers,
			"enemies": enemies,
			"boss": boss_spawn,
			"doors": doors,
			"rune_switches": rune_switches,
			"secret_walls": secret_walls,
			"chests": chests,
			"ember_grates": ember_grates,
			"lore_tablets": lore_tablets,
			"shop_npc": shop_npc_pos,
			"has_mutation_altar": has_mutation_altar,
			"mutation_altar": mutation_altar_pos,
			"exit_gate": exit_gate_pos,
		},
	}
