extends PointLight2D

## Hiệu ứng ánh sáng đuốc lập lòe cho PointLight2D (GĐ0 + GĐ1).
## Hỗ trợ 3 ngưỡng tài nguyên Đuốc trong GAME-DESIGN.md:
## - STRONG (50%..100%): Sáng mạnh, bán kính ~112px (texture_scale = 1.75), energy = 1.35.
## - DIM    (1%..49%):   Thu hẹp tuyến tính 88px -> 48px, energy 1.15 -> 0.55, lập lòe gắt yếu dần.
## - OUT    (0%):        Tắt nguồn sáng đuốc (energy = 0), giảm ambient CanvasModulate tối hơn (#141926).

enum TorchTier {
	OUT = 0,
	DIM = 1,
	STRONG = 2,
}

const AMBIENT_STRONG := Color(0.227451, 0.27451, 0.388235, 1.0) # #3a4663
const AMBIENT_DIM_HIGH := Color(0.196078, 0.235294, 0.337255, 1.0) # #323c56
const AMBIENT_DIM_LOW := Color(0.14902, 0.180392, 0.258824, 1.0) # #262e42
const AMBIENT_OUT := Color(0.0784314, 0.0980392, 0.14902, 1.0) # #141926

const BIOME2_AMBIENT_STRONG := Color(0.219608, 0.192157, 0.301961, 1.0) # #38314d
const BIOME2_AMBIENT_OUT := Color(0.109804, 0.0705882, 0.0941176, 1.0) # #1c1218
const BIOME3_AMBIENT_STRONG := Color(0.258824, 0.12549, 0.14902, 1.0) # #422026
const BIOME3_AMBIENT_OUT := Color(0.109804, 0.0431373, 0.0627451, 1.0) # #1c0b10

const LIGHT_COLOR_STRONG := Color(1.0, 0.588235, 0.258824, 1.0) # #ff9642
const LIGHT_COLOR_DIM_LOW := Color(1.0, 0.45, 0.20, 1.0)

@export var use_resource_thresholds: bool = false
@export var use_scene_ambient: bool = true
@export var ambient_strong: Color = AMBIENT_STRONG
@export var ambient_dim_high: Color = AMBIENT_DIM_HIGH
@export var ambient_dim_low: Color = AMBIENT_DIM_LOW
@export var ambient_out: Color = AMBIENT_OUT
@export_range(0.0, 100.0, 0.5) var torch_percent: float = 100.0:
	set(value):
		torch_percent = clampf(value, 0.0, 100.0)
		_refresh_target_profile()

@export var base_energy: float = 1.35
@export var energy_variation: float = 0.16
@export var base_scale: float = 1.65
@export var scale_variation: float = 0.08
@export var flicker_speed: float = 7.5
@export var position_jitter_px: float = 0.6
@export var phase_offset: float = 0.0
@export var transition_speed: float = 8.0

@export var canvas_modulate_path: NodePath = NodePath("")
@export var eye_glow_light_path: NodePath = NodePath("")

var _elapsed: float = 0.0
var _origin: Vector2 = Vector2.ZERO
var _cur_base_energy: float = 1.35
var _cur_base_scale: float = 1.65
var _cur_energy_var: float = 0.16
var _cur_scale_var: float = 0.08
var _cur_flicker_speed: float = 7.5
var _target_profile: Dictionary = {}
var _scene_ambient_captured: bool = false
var _canvas_modulate: CanvasModulate = null:
	set(value):
		_canvas_modulate = value
		_capture_scene_ambient()
var _eye_glow_light: PointLight2D = null


func _ready() -> void:
	_origin = position
	if is_zero_approx(phase_offset):
		phase_offset = fmod(absf(_origin.x * 0.13 + _origin.y * 0.07), TAU)

	if not canvas_modulate_path.is_empty():
		_canvas_modulate = get_node_or_null(canvas_modulate_path) as CanvasModulate
	if not eye_glow_light_path.is_empty():
		_eye_glow_light = get_node_or_null(eye_glow_light_path) as PointLight2D

	_cur_base_energy = base_energy
	_cur_base_scale = base_scale
	_cur_energy_var = energy_variation
	_cur_scale_var = scale_variation
	_cur_flicker_speed = flicker_speed
	_refresh_target_profile(true)


func set_torch_percent(pct: float) -> void:
	use_resource_thresholds = true
	torch_percent = clampf(pct, 0.0, 100.0)


