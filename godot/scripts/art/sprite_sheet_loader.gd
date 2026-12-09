class_name SpriteSheetLoader
extends RefCounted

## Pure JSON sprite sheet loader for Hell Gate Art Pass & Biome 3 assets.
## Reads designer-generated .json metadata (frame_size, pivot, offset, animations)
## and builds SpriteFrames cleanly while keeping a safe fallback path.


static func load_json_dict(json_path: String) -> Dictionary:
	if json_path.is_empty() or not FileAccess.file_exists(json_path):
		return {"ok": false, "error": "JSON file not found: %s" % json_path, "data": {}}
	var f := FileAccess.open(json_path, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "Failed to open JSON: %s" % json_path, "data": {}}
	var json := JSON.new()
	var err := json.parse(f.get_as_text())
	if err != OK or not (json.data is Dictionary):
		return {"ok": false, "error": "Invalid JSON in %s" % json_path, "data": {}}
	return {"ok": true, "error": "", "data": json.data}


static func compute_offset(frame_size: Vector2i, pivot: Vector2) -> Vector2:
	return Vector2(float(frame_size.x) * 0.5 - pivot.x, float(frame_size.y) * 0.5 - pivot.y)


static func build_sprite_frames_from_json(json_path: String, texture_override: Texture2D = null) -> Dictionary:
	var loaded := load_json_dict(json_path)
	if not bool(loaded.get("ok", false)):
		return {"ok": false, "error": loaded.get("error", ""), "frames": null}

	var data: Dictionary = loaded["data"]
	var fs_raw: Variant = data.get("frame_size", [48, 48])
	var frame_size := Vector2i(48, 48)
	if fs_raw is Array and (fs_raw as Array).size() >= 2:
		frame_size = Vector2i(maxi(1, int(fs_raw[0])), maxi(1, int(fs_raw[1])))

	var piv_raw: Variant = data.get("pivot", [float(frame_size.x) * 0.5, float(frame_size.y) - 2.0])
	var pivot := Vector2(float(frame_size.x) * 0.5, float(frame_size.y) - 2.0)
	if piv_raw is Array and (piv_raw as Array).size() >= 2:
		pivot = Vector2(float(piv_raw[0]), float(piv_raw[1]))

	var offset := compute_offset(frame_size, pivot)
	var off_raw: Variant = data.get("offset", null)
	if off_raw is Array and (off_raw as Array).size() >= 2:
		offset = Vector2(float(off_raw[0]), float(off_raw[1]))

	var anims_raw: Variant = data.get("animations", null)
	if not (anims_raw is Dictionary) or (anims_raw as Dictionary).is_empty():
		return {"ok": false, "error": "Missing 'animations' in %s" % json_path, "frames": null}

	var tex_cache: Dictionary = {}
	var base_dir := json_path.get_base_dir()
	var default_tex := texture_override
	if default_tex == null:
		var top_image_name := str(data.get("image", ""))
		if not top_image_name.is_empty():
			var top_res := _load_cached_texture(base_dir.path_join(top_image_name), tex_cache)
			if not bool(top_res.get("ok", false)):
				return {"ok": false, "error": top_res.get("error", ""), "frames": null}
			default_tex = top_res["texture"] as Texture2D

	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")

	var anims_dict: Dictionary = anims_raw
	for anim_name_var in anims_dict.keys():
		var anim_name := str(anim_name_var)
		var cfg_var: Variant = anims_dict[anim_name_var]
		if not (cfg_var is Dictionary):
			continue
		var cfg: Dictionary = cfg_var

		var anim_tex := texture_override
		if anim_tex == null:
			var anim_image := str(cfg.get("image", ""))
			if not anim_image.is_empty():
				var anim_res := _load_cached_texture(base_dir.path_join(anim_image), tex_cache)
				if not bool(anim_res.get("ok", false)):
					return {"ok": false, "error": anim_res.get("error", ""), "frames": null}
				anim_tex = anim_res["texture"] as Texture2D
			else:
				anim_tex = default_tex
		if anim_tex == null:
			return {"ok": false, "error": "Missing 'image' in %s (animation '%s')" % [json_path, anim_name], "frames": null}

		var row := int(cfg.get("row", 0))
		var col_start := int(cfg.get("col_start", 0))
		var count := maxi(1, int(cfg.get("frames", cfg.get("cols", 1))))
		var fps := float(cfg.get("fps", 8.0))
		var loop := bool(cfg.get("loop", true))

		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, fps)
		frames.set_animation_loop(anim_name, loop)
		for c in range(col_start, col_start + count):
			var atlas := AtlasTexture.new()
			atlas.atlas = anim_tex
			atlas.region = Rect2(c * frame_size.x, row * frame_size.y, frame_size.x, frame_size.y)
			frames.add_frame(anim_name, atlas)

	return {
		"ok": true,
		"error": "",
		"frames": frames,
		"frame_size": frame_size,
		"pivot": pivot,
		"offset": offset,
		"animations": anims_dict.duplicate(true),
	}


static func _load_cached_texture(tex_path: String, tex_cache: Dictionary) -> Dictionary:
	if tex_cache.has(tex_path):
		return {"ok": true, "error": "", "texture": tex_cache[tex_path]}
	if not ResourceLoader.exists(tex_path):
		return {"ok": false, "error": "Missing texture %s" % tex_path, "texture": null}
	var tex := load(tex_path) as Texture2D
	if tex == null:
		return {"ok": false, "error": "Failed to load texture %s" % tex_path, "texture": null}
	tex_cache[tex_path] = tex
	return {"ok": true, "error": "", "texture": tex}


static func apply_to_animated_sprite(
	sprite: AnimatedSprite2D,
	json_path: String,
	texture_override: Texture2D = null
) -> Dictionary:
	if sprite == null:
		return {"ok": false, "error": "AnimatedSprite2D is null", "frames": null}
	var res := build_sprite_frames_from_json(json_path, texture_override)
	if not bool(res.get("ok", false)):
		return res
	sprite.sprite_frames = res["frames"]
	sprite.centered = true
	sprite.offset = res["offset"]
	return res
