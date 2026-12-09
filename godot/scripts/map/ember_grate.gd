extends Node2D

## Sàn Lưới Than Hấp Nhiệt (Ember Grate) — Biome 3 floor hazard.
## Cycle 3.20s: IDLE (1.80s) -> WARNING (0.80s) -> ERUPT (0.60s, 24px flame).
## Deals 14 HP to Player and 10 dmg + 1.5s burn to ground enemies during ERUPT.

const _SpriteSheetLoader := preload("res://scripts/art/sprite_sheet_loader.gd")
const GRATE_JSON_PATH := "res://art/ember_grate_sheet.json"

enum Phase {
	IDLE,
	WARNING,
	ERUPT,
}

const IDLE_DURATION: float = 1.80
const WARNING_DURATION: float = 0.80
const ERUPT_DURATION: float = 0.60
const CYCLE_DURATION: float = 3.20

signal phase_changed(new_phase: int)

@export var grate_id: String = "ember_grate_1"
@export var width_tiles: int = 3
@export var phase_offset: float = 0.0
@export var player_damage: int = 14
@export var enemy_damage: int = 10

@onready var tiles_holder: Node2D = $TilesHolder
@onready var hazard_area: Area2D = $HazardArea
@onready var hazard_shape: CollisionShape2D = $HazardArea/CollisionShape2D
@onready var glow_light: PointLight2D = $GlowLight

var current_phase: int = Phase.IDLE
var _cycle_time: float = 0.0
var _sprites: Array[AnimatedSprite2D] = []
var _shared_frames: SpriteFrames = null
var _shared_offset: Vector2 = Vector2(0, -4)
var _hit_ids_this_eruption: Dictionary = {}


func _ready() -> void:
	add_to_group("ember_grates")
	_cycle_time = fmod(maxf(0.0, phase_offset), CYCLE_DURATION)
	_load_shared_frames()
	_rebuild_tiles()
	_sync_phase_from_cycle(true)


func configure(p_grate_id: String, p_width_tiles: int = 3, p_phase_offset: float = 0.0) -> void:
	grate_id = p_grate_id
	width_tiles = clampi(p_width_tiles, 1, 8)
	phase_offset = p_phase_offset
	_cycle_time = fmod(maxf(0.0, phase_offset), CYCLE_DURATION)
	if is_inside_tree():
		_rebuild_tiles()
		_sync_phase_from_cycle(true)


func _load_shared_frames() -> void:
	var res := _SpriteSheetLoader.build_sprite_frames_from_json(GRATE_JSON_PATH)
	if bool(res.get("ok", false)):
		_shared_frames = res["frames"]
		_shared_offset = res["offset"]


func _rebuild_tiles() -> void:
	if tiles_holder != null:
		for ch in tiles_holder.get_children():
			tiles_holder.remove_child(ch)
			ch.queue_free()
		_sprites.clear()
		for i in range(width_tiles):
			var spr := AnimatedSprite2D.new()
			spr.position = Vector2((float(i) - float(width_tiles - 1) * 0.5) * 16.0, 0.0)
			spr.centered = true
			spr.offset = _shared_offset
			if _shared_frames != null:
				spr.sprite_frames = _shared_frames
			tiles_holder.add_child(spr)
			_sprites.append(spr)

	if hazard_shape != null and hazard_shape.shape is RectangleShape2D:
		(hazard_shape.shape as RectangleShape2D).size = Vector2(maxf(12.0, float(width_tiles) * 16.0 - 4.0), 24.0)
		hazard_shape.position = Vector2(0.0, -12.0)


func _physics_process(delta: float) -> void:
	step_cycle(delta)
	if current_phase == Phase.ERUPT:
		_apply_erupt_damage()


func step_cycle(dt: float) -> int:
	if dt > 0.0:
		_cycle_time = fmod(_cycle_time + dt, CYCLE_DURATION)
	_sync_phase_from_cycle(false)
	return current_phase


func _sync_phase_from_cycle(force_visuals: bool) -> void:
	var next_phase := Phase.IDLE
	if _cycle_time >= IDLE_DURATION + WARNING_DURATION:
		next_phase = Phase.ERUPT
	elif _cycle_time >= IDLE_DURATION:
		next_phase = Phase.WARNING

	var changed := (next_phase != current_phase)
	if changed:
		current_phase = next_phase
		if current_phase == Phase.ERUPT:
			_hit_ids_this_eruption.clear()
		phase_changed.emit(current_phase)

	if changed or force_visuals:
		var anim := "idle"
		var light_en := false
		var light_energy := 0.0
		var light_col := Color(1.0, 0.76, 0.24, 1.0)
		match current_phase:
			Phase.WARNING:
				anim = "warning"
				light_en = true
				light_energy = 0.65
				light_col = Color(1.0, 0.76, 0.24, 1.0)
			Phase.ERUPT:
				anim = "erupt"
				light_en = true
				light_energy = 1.25
				light_col = Color(1.0, 0.48, 0.16, 1.0)

		for spr in _sprites:
			if spr.sprite_frames != null and spr.sprite_frames.has_animation(anim):
				spr.play(anim)
		if glow_light != null:
			glow_light.enabled = light_en
			glow_light.energy = light_energy
			glow_light.color = light_col


func _apply_erupt_damage() -> void:
	if hazard_area == null or not is_inside_tree():
		return
	var targets: Array[Node] = []
	for area in hazard_area.get_overlapping_areas():
		var p := area.get_parent()
		if p != null and not (p in targets):
			targets.append(p)
	for body in hazard_area.get_overlapping_bodies():
		if body != null and not (body in targets):
			targets.append(body)

	for target in targets:
		if not is_instance_valid(target):
			continue
		var iid := target.get_instance_id()
		if _hit_ids_this_eruption.has(iid):
			continue
		if target.is_in_group("player") and target.has_method("receive_hit"):
			if bool(target.call("receive_hit", player_damage, global_position, 120.0)):
				_hit_ids_this_eruption[iid] = true
		elif target.is_in_group("enemies") and target.has_method("take_hit"):
			if bool(target.get("is_dead")):
				continue
			_hit_ids_this_eruption[iid] = true
			target.call("take_hit", {
				"damage": enemy_damage,
				"source_pos": global_position,
				"knockback_px": 8.0,
				"hit_stop": 0.02,
				"applies_burn": true,
				"burn_dps": 3.0,
				"burn_duration": 1.5,
			})
