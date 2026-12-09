class_name DebugBiomeBridge
extends RefCounted

## Shared helper connecting DebugManager signals (warp_room_requested, clear_room_requested)
## to Biome1, Biome2, and Biome3 controllers without duplicating logic.


static func apply_player_camera_limits(player: Node2D, layout: Dictionary, fallback_cols: int = 160, fallback_rows: int = 20) -> void:
	if player == null:
		return
	var total_cols := int(layout.get("total_width_tiles", fallback_cols)) if not layout.is_empty() else fallback_cols
	var total_rows := int(layout.get("total_height_tiles", fallback_rows)) if not layout.is_empty() else fallback_rows
	var right_px := maxi(480, total_cols * 16)
	var bottom_px := maxi(270, total_rows * 16)

	if player.has_method("set_camera_limits"):
		player.call("set_camera_limits", 0, right_px, 0, bottom_px)
	else:
		player.set("camera_limit_left", 0)
		player.set("camera_limit_right", right_px)
		player.set("camera_limit_top", 0)
		player.set("camera_limit_bottom", bottom_px)
		if player.has_method("_apply_camera_limits"):
			player.call("_apply_camera_limits")

	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam != null:
		cam.reset_smoothing()


static func handle_warp_room(
	level_root: Node2D,
	player: CharacterBody2D,
	hud: Node,
	layout: Dictionary,
	room_type: String,
	target_pos: Vector2,
	room_info: Dictionary,
	fallback_cols: int = 160
) -> void:
	if player == null:
		return

	var resolved_pos := target_pos
	if resolved_pos == Vector2.ZERO and room_info.has("tile_rect"):
		var rect: Rect2i = room_info["tile_rect"]
		resolved_pos = Vector2(float(rect.position.x + 3) * 16.0, 256.0)

	if resolved_pos != Vector2.ZERO:
		player.global_position = resolved_pos
		player.velocity = Vector2.ZERO

	apply_player_camera_limits(player, layout, fallback_cols, 20)

	if room_type == "SECRET" and level_root.is_inside_tree():
		for wall in level_root.get_tree().get_nodes_in_group("secret_walls"):
			if is_instance_valid(wall) and level_root.is_ancestor_of(wall) and wall.get("is_broken") != true:
				if wall.has_method("_break_wall"):
					wall.call("_break_wall")

	if hud != null and is_instance_valid(hud) and hud.has_method("set_room_info") and not room_type.is_empty():
		hud.call("set_room_info", room_type)


static func handle_clear_room(level_root: Node2D, player: Node2D, layout: Dictionary) -> void:
	if level_root == null or not level_root.is_inside_tree() or player == null:
		return

	var min_x := player.global_position.x - 360.0
	var max_x := player.global_position.x + 360.0
	var rooms: Variant = layout.get("rooms", [])
	if rooms is Array:
		for r in rooms:
			if not (r is Dictionary):
				continue
			var rd: Dictionary = r
			var rect: Rect2i = rd.get("tile_rect", Rect2i())
			var rx0 := float(rect.position.x * 16)
			var rx1 := float((rect.position.x + rect.size.x) * 16)
			if player.global_position.x >= rx0 and player.global_position.x <= rx1:
				min_x = rx0 - 16.0
				max_x = rx1 + 16.0
				break

	for enemy in level_root.get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not level_root.is_ancestor_of(enemy):
			continue
		if enemy.get("is_dead") == true:
			continue
		var e2d := enemy as Node2D
		if e2d == null:
			continue
		if e2d.global_position.x < min_x or e2d.global_position.x > max_x:
			continue
		if enemy.has_method("take_hit"):
			enemy.call("take_hit", {
				"damage": 99999,
				"source_pos": player.global_position,
				"ignore_invuln": true,
			})
		if is_instance_valid(enemy) and enemy.get("is_dead") != true and enemy.has_method("_die"):
			enemy.call("_die", 1.0)
