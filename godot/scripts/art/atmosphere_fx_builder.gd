class_name AtmosphereFxBuilder
extends RefCounted

## Atmospheric Dark Fantasy builder & shared static SpriteFrames/AtlasTexture cache (GĐ4).
## Places 24 environment props from dark_fantasy_props.json and 13 ambient pixelfx from res://fx/
## across Biomes 1, 2, 3 with per-room/per-biome node caps for stable 60 FPS.

const _PixelfxLoader := preload("res://scripts/pixelfx_loader.gd")
const _PixelfxBurstScene := preload("res://scenes/combat/PixelfxBurst.tscn")

const DARK_FANTASY_PROPS_JSON := "res://art/dark_fantasy_props.json"
const DARK_FANTASY_PROPS_PNG := "res://art/dark_fantasy_props.png"

const FX_FOG := "res://fx/fog.json"
const FX_GOD_RAYS := "res://fx/god-rays.json"
const FX_DRIP := "res://fx/drip.json"
const FX_SPORE_BURST := "res://fx/spore-burst.json"
const FX_BAT := "res://fx/bat.json"
const FX_FIREFLIES := "res://fx/fireflies.json"
const FX_SPIRIT_FLAME := "res://fx/spirit-flame.json"
const FX_WISP := "res://fx/wisp.json"
const FX_GHOST := "res://fx/ghost.json"
const FX_SHADOW_TENDRILS := "res://fx/shadow-tendrils.json"
const FX_GRASPING_HANDS := "res://fx/grasping-hands.json"
const FX_RUNE_CIRCLE := "res://fx/rune-circle.json"
const FX_PORTAL := "res://fx/portal.json"

const FX_SOUL_RISE := "res://fx/soul-rise.json"
const FX_COLLECT_BURST := "res://fx/collect-burst.json"
const FX_HEAL := "res://fx/heal.json"
const FX_SWORD_COMBO := "res://fx/sword-combo.json"

const BIOME_AMBIENT_FX := {
	1: [FX_DRIP, FX_FOG, FX_BAT, FX_SPORE_BURST],
	2: [FX_SPIRIT_FLAME, FX_FOG, FX_WISP, FX_GHOST, FX_FIREFLIES],
	3: [FX_SPIRIT_FLAME, FX_SHADOW_TENDRILS, FX_GRASPING_HANDS, FX_FIREFLIES],
}

const BIOME_START_FX := {
	1: [FX_GOD_RAYS, FX_FOG],
	2: [FX_FOG, FX_GOD_RAYS],
	3: [FX_FOG],
}

const BIOME_FEATURE_FX := {
	1: [FX_FOG, FX_SPORE_BURST],
	2: [FX_SHADOW_TENDRILS, FX_SPIRIT_FLAME],
	3: [FX_SHADOW_TENDRILS, FX_SPIRIT_FLAME],
}

const MAX_PROPS_PER_ROOM: int = 3
const MAX_PROPS_PER_BIOME: int = 24
const MAX_FX_PER_ROOM: int = 2
const MAX_FX_PER_BIOME: int = 14
const MAX_FIREFLIES_PER_BIOME: int = 3
const CEILING_SURFACE_Y: float = 32.0
const PROP_SCALE_VARIANTS: Array[float] = [0.85, 1.0, 1.15]

static var _fx_cache: Dictionary = {}
static var _fx_cache_hits: int = 0
static var _props_catalog_cache: Dictionary = {}
static var _prop_atlas_cache: Dictionary = {}
static var _mat_unshaded: CanvasItemMaterial = null
static var _mat_additive: CanvasItemMaterial = null


static func get_cached_fx(json_path: String) -> Dictionary:
	if _fx_cache.has(json_path):
		_fx_cache_hits += 1
		return _fx_cache[json_path]

	var loaded := _PixelfxLoader.load_pixelfx_json_with_frames(json_path)
	if bool(loaded.get("ok", false)):
		_fx_cache[json_path] = loaded
	return loaded


static func is_fx_cached(json_path: String) -> bool:
	return _fx_cache.has(json_path)


