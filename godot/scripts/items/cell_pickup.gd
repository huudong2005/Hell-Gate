extends Area2D

## Hạt Hồn Lam (CellPickup) dropped by enemies, elite, boss, and secret chests.
## Scatters on spawn, rests on floor, magnetizes to Player within 48 px,
## and calls RunManager.add_run_cells(cell_value) on collection.

const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")
const _AtmosphereFxBuilder := preload("res://scripts/art/atmosphere_fx_builder.gd")
const CELL_ORB_TEX := "res://art/cell_orb.png"
const FX_COLLECT_BURST_JSON := "res://fx/collect-burst.json"

@export var cell_value: int = 1
@export var magnet_radius: float = 48.0
@export var pickup_radius: float = 12.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var glow_light: PointLight2D = $GlowLight

var _vel: Vector2 = Vector2.ZERO
var _floor_y: float = INF
var _age: float = 0.0
var _collected: bool = false
var _magnetized: bool = false


func _ready() -> void:
	add_to_group("cell_pickups")
	_ensure_temp_texture()
	body_entered.connect(_on_body_entered)


func configure(value: int, initial_vel: Vector2 = Vector2.ZERO, floor_y: float = INF) -> void:
	cell_value = maxi(1, value)
	_vel = initial_vel
	_floor_y = floor_y


func _ensure_temp_texture() -> void:
	if sprite == null:
		return
	var tex := load(CELL_ORB_TEX) as Texture2D
	if tex != null:
		sprite.texture = tex
		sprite.hframes = 4
		sprite.vframes = 1
		sprite.centered = true
		sprite.frame = 0


func _physics_process(delta: float) -> void:
	if _collected:
		return

	_age += delta
	var player := _find_player()
	if player != null and _age >= 0.14:
		var target_pos := player.global_position + Vector2(0.0, -14.0)
		var dist := global_position.distance_to(target_pos)
		if dist <= pickup_radius:
			_collect()
			return
		if dist <= magnet_radius or _magnetized:
			_magnetized = true
			var dir := (target_pos - global_position).normalized()
			var pull_speed := lerpf(150.0, 290.0, clampf(1.0 - dist / maxf(1.0, magnet_radius), 0.0, 1.0))
			global_position += dir * pull_speed * delta
			return

	# Scatter physics before resting near floor
	if global_position.y < _floor_y or _vel.y < 0.0:
		_vel.y = minf(260.0, _vel.y + 520.0 * delta)
		global_position += _vel * delta
		if _floor_y < INF and global_position.y >= _floor_y - 4.0:
			global_position.y = _floor_y - 4.0
			_vel.x *= 0.45
			_vel.y = -absf(_vel.y) * 0.25 if absf(_vel.y) > 40.0 else 0.0
	else:
		_vel.x = move_toward(_vel.x, 0.0, 220.0 * delta)
		global_position.x += _vel.x * delta

	if sprite != null:
		sprite.position.y = sin(_age * 5.0 + global_position.x * 0.1) * 1.5
		if sprite.hframes >= 4:
			sprite.frame = int(_age * 10.0) % 4


func _find_player() -> Node2D:
	if not is_inside_tree():
		return null
	for node in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			return node as Node2D
	return null


func _on_body_entered(body: Node) -> void:
	if _collected or _age < 0.12:
		return
	if body != null and body.is_in_group("player"):
		_collect()


func _collect() -> void:
	if _collected:
		return
	_collected = true
	var rm := get_node_or_null("/root/RunManager") if is_inside_tree() else null
	if rm != null and rm.has_method("add_run_cells"):
		rm.call("add_run_cells", cell_value)
	var parent := get_parent()
	if parent != null:
		_AtmosphereFxBuilder.spawn_burst(parent, FX_COLLECT_BURST_JSON, global_position, 1, 0.45, 5)
		var fx := _HitSparksScene.instantiate()
		fx.global_position = global_position
		parent.add_child(fx)
		if fx.has_method("burst"):
			fx.call("burst", "crit", 0.0)
	queue_free()
