extends Node2D

## Controller for Biome 2 "Hầm Mộ Tro Tàn" (The Ashen Catacombs).
## Uses MapGenerator (biome_id = 2) + BiomeLevelBuilder to construct procedural rooms,
## Biome 2 enemies (BoneSpearman, LanternWraith, BellCursed, AshenJudge Elite),
## Shop, Secret room, Rune Door/Switch, and ExitGate (VICTORY).

const _MapGenerator := preload("res://scripts/map/map_generator.gd")
const _BiomeLevelBuilder := preload("res://scripts/map/biome_level_builder.gd")
const _DebugBiomeBridge := preload("res://scripts/debug/debug_biome_bridge.gd")

@onready var bg_layer: TileMapLayer = $AshenBgLayer
@onready var props_layer: TileMapLayer = $AshenPropsLayer
@onready var terrain_layer: TileMapLayer = $AshenTerrainLayer
@onready var windows_parent: Node2D = $BarredWindows
@onready var lighting_parent: Node2D = $Lighting
@onready var canvas_modulate: CanvasModulate = $Lighting/CanvasModulate
@onready var player: CharacterBody2D = get_node_or_null("Player") as CharacterBody2D
@onready var hud: CanvasLayer = get_node_or_null("HUD")

var _run_manager: Node = null
var _generated_layout: Dictionary = {}


func _ready() -> void:
	_ensure_run_started_if_direct()
	_build_biome2_level()
	_configure_player_and_lighting()
	_connect_debug_manager()
	_trigger_pending_biome_transition()
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am != null and am.has_method("play_biome_music"):
		am.call("play_biome_music", 2)


func _exit_tree() -> void:
	_disconnect_debug_manager()


func _trigger_pending_biome_transition() -> void:
	var rm := _get_run_manager()
	if rm == null or not rm.has_meta("pending_biome_transition"):
		return
	var target_biome := int(rm.get_meta("pending_biome_transition"))
	rm.remove_meta("pending_biome_transition")
	if hud != null and hud.has_method("play_biome_transition"):
		hud.call("play_biome_transition", target_biome)


func _ensure_run_started_if_direct() -> void:
	var rm := _get_run_manager()
	if rm == null:
		return
	if int(rm.get("run_state")) == 0 and rm.has_method("start_run"):
		rm.start_run()
	if int(rm.get("current_biome")) != 2:
		rm.set("current_biome", 2)


func _build_biome2_level() -> void:
	var rm := _get_run_manager()
	var seed_val := 202612
	var prev_sig := ""
	if rm != null and int(rm.get("run_seed")) != 0:
		seed_val = int(rm.get("run_seed")) + 104729
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_last_layout_signature"):
		prev_sig = str(sm.call("get_last_layout_signature"))

	_generated_layout = _MapGenerator.generate_biome_layout(2, seed_val, prev_sig)
	if rm != null and rm.has_method("set_layout_signature"):
		rm.call("set_layout_signature", str(_generated_layout.get("layout_signature", "")))

	_BiomeLevelBuilder.build_from_layout(
		self,
		_generated_layout,
		bg_layer,
		props_layer,
		terrain_layer,
		player,
		hud,
		windows_parent,
		lighting_parent
	)


func _configure_player_and_lighting() -> void:
	if player == null:
		return
	if not player.is_in_group("player"):
		player.add_to_group("player")
	var debug_hud := player.get_node_or_null("DebugHud") as CanvasLayer
	if debug_hud != null:
		debug_hud.visible = false
	var existing_torch := player.get_node_or_null("TorchLight") as PointLight2D
	if existing_torch != null and canvas_modulate != null:
		existing_torch.set("_canvas_modulate", canvas_modulate)


func get_generated_layout() -> Dictionary:
	return _generated_layout


func _get_run_manager() -> Node:
	if is_instance_valid(_run_manager):
		return _run_manager
	if not is_inside_tree():
		return null
	_run_manager = get_node_or_null("/root/RunManager")
	return _run_manager


func _connect_debug_manager() -> void:
	var dm := get_node_or_null("/root/DebugManager") if is_inside_tree() else null
	if dm == null:
		return
	if dm.has_signal("warp_room_requested") and not dm.is_connected("warp_room_requested", _on_debug_warp_room):
		dm.connect("warp_room_requested", _on_debug_warp_room)
	if dm.has_signal("clear_room_requested") and not dm.is_connected("clear_room_requested", _on_debug_clear_room):
		dm.connect("clear_room_requested", _on_debug_clear_room)


func _disconnect_debug_manager() -> void:
	var dm := get_node_or_null("/root/DebugManager") if is_inside_tree() else null
	if dm == null:
		return
	if dm.has_signal("warp_room_requested") and dm.is_connected("warp_room_requested", _on_debug_warp_room):
		dm.disconnect("warp_room_requested", _on_debug_warp_room)
	if dm.has_signal("clear_room_requested") and dm.is_connected("clear_room_requested", _on_debug_clear_room):
		dm.disconnect("clear_room_requested", _on_debug_clear_room)


func _on_debug_warp_room(room_type: String, target_pos: Vector2, room_info: Dictionary) -> void:
	_DebugBiomeBridge.handle_warp_room(self, player, hud, _generated_layout, room_type, target_pos, room_info, 200)


func _on_debug_clear_room() -> void:
	_DebugBiomeBridge.handle_clear_room(self, player, _generated_layout)
