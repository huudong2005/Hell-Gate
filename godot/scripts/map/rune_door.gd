extends StaticBody2D

## Lockable Door supporting both COMBAT_LOCK (iron bars) and RUNE_LOCK (jade rune seal).
## Added to groups "rune_doors" and "lockable_doors" for RoomRuntimeController / RuneSwitch.

signal state_changed(door_id: String, is_locked: bool)

const _AtmosphereFxBuilder := preload("res://scripts/art/atmosphere_fx_builder.gd")
const PROPS_TEX := "res://art/prison_props.png"
const RUNE_DOOR_TEX := "res://art/rune_door.png"
const RUNE_CIRCLE_JSON := "res://fx/rune-circle.json"

@export var door_id: String = ""
@export var lock_mode: String = "RUNE_LOCK" # "RUNE_LOCK" | "COMBAT_LOCK"
@export var lock_id: String = ""
@export var required_switches: int = 1
@export var is_locked: bool = true
@export var gate_height_px: float = 224.0

@onready var col_shape: CollisionShape2D = $CollisionShape2D
@onready var closed_visual: Node2D = $ClosedVisual
@onready var open_visual: Node2D = $OpenVisual
@onready var rune_light: PointLight2D = get_node_or_null("RuneLight") as PointLight2D

var _activated_switches: Dictionary = {}
var _unique_shape: RectangleShape2D = null
var _rune_circle_fx: AnimatedSprite2D = null


func _ready() -> void:
	add_to_group("rune_doors")
	add_to_group("lockable_doors")
	_sync_collision_shape()
	_build_visuals()
	_apply_lock_state(is_locked)


func configure(p_door_id: String, p_mode: String, p_lock_id: String, p_starts_locked: bool, p_required_switches: int = 1, p_height_px: float = 224.0) -> void:
	door_id = p_door_id
	lock_mode = p_mode
	lock_id = p_lock_id
	is_locked = p_starts_locked
	required_switches = maxi(1, p_required_switches)
	gate_height_px = maxf(32.0, p_height_px)
	_sync_collision_shape()
	if is_inside_tree():
		_build_visuals()
		_apply_lock_state(is_locked)


func lock() -> void:
	if is_locked:
		return
	is_locked = true
	_apply_lock_state(true)
	state_changed.emit(door_id, true)


func unlock() -> void:
	if not is_locked:
		return
	is_locked = false
	_apply_lock_state(false)
	state_changed.emit(door_id, false)


func register_switch_activated(switch_id: String) -> bool:
	if lock_mode != "RUNE_LOCK":
		return false
	if not switch_id.is_empty():
		_activated_switches[switch_id] = true
	if _activated_switches.size() >= required_switches:
		unlock()
		return true
	return false


func _apply_lock_state(locked: bool) -> void:
	if col_shape != null:
		col_shape.set_deferred("disabled", not locked)
	if closed_visual != null:
		closed_visual.visible = locked
	if open_visual != null:
		open_visual.visible = not locked
	if rune_light != null:
		rune_light.enabled = locked and lock_mode == "RUNE_LOCK"
	var show_rune_fx := locked and lock_mode == "RUNE_LOCK"
	if _rune_circle_fx != null and is_instance_valid(_rune_circle_fx):
		_rune_circle_fx.visible = show_rune_fx
		if show_rune_fx:
			if not _rune_circle_fx.is_playing():
				_rune_circle_fx.play()
		else:
			_rune_circle_fx.stop()


func _sync_collision_shape() -> void:
	var cs := col_shape if col_shape != null else (get_node_or_null("CollisionShape2D") as CollisionShape2D)
	if cs == null:
		return
	var h := maxf(32.0, gate_height_px)
	if _unique_shape == null or cs.shape != _unique_shape:
		if cs.shape is RectangleShape2D:
			_unique_shape = (cs.shape as RectangleShape2D).duplicate() as RectangleShape2D
		else:
			_unique_shape = RectangleShape2D.new()
		cs.shape = _unique_shape
	_unique_shape.size = Vector2(16.0, h)
	cs.position = Vector2(0.0, -h * 0.5)


func _build_visuals() -> void:
	_sync_collision_shape()
	var h := maxf(32.0, gate_height_px)

	var props_tex := load(PROPS_TEX) as Texture2D
	var rune_tex := load(RUNE_DOOR_TEX) as Texture2D
	var is_rune := (lock_mode == "RUNE_LOCK")
	_ensure_rune_circle_fx(is_rune)

	if closed_visual != null:
		for ch in closed_visual.get_children():
			ch.queue_free()
		if is_rune and rune_tex != null:
			var door_spr := Sprite2D.new()
			door_spr.texture = rune_tex
			door_spr.hframes = 3
			door_spr.vframes = 1
			door_spr.frame = 0
			door_spr.centered = true
			door_spr.offset = Vector2(0.0, -30.0)
			closed_visual.add_child(door_spr)
			# Stone seal bars above the 64px rune door frame up to corridor ceiling
			if props_tex != null and h > 64.0:
				var top_bars := int(round((h - 64.0) / 16.0))
				for i in range(top_bars):
					var bar := Sprite2D.new()
					var atlas := AtlasTexture.new()
					atlas.atlas = props_tex
					atlas.region = Rect2(16, 16, 16, 16)
					bar.texture = atlas
					bar.position = Vector2(0.0, -72.0 - float(i) * 16.0)
					bar.modulate = Color(0.55, 0.85, 0.80, 1.0)
					closed_visual.add_child(bar)
		elif props_tex != null:
			var bar_count := maxi(4, int(round(h / 16.0)))
			for i in range(bar_count):
				var spr := Sprite2D.new()
				var atlas := AtlasTexture.new()
				atlas.atlas = props_tex
				atlas.region = Rect2(32 if i == 0 else 16, 16, 16, 16)
				spr.texture = atlas
				spr.position = Vector2(0.0, -8.0 - float(i) * 16.0)
				closed_visual.add_child(spr)

	if open_visual != null:
		for ch in open_visual.get_children():
			ch.queue_free()
		if is_rune and rune_tex != null:
			var door_open := Sprite2D.new()
			door_open.texture = rune_tex
			door_open.hframes = 3
			door_open.vframes = 1
			door_open.frame = 2
			door_open.centered = true
			door_open.offset = Vector2(0.0, -30.0)
			open_visual.add_child(door_open)
		elif props_tex != null:
			var spr := Sprite2D.new()
			var atlas := AtlasTexture.new()
			atlas.atlas = props_tex
			atlas.region = Rect2(48, 16, 16, 16)
			spr.texture = atlas
			spr.position = Vector2(0.0, -80.0)
			open_visual.add_child(spr)


func _ensure_rune_circle_fx(is_rune: bool) -> void:
	if not is_rune:
		if _rune_circle_fx != null and is_instance_valid(_rune_circle_fx):
			_rune_circle_fx.visible = false
			_rune_circle_fx.stop()
		return
	if _rune_circle_fx != null and is_instance_valid(_rune_circle_fx):
		return
	_rune_circle_fx = _AtmosphereFxBuilder.create_fx_sprite(RUNE_CIRCLE_JSON, {
		"scale": 0.56,
		"z_index": 2,
		"unshaded": true,
		"modulate": Color(0.55, 1.0, 0.90, 0.90),
		"autoplay": false,
	})
	if _rune_circle_fx != null:
		_rune_circle_fx.name = "RuneCircleFx"
		_rune_circle_fx.position = Vector2(0.0, -24.0)
		add_child(_rune_circle_fx)