static func get_fx_cache_hits() -> int:
	return _fx_cache_hits


static func get_fx_cache_size() -> int:
	return _fx_cache.size()


static func clear_caches() -> void:
	_fx_cache.clear()
	_fx_cache_hits = 0
	_props_catalog_cache.clear()
	_prop_atlas_cache.clear()


static func load_props_catalog() -> Dictionary:
	if not _props_catalog_cache.is_empty():
		return _props_catalog_cache

	var loaded := _PixelfxLoader.load_json_dict(DARK_FANTASY_PROPS_JSON)
	if not bool(loaded.get("ok", false)):
		return {"ok": false, "error": str(loaded.get("error", "Failed to load props JSON.")), "biomes": {}}

	var data: Dictionary = loaded["data"]
	var tex := load(DARK_FANTASY_PROPS_PNG) as Texture2D
	if tex == null:
		return {"ok": false, "error": "Props texture not found: %s" % DARK_FANTASY_PROPS_PNG, "biomes": {}}

	var biomes_raw: Variant = data.get("biomes", {})
	if not (biomes_raw is Dictionary):
		return {"ok": false, "error": "Invalid 'biomes' dictionary in props JSON.", "biomes": {}}

	var biomes: Dictionary = biomes_raw
	for b_key in biomes.keys():
		var b_entry: Variant = biomes[b_key]
		if not (b_entry is Dictionary):
			continue
		for prop in (b_entry as Dictionary).get("props", []):
			if not (prop is Dictionary):
				continue
			var pid := str(prop.get("id", ""))
			var reg: Array = prop.get("region", [])
			if pid.is_empty() or reg.size() < 4:
				continue
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(float(reg[0]), float(reg[1]), float(reg[2]), float(reg[3]))
			_prop_atlas_cache[pid] = atlas

	_props_catalog_cache = {
		"ok": true,
		"texture": tex,
		"biomes": biomes,
		"prop_count": _prop_atlas_cache.size(),
	}
	return _props_catalog_cache


static func get_biome_props(biome_id: int) -> Array[Dictionary]:
	var catalog := load_props_catalog()
	var out: Array[Dictionary] = []
	if not bool(catalog.get("ok", false)):
		return out
	var biomes: Dictionary = catalog.get("biomes", {})
	var b_entry: Variant = biomes.get(str(clampi(biome_id, 1, 3)), null)
	if not (b_entry is Dictionary):
		return out
	for p in (b_entry as Dictionary).get("props", []):
		if p is Dictionary:
			out.append(p)
	return out


static func get_prop_atlas(prop_id: String) -> AtlasTexture:
	if _prop_atlas_cache.is_empty():
		load_props_catalog()
	return _prop_atlas_cache.get(prop_id, null) as AtlasTexture


static func compute_floor_prop_y(floor_y: float, prop_def: Dictionary, scale_y: float = 1.0) -> float:
	var reg: Array = prop_def.get("region", [0, 0, 32, 32])
	var region_h := float(reg[3]) if reg.size() >= 4 else 32.0
	var bottom_pad := float(prop_def.get("bottom_pad", 0.0))
	return floor_y - (region_h * 0.5 - bottom_pad) * scale_y


static func compute_ceiling_prop_y(ceil_y: float, prop_def: Dictionary, scale_y: float = 1.0) -> float:
	var reg: Array = prop_def.get("region", [0, 0, 32, 32])
	var region_h := float(reg[3]) if reg.size() >= 4 else 32.0
	var top_pad := float(prop_def.get("top_pad", 0.0))
	return ceil_y + (region_h * 0.5 - top_pad) * scale_y


