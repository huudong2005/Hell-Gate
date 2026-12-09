@tool
extends Node2D

## Controller & TileMapLayer builder for Biome 1 "Ngục Tối" (160x20 tiles = 2560x320 px).
## Builds prison_tileset.png & prison_props.png layers deterministically, manages
## Zone 4 Arena gates (x >= 1904 until Elite defeated), binds Player torch lighting
## to CanvasModulate + RunManager, and spawns gameplay scenes from Marker2Ds when present.

const _MapGenerator := preload("res://scripts/map/map_generator.gd")
const _BiomeLevelBuilder := preload("res://scripts/map/biome_level_builder.gd")
const _DebugBiomeBridge := preload("res://scripts/debug/debug_biome_bridge.gd")
const _AtmosphereFxBuilder := preload("res://scripts/art/atmosphere_fx_builder.gd")

const PRISON_TILESET_PATH := "res://art/prison_tileset.png"
const PRISON_PROPS_PATH := "res://art/prison_props.png"
const LIGHT_RADIAL_PATH := "res://art/light_radial.png"
const TORCH_FLICKER_SCRIPT_PATH := "res://scripts/torch_flicker.gd"
const BRAZIER_SCENE_PATH := "res://scenes/props/Brazier.tscn"
const EXIT_GATE_SCENE_PATH := "res://scenes/props/ExitGate.tscn"
const BRAZIER_STATES_TEX := "res://art/brazier_states.png"
const PORTAL_SHEET_TEX := "res://art/hell_gate_portal_sheet.png"

const LEVEL_COLS := 160
const LEVEL_ROWS := 20
const ARENA_TRIGGER_X := 1904.0

const ENEMY_SCENE_PATHS := {
	"shackled_husk": "res://scenes/enemies/ShackledHusk.tscn",
	"nightblood_bat": "res://scenes/enemies/NightbloodBat.tscn",
	"ashen_cultist": "res://scenes/enemies/AshenCultist.tscn",
	"faceless_warden": "res://scenes/enemies/FacelessWarden.tscn",
}

@onready var bg_layer: TileMapLayer = $PrisonBgLayer
@onready var props_layer: TileMapLayer = $PrisonPropsLayer
@onready var terrain_layer: TileMapLayer = $PrisonTerrainLayer
@onready var canvas_modulate: CanvasModulate = $Lighting/CanvasModulate
@onready var arena_gate_left: StaticBody2D = $ArenaGates/ArenaGateLeft
@onready var arena_gate_right: StaticBody2D = $ArenaGates/ArenaGateRight
@onready var player: CharacterBody2D = get_node_or_null("Player") as CharacterBody2D
@onready var hud: CanvasLayer = get_node_or_null("HUD")

var _player_torch_light: PointLight2D = null
var _arena_locked: bool = false
var _elite_node: Node = null
var _fallback_portal_sprite: Sprite2D = null
var _run_manager: Node = null
var _generated_layout: Dictionary = {}


func _ready() -> void:
	var rm := _get_run_manager()
	var use_procedural := (not Engine.is_editor_hint()) and rm != null and int(rm.get("run_state")) == 1
	if use_procedural:
		_build_procedural_level(rm)
		_configure_player_camera_and_torch(false)
		_connect_run_manager()
		_connect_debug_manager()
		_set_arena_gates_state(false, false)
		var ag := get_node_or_null("ArenaGates") as Node2D
		if ag != null:
			ag.visible = false
		_play_biome_music()
		return

	_build_level()
	if Engine.is_editor_hint():
		return

	_AtmosphereFxBuilder.build_biome_atmosphere(self, _build_static_atmosphere_layout(), 1)

	_ensure_run_started_if_direct()
	_configure_player_camera_and_torch()
	_connect_run_manager()
	_connect_debug_manager()
	_spawn_gameplay_entities()
	_set_arena_gates_state(false, true)
	_play_biome_music()


func _play_biome_music() -> void:
	if Engine.is_editor_hint() or not is_inside_tree():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_biome_music"):
		am.call("play_biome_music", 1)