func set_light_origin(new_origin: Vector2) -> void:
	_origin = new_origin


func get_torch_tier() -> int:
	return compute_torch_tier(torch_percent)


func set_ambient_palette(
	p_strong: Color,
	p_out: Color,
	p_dim_high: Color = Color(-1.0, 0.0, 0.0, 0.0),
	p_dim_low: Color = Color(-1.0, 0.0, 0.0, 0.0)
) -> void:
	_scene_ambient_captured = true
	ambient_strong = p_strong
	ambient_out = p_out
	ambient_dim_high = p_strong.lerp(p_out, 0.22) if p_dim_high.r < 0.0 else p_dim_high
	ambient_dim_low = p_strong.lerp(p_out, 0.55) if p_dim_low.r < 0.0 else p_dim_low
	if use_resource_thresholds:
		_refresh_target_profile(true)


func _capture_scene_ambient() -> void:
	if not use_scene_ambient or _scene_ambient_captured or _canvas_modulate == null:
		return
	_scene_ambient_captured = true
	var scene_col := _canvas_modulate.color
	if scene_col.is_equal_approx(AMBIENT_STRONG):
		ambient_strong = AMBIENT_STRONG
		ambient_dim_high = AMBIENT_DIM_HIGH
		ambient_dim_low = AMBIENT_DIM_LOW
		ambient_out = AMBIENT_OUT
	elif scene_col.is_equal_approx(BIOME2_AMBIENT_STRONG):
		ambient_strong = BIOME2_AMBIENT_STRONG
		ambient_out = BIOME2_AMBIENT_OUT
		ambient_dim_high = ambient_strong.lerp(ambient_out, 0.22)
		ambient_dim_low = ambient_strong.lerp(ambient_out, 0.55)
	elif scene_col.is_equal_approx(BIOME3_AMBIENT_STRONG):
		ambient_strong = BIOME3_AMBIENT_STRONG
		ambient_out = BIOME3_AMBIENT_OUT
		ambient_dim_high = ambient_strong.lerp(ambient_out, 0.22)
		ambient_dim_low = ambient_strong.lerp(ambient_out, 0.55)
	else:
		ambient_strong = scene_col
		ambient_out = Color(scene_col.r * 0.38, scene_col.g * 0.36, scene_col.b * 0.38, scene_col.a)
		ambient_dim_high = ambient_strong.lerp(ambient_out, 0.22)
		ambient_dim_low = ambient_strong.lerp(ambient_out, 0.55)
	if use_resource_thresholds:
		_refresh_target_profile(true)


static func compute_torch_tier(pct: float) -> int:
	if pct <= 0.0:
		return TorchTier.OUT
	if pct < 50.0:
		return TorchTier.DIM
	return TorchTier.STRONG


static func compute_torch_profile(
	pct: float,
	p_ambient_strong: Color = AMBIENT_STRONG,
	p_ambient_dim_high: Color = AMBIENT_DIM_HIGH,
	p_ambient_dim_low: Color = AMBIENT_DIM_LOW,
	p_ambient_out: Color = AMBIENT_OUT
) -> Dictionary:
	var clamped := clampf(pct, 0.0, 100.0)
	var tier := compute_torch_tier(clamped)

	if tier == TorchTier.OUT:
		return {
			"tier": TorchTier.OUT,
			"tier_name": "OUT",
			"base_energy": 0.0,
			"base_scale": 0.0,
			"energy_variation": 0.0,
			"scale_variation": 0.0,
			"flicker_speed": 0.0,
			"light_color": LIGHT_COLOR_DIM_LOW,
			"ambient_color": p_ambient_out,
			"eye_glow_energy": 0.55,
		}

	if tier == TorchTier.DIM:
		var u := clampf((clamped - 1.0) / 48.0, 0.0, 1.0)
		return {
			"tier": TorchTier.DIM,
			"tier_name": "DIM",
			"base_energy": lerpf(0.55, 1.15, u),
			"base_scale": lerpf(0.75, 1.375, u), # 48px -> 88px (light_radial 128x128)
			"energy_variation": lerpf(0.32, 0.22, u),
			"scale_variation": lerpf(0.16, 0.11, u),
			"flicker_speed": lerpf(15.0, 12.0, u),
			"light_color": LIGHT_COLOR_DIM_LOW.lerp(LIGHT_COLOR_STRONG, u * 0.75),
			"ambient_color": p_ambient_dim_low.lerp(p_ambient_dim_high, u),
			"eye_glow_energy": lerpf(0.35, 0.15, u),
		}

	return {
		"tier": TorchTier.STRONG,
		"tier_name": "STRONG",
		"base_energy": 1.35,
		"base_scale": 1.75, # ~112px radius (light_radial 128x128)
		"energy_variation": 0.14,
		"scale_variation": 0.06,
		"flicker_speed": 7.5,
		"light_color": LIGHT_COLOR_STRONG,
		"ambient_color": p_ambient_strong,
		"eye_glow_energy": 0.0,
	}