static func create_prop_sprite(prop_def: Dictionary, flip_x: bool = false, scale_factor: float = 1.0) -> Sprite2D:
	var pid := str(prop_def.get("id", ""))
	var atlas := get_prop_atlas(pid)
	if atlas == null:
		return null

	var reg: Array = prop_def.get("region", [0, 0, 32, 32])
	var region_h := float(reg[3]) if reg.size() >= 4 else 32.0
	var bottom_pad := float(prop_def.get("bottom_pad", 0.0))
	var top_pad := float(prop_def.get("top_pad", 0.0))
	var content_h := float(prop_def.get("content_height", region_h))
	var anchor := str(prop_def.get("anchor", "floor"))

	var spr := Sprite2D.new()
	spr.name = "Prop_%s" % pid
	spr.texture = atlas
	spr.centered = true
	spr.flip_h = flip_x
	spr.scale = Vector2(scale_factor, scale_factor)

	# Floor props render at z_index = 1 (in front of z=0 terrain tiles, behind player/enemies/combat VFX).
	spr.z_index = 1 if anchor == "floor" else -2

	spr.set_meta("prop_id", pid)
	spr.set_meta("anchor", anchor)
	spr.set_meta("region_height", region_h)
	spr.set_meta("content_height", content_h)
	spr.set_meta("bottom_pad", bottom_pad)
	spr.set_meta("top_pad", top_pad)

	var emissive_hex := str(prop_def.get("emissive_hex", ""))
	if not emissive_hex.is_empty():
		spr.material = _get_unshaded_material()
		spr.modulate = Color(emissive_hex).lerp(Color.WHITE, 0.45)

	return spr


static func create_fx_sprite(json_path: String, config: Dictionary = {}) -> AnimatedSprite2D:
	var entry := get_cached_fx(json_path)
	if not bool(entry.get("ok", false)):
		return null

	var spec: Dictionary = entry["spec"]
	var frames: SpriteFrames = entry["frames"]
	var anim_name := str(entry["anim_name"])
	if frames == null:
		return null

	var facing := int(config.get("facing", 1))
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = frames
	spr.animation = anim_name
	spr.centered = true
	spr.flip_h = facing < 0

	var sc: Variant = config.get("scale", 1.0)
	if sc is Vector2:
		spr.scale = sc
	else:
		var sf := float(sc)
		spr.scale = Vector2(sf, sf)

	spr.offset = _PixelfxLoader.compute_offset_for_pivot(
		spec["frame_size"],
		spec["pivot"],
		facing,
		true
	)
	spr.z_index = int(config.get("z_index", -1))

	if config.has("modulate"):
		spr.modulate = config["modulate"]
	if config.has("speed_scale"):
		spr.speed_scale = float(config["speed_scale"])
	if bool(config.get("additive", false)):
		spr.material = _get_additive_material()
	elif bool(config.get("unshaded", false)):
		spr.material = _get_unshaded_material()

	var is_loop := bool(spec.get("loop", false))
	var ambient_repeat := bool(config.get("ambient_repeat", false))
	if not is_loop and ambient_repeat:
		var wait_range: Vector2 = config.get("repeat_interval", Vector2(2.8, 5.4))
		var seed_offset := float(config.get("repeat_seed", 0.0))
		var timer := Timer.new()
		timer.one_shot = true
		timer.wait_time = clampf(1.2 + fmod(absf(seed_offset), 2.5), 0.8, 4.0)
		spr.add_child(timer)
		spr.animation_finished.connect(func() -> void:
			if not is_instance_valid(spr):
				return
			spr.visible = false
			if is_instance_valid(timer):
				timer.wait_time = randf_range(wait_range.x, wait_range.y)
				timer.start()
		)
		timer.timeout.connect(func() -> void:
			if not is_instance_valid(spr) or not spr.is_inside_tree():
				return
			spr.visible = true
			spr.frame = 0
			spr.play(anim_name)
		)
		if bool(config.get("autoplay", true)):
			spr.visible = false
			timer.autostart = true
		return spr

	if bool(config.get("autoplay", true)):
		spr.play(anim_name)
		if is_loop and bool(config.get("random_start_frame", false)):
			var f_count := frames.get_frame_count(anim_name)
			if f_count > 1:
				spr.frame = int(config.get("start_frame_seed", 0)) % f_count

	return spr