func _build_procedural_level(rm: Node) -> void:
	var seed_val := int(rm.get("run_seed"))
	if seed_val == 0:
		seed_val = int(Time.get_unix_time_from_system())
	var prev_sig := ""
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_last_layout_signature"):
		prev_sig = str(sm.call("get_last_layout_signature"))
	_generated_layout = _MapGenerator.generate_biome_layout(1, seed_val, prev_sig)
	if rm.has_method("set_layout_signature"):
		rm.call("set_layout_signature", str(_generated_layout.get("layout_signature", "")))

	var windows_parent := get_node_or_null("BarredWindows") as Node2D
	var lighting_parent := get_node_or_null("Lighting") as Node2D
	_BiomeLevelBuilder.build_from_layout(self, _generated_layout, bg_layer, props_layer, terrain_layer, player, hud, windows_parent, lighting_parent)
	# Procedural mode manages its own room doors & boss arena bounds; disable static GD1 Zone 4 trigger
	set_meta("procedural_active", true)


func _build_static_atmosphere_layout() -> Dictionary:
	return {
		"seed": 1001,
		"biome_id": 1,
		"rooms": [
			{"room_type_name": "START", "tile_rect": Rect2i(1, 0, 26, 20)},
			{"room_type_name": "COMBAT", "tile_rect": Rect2i(28, 0, 48, 20)},
			{"room_type_name": "COMBAT", "tile_rect": Rect2i(78, 0, 36, 20)},
			{"room_type_name": "ELITE", "tile_rect": Rect2i(117, 0, 30, 20)},
			{"room_type_name": "EXIT", "tile_rect": Rect2i(148, 0, 11, 20)},
		],
		"floor_spans": [
			{"col_start": 1, "col_end": 79, "row": 16},
			{"col_start": 80, "col_end": 107, "row": 17},
			{"col_start": 108, "col_end": 158, "row": 16},
		],
		"windows": [
			Vector2i(10, 7),
			Vector2i(39, 7),
			Vector2i(59, 7),
			Vector2i(84, 7),
			Vector2i(102, 7),
			Vector2i(132, 7),
		],
		"spawns": {
			"player_spawn": Vector2(80.0, 256.0),
			"exit_gate": Vector2(2480.0, 256.0),
			"braziers": [
				{"pos": Vector2(240.0, 256.0)},
				{"pos": Vector2(1120.0, 256.0)},
				{"pos": Vector2(1824.0, 256.0)},
			],
		},
	}


func get_generated_layout() -> Dictionary:
	return _generated_layout


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		return
	_disconnect_run_manager()
	_disconnect_debug_manager()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if not has_meta("procedural_active") and player != null and not _arena_locked and not _is_elite_defeated():
		if player.global_position.x >= ARENA_TRIGGER_X:
			_engage_arena()

	if _player_torch_light != null and player != null:
		# Keep runtime torch centered on chest height if attached dynamically
		if _player_torch_light.name == "RuntimeTorchLight":
			_player_torch_light.set("torch_percent", _get_torch_percent())


func _build_level() -> void:
	if bg_layer == null or terrain_layer == null or props_layer == null:
		return

	var terrain_ts := _create_prison_tileset()
	if terrain_ts != null:
		bg_layer.tile_set = terrain_ts
		terrain_layer.tile_set = terrain_ts
		bg_layer.clear()
		terrain_layer.clear()
		_populate_terrain()
		_populate_background()

	var props_ts := _create_props_tileset()
	if props_ts != null:
		props_layer.tile_set = props_ts
		props_layer.clear()
		_populate_props()


static func _create_prison_tileset() -> TileSet:
	var tex := load(PRISON_TILESET_PATH) as Texture2D
	if tex == null:
		push_warning("Prison tileset texture not found: %s" % PRISON_TILESET_PATH)
		return null

	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 1)

	var source := TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)

	var full_box := PackedVector2Array([
		Vector2(-8, -8),
		Vector2(8, -8),
		Vector2(8, 8),
		Vector2(-8, 8),
	])
	var one_way_box := PackedVector2Array([
		Vector2(-8, -8),
		Vector2(8, -8),
		Vector2(8, -2),
		Vector2(-8, -2),
	])

	for row in range(4):
		for col in range(8):
			var coords := Vector2i(col, row)
			source.create_tile(coords)
			var data := source.get_tile_data(coords, 0)
			if data == null:
				continue
			if (row == 0 and col <= 4) or row == 1:
				data.add_collision_polygon(0)
				data.set_collision_polygon_points(0, 0, full_box)
			elif row == 0 and col >= 5:
				data.add_collision_polygon(0)
				data.set_collision_polygon_points(0, 0, one_way_box)
				data.set_collision_polygon_one_way(0, 0, true)
				data.set_collision_polygon_one_way_margin(0, 0, 2.0)

	return ts


