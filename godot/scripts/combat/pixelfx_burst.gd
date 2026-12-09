extends AnimatedSprite2D

## One-shot self-freeing Pixelfx AnimatedSprite2D burst (unshaded).
## Caches parsed SpriteFrames & pivot metadata by json_path for zero-hitch playback.

const _PixelfxLoader := preload("res://scripts/pixelfx_loader.gd")
const _AtmosphereFxBuilder := preload("res://scripts/art/atmosphere_fx_builder.gd")


func play_fx(json_path: String, facing: int = 1, scale_factor: float = 1.0) -> void:
	var entry := _AtmosphereFxBuilder.get_cached_fx(json_path)
	if not bool(entry.get("ok", false)):
		queue_free()
		return
	var spec: Dictionary = entry.get("spec", {})
	var frames: SpriteFrames = entry.get("frames", null)
	if frames == null or not bool(spec.get("ok", false)):
		queue_free()
		return

	var anim_name := str(entry.get("anim_name", spec.get("anim_name", "default")))
	if frames.get_animation_loop(anim_name):
		frames = frames.duplicate(false) as SpriteFrames
		frames.set_animation_loop(anim_name, false)

	sprite_frames = frames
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


func _on_finished() -> void:
	queue_free()