static func spawn_burst(
	parent: Node,
	json_path: String,
	world_pos: Vector2,
	facing: int = 1,
	scale_factor: float = 1.0,
	z_idx: int = 4,
	modulate_col: Color = Color.WHITE
) -> AnimatedSprite2D:
	if parent == null:
		return null
	var fx := _PixelfxBurstScene.instantiate() as AnimatedSprite2D
	if fx == null:
		return null
	fx.global_position = world_pos
	fx.z_index = z_idx
	fx.modulate = modulate_col
	parent.add_child(fx)
	if fx.has_method("play_fx"):
		fx.call("play_fx", json_path, facing, scale_factor)
	return fx


static func _room_fx_cap_for_type(room_type: String) -> int:
	match room_type.to_upper():
		"START":
			return 1
		"EXIT":
			return 0
		"BOSS", "ELITE", "SECRET":
			return mini(2, MAX_FX_PER_ROOM)
		_:
			return 1


static func build_biome_atmosphere(level_root: Node2D, layout: Dictionary, biome_id: int) -> Dictionary:
	if level_root == null:
		return {
			"props_count": 0,
			"floor_props_count": 0,
			"fx_count": 0,
			"fireflies_count": 0,
			"room_fx_counts": {},
			"room_prop_counts": {},
		}

	for old_name in ["AtmosphereProps", "AtmosphereFx"]:
		var old_node := level_root.get_node_or_null(old_name)
		if old_node != null:
			level_root.remove_child(old_node)
			old_node.queue_free()

	var props_container := Node2D.new()
	props_container.name = "AtmosphereProps"
	level_root.add_child(props_container)

	var fx_container := Node2D.new()
	fx_container.name = "AtmosphereFx"
	level_root.add_child(fx_container)

	var safe_biome := clampi(biome_id, 1, 3)
	var rooms: Array = layout.get("rooms", [])
	var floor_spans: Array = layout.get("floor_spans", [])
	var windows: Array = layout.get("windows", [])
	var platforms: Array = layout.get("platforms", [])
	var braziers: Array = (layout.get("spawns", {}) as Dictionary).get("braziers", [])
	var reserved_x := _collect_reserved_x_positions(layout)

	var rng := RandomNumberGenerator.new()
	rng.seed = int(layout.get("seed", safe_biome * 1009)) + safe_biome * 313

	var biome_props := get_biome_props(safe_biome)
	var floor_props: Array[Dictionary] = []
	var wall_props: Array[Dictionary] = []
	var ceil_props: Array[Dictionary] = []
	var corner_props: Array[Dictionary] = []
	for p in biome_props:
		match str(p.get("anchor", "floor")):
			"floor":
				floor_props.append(p)
			"wall":
				wall_props.append(p)
			"ceiling":
				ceil_props.append(p)
			"ceiling_corner":
				corner_props.append(p)

	var total_props := 0
	var total_floor_props := 0
	var total_fx := 0
	var fireflies_count := 0
	var last_firefly_room_idx := -10
	var ambient_list: Array = BIOME_AMBIENT_FX.get(safe_biome, [])
	var start_fx_list: Array = BIOME_START_FX.get(safe_biome, [FX_FOG])
	var feature_fx_list: Array = BIOME_FEATURE_FX.get(safe_biome, ambient_list)
	var fx_cursor := 0
	var room_fx_counts: Dictionary = {}
	var room_prop_counts: Dictionary = {}

	for r_idx in range(rooms.size()):
		var room: Dictionary = rooms[r_idx]
		var rect: Rect2i = room.get("tile_rect", Rect2i())
		if rect.size.x < 8:
			continue
		var room_type := str(room.get("room_type_name", room.get("type", "COMBAT"))).to_upper()
		var room_id := str(room.get("room_id", "room_%d_%s" % [r_idx, room_type]))
		var x_start := rect.position.x * 16 + 32
		var x_end := (rect.position.x + rect.size.x) * 16 - 32
		if x_end <= x_start:
			continue

		# --- 1. Place Dark Fantasy Props (sparse purposeful clusters, capped per room & biome) ---
		var room_props := 0
		var used_prop_x: Array[float] = []

		# 1a. Floor props clustered near corners / braziers / platform edges (1-2 per room, varied sizes)
		var floor_prop_target := 1 if (room_type == "START" or room_type == "EXIT" or room_type == "SECRET") else 2
		var anchor_xs := _collect_room_prop_anchors(rng, float(x_start), float(x_end), braziers, platforms)
		var anchor_idx := 0
		for _fp_i in range(floor_prop_target):
			if room_props >= MAX_PROPS_PER_ROOM or total_props >= MAX_PROPS_PER_BIOME or floor_props.is_empty():
				break
			var f_prop: Dictionary = floor_props[(r_idx + _fp_i + rng.randi_range(0, floor_props.size() - 1)) % floor_props.size()]
			var fx_pos_x := -1.0
			while anchor_idx < anchor_xs.size():
				var cand := anchor_xs[anchor_idx]
				anchor_idx += 1
				if _is_floor_x_clear(cand, reserved_x, used_prop_x, 22.0):
					fx_pos_x = cand
					break
			if fx_pos_x < 0.0:
				fx_pos_x = _pick_clear_floor_x(rng, float(x_start), float(x_end), reserved_x, used_prop_x, 24.0)
			if fx_pos_x < 0.0:
				continue
			used_prop_x.append(fx_pos_x)
			var floor_y := _resolve_floor_y_at(fx_pos_x, floor_spans)
			var scale_val: float = PROP_SCALE_VARIANTS[(r_idx + _fp_i) % PROP_SCALE_VARIANTS.size()]
			var f_spr := create_prop_sprite(f_prop, rng.randf() < 0.5, scale_val)
			if f_spr != null:
				var fy := compute_floor_prop_y(floor_y, f_prop, scale_val)
				f_spr.position = Vector2(fx_pos_x, fy)
				f_spr.set_meta("room_id", room_id)
				f_spr.set_meta("room_type", room_type)
				f_spr.set_meta("floor_y", floor_y)
				props_container.add_child(f_spr)
				room_props += 1
				total_props += 1
				total_floor_props += 1

		# 1b. At most 1 architectural ceiling/corner/wall accent per room (within MAX_PROPS_PER_ROOM = 3)
		if room_props < MAX_PROPS_PER_ROOM and total_props < MAX_PROPS_PER_BIOME:
			var accent_kind := r_idx % 3
			if accent_kind == 0 and not corner_props.is_empty():
				var cp: Dictionary = corner_props[r_idx % corner_props.size()]
				var place_right := (r_idx % 2 == 1) and room_type != "SECRET"
				var corner_spr := create_prop_sprite(cp, place_right, 1.0)
				if corner_spr != null:
					var corner_x := float((rect.position.x + rect.size.x) * 16 - 24) if place_right else float(rect.position.x * 16 + 24)
					var corner_y := compute_ceiling_prop_y(CEILING_SURFACE_Y, cp, 1.0)
					corner_spr.position = Vector2(corner_x, corner_y)
					corner_spr.set_meta("room_id", room_id)
					corner_spr.set_meta("room_type", room_type)
					corner_spr.set_meta("ceil_y", CEILING_SURFACE_Y)
					props_container.add_child(corner_spr)
					room_props += 1
					total_props += 1
			elif accent_kind == 1 and not ceil_props.is_empty():
				var c_prop: Dictionary = ceil_props[rng.randi_range(0, ceil_props.size() - 1)]
				var cx := rng.randf_range(float(x_start + 16), float(x_end - 16))
				var c_spr := create_prop_sprite(c_prop, rng.randf() < 0.5, 1.0)
				if c_spr != null:
					var cy := compute_ceiling_prop_y(CEILING_SURFACE_Y, c_prop, 1.0)
					c_spr.position = Vector2(cx, cy)
					c_spr.set_meta("room_id", room_id)
					c_spr.set_meta("room_type", room_type)
					c_spr.set_meta("ceil_y", CEILING_SURFACE_Y)
					props_container.add_child(c_spr)
					room_props += 1
					total_props += 1
			elif not wall_props.is_empty():
				var w_prop: Dictionary = wall_props[rng.randi_range(0, wall_props.size() - 1)]
				var wx := _pick_non_window_x(rng, float(x_start), float(x_end), windows)
				var w_spr := create_prop_sprite(w_prop, rng.randf() < 0.5, 1.0)
				if w_spr != null:
					w_spr.position = Vector2(wx, rng.randf_range(168.0, 212.0))
					w_spr.set_meta("room_id", room_id)
					w_spr.set_meta("room_type", room_type)
					props_container.add_child(w_spr)
					room_props += 1
					total_props += 1

		room_prop_counts[room_id] = room_props

		# --- 2. Place Selective Ambient Pixelfx (§24.6: 0-2/room, <= 14/biome, fireflies <= 3/biome) ---
		var room_fx_cap := _room_fx_cap_for_type(room_type)
		var room_fx_count := 0
		if room_fx_cap <= 0 or ambient_list.is_empty() or total_fx >= MAX_FX_PER_BIOME:
			room_fx_counts[room_id] = 0
			continue

		var selected_fx: Array[String] = []
		if room_type == "START":
			selected_fx.append(str(start_fx_list[r_idx % start_fx_list.size()]))
		elif room_type == "BOSS" or room_type == "ELITE" or room_type == "SECRET":
			for i in range(mini(room_fx_cap, feature_fx_list.size())):
				selected_fx.append(str(feature_fx_list[i]))
		else:
			var picked := ""
			for _try in range(ambient_list.size()):
				var cand_fx := str(ambient_list[fx_cursor % ambient_list.size()])
				fx_cursor += 1
				if cand_fx == FX_FIREFLIES:
					if fireflies_count >= MAX_FIREFLIES_PER_BIOME or (r_idx - last_firefly_room_idx) <= 1:
						continue
				picked = cand_fx
				break
			if not picked.is_empty():
				selected_fx.append(picked)

		for _fxi in range(selected_fx.size()):
			if total_fx >= MAX_FX_PER_BIOME or room_fx_count >= room_fx_cap or room_fx_count >= MAX_FX_PER_ROOM:
				break
			var fx_path: String = selected_fx[_fxi]
			if fx_path == FX_FIREFLIES:
				if fireflies_count >= MAX_FIREFLIES_PER_BIOME or (r_idx - last_firefly_room_idx) <= 1:
					continue
			var pos_x := rng.randf_range(float(x_start + 16), float(x_end - 16))
			var floor_y := _resolve_floor_y_at(pos_x, floor_spans)
			var fx_node := _spawn_room_ambient_fx(fx_path, pos_x, floor_y, r_idx * 7 + _fxi, rng)
			if fx_node != null:
				fx_node.set_meta("fx_path", fx_path)
				fx_node.set_meta("room_id", room_id)
				fx_node.set_meta("room_type", room_type)
				fx_node.set_meta("room_idx", r_idx)
				fx_container.add_child(fx_node)
				room_fx_count += 1
				total_fx += 1
				if fx_path == FX_FIREFLIES:
					fireflies_count += 1
					last_firefly_room_idx = r_idx

		room_fx_counts[room_id] = room_fx_count

	return {
		"props_count": total_props,
		"floor_props_count": total_floor_props,
		"fx_count": total_fx,
		"fireflies_count": fireflies_count,
		"room_fx_counts": room_fx_counts,
		"room_prop_counts": room_prop_counts,
	}