static func _create_props_tileset() -> TileSet:
	var tex := load(PRISON_PROPS_PATH) as Texture2D
	if tex == null:
		push_warning("Prison props texture not found: %s" % PRISON_PROPS_PATH)
		return null

	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)

	var source := TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)

	for row in range(4):
		for col in range(8):
			source.create_tile(Vector2i(col, row))

	return ts


func _populate_terrain() -> void:
	# Left and right dungeon boundary walls (col 0 and col 159)
	for y in range(0, LEVEL_ROWS):
		terrain_layer.set_cell(Vector2i(0, y), 0, Vector2i(3, 1))
		terrain_layer.set_cell(Vector2i(LEVEL_COLS - 1, y), 0, Vector2i(0, 1))

	# Ceiling (row 0 solid void stone, row 1 ceiling trim)
	for x in range(1, LEVEL_COLS - 1):
		terrain_layer.set_cell(Vector2i(x, 0), 0, Vector2i(7, 1))
		terrain_layer.set_cell(Vector2i(x, 1), 0, Vector2i(5, 1))

	# Main floor: row 16 (y=256), except Zone 3 sunken pit col 80..107 (x=1280..1728) at row 17 (y=272)
	for x in range(1, LEVEL_COLS - 1):
		var in_sunken_pit := (x >= 80 and x <= 107)
		var floor_row := 17 if in_sunken_pit else 16

		var floor_tile := Vector2i(1, 0)
		if x == 79:
			floor_tile = Vector2i(3, 0) # Floor_Top_R edge before pit
		elif x == 108:
			floor_tile = Vector2i(0, 0) # Floor_Top_L edge after pit
		elif x % 7 == 0:
			floor_tile = Vector2i(4, 0) # Mossy stone floor
		elif x % 3 == 0:
			floor_tile = Vector2i(2, 0)

		terrain_layer.set_cell(Vector2i(x, floor_row), 0, floor_tile)

		# Wall edges flanking sunken pit
		if x == 79:
			terrain_layer.set_cell(Vector2i(x, 17), 0, Vector2i(3, 1))
		elif x == 108:
			terrain_layer.set_cell(Vector2i(x, 17), 0, Vector2i(0, 1))

		for sy in range(floor_row + 1, LEVEL_ROWS):
			var solid_tile := Vector2i(1, 1) if (x + sy) % 2 == 0 else Vector2i(2, 1)
			if x % 9 == 0 and sy == floor_row + 1:
				solid_tile = Vector2i(4, 1)
			terrain_layer.set_cell(Vector2i(x, sy), 0, solid_tile)

	# --- 1-way Platforms per GAME-DESIGN.md §7.2 ---
	# Zone 1: x=320..384, y=208 (col 20..23, row 13)
	_place_one_way_platform(20, 23, 13)

	# Zone 2: x=576..656, y=208 (col 36..40, row 13) & x=752..832, y=160 (col 47..51, row 10)
	_place_one_way_platform(36, 40, 13)
	_place_one_way_platform(47, 51, 10)
	# Zone 2 high ranged ledge: x=976..1072, y=176 (col 61..66, row 11)
	_place_one_way_platform(61, 66, 11)

	# Zone 3: 2 symmetrical 2-tier platform clusters (y=208 row 13 & y=144 row 9)
	_place_one_way_platform(81, 84, 13)
	_place_one_way_platform(77, 81, 9)
	_place_one_way_platform(103, 106, 13)
	_place_one_way_platform(105, 109, 9)

	# Zone 4 (Arena): 2 one-way platforms at y=192 (row 12): x=1968..2032 & x=2208..2272
	_place_one_way_platform(123, 126, 12)
	_place_one_way_platform(138, 141, 12)


func _place_one_way_platform(start_col: int, end_col: int, row: int) -> void:
	for x in range(start_col, end_col + 1):
		var atlas := Vector2i(6, 0)
		if x == start_col:
			atlas = Vector2i(5, 0)
		elif x == end_col:
			atlas = Vector2i(7, 0)
		terrain_layer.set_cell(Vector2i(x, row), 0, atlas)


