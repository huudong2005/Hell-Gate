class_name BiomeLevelBuilder
extends RefCounted

## Adapter that builds TileMapLayers, lighting, doors, switches, secret walls,
## chests, shop/mutation altars, enemies, boss, and ExitGate from a MapGenerator layout.

const _MapGenerator := preload("res://scripts/map/map_generator.gd")
const _RoomRuntimeController := preload("res://scripts/map/room_runtime_controller.gd")
const _AtmosphereFxBuilder := preload("res://scripts/art/atmosphere_fx_builder.gd")

const PRISON_TILESET_PATH := "res://art/prison_tileset.png"
const CATACOMBS_TILESET_PATH := "res://art/catacombs_tileset.png"
const INFERNAL_TILESET_PATH := "res://art/infernal_tileset.png"
const PRISON_PROPS_PATH := "res://art/prison_props.png"
const BARRED_WINDOW_TEX := "res://art/barred_window.png"
const GODRAY_CONE_TEX := "res://art/light_godray_cone.png"
const GODRAY_HAZE_TEX := "res://art/god_ray.png"

const BRAZIER_SCENE := preload("res://scenes/props/Brazier.tscn")
const EXIT_GATE_SCENE := preload("res://scenes/props/ExitGate.tscn")
const RUNE_DOOR_SCENE := preload("res://scenes/props/RuneDoor.tscn")
const RUNE_SWITCH_SCENE := preload("res://scenes/props/RuneSwitch.tscn")
const SECRET_WALL_SCENE := preload("res://scenes/props/SecretWall.tscn")
const REWARD_CHEST_SCENE := preload("res://scenes/props/RewardChest.tscn")
const SHOP_ALTAR_SCENE := preload("res://scenes/props/ShopAltar.tscn")
const MUTATION_ALTAR_SCENE := preload("res://scenes/props/MutationAltar.tscn")
const EMBER_GRATE_SCENE := preload("res://scenes/props/EmberGrate.tscn")
const LORE_TABLET_SCENE := preload("res://scenes/props/LoreTablet.tscn")

const ENEMY_SCENES := {
	"shackled_husk": "res://scenes/enemies/ShackledHusk.tscn",
	"nightblood_bat": "res://scenes/enemies/NightbloodBat.tscn",
	"ashen_cultist": "res://scenes/enemies/AshenCultist.tscn",
	"faceless_warden": "res://scenes/enemies/FacelessWarden.tscn",
	"malakor": "res://scenes/enemies/MalakorBoss.tscn",
	"crypt_spearman": "res://scenes/enemies/BoneSpearman.tscn",
	"lantern_wraith": "res://scenes/enemies/LanternWraith.tscn",
	"cursed_bell_bearer": "res://scenes/enemies/BellCursed.tscn",
	"ashen_inquisitor": "res://scenes/enemies/AshenJudge.tscn",
	"cinder_knight": "res://scenes/enemies/CinderKnight.tscn",
	"wick_leech_imp": "res://scenes/enemies/WickLeechImp.tscn",
	"blood_sigil_acolyte": "res://scenes/enemies/BloodSigilAcolyte.tscn",
	"obsidian_goliath": "res://scenes/enemies/ObsidianGoliath.tscn",
	"obsidian_gatekeeper": "res://scenes/enemies/ObsidianGatekeeper.tscn",
	"azrael": "res://scenes/enemies/AzraelBoss.tscn",
}