static func _collect_room_prop_anchors(
	rng: RandomNumberGenerator,
	x_min: float,
	x_max: float,
	braziers: Array,
	platforms: Array
) -> Array[float]:
	var anchors: Array[float] = []
	# 1. Near left & right architectural wall corners
	anchors.append(clampf(x_min + rng.randf_range(4.0, 26.0), x_min, x_max))
	anchors.append(clampf(x_max - rng.randf_range(4.0, 26.0), x_min, x_max))
	# 2. Around Braziers inside this room
	for b in braziers:
		if b is Dictionary and b.get("pos", null) is Vector2:
			var bx := (b["pos"] as Vector2).x
			if bx >= x_min and bx <= x_max:
				var side := -1.0 if rng.randf() < 0.5 else 1.0
				anchors.append(clampf(bx + side * rng.randf_range(28.0, 40.0), x_min, x_max))
	# 3. Near platform edges inside this room
	for plat in platforms:
		if plat is Dictionary:
			var p_left := float(int(plat.get("col_start", 0)) * 16)
			var p_right := float((int(plat.get("col_end", 0)) + 1) * 16)
			if p_left >= x_min and p_left <= x_max:
				anchors.append(clampf(p_left + rng.randf_range(-8.0, 12.0), x_min, x_max))
			if p_right >= x_min and p_right <= x_max:
				anchors.append(clampf(p_right + rng.randf_range(-12.0, 8.0), x_min, x_max))
	return anchors


