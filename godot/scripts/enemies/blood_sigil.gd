extends Node2D

## Ground blood sigil trap placed beneath Player by Blood-Sigil Acolyte.
## Warns for `windup` seconds (radius 28px, or 20px when Torch >= 50%) then bursts for `damage`.

const _SpriteSheetLoader := preload("res://scripts/art/sprite_sheet_loader.gd")
const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")
const SIGIL_JSON_PATH := "res://art/fx_blood_sigil.json"

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var damage: int = 20
var radius: float = 28.0
var windup: float = 0.65
var _elapsed: float = 0.0
var _burst_done: bool = false


func _ready() -> void:
	_SpriteSheetLoader.apply_to_animated_sprite(sprite, SIGIL_JSON_PATH)
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation("warning"):
		sprite.play("warning")


func configure(p_damage: int = 20, p_radius: float = 28.0, p_windup: float = 0.65) -> void:
	damage = p_damage
	radius = p_radius
	windup = maxf(0.15, p_windup)
	if sprite != null:
		var scale_f := clampf(radius / 24.0, 0.75, 1.35)
		sprite.scale = Vector2(scale_f, 1.0)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if not _burst_done:
		if sprite != null:
			var pulse := 0.75 + 0.25 * sin(_elapsed * 20.0)
			sprite.modulate = Color(1.15, pulse, pulse, 1.0)
		if _elapsed >= windup:
			_burst_done = true
			_trigger_burst()
	elif _elapsed >= windup + 0.20:
		queue_free()


func _trigger_burst() -> void:
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation("burst"):
		sprite.modulate = Color.WHITE
		sprite.play("burst")
	var parent := get_parent()
	if parent != null:
		var fx := _HitSparksScene.instantiate()
		fx.global_position = global_position + Vector2(0.0, -8.0)
		parent.add_child(fx)
		if fx.has_method("burst"):
			fx.call("burst", "blood", 0.0)
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			var p := node as Node2D
			if p != null and absf(p.global_position.x - global_position.x) <= radius and absf(p.global_position.y - global_position.y) <= 28.0:
				if p.has_method("receive_hit"):
					p.call("receive_hit", damage, global_position, 135.0)
				break