static func build_from_layout(
	level_root: Node2D,
	layout: Dictionary,
	bg_layer: TileMapLayer,
	props_layer: TileMapLayer,
	terrain_layer: TileMapLayer,
	player: CharacterBody2D,
	hud: Node,
	windows_parent: Node2D = null,
	lighting_parent: Node2D = null
) -> Node:
	var biome_id := int(layout.get("biome_id", 1))
	var total_cols := int(layout.get("total_width_tiles", 160))
	var total_rows := int(layout.get("total_height_tiles", 20))

	if bg_layer != null:
		bg_layer.modulate = Color.WHITE
	if props_layer != null:
		if biome_id == 3:
			props_layer.modulate = Color(0.92, 0.72, 0.72, 1.0)
		elif biome_id == 2:
			props_layer.modulate = Color(0.84, 0.80, 0.94, 1.0)
		else:
			props_layer.modulate = Color.WHITE
	if terrain_layer != null:
		terrain_layer.modulate = Color.WHITE

	var terrain_ts := create_terrain_tileset(biome_id)
	if terrain_ts != null and bg_layer != null and terrain_layer != null:
		bg_layer.tile_set = terrain_ts
		terrain_layer.tile_set = terrain_ts
		bg_layer.clear()
		terrain_layer.clear()
		_populate_tiles(layout, bg_layer, terrain_layer, total_cols, total_rows)

	var props_ts := create_props_tileset()
	if props_ts != null and props_layer != null:
		props_layer.tile_set = props_ts
		props_layer.clear()
		_populate_props(layout, props_layer)

	if windows_parent != null and lighting_parent != null:
		_rebuild_windows_and_godrays(layout, windows_parent, lighting_parent, biome_id)

	_AtmosphereFxBuilder.build_biome_atmosphere(level_root, layout, biome_id)

	var spawns: Dictionary = layout.get("spawns", {})
	if player != null:
		var p_pos: Vector2 = spawns.get("player_spawn", Vector2(80.0, 256.0))
		player.global_position = p_pos
		if player.has_method("set_camera_limits"):
			player.call("set_camera_limits", 0, total_cols * 16, 0, total_rows * 16)
		else:
			player.set("camera_limit_left", 0)
			player.set("camera_limit_right", total_cols * 16)
			player.set("camera_limit_top", 0)
			player.set("camera_limit_bottom", total_rows * 16)
			if player.has_method("_apply_camera_limits"):
				player.call("_apply_camera_limits")
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam != null:
			cam.reset_smoothing()

	var runtime_ctrl := _RoomRuntimeController.new()
	runtime_ctrl.name = "RoomRuntimeController"
	level_root.add_child(runtime_ctrl)
	runtime_ctrl.setup(layout.get("rooms", []), player, hud)

	var arena_bounds: Dictionary = layout.get("arena_bounds", {})
	var arena_x_min := float(arena_bounds.get("x_min", -1.0))
	var arena_x_max := float(arena_bounds.get("x_max", 999999.0))

	# Spawn Braziers
	for b_cfg in spawns.get("braziers", []):
		var inst := BRAZIER_SCENE.instantiate()
		inst.position = b_cfg.get("pos", Vector2.ZERO)
		inst.set("brazier_id", str(b_cfg.get("brazier_id", "brazier")))
		inst.set("starts_lit", bool(b_cfg.get("starts_lit", false)))
		inst.set("is_boss_arena", bool(b_cfg.get("is_boss_arena", false)))
		level_root.add_child(inst)

	# Spawn Lockable / Rune Doors
	for d_cfg in spawns.get("doors", []):
		var door := RUNE_DOOR_SCENE.instantiate()
		door.position = d_cfg.get("pos", Vector2.ZERO)
		var f_row := int(d_cfg.get("floor_row", 16))
		var c_row := int(d_cfg.get("ceiling_row", 2))
		var h_px := float((f_row - c_row) * 16)
		level_root.add_child(door)
		if door.has_method("configure"):
			door.call(
				"configure",
				str(d_cfg.get("door_id", "")),
				str(d_cfg.get("lock_mode", "COMBAT_LOCK")),
				str(d_cfg.get("lock_id", "")),
				bool(d_cfg.get("starts_locked", false)),
				int(d_cfg.get("required_switches", 1)),
				h_px
			)
		if str(d_cfg.get("lock_mode", "")) == "COMBAT_LOCK":
			runtime_ctrl.register_door(str(d_cfg.get("lock_id", "")), door)

	# Spawn Rune Switches
	for sw_cfg in spawns.get("rune_switches", []):
		var sw := RUNE_SWITCH_SCENE.instantiate()
		sw.position = sw_cfg.get("pos", Vector2.ZERO)
		level_root.add_child(sw)
		if sw.has_method("configure"):
			sw.call("configure", str(sw_cfg.get("switch_id", "")), str(sw_cfg.get("target_lock_id", "")))

	# Spawn Secret Walls
	for w_cfg in spawns.get("secret_walls", []):
		var wall := SECRET_WALL_SCENE.instantiate()
		wall.position = w_cfg.get("pos", Vector2.ZERO)
		level_root.add_child(wall)
		if wall.has_method("configure"):
			wall.call("configure", str(w_cfg.get("wall_id", "secret_wall_1")), float(w_cfg.get("height_px", 80.0)))

	# Spawn Reward Chests
	for c_cfg in spawns.get("chests", []):
		var chest := REWARD_CHEST_SCENE.instantiate()
		chest.position = c_cfg.get("pos", Vector2.ZERO)
		level_root.add_child(chest)
		if chest.has_method("configure"):
			chest.call("configure", c_cfg)

	# Spawn Shop Altar
	var shop_pos: Vector2 = spawns.get("shop_npc", Vector2.ZERO)
	if shop_pos != Vector2.ZERO:
		var shop := SHOP_ALTAR_SCENE.instantiate()
		shop.position = shop_pos
		level_root.add_child(shop)

	# Spawn Mutation Altar if present
	if bool(spawns.get("has_mutation_altar", false)):
		var alt := MUTATION_ALTAR_SCENE.instantiate()
		alt.position = spawns.get("mutation_altar", Vector2.ZERO)
		level_root.add_child(alt)

	# Spawn Ember Grates (Biome 3 floor hazards)
	for eg_cfg in spawns.get("ember_grates", []):
		var eg := EMBER_GRATE_SCENE.instantiate()
		eg.position = eg_cfg.get("pos", Vector2.ZERO)
		level_root.add_child(eg)
		if eg.has_method("configure"):
			eg.call("configure", str(eg_cfg.get("grate_id", "ember_grate")), int(eg_cfg.get("width_tiles", 3)), float(eg_cfg.get("phase_offset", 0.0)))

	# Spawn Lore Tablets
	for lt_cfg in spawns.get("lore_tablets", []):
		var lt := LORE_TABLET_SCENE.instantiate()
		lt.position = lt_cfg.get("pos", Vector2.ZERO)
		level_root.add_child(lt)
		if lt.has_method("configure"):
			lt.call("configure", str(lt_cfg.get("lore_id", "lore_b3_sanctum")))

	# Spawn GĐ5 Climbable Wall zones (marked mossy brick / iron chain walls)
	_spawn_climbable_walls(level_root, layout, biome_id)

	# Spawn Enemies
	for e_cfg in spawns.get("enemies", []):
		var eid := str(e_cfg.get("enemy_id", ""))
		var e_scene := _load_enemy_scene(eid)
		if e_scene == null:
			continue
		var enemy := e_scene.instantiate()
		enemy.position = e_cfg.get("pos", Vector2.ZERO)
		if e_cfg.has("arena_x_min") and enemy.get("arena_x_min_override") != null:
			enemy.set("arena_x_min_override", float(e_cfg["arena_x_min"]))
		if e_cfg.has("arena_x_max") and enemy.get("arena_x_max_override") != null:
			enemy.set("arena_x_max_override", float(e_cfg["arena_x_max"]))
		level_root.add_child(enemy)
		runtime_ctrl.register_enemy(str(e_cfg.get("room_id", "")), enemy)
		if enemy.get("is_elite") == true:
			if enemy.has_signal("hp_changed") and hud != null and hud.has_method("update_elite_hp"):
				enemy.connect("hp_changed", func(cur: int, mx: int) -> void:
					if is_instance_valid(hud) and hud.has_method("update_elite_hp"):
						hud.call("update_elite_hp", cur, mx)
				)
			if enemy.has_signal("died") and hud != null and hud.has_method("set_elite_engaged"):
				enemy.connect("died", func(_eid: String, _is_el: bool) -> void:
					if is_instance_valid(hud) and hud.has_method("set_elite_engaged"):
						hud.call("set_elite_engaged", false)
				)

	# Spawn Boss / Elite
	var b_spawn: Dictionary = spawns.get("boss", {})
	if not b_spawn.is_empty():
		var beid := str(b_spawn.get("enemy_id", ""))
		var b_scene := _load_enemy_scene(beid)
		if b_scene != null:
			var boss := b_scene.instantiate()
			boss.position = b_spawn.get("pos", Vector2.ZERO)
			if boss.get("arena_x_min") != null:
				boss.set("arena_x_min", arena_x_min)
			if boss.get("arena_x_max") != null:
				boss.set("arena_x_max", arena_x_max)
			if boss.get("arena_x_min_override") != null:
				boss.set("arena_x_min_override", arena_x_min)
			if boss.get("arena_x_max_override") != null:
				boss.set("arena_x_max_override", arena_x_max)
			level_root.add_child(boss)
			runtime_ctrl.register_enemy(str(b_spawn.get("room_id", "")), boss)

			if beid == "malakor" or beid == "azrael" or boss.is_in_group("bosses"):
				if boss.has_signal("boss_hp_changed") and hud != null and hud.has_method("update_boss_hp"):
					boss.connect("boss_hp_changed", func(cur: int, mx: int, ph: int) -> void:
						if is_instance_valid(hud) and hud.has_method("update_boss_hp"):
							hud.call("update_boss_hp", cur, mx, ph)
					)
				if boss.has_signal("boss_phase_changed") and hud != null and hud.has_method("set_boss_phase"):
					boss.connect("boss_phase_changed", func(new_p: int, _max_p: int) -> void:
						if is_instance_valid(hud) and hud.has_method("set_boss_phase"):
							if beid == "azrael":
								var quote := GameData.get_copy("boss_azrael_quote_phase%d" % new_p, "")
								hud.call("set_boss_phase", new_p, quote)
							else:
								hud.call("set_boss_phase", new_p)
					)
				if boss.has_signal("boss_defeated") and hud != null and hud.has_method("set_boss_engaged"):
					boss.connect("boss_defeated", func(_eid: String) -> void:
						if is_instance_valid(hud) and hud.has_method("set_boss_engaged"):
							hud.call("set_boss_engaged", false)
					)
				elif boss.has_signal("died") and hud != null and hud.has_method("set_boss_engaged"):
					boss.connect("died", func(_eid: String, _is_el: bool) -> void:
						if is_instance_valid(hud) and hud.has_method("set_boss_engaged"):
							hud.call("set_boss_engaged", false)
					)
			else:
				if boss.has_signal("hp_changed") and hud != null and hud.has_method("update_elite_hp"):
					boss.connect("hp_changed", func(cur: int, mx: int) -> void:
						if is_instance_valid(hud) and hud.has_method("update_elite_hp"):
							hud.call("update_elite_hp", cur, mx)
					)
				if boss.has_signal("died") and hud != null and hud.has_method("set_elite_engaged"):
					boss.connect("died", func(_eid: String, _is_el: bool) -> void:
						if is_instance_valid(hud) and hud.has_method("set_elite_engaged"):
							hud.call("set_elite_engaged", false)
					)

	# Spawn Exit Gate
	var gate_pos: Vector2 = spawns.get("exit_gate", Vector2.ZERO)
	if gate_pos != Vector2.ZERO:
		var gate := EXIT_GATE_SCENE.instantiate()
		gate.position = gate_pos
		if biome_id == 1:
			gate.set("gate_mode", "NEXT_BIOME")
			gate.set("next_biome_scene", "res://scenes/Biome2.tscn")
		elif biome_id == 2:
			gate.set("gate_mode", "NEXT_BIOME")
			gate.set("next_biome_scene", "res://scenes/Biome3.tscn")
		else:
			gate.set("gate_mode", "VICTORY")
			gate.set("next_biome_scene", "")
			gate.set("use_final_gate_art", true)
			gate.set("requires_boss_defeated", true)
		level_root.add_child(gate)

	return runtime_ctrl