static func _is_floor_x_clear(cand: float, reserved_x: Array[float], used_x: Array[float], min_gap: float) -> bool:
	for rx in reserved_x:
		if absf(cand - rx) < min_gap:
			return false
	for ux in used_x:
		if absf(cand - ux) < min_gap:
			return false
	return true


static func _spawn_room_ambient_fx(
	fx_path: String,
	pos_x: float,
	floor_y: float,
	seed_idx: int,
	rng: RandomNumberGenerator
) -> AnimatedSprite2D:
	var cfg: Dictionary = {
		"facing": 1 if rng.randf() < 0.5 else -1,
		"random_start_frame": true,
		"start_frame_seed": seed_idx * 13 + rng.randi_range(0, 31),
	}
	var pos_y := floor_y

	match fx_path:
		FX_FOG:
			cfg["scale"] = Vector2(0.95, 0.72)
			cfg["z_index"] = 2
			cfg["unshaded"] = true
			cfg["modulate"] = Color(0.75, 0.82, 0.92, 0.24)
			pos_y = floor_y + 4.0
		FX_GOD_RAYS:
			cfg["scale"] = Vector2(0.85, 0.95)
			cfg["z_index"] = 2
			cfg["additive"] = true
			cfg["modulate"] = Color(0.68, 0.80, 1.0, 0.20)
			pos_y = 212.0
		FX_DRIP:
			cfg["scale"] = 0.55
			cfg["z_index"] = -1
			cfg["modulate"] = Color(0.80, 0.90, 1.0, 0.80)
			pos_y = 84.0
		FX_SPORE_BURST:
			cfg["scale"] = 0.45
			cfg["z_index"] = -1
			cfg["unshaded"] = true
			cfg["ambient_repeat"] = true
			cfg["repeat_seed"] = float(seed_idx) * 0.73
			cfg["modulate"] = Color(0.65, 1.0, 0.80, 0.70)
			pos_y = floor_y
		FX_BAT:
			cfg["scale"] = 0.45
			cfg["z_index"] = -1
			cfg["modulate"] = Color(0.85, 0.85, 0.92, 0.88)
			pos_y = rng.randf_range(64.0, 92.0)
		FX_FIREFLIES:
			cfg["scale"] = Vector2(0.85, 0.75)
			cfg["z_index"] = 2
			cfg["unshaded"] = true
			cfg["modulate"] = Color(1.0, 0.86, 0.55, rng.randf_range(0.40, 0.48))
			cfg["speed_scale"] = rng.randf_range(0.60, 0.70)
			pos_y = floor_y - 10.0
		FX_SPIRIT_FLAME:
			cfg["scale"] = 0.48
			cfg["z_index"] = -1
			cfg["unshaded"] = true
			cfg["modulate"] = Color(0.90, 0.95, 1.0, 0.85)
			pos_y = floor_y
		FX_WISP:
			cfg["scale"] = 0.48
			cfg["z_index"] = 2
			cfg["unshaded"] = true
			cfg["modulate"] = Color(0.70, 0.95, 1.0, 0.82)
			pos_y = rng.randf_range(154.0, 198.0)
		FX_GHOST:
			cfg["scale"] = 0.52
			cfg["z_index"] = -1
			cfg["unshaded"] = true
			cfg["modulate"] = Color(0.80, 0.88, 1.0, 0.58)
			pos_y = floor_y - 4.0
		FX_SHADOW_TENDRILS:
			cfg["scale"] = 0.48
			cfg["z_index"] = -1
			cfg["ambient_repeat"] = true
			cfg["repeat_seed"] = float(seed_idx) * 0.91
			cfg["modulate"] = Color(0.85, 0.78, 0.95, 0.80)
			pos_y = floor_y
		FX_GRASPING_HANDS:
			cfg["scale"] = 0.48
			cfg["z_index"] = -1
			cfg["ambient_repeat"] = true
			cfg["repeat_seed"] = float(seed_idx) * 1.13
			cfg["modulate"] = Color(0.95, 0.72, 0.65, 0.82)
			pos_y = floor_y

	var spr := create_fx_sprite(fx_path, cfg)
	if spr == null:
		return null
	spr.name = "Fx_%s_%d" % [fx_path.get_file().get_basename(), seed_idx]
	spr.position = Vector2(pos_x, pos_y)
	return spr


