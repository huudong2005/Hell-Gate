@tool
extends Node2D

## Builds the TileSet (with full collision + one-way platform polygons) and populates
## the GĐ0 MainTest prison sandbox TileMapLayers from res://art/prison_tileset.png.

const TILESET_PATH := "res://art/prison_tileset.png"

@onready var bg_layer: TileMapLayer = $PrisonBgLayer
@onready var terrain_layer: TileMapLayer = $PrisonTerrainLayer


func _ready() -> void:
	_build_level()


func _build_level() -> void:
	if bg_layer == null or terrain_layer == null:
		return

	var tile_set := _create_prison_tileset()
	if tile_set == null:
		return

	bg_layer.tile_set = tile_set
	terrain_layer.tile_set = tile_set

	bg_layer.clear()
	terrain_layer.clear()

	_populate_terrain()
	_populate_background()


static func _create_prison_tileset() -> TileSet:
	var tex := load(TILESET_PATH) as Texture2D
	if tex == null:
		push_warning("Prison tileset texture not found: %s" % TILESET_PATH)
		return null

	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 1)

	var source := TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(16, 16)
	# Must attach source to TileSet before calling get_tile_data().add_collision_polygon(0)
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


func _populate_terrain() -> void:
	var width_cols := 48
	var height_rows := 17

	# Ceiling trim (row 0)
	for x in range(1, width_cols - 1):
		terrain_layer.set_cell(Vector2i(x, 0), 0, Vector2i(5, 1))

	# Left & right boundary walls
	for y in range(0, height_rows):
		terrain_layer.set_cell(Vector2i(0, y), 0, Vector2i(3, 1))
		terrain_layer.set_cell(Vector2i(width_cols - 1, y), 0, Vector2i(0, 1))

	# Main walkable floor (row 14) and solid stone beneath (row 15..16)
	for x in range(1, width_cols - 1):
		var floor_tile := Vector2i(1, 0)
		if x % 5 == 0:
			floor_tile = Vector2i(4, 0)
		elif x % 3 == 0:
			floor_tile = Vector2i(2, 0)
		terrain_layer.set_cell(Vector2i(x, 14), 0, floor_tile)

		for sy in range(15, height_rows):
			var solid_tile := Vector2i(1, 1) if (x + sy) % 2 == 0 else Vector2i(2, 1)
			if x % 7 == 0 and sy == 15:
				solid_tile = Vector2i(4, 1)
			terrain_layer.set_cell(Vector2i(x, sy), 0, solid_tile)

	# Low one-way wooden platform A (y = 192, 32px above floor -> single jump)
	_place_one_way_platform(13, 16, 12)

	# High stone ledge (y = 160, 64px above floor -> requires DOUBLE JUMP from floor)
	terrain_layer.set_cell(Vector2i(21, 10), 0, Vector2i(0, 0))
	terrain_layer.set_cell(Vector2i(22, 10), 0, Vector2i(1, 0))
	terrain_layer.set_cell(Vector2i(23, 10), 0, Vector2i(4, 0))
	terrain_layer.set_cell(Vector2i(24, 10), 0, Vector2i(2, 0))
	terrain_layer.set_cell(Vector2i(25, 10), 0, Vector2i(1, 0))
	terrain_layer.set_cell(Vector2i(26, 10), 0, Vector2i(3, 0))

	# Mid-right one-way platform B (y = 192)
	_place_one_way_platform(31, 34, 12)

	# Upper-right one-way platform C (y = 128, 64px above platform B -> double jump)
	_place_one_way_platform(37, 41, 8)


func _place_one_way_platform(start_col: int, end_col: int, row: int) -> void:
	for x in range(start_col, end_col + 1):
		var atlas := Vector2i(6, 0)
		if x == start_col:
			atlas = Vector2i(5, 0)
		elif x == end_col:
			atlas = Vector2i(7, 0)
		terrain_layer.set_cell(Vector2i(x, row), 0, atlas)


func _populate_background() -> void:
	# Decorative back brick piers (leaving window openings open to show parallax moon)
	for x in [2, 3, 4, 11, 12, 17, 18, 27, 28, 34, 35, 43, 44, 45]:
		for y in range(2, 14):
			var bg_tile := Vector2i(0, 2) if (x + y) % 2 == 0 else Vector2i(1, 2)
			if (x * 7 + y) % 11 == 0:
				bg_tile = Vector2i(2, 2)
			elif (x * 5 + y) % 13 == 0:
				bg_tile = Vector2i(3, 2)
			bg_layer.set_cell(Vector2i(x, y), 0, bg_tile)

	# Stone pillars flanking key bays
	for px in [5, 19, 28, 42]:
		bg_layer.set_cell(Vector2i(px, 9), 0, Vector2i(0, 3))
		for py in range(10, 13):
			bg_layer.set_cell(Vector2i(px, py), 0, Vector2i(1, 3))
		bg_layer.set_cell(Vector2i(px, 13), 0, Vector2i(2, 3))

	# Hanging chains from ceiling
	_place_chain(11, 4)
	_place_chain(23, 3)
	_place_chain(39, 4)

	# Iron wall sconces behind the two wall torches (col 15 -> x=248, col 35 -> x=568)
	bg_layer.set_cell(Vector2i(15, 10), 0, Vector2i(3, 3))
	bg_layer.set_cell(Vector2i(35, 10), 0, Vector2i(3, 3))

	# Floor rubble & decorative iron bar posts
	bg_layer.set_cell(Vector2i(3, 13), 0, Vector2i(5, 3))
	bg_layer.set_cell(Vector2i(17, 13), 0, Vector2i(5, 3))
	bg_layer.set_cell(Vector2i(34, 13), 0, Vector2i(5, 3))
	bg_layer.set_cell(Vector2i(44, 13), 0, Vector2i(6, 3))


func _place_chain(col: int, length_tiles: int) -> void:
	bg_layer.set_cell(Vector2i(col, 1), 0, Vector2i(6, 2))
	for i in range(2, length_tiles):
		bg_layer.set_cell(Vector2i(col, i), 0, Vector2i(7, 2))
	bg_layer.set_cell(Vector2i(col, length_tiles), 0, Vector2i(4, 3))
