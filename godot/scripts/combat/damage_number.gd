extends Node2D

## Floating pixel-crisp damage number spawned on hit (unshaded so readable in dark).

@onready var label: Label = $Label

var _velocity: Vector2 = Vector2(0.0, -52.0)
var _elapsed: float = 0.0
var _lifetime: float = 0.65
var _start_scale: float = 1.25


func setup(amount: int, is_crit: bool = false, is_player_damage: bool = false, is_light_bonus: bool = false) -> void:
	if label == null:
		return

	var text_str := str(amount)
	var col := Color(0.949, 0.965, 0.980, 1.0) # #f2f6fa
	var font_size := 8

	if is_player_damage:
		text_str = "-%d" % amount
		col = Color(0.878, 0.235, 0.235, 1.0) # #e03c3c
		font_size = 9
		_start_scale = 1.3
	elif is_crit:
		text_str = "%d!" % amount
		col = Color(1.0, 0.761, 0.239, 1.0) # #ffc23d
		font_size = 10
		_start_scale = 1.45
	elif is_light_bonus:
		col = Color(1.0, 0.72, 0.35, 1.0)
		font_size = 9

	label.text = text_str
	label.add_theme_color_override("font_color", col)
	label.add_theme_font_size_override("font_size", font_size)
	scale = Vector2(_start_scale, _start_scale)

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_velocity = Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-58.0, -44.0))


func setup_text(text_str: String, col: Color = Color(1.0, 0.761, 0.239, 1.0), font_size: int = 9) -> void:
	if label == null:
		return
	label.text = text_str
	label.add_theme_color_override("font_color", col)
	label.add_theme_font_size_override("font_size", font_size)
	_start_scale = 1.35
	_lifetime = 0.85
	scale = Vector2(_start_scale, _start_scale)
	_velocity = Vector2(0.0, -42.0)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _lifetime:
		queue_free()
		return

	_velocity.y += 145.0 * delta
	position += _velocity * delta

	var pop_t := clampf(_elapsed / 0.12, 0.0, 1.0)
	var s := lerpf(_start_scale, 1.0, pop_t)
	scale = Vector2(s, s)

	var fade_start := _lifetime - 0.24
	if _elapsed > fade_start:
		modulate.a = clampf(1.0 - (_elapsed - fade_start) / 0.24, 0.0, 1.0)