static func _collect_reserved_x_positions(layout: Dictionary) -> Array[float]:
	var out: Array[float] = []
	var spawns: Dictionary = layout.get("spawns", {})
	var p_spawn: Variant = spawns.get("player_spawn", null)
	if p_spawn is Vector2:
		out.append((p_spawn as Vector2).x)
	var exit_pos: Variant = spawns.get("exit_gate", null)
	if exit_pos is Vector2 and (exit_pos as Vector2) != Vector2.ZERO:
		out.append((exit_pos as Vector2).x)
	var shop_pos: Variant = spawns.get("shop_npc", null)
	if shop_pos is Vector2 and (shop_pos as Vector2) != Vector2.ZERO:
		out.append((shop_pos as Vector2).x)
	var mut_pos: Variant = spawns.get("mutation_altar", null)
	if mut_pos is Vector2 and (mut_pos as Vector2) != Vector2.ZERO:
		out.append((mut_pos as Vector2).x)

	for list_key in ["braziers", "doors", "rune_switches", "secret_walls", "chests", "ember_grates", "lore_tablets"]:
		for item in spawns.get(list_key, []):
			if item is Dictionary and item.get("pos", null) is Vector2:
				out.append((item["pos"] as Vector2).x)
	return out


static func _pick_clear_floor_x(
	rng: RandomNumberGenerator,
	x_min: float,
	x_max: float,
	reserved_x: Array[float],
	used_x: Array[float],
	min_gap: float
) -> float:
	if x_max <= x_min:
		return -1.0
	for _attempt in range(10):
		var cand := rng.randf_range(x_min, x_max)
		var ok := true
		for rx in reserved_x:
			if absf(cand - rx) < min_gap:
				ok = false
				break
		if ok:
			for ux in used_x:
				if absf(cand - ux) < min_gap:
					ok = false
					break
		if ok:
			return cand
	return -1.0