func _populate_background() -> void:
	# Window bays (3 tiles wide x 4 tiles tall at y=112..176 -> row 7..10) remain open
	# so parallax moon & sky show behind BarredWindow1..6.
	var window_start_cols := [10, 39, 59, 84, 102, 132]

	for x in range(1, LEVEL_COLS - 1):
		var is_pier := (x % 5 == 2 or x % 5 == 3 or x == 1 or x == 158)
		if not is_pier:
			continue
		for y in range(2, 16):
			var inside_window := false
			for wc in window_start_cols:
				if x >= wc and x <= wc + 2 and y >= 7 and y <= 10:
					inside_window = true
					break
			if inside_window:
				continue

			var bg_tile := Vector2i(0, 2) if (x + y) % 2 == 0 else Vector2i(1, 2)
			if (x * 7 + y) % 11 == 0:
				bg_tile = Vector2i(2, 2)
			elif (x * 5 + y) % 13 == 0:
				bg_tile = Vector2i(3, 2)
			bg_layer.set_cell(Vector2i(x, y), 0, bg_tile)

	# Stone pillars framing zones & windows
	for px in [3, 18, 29, 44, 57, 71, 92, 114, 118, 146, 150]:
		bg_layer.set_cell(Vector2i(px, 10), 0, Vector2i(0, 3))
		for py in range(11, 15):
			bg_layer.set_cell(Vector2i(px, py), 0, Vector2i(1, 3))
		bg_layer.set_cell(Vector2i(px, 15), 0, Vector2i(2, 3))

	# Hanging chains across Zone 2 ("Hành Lang Xiềng Xích") and Zone 3
	for chain_def in [
		[33, 5], [42, 4], [54, 6], [68, 4],
		[75, 5], [90, 6], [98, 5], [111, 4],
		[128, 4], [136, 4],
	]:
		_place_chain(chain_def[0], chain_def[1])

	# Decorative rubble & iron bar posts on floor
	for rx in [4, 27, 45, 73, 110, 121, 143]:
		var ry := 16 if (rx >= 80 and rx <= 107) else 15
		bg_layer.set_cell(Vector2i(rx, ry), 0, Vector2i(5, 3))

	for bx in [29, 72, 149]:
		bg_layer.set_cell(Vector2i(bx, 15), 0, Vector2i(6, 3))


func _place_chain(col: int, length_tiles: int) -> void:
	bg_layer.set_cell(Vector2i(col, 2), 0, Vector2i(6, 2))
	for i in range(3, 2 + length_tiles):
		bg_layer.set_cell(Vector2i(col, i), 0, Vector2i(7, 2))
	bg_layer.set_cell(Vector2i(col, 2 + length_tiles), 0, Vector2i(4, 3))


func _populate_props() -> void:
	# Gothic arches in Zone 1, Zone 4 Arena, and Zone 5 Exit Hall
	for ax in [4, 119, 142, 153]:
		props_layer.set_cell(Vector2i(ax, 3), 0, Vector2i(0, 0))
		props_layer.set_cell(Vector2i(ax + 1, 3), 0, Vector2i(1, 0))
		props_layer.set_cell(Vector2i(ax + 2, 3), 0, Vector2i(2, 0))

	# Heavy pillars flanking Arena entrance and Exit dais
	for hx in [116, 148, 157]:
		props_layer.set_cell(Vector2i(hx, 9), 0, Vector2i(3, 0))
		for hy in range(10, 15):
			props_layer.set_cell(Vector2i(hx, hy), 0, Vector2i(4, 0))
		props_layer.set_cell(Vector2i(hx, 15), 0, Vector2i(5, 0))

	# Bone piles & skull niches for prison dread
	for bpx in [19, 53, 88, 100, 130]:
		var bpy := 16 if (bpx >= 80 and bpx <= 107) else 15
		props_layer.set_cell(Vector2i(bpx, bpy), 0, Vector2i(6, 1))

	for snx in [6, 36, 63, 76, 124, 140]:
		props_layer.set_cell(Vector2i(snx, 12), 0, Vector2i(7, 1))

	# Wall shackles in Zone 2 & Zone 3
	for shx in [32, 48, 65, 82, 95]:
		props_layer.set_cell(Vector2i(shx, 13), 0, Vector2i(4, 2))

	# Floor grates & blood stains in Arena / Zone 3
	props_layer.set_cell(Vector2i(86, 17), 0, Vector2i(2, 2))
	props_layer.set_cell(Vector2i(99, 17), 0, Vector2i(2, 2))
	props_layer.set_cell(Vector2i(132, 16), 0, Vector2i(0, 2))
	props_layer.set_cell(Vector2i(133, 16), 0, Vector2i(1, 2))

	# Ember rune bricks behind Braziers (cols 15, 70, 114)
	props_layer.set_cell(Vector2i(15, 13), 0, Vector2i(6, 2))
	props_layer.set_cell(Vector2i(70, 13), 0, Vector2i(6, 2))
	props_layer.set_cell(Vector2i(114, 13), 0, Vector2i(6, 2))

	# Glowing jade rune bricks flanking Exit Gate (x=2480 -> col 155)
	props_layer.set_cell(Vector2i(152, 13), 0, Vector2i(5, 2))
	props_layer.set_cell(Vector2i(157, 13), 0, Vector2i(5, 2))

	# Stone pedestal trim under Exit Gate
	props_layer.set_cell(Vector2i(153, 16), 0, Vector2i(0, 3))
	props_layer.set_cell(Vector2i(154, 16), 0, Vector2i(1, 3))
	props_layer.set_cell(Vector2i(155, 16), 0, Vector2i(1, 3))
	props_layer.set_cell(Vector2i(156, 16), 0, Vector2i(2, 3))