func _refresh_target_profile(snap: bool = false) -> void:
	if not use_resource_thresholds:
		return
	_target_profile = compute_torch_profile(torch_percent, ambient_strong, ambient_dim_high, ambient_dim_low, ambient_out)
	if snap:
		_cur_base_energy = float(_target_profile.get("base_energy", 1.35))
		_cur_base_scale = float(_target_profile.get("base_scale", 1.75))
		_cur_energy_var = float(_target_profile.get("energy_variation", 0.14))
		_cur_scale_var = float(_target_profile.get("scale_variation", 0.06))
		_cur_flicker_speed = float(_target_profile.get("flicker_speed", 7.5))
		color = _target_profile.get("light_color", LIGHT_COLOR_STRONG)
		if _canvas_modulate != null:
			_canvas_modulate.color = _target_profile.get("ambient_color", ambient_strong)


func _process(delta: float) -> void:
	_elapsed += delta

	if use_resource_thresholds:
		if _target_profile.is_empty():
			_refresh_target_profile(true)
		var smooth := clampf(delta * transition_speed, 0.0, 1.0)
		_cur_base_energy = lerpf(_cur_base_energy, float(_target_profile["base_energy"]), smooth)
		_cur_base_scale = lerpf(_cur_base_scale, float(_target_profile["base_scale"]), smooth)
		_cur_energy_var = lerpf(_cur_energy_var, float(_target_profile["energy_variation"]), smooth)
		_cur_scale_var = lerpf(_cur_scale_var, float(_target_profile["scale_variation"]), smooth)
		_cur_flicker_speed = lerpf(_cur_flicker_speed, float(_target_profile["flicker_speed"]), smooth)
		color = color.lerp(_target_profile["light_color"], smooth)

		if _canvas_modulate != null:
			_canvas_modulate.color = _canvas_modulate.color.lerp(_target_profile["ambient_color"], smooth)

		if _eye_glow_light != null:
			var target_eye := float(_target_profile["eye_glow_energy"])
			_eye_glow_light.energy = lerpf(_eye_glow_light.energy, target_eye, smooth)
			_eye_glow_light.enabled = _eye_glow_light.energy > 0.01

		if _cur_base_energy <= 0.01 and float(_target_profile["base_energy"]) <= 0.0:
			energy = 0.0
			texture_scale = 0.01
			enabled = false
			return
		enabled = true
	else:
		_cur_base_energy = base_energy
		_cur_base_scale = base_scale
		_cur_energy_var = energy_variation
		_cur_scale_var = scale_variation
		_cur_flicker_speed = flicker_speed

	var t := _elapsed * _cur_flicker_speed + phase_offset
	var wave_a := sin(t)
	var wave_b := sin(t * 2.37 + 1.1)
	var wave_c := sin(t * 5.13 + 2.7)
	var pulse := wave_a * 0.50 + wave_b * 0.32 + wave_c * 0.18

	# Thêm nhịp sụt lửa nhẹ khi ở ngưỡng Mờ (1..49%)
	if use_resource_thresholds and get_torch_tier() == TorchTier.DIM:
		var sputter := minf(0.0, sin(t * 1.43) + 0.55) * 0.5
		pulse += sputter

	energy = maxf(0.05, _cur_base_energy + pulse * _cur_energy_var)
	texture_scale = maxf(0.1, _cur_base_scale + (wave_a * 0.6 + wave_b * 0.4) * _cur_scale_var)

	if position_jitter_px > 0.0:
		var jx := sin(t * 1.73 + 0.4) * position_jitter_px
		var jy := cos(t * 2.11 + 1.9) * position_jitter_px * 0.65
		position = _origin + Vector2(jx, jy)