static func _pick_non_window_x(
	rng: RandomNumberGenerator,
	x_min: float,
	x_max: float,
	windows: Array
) -> float:
	if x_max <= x_min:
		return x_min
	for _attempt in range(8):
		var cand := rng.randf_range(x_min, x_max)
		var in_win := false
		for w_pos in windows:
			if w_pos is Vector2i:
				var wx0 := float((w_pos as Vector2i).x * 16 - 16)
				var wx1 := float((w_pos as Vector2i).x * 16 + 64)
				if cand >= wx0 and cand <= wx1:
					in_win = true
					break
		if not in_win:
			return cand
	return (x_min + x_max) * 0.5


static func _resolve_floor_y_at(x_px: float, floor_spans: Array) -> float:
	var col := int(floor(x_px / 16.0))
	for span in floor_spans:
		if span is Dictionary:
			if col >= int(span.get("col_start", 0)) and col <= int(span.get("col_end", 0)):
				return float(int(span.get("row", 16)) * 16)
	return 256.0


static func _get_unshaded_material() -> CanvasItemMaterial:
	if _mat_unshaded == null:
		_mat_unshaded = CanvasItemMaterial.new()
		_mat_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _mat_unshaded


static func _get_additive_material() -> CanvasItemMaterial:
	if _mat_additive == null:
		_mat_additive = CanvasItemMaterial.new()
		_mat_additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_mat_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _mat_additive