func _ensure_run_started_if_direct() -> void:
	var rm := get_node_or_null("/root/RunManager")
	if rm == null:
		return
	# If Biome1.tscn was launched directly (F6) from TITLE state, start a run immediately.
	if int(rm.get("run_state")) == 0 and rm.has_method("start_run"):
		rm.start_run()


func _configure_player_camera_and_torch(apply_static_camera_limits: bool = true) -> void:
	if player == null:
		return

	if not player.is_in_group("player"):
		player.add_to_group("player")

	var debug_hud := player.get_node_or_null("DebugHud") as CanvasLayer
	if debug_hud != null:
		debug_hud.visible = false

	if apply_static_camera_limits and not has_meta("procedural_active"):
		if player.has_method("set_camera_limits"):
			player.call("set_camera_limits", 0, LEVEL_COLS * 16, 0, LEVEL_ROWS * 16)
		else:
			player.set("camera_limit_left", 0)
			player.set("camera_limit_right", LEVEL_COLS * 16)
			player.set("camera_limit_top", 0)
			player.set("camera_limit_bottom", LEVEL_ROWS * 16)
			if player.has_method("_apply_camera_limits"):
				player.call("_apply_camera_limits")

	# Check if gameplay has already added TorchLight to Player.tscn; otherwise attach a runtime PointLight2D.
	var existing_torch := player.get_node_or_null("TorchLight") as PointLight2D
	if existing_torch != null:
		_player_torch_light = existing_torch
		if canvas_modulate != null:
			_player_torch_light.set("_canvas_modulate", canvas_modulate)
	else:
		var torch_script := load(TORCH_FLICKER_SCRIPT_PATH) as Script
		var radial_tex := load(LIGHT_RADIAL_PATH) as Texture2D

		var eye_light := PointLight2D.new()
		eye_light.name = "RuntimeEyeGlow"
		eye_light.position = Vector2(0, -34)
		eye_light.color = Color("5ef2d6")
		eye_light.energy = 0.0
		eye_light.enabled = false
		eye_light.texture = radial_tex
		eye_light.texture_scale = 0.28
		player.add_child(eye_light)

		var runtime_torch := PointLight2D.new()
		runtime_torch.name = "RuntimeTorchLight"
		runtime_torch.position = Vector2(0, -24)
		runtime_torch.color = Color(1.0, 0.588235, 0.258824, 1.0)
		runtime_torch.energy = 1.35
		runtime_torch.shadow_enabled = true
		runtime_torch.shadow_color = Color(0.02, 0.025, 0.05, 0.75)
		runtime_torch.texture = radial_tex
		runtime_torch.texture_scale = 1.75
		if torch_script != null:
			runtime_torch.set_script(torch_script)
		player.add_child(runtime_torch)

		if canvas_modulate != null:
			runtime_torch.set("_canvas_modulate", canvas_modulate)
		runtime_torch.set("_eye_glow_light", eye_light)
		if runtime_torch.has_method("set_torch_percent"):
			runtime_torch.call("set_torch_percent", _get_torch_percent())
		_player_torch_light = runtime_torch


func _get_run_manager() -> Node:
	if is_instance_valid(_run_manager):
		return _run_manager
	if not is_inside_tree():
		return null
	_run_manager = get_node_or_null("/root/RunManager")
	return _run_manager