static func _spawn_climbable_walls(level_root: Node2D, layout: Dictionary, biome_id: int) -> void:
	var holder := Node2D.new()
	holder.name = "ClimbableWalls"
	level_root.add_child(holder)

	var placed: Array[Vector2] = []
	# 1. Left outer dungeon wall in START room (x = 16, floor y = 256, climbs from y=112..256)
	placed.append(Vector2(20.0, 184.0))

	# 2. Mark vertical dividers / ceiling bridges that are >= 3 tiles tall, plus 1 wall per combat room
	for br in layout.get("ceiling_bridges", []):
		var h := int(br.get("height_rows", 1))
		if h >= 3:
			var cs := int(br.get("col_start", 1))
			var r := int(br.get("row", 4))
			placed.append(Vector2(float(cs * 16) - 4.0, float(r * 16) + float(h * 8)))

	# Ensure at least 2 climbable walls per biome (add right edge of first combat room if needed)
	if placed.size() < 2:
		for room in layout.get("rooms", []):
			if str(room.get("room_type_name", "")) == "COMBAT":
				var rect: Rect2i = room.get("tile_rect", Rect2i())
				var wall_x := float(rect.position.x * 16) + 20.0
				placed.append(Vector2(wall_x, 184.0))
				break

	var moss_col := Color(0.22, 0.52, 0.38, 0.82)
	var rung_col := Color(0.48, 0.56, 0.64, 0.88)
	if biome_id == 2:
		moss_col = Color(0.45, 0.40, 0.54, 0.82)
		rung_col = Color(0.70, 0.65, 0.58, 0.88)
	elif biome_id == 3:
		moss_col = Color(0.58, 0.22, 0.16, 0.82)
		rung_col = Color(0.85, 0.45, 0.24, 0.88)

	var idx := 0
	for pos in placed:
		idx += 1
		var area := Area2D.new()
		area.name = "ClimbableWall%d" % idx
		area.position = pos
		area.collision_layer = 64
		area.collision_mask = 0
		area.add_to_group("climbable_walls")
		area.set_meta("wall_dir", -1)

		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = Vector2(18.0, 128.0)
		cs.shape = rect_shape
		area.add_child(cs)

		# Visual mossy brick / iron chain climbing markers
		var strip := ColorRect.new()
		strip.position = Vector2(-6.0, -64.0)
		strip.size = Vector2(6.0, 128.0)
		strip.color = moss_col
		strip.z_index = 1
		area.add_child(strip)

		for ry in range(-56, 60, 12):
			var rung := ColorRect.new()
			rung.position = Vector2(-8.0, float(ry))
			rung.size = Vector2(10.0, 2.0)
			rung.color = rung_col
			rung.z_index = 1
			area.add_child(rung)

		holder.add_child(area)


