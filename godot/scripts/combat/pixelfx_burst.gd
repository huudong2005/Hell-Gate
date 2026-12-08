extends AnimatedSprite2D

## One-shot self-freeing Pixelfx AnimatedSprite2D burst (unshaded).
## Caches parsed SpriteFrames & pivot metadata by json_path for zero-hitch playback.

const _PixelfxLoader := preload("res://scripts/pixelfx_loader.gd")

static var _spec_cache: Dictionary = {}
static var _frames_cache: Dictionary = {}


func play_fx(json_path: String, facing: int = 1, scale_factor: float = 1.0) -> void:
	var spec := _get_or_load_spec(json_path)
	if not bool(spec.get("ok", false)):
		queue_free()
		return
	var frames: SpriteFrames = _frames_cache.get(json_path, null)
	if frames == null:
		queue_free()
		return

	sprite_frames = frames
	var anim_name := str(spec.get("anim_name", "default"))
	centered = true
	flip_h = facing < 0
	scale = Vector2(scale_factor, scale_factor)
	offset = _PixelfxLoader.compute_offset_for_pivot(
		spec["frame_size"],
		spec["pivot"],
		facing,
		true
	)
	if not animation_finished.is_connected(_on_finished):
		animation_finished.connect(_on_finished)
	play(anim_name)


static func _get_or_load_spec(json_path: String) -> Dictionary:
	if _spec_cache.has(json_path) and _frames_cache.has(json_path):
		return _spec_cache[json_path]

	var spec := _PixelfxLoader.load_spec_from_file(json_path)
	if not bool(spec.get("ok", false)):
		return spec
	var img_name := str(spec.get("image", ""))
	var tex_path := json_path.get_base_dir().path_join(img_name)
	var tex := load(tex_path) as Texture2D
	if tex == null:
		return {"ok": false, "error": "Texture not found: %s" % tex_path}
	var frames := _PixelfxLoader.build_sprite_frames(spec, tex, str(spec.get("anim_name", "default")))
	if frames == null:
		return {"ok": false, "error": "Failed to build SpriteFrames."}
	frames.set_animation_loop(str(spec.get("anim_name", "default")), false)

	_spec_cache[json_path] = spec
	_frames_cache[json_path] = frames
	return spec


func _on_finished() -> void:
	queue_free()