func _connect_run_manager() -> void:
	var rm := _get_run_manager()
	if rm == null:
		return
	if not rm.torch_changed.is_connected(_on_torch_changed):
		rm.torch_changed.connect(_on_torch_changed)
	if not rm.elite_defeated_changed.is_connected(_on_elite_defeated_changed):
		rm.elite_defeated_changed.connect(_on_elite_defeated_changed)


func _disconnect_run_manager() -> void:
	if not is_instance_valid(_run_manager):
		_run_manager = null
		return
	if _run_manager.torch_changed.is_connected(_on_torch_changed):
		_run_manager.torch_changed.disconnect(_on_torch_changed)
	if _run_manager.elite_defeated_changed.is_connected(_on_elite_defeated_changed):
		_run_manager.elite_defeated_changed.disconnect(_on_elite_defeated_changed)
	_run_manager = null


func _on_torch_changed(fuel: float, max_fuel: float, _tier: int) -> void:
	if not is_inside_tree():
		return
	var pct := clampf((fuel / maxf(1.0, max_fuel)) * 100.0, 0.0, 100.0)
	if is_instance_valid(_player_torch_light) and _player_torch_light.has_method("set_torch_percent"):
		_player_torch_light.call("set_torch_percent", pct)


func _on_elite_defeated_changed(defeated: bool) -> void:
	if not is_inside_tree():
		return
	if defeated:
		_arena_locked = false
		_set_arena_gates_state(false, false)
		if is_instance_valid(hud) and hud.has_method("set_elite_engaged"):
			hud.call("set_elite_engaged", false)
		if is_instance_valid(_fallback_portal_sprite):
			_fallback_portal_sprite.frame = 1


func _engage_arena() -> void:
	_arena_locked = true
	_set_arena_gates_state(true, true)
	if hud != null and hud.has_method("set_elite_engaged"):
		var max_hp := 260
		var cur_hp := 260
		if _elite_node != null:
			if _elite_node.get("max_hp") != null:
				max_hp = int(_elite_node.get("max_hp"))
			if _elite_node.get("hp") != null:
				cur_hp = int(_elite_node.get("hp"))
		hud.call("set_elite_engaged", true, cur_hp, max_hp)


func _set_arena_gates_state(left_closed: bool, right_closed: bool) -> void:
	_apply_gate_state(arena_gate_left, left_closed)
	_apply_gate_state(arena_gate_right, right_closed)


func _apply_gate_state(gate: StaticBody2D, closed: bool) -> void:
	if gate == null:
		return
	var col := gate.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null:
		col.set_deferred("disabled", not closed)
	var closed_visual := gate.get_node_or_null("ClosedVisual") as Node2D
	var open_visual := gate.get_node_or_null("OpenVisual") as Node2D
	if closed_visual != null:
		closed_visual.visible = closed
	if open_visual != null:
		open_visual.visible = not closed


func _spawn_gameplay_entities() -> void:
	_spawn_braziers()
	_spawn_exit_gate()
	_spawn_enemies()


func _spawn_braziers() -> void:
	var container := get_node_or_null("Spawns/Braziers")
	if container == null:
		return
	var has_scene := ResourceLoader.exists(BRAZIER_SCENE_PATH)
	var packed: PackedScene = load(BRAZIER_SCENE_PATH) as PackedScene if has_scene else null

	for marker in container.get_children():
		if not (marker is Marker2D):
			continue
		var brazier_id := str(marker.get_meta("brazier_id", marker.name.to_lower()))
		var starts_lit := bool(marker.get_meta("start_lit", false))
		if packed != null:
			var inst := packed.instantiate()
			inst.position = marker.position
			if inst.get("brazier_id") != null:
				inst.set("brazier_id", brazier_id)
			if inst.get("starts_lit") != null:
				inst.set("starts_lit", starts_lit)
			elif inst.get("start_lit") != null:
				inst.set("start_lit", starts_lit)
			elif inst.get("is_lit") != null:
				inst.set("is_lit", starts_lit)
			add_child(inst)
		else:
			_create_brazier_visual_placeholder(marker.position, starts_lit)


