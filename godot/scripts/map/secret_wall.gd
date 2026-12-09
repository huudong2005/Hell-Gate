extends StaticBody2D

## Breakable SecretWall hiding SECRET room entrance.
## Reveals glowing jade cracks (#5ef2d6) when Player is within 64 px with Torch >= 50% (STRONG).
## Breaks on weapon melee or crossbow bolt hit (take_hit).

signal broken(wall_id: String)

const _HitSparksScene := preload("res://scenes/combat/HitSparks.tscn")
const TILESET_TEX := "res://art/prison_tileset.png"
const CATACOMBS_TILESET_TEX := "res://art/catacombs_tileset.png"
const INFERNAL_TILESET_TEX := "res://art/infernal_tileset.png"
const SECRET_WALL_TEX := "res://art/secret_wall_crack.png"

@export var wall_id: String = "secret_wall_1"
@export var max_hp: int = 2
@export var wall_height_px: float = 80.0
@export var reveal_radius_px: float = 64.0

@onready var col_shape: CollisionShape2D = $CollisionShape2D
@onready var hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var blocks_holder: Node2D = $BlocksHolder
@onready var crack_overlay: Node2D = $CrackOverlay
@onready var reveal_light: PointLight2D = $RevealLight

var hp: int = 2
var is_broken: bool = false
var is_cracks_revealed: bool = false
var _elapsed: float = 0.0
var _shake_timer: float = 0.0
var _crack_sprite: Sprite2D = null


func _ready() -> void:
	add_to_group("secret_walls")
	add_to_group("hittables")
	hp = max_hp
	_build_visuals()
	_sync_reveal_visuals(false)


func configure(p_wall_id: String, p_height_px: float = 80.0) -> void:
	wall_id = p_wall_id
	wall_height_px = p_height_px
	if is_inside_tree():
		_build_visuals()


func _build_visuals() -> void:
	if col_shape != null and col_shape.shape is RectangleShape2D:
		(col_shape.shape as RectangleShape2D).size = Vector2(16.0, wall_height_px)
		col_shape.position = Vector2(0.0, -wall_height_px * 0.5)
	if hurt_shape != null and hurt_shape.shape is RectangleShape2D:
		(hurt_shape.shape as RectangleShape2D).size = Vector2(20.0, wall_height_px)
		hurt_shape.position = Vector2(0.0, -wall_height_px * 0.5)

	var tileset_path := TILESET_TEX
	var rm := get_node_or_null("/root/RunManager") if is_inside_tree() else null
	if rm != null:
		var bid := int(rm.get("current_biome"))
		if bid == 2:
			tileset_path = CATACOMBS_TILESET_TEX
		elif bid == 3:
			tileset_path = INFERNAL_TILESET_TEX
	var tex := load(tileset_path) as Texture2D
	var crack_tex := load(SECRET_WALL_TEX) as Texture2D
	if blocks_holder != null:
		for ch in blocks_holder.get_children():
			ch.queue_free()
		_crack_sprite = null
		if crack_tex != null:
			_crack_sprite = Sprite2D.new()
			_crack_sprite.texture = crack_tex
			_crack_sprite.hframes = 3
			_crack_sprite.vframes = 1
			_crack_sprite.frame = 0
			_crack_sprite.centered = true
			_crack_sprite.offset = Vector2(0.0, -24.0)
			blocks_holder.add_child(_crack_sprite)
		if tex != null and wall_height_px > 48.0:
			var top_rows := int(round((wall_height_px - 48.0) / 16.0))
			for i in range(top_rows):
				var spr := Sprite2D.new()
				var atlas := AtlasTexture.new()
				atlas.atlas = tex
				atlas.region = Rect2(16 if i % 2 == 0 else 64, 16, 16, 16)
				spr.texture = atlas
				spr.position = Vector2(0.0, -56.0 - float(i) * 16.0)
				blocks_holder.add_child(spr)

	if crack_overlay != null:
		for ch in crack_overlay.get_children():
			ch.queue_free()
		crack_overlay.visible = false


func _process(delta: float) -> void:
	if is_broken:
		return
	_elapsed += delta
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		if blocks_holder != null:
			blocks_holder.position.x = sin(_elapsed * 60.0) * 1.5
	elif blocks_holder != null:
		blocks_holder.position.x = 0.0

	var reveal := should_reveal_cracks()
	_sync_reveal_visuals(reveal)


func should_reveal_cracks() -> bool:
	if is_broken or not is_inside_tree():
		return false
	var rm := get_node_or_null("/root/RunManager")
	if rm == null:
		return false
	if int(rm.call("get_torch_tier")) != 2: # TorchTier.STRONG (>= 50%)
		return false
	for node in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			var p := node as Node2D
			if p != null and global_position.distance_to(p.global_position) <= reveal_radius_px + 16.0:
				return true
	return false


func _sync_reveal_visuals(reveal: bool) -> void:
	is_cracks_revealed = reveal
	if _crack_sprite != null:
		if hp < max_hp:
			_crack_sprite.frame = 2
		elif reveal:
			_crack_sprite.frame = 1
		else:
			_crack_sprite.frame = 0
	if reveal_light != null:
		reveal_light.enabled = reveal
		reveal_light.energy = 0.65 + 0.25 * sin(_elapsed * 5.0) if reveal else 0.0


func take_hit(hit_info: Dictionary = {}) -> Dictionary:
	if is_broken:
		return {"hit": false, "damage": 0, "killed": false}

	var raw_dmg := int(hit_info.get("damage", 10))
	var dmg_steps := 2 if (raw_dmg >= 28 or bool(hit_info.get("interrupts_windup", false))) else 1
	hp = maxi(0, hp - dmg_steps)
	_shake_timer = 0.14
	_spawn_sparks("dust")

	if hp <= 0:
		_break_wall()
		return {"hit": true, "damage": dmg_steps, "killed": true}
	return {"hit": true, "damage": dmg_steps, "killed": false}


func _break_wall() -> void:
	if is_broken:
		return
	is_broken = true
	if col_shape != null:
		col_shape.set_deferred("disabled", true)
	if hurt_shape != null:
		hurt_shape.set_deferred("disabled", true)
	if blocks_holder != null:
		blocks_holder.visible = false
	if crack_overlay != null:
		crack_overlay.visible = false
	if reveal_light != null:
		reveal_light.enabled = false
	_spawn_sparks("dust")
	_spawn_sparks("crit")
	broken.emit(wall_id)
	queue_free()


func _spawn_sparks(preset: String) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := _HitSparksScene.instantiate()
	fx.global_position = global_position + Vector2(0.0, -28.0)
	parent.add_child(fx)
	if fx.has_method("burst"):
		fx.call("burst", preset, 0.0)