static func _load_enemy_scene(enemy_id: String) -> PackedScene:
	if not ENEMY_SCENES.has(enemy_id):
		return null
	var path: String = ENEMY_SCENES[enemy_id]
	if not ResourceLoader.exists(path):
		return null
	return load(path) as PackedScene


static func create_terrain_tileset(biome_id: int = 1) -> TileSet:
	var ts_path := PRISON_TILESET_PATH
	if biome_id == 2:
		ts_path = CATACOMBS_TILESET_PATH
	elif biome_id == 3:
		ts_path = INFERNAL_TILESET_PATH
	var tex := load(ts_path) as Texture2D
	if tex == null:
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

	var full_box := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	var one_way_box := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, -2), Vector2(-8, -2)])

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


static func create_props_tileset() -> TileSet:
	var tex := load(PRISON_PROPS_PATH) as Texture2D
	if tex == null:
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


static func _populate_tiles(layout: Dictionary, bg_layer: TileMapLayer, terrain_layer: TileMapLayer, total_cols: int, total_rows: int) -> void:
	# Outer left and right dungeon walls
	for y in range(0, total_rows):
		terrain_layer.set_cell(Vector2i(0, y), 0, Vector2i(3, 1))
		terrain_layer.set_cell(Vector2i(total_cols - 1, y), 0, Vector2i(0, 1))

	# Ceiling rows 0..1
	for x in range(1, total_cols - 1):
		terrain_layer.set_cell(Vector2i(x, 0), 0, Vector2i(7, 1))
		terrain_layer.set_cell(Vector2i(x, 1), 0, Vector2i(5, 1))

	# Floor spans
	for span in layout.get("floor_spans", []):
		var cs := int(span["col_start"])
		var ce := int(span["col_end"])
		var f_row := int(span["row"])
		for x in range(cs, ce + 1):
			var tile := Vector2i(1, 0)
			if x % 7 == 0:
				tile = Vector2i(4, 0)
			elif x % 3 == 0:
				tile = Vector2i(2, 0)
			terrain_layer.set_cell(Vector2i(x, f_row), 0, tile)
			for sy in range(f_row + 1, total_rows):
				var solid_tile := Vector2i(1, 1) if (x + sy) % 2 == 0 else Vector2i(2, 1)
				terrain_layer.set_cell(Vector2i(x, sy), 0, solid_tile)

	# Ceiling bridges & vertical dividers (used over SECRET rooms)
	for br in layout.get("ceiling_bridges", []):
		var cs := int(br["col_start"])
		var ce := int(br["col_end"])
		var r := int(br["row"])
		var h := int(br.get("height_rows", 1))
		for x in range(cs, ce + 1):
			for dy in range(h):
				terrain_layer.set_cell(Vector2i(x, r + dy), 0, Vector2i(1, 1) if dy > 0 else Vector2i(1, 0))

	# One-way platforms
	for plat in layout.get("platforms", []):
		var cs := int(plat["col_start"])
		var ce := int(plat["col_end"])
		var r := int(plat["row"])
		for x in range(cs, ce + 1):
			var atlas := Vector2i(6, 0)
			if x == cs:
				atlas = Vector2i(5, 0)
			elif x == ce:
				atlas = Vector2i(7, 0)
			terrain_layer.set_cell(Vector2i(x, r), 0, atlas)

	# Background piers (avoiding window openings)
	var windows: Array = layout.get("windows", [])
	for x in range(1, total_cols - 1):
		if x % 5 != 2 and x % 5 != 3:
			continue
		for y in range(2, 16):
			var in_win := false
			for w_pos in windows:
				var wp: Vector2i = w_pos
				if x >= wp.x and x <= wp.x + 2 and y >= wp.y and y <= wp.y + 3:
					in_win = true
					break
			if in_win:
				continue
			var bg_tile := Vector2i(0, 2) if (x + y) % 2 == 0 else Vector2i(1, 2)
			bg_layer.set_cell(Vector2i(x, y), 0, bg_tile)


