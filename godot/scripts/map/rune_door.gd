extends StaticBody2D

## Lockable Door supporting both COMBAT_LOCK (iron bars) and RUNE_LOCK (jade rune seal).
## Added to groups "rune_doors" and "lockable_doors" for RoomRuntimeController / RuneSwitch.

signal state_changed(door_id: String, is_locked: bool)

const PROPS_TEX := "res://art/prison_props.png"
const RUNE_DOOR_TEX := "res://art/rune_door.png"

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


func _ready() -> void:
	add_to_group("rune_doors")
	add_to_group("lockable_doors")
	_build_visuals()
	_apply_lock_state(is_locked)


func configure(p_door_id: String, p_mode: String, p_lock_id: String, p_starts_locked: bool, p_required_switches: int = 1, p_height_px: float = 224.0) -> void:
	door_id = p_door_id
	lock_mode = p_mode
	lock_id = p_lock_id
	is_locked = p_starts_locked
	required_switches = maxi(1, p_required_switches)
	gate_height_px = p_height_px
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


func _build_visuals() -> void:
	if col_shape != null and col_shape.shape is RectangleShape2D:
		(col_shape.shape as RectangleShape2D).size = Vector2(16.0, gate_height_px)
		col_shape.position = Vector2(0.0, -gate_height_px * 0.5)

	var props_tex := load(PROPS_TEX) as Texture2D
	var rune_tex := load(RUNE_DOOR_TEX) as Texture2D
	var is_rune := (lock_mode == "RUNE_LOCK")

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
			if props_tex != null and gate_height_px > 64.0:
				var top_bars := int(round((gate_height_px - 64.0) / 16.0))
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
			var bar_count := maxi(4, int(round(gate_height_px / 16.0)))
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
