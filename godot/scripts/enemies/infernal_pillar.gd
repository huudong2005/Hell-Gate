extends Node2D

## Infernal Flame Pillar hazard used by Obsidian Gatekeeper (LEAP_SLAM) and Boss Azrael (INFERNAL_PILLARS).
## Shows telegraph marker for `warning_duration`, then erupts using res://fx/flame-pillar.json for `active_duration`.

const _PixelfxLoader := preload("res://scripts/pixelfx_loader.gd")
const FLAME_PILLAR_JSON := "res://fx/flame-pillar.json"
const FLAME_PILLAR_PNG := "res://fx/flame-pillar.png"

@onready var telegraph_bar: ColorRect = $TelegraphBar
@onready var fx_sprite: AnimatedSprite2D = $FlameFxSprite
@onready var hit_area: Area2D = $HitArea
@onready var hit_shape: CollisionShape2D = $HitArea/CollisionShape2D

var damage: int = 26
var warning_duration: float = 0.60
var active_duration: float = 0.35
var pillar_size: Vector2 = Vector2(28.0, 110.0)
var fx_scale: float = 0.55

var _elapsed: float = 0.0
var _erupted: bool = false
var _hit_player: bool = false


func _ready() -> void:
	if fx_sprite != null:
		fx_sprite.visible = false
		_PixelfxLoader.load_into_animated_sprite(fx_sprite, FLAME_PILLAR_JSON, FLAME_PILLAR_PNG)
		fx_sprite.scale = Vector2(fx_scale, fx_scale)
	if hit_shape != null and hit_shape.shape is RectangleShape2D:
		var r := RectangleShape2D.new()
		r.size = pillar_size
		hit_shape.shape = r
		hit_shape.position = Vector2(0.0, -pillar_size.y * 0.5)
	if telegraph_bar != null:
		telegraph_bar.position = Vector2(-pillar_size.x * 0.5, -4.0)
		telegraph_bar.size = Vector2(pillar_size.x, 4.0)
		telegraph_bar.visible = warning_duration > 0.0


func configure(p_damage: int = 26, p_warning: float = 0.60, p_active: float = 0.35, p_size: Vector2 = Vector2(28.0, 110.0), p_fx_scale: float = 0.55) -> void:
	damage = p_damage
	warning_duration = maxf(0.0, p_warning)
	active_duration = maxf(0.15, p_active)
	pillar_size = p_size
	fx_scale = p_fx_scale
	if is_inside_tree():
		if fx_sprite != null:
			fx_sprite.scale = Vector2(fx_scale, fx_scale)
		if hit_shape != null and hit_shape.shape is RectangleShape2D:
			var r := RectangleShape2D.new()
			r.size = pillar_size
			hit_shape.shape = r
			hit_shape.position = Vector2(0.0, -pillar_size.y * 0.5)
		if telegraph_bar != null:
			telegraph_bar.position = Vector2(-pillar_size.x * 0.5, -4.0)
			telegraph_bar.size = Vector2(pillar_size.x, 4.0)
			telegraph_bar.visible = warning_duration > 0.0


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if not _erupted:
		if telegraph_bar != null:
			var pulse := 0.5 + 0.5 * sin(_elapsed * 24.0)
			telegraph_bar.color = Color(0.95, 0.25, 0.18, lerpf(0.45, 0.95, pulse))
		if _elapsed >= warning_duration:
			_erupted = true
			if telegraph_bar != null:
				telegraph_bar.visible = false
			if fx_sprite != null:
				fx_sprite.visible = true
				fx_sprite.frame = 0
				fx_sprite.speed_scale = 1.6
				fx_sprite.play()
			_check_hit_player()
	else:
		_check_hit_player()
		if _elapsed >= warning_duration + active_duration:
			queue_free()


func _check_hit_player() -> void:
	if _hit_player or hit_area == null:
		return
	for area in hit_area.get_overlapping_areas():
		var p := area.get_parent() as Node2D
		if p != null and p.is_in_group("player") and p.has_method("receive_hit"):
			if bool(p.call("receive_hit", damage, global_position, 155.0)):
				_hit_player = true
				return
	for body in hit_area.get_overlapping_bodies():
		if body is Node2D and body.is_in_group("player") and body.has_method("receive_hit"):
			if bool(body.call("receive_hit", damage, global_position, 155.0)):
				_hit_player = true
				return