static func _populate_props(layout: Dictionary, props_layer: TileMapLayer) -> void:
	for room in layout.get("rooms", []):
		var rect: Rect2i = room.get("tile_rect", Rect2i())
		var sx := rect.position.x
		props_layer.set_cell(Vector2i(sx + 2, 3), 0, Vector2i(0, 0))
		props_layer.set_cell(Vector2i(sx + 3, 3), 0, Vector2i(1, 0))
		props_layer.set_cell(Vector2i(sx + 4, 3), 0, Vector2i(2, 0))


static func _rebuild_windows_and_godrays(layout: Dictionary, windows_parent: Node2D, lighting_parent: Node2D, biome_id: int) -> void:
	for ch in windows_parent.get_children():
		windows_parent.remove_child(ch)
		ch.queue_free()
	for ch in lighting_parent.get_children():
		if not (ch is CanvasModulate):
			lighting_parent.remove_child(ch)
			ch.queue_free()

	var win_tex := load(BARRED_WINDOW_TEX) as Texture2D
	var cone_tex := load(GODRAY_CONE_TEX) as Texture2D
	var ray_color := Color(0.611765, 0.737255, 1.0, 1.0)
	var shadow_col := Color(0.02, 0.03, 0.06, 0.85)
	if biome_id == 2:
		ray_color = Color(1.0, 0.56, 0.28, 1.0)
		shadow_col = Color(0.04, 0.02, 0.04, 0.85)
	elif biome_id == 3:
		ray_color = Color(1.0, 0.619608, 0.40, 1.0) # #ff9e66
		shadow_col = Color(0.05, 0.02, 0.02, 0.85)

	var occ_defs := [
		{"name": "OccluderBar1", "poly": PackedVector2Array([Vector2(15, 10), Vector2(17, 10), Vector2(17, 55), Vector2(15, 55)]), "mask": 1},
		{"name": "OccluderBar2", "poly": PackedVector2Array([Vector2(23, 10), Vector2(25, 10), Vector2(25, 55), Vector2(23, 55)]), "mask": 1},
		{"name": "OccluderBar3", "poly": PackedVector2Array([Vector2(31, 10), Vector2(33, 10), Vector2(33, 55), Vector2(31, 55)]), "mask": 1},
		{"name": "OccluderFrameLeft", "poly": PackedVector2Array([Vector2(2, 0), Vector2(10, 0), Vector2(10, 64), Vector2(2, 64)]), "mask": 1},
		{"name": "OccluderFrameRight", "poly": PackedVector2Array([Vector2(38, 0), Vector2(46, 0), Vector2(46, 64), Vector2(38, 64)]), "mask": 1},
		{"name": "OccluderFrameTop", "poly": PackedVector2Array([Vector2(2, 0), Vector2(46, 0), Vector2(46, 22), Vector2(38, 22), Vector2(24, 8), Vector2(10, 22), Vector2(2, 22)]), "mask": 2},
	]
	var occ_polys: Array[Dictionary] = []
	for od in occ_defs:
		var poly_res := OccluderPolygon2D.new()
		poly_res.polygon = od["poly"]
		occ_polys.append({"name": od["name"], "res": poly_res, "mask": od["mask"]})

	var idx := 0
	for w_pos in layout.get("windows", []):
		idx += 1
		var wp: Vector2i = w_pos
		if win_tex != null:
			var spr := Sprite2D.new()
			spr.name = "BarredWindow%d" % idx
			spr.position = Vector2(wp.x * 16, wp.y * 16)
			spr.texture = win_tex
			spr.centered = false
			for op in occ_polys:
				var occ := LightOccluder2D.new()
				occ.name = op["name"]
				occ.occluder = op["res"]
				occ.occluder_light_mask = int(op["mask"])
				spr.add_child(occ)
			windows_parent.add_child(spr)

		if cone_tex != null:
			var light := PointLight2D.new()
			light.name = "GodRayLight%d" % idx
			light.position = Vector2(wp.x * 16 - 16, wp.y * 16 - 22)
			light.color = ray_color
			light.energy = 1.45
			light.shadow_enabled = true
			light.shadow_color = shadow_col
			light.shadow_filter = PointLight2D.SHADOW_FILTER_PCF5
			light.shadow_filter_smooth = 0.8
			light.shadow_item_cull_mask = 3
			light.texture = cone_tex
			light.texture_scale = 2.0
			lighting_parent.add_child(light)