func _create_brazier_visual_placeholder(pos: Vector2, lit: bool) -> void:
	var holder := Node2D.new()
	holder.position = pos
	holder.z_index = 0

	var tex := load(BRAZIER_STATES_TEX) as Texture2D
	if tex != null:
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.hframes = 2
		spr.frame = 1 if lit else 0
		spr.offset = Vector2(0, -16)
		holder.add_child(spr)

	if lit:
		var light := PointLight2D.new()
		light.position = Vector2(0, -24)
		light.color = Color(1.0, 0.588235, 0.258824, 1.0)
		light.energy = 1.25
		light.texture = load(LIGHT_RADIAL_PATH) as Texture2D
		light.texture_scale = 1.4
		var flicker := load(TORCH_FLICKER_SCRIPT_PATH) as Script
		if flicker != null:
			light.set_script(flicker)
		holder.add_child(light)

	add_child(holder)


func _spawn_exit_gate() -> void:
	var marker := get_node_or_null("Spawns/ExitGateSpawn") as Marker2D
	if marker == null:
		return

	if ResourceLoader.exists(EXIT_GATE_SCENE_PATH):
		var packed := load(EXIT_GATE_SCENE_PATH) as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			inst.position = marker.position
			add_child(inst)
			return

	var tex := load(PORTAL_SHEET_TEX) as Texture2D
	if tex != null:
		var spr := Sprite2D.new()
		spr.name = "FallbackExitGateVisual"
		spr.position = marker.position
		spr.texture = tex
		spr.hframes = 4
		spr.frame = 1 if _is_elite_defeated() else 0
		spr.offset = Vector2(0, -31)
		spr.z_index = -1
		add_child(spr)
		_fallback_portal_sprite = spr


func _spawn_enemies() -> void:
	var container := get_node_or_null("Spawns/Enemies")
	if container == null:
		return

	for marker in container.get_children():
		if not (marker is Marker2D):
			continue
		var enemy_id := str(marker.get_meta("enemy_id", ""))
		if not ENEMY_SCENE_PATHS.has(enemy_id):
			continue
		var scene_path: String = ENEMY_SCENE_PATHS[enemy_id]
		if not ResourceLoader.exists(scene_path):
			continue
		var packed := load(scene_path) as PackedScene
		if packed == null:
			continue
		var inst := packed.instantiate()
		inst.position = marker.position
		add_child(inst)

		if enemy_id == "faceless_warden":
			_elite_node = inst
			if inst.has_signal("hp_changed"):
				inst.connect("hp_changed", func(cur: int, mx: int) -> void:
					if hud != null and hud.has_method("update_elite_hp"):
						hud.call("update_elite_hp", cur, mx)
				)


func _get_torch_percent() -> float:
	var rm := _get_run_manager()
	if rm == null:
		return 100.0
	var max_fuel := maxf(1.0, float(rm.get("max_torch_fuel")))
	return clampf((float(rm.get("torch_fuel")) / max_fuel) * 100.0, 0.0, 100.0)


func _is_elite_defeated() -> bool:
	var rm := _get_run_manager()
	return rm != null and bool(rm.get("elite_defeated"))


func _connect_debug_manager() -> void:
	var dm := get_node_or_null("/root/DebugManager") if is_inside_tree() else null
	if dm == null:
		return
	if dm.has_signal("warp_room_requested") and not dm.is_connected("warp_room_requested", _on_debug_warp_room):
		dm.connect("warp_room_requested", _on_debug_warp_room)
	if dm.has_signal("clear_room_requested") and not dm.is_connected("clear_room_requested", _on_debug_clear_room):
		dm.connect("clear_room_requested", _on_debug_clear_room)


func _disconnect_debug_manager() -> void:
	var dm := get_node_or_null("/root/DebugManager") if is_inside_tree() else null
	if dm == null:
		return
	if dm.has_signal("warp_room_requested") and dm.is_connected("warp_room_requested", _on_debug_warp_room):
		dm.disconnect("warp_room_requested", _on_debug_warp_room)
	if dm.has_signal("clear_room_requested") and dm.is_connected("clear_room_requested", _on_debug_clear_room):
		dm.disconnect("clear_room_requested", _on_debug_clear_room)


func _on_debug_warp_room(room_type: String, target_pos: Vector2, room_info: Dictionary) -> void:
	_DebugBiomeBridge.handle_warp_room(self, player, hud, _generated_layout, room_type, target_pos, room_info, LEVEL_COLS)


func _on_debug_clear_room() -> void:
	_DebugBiomeBridge.handle_clear_room(self, player, _generated_layout)
