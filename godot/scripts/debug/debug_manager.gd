extends Node

## QA & Developer Debug Mode Seam (GD3-PLAN.md §3).
## Registered as Autoload `DebugManager`.
## Disabled completely in release builds unless `--hellgate-debug` is passed.

const _GameData := preload("res://scripts/run/game_data.gd")
const _Commands := preload("res://scripts/debug/debug_commands.gd")

signal debug_state_changed(state: Dictionary)
signal panel_toggled(visible: bool)
signal biome_jump_requested(biome_id: int)
signal warp_room_requested(room_type: String, target_pos: Vector2, room_info: Dictionary)
signal clear_room_requested()
signal god_mode_changed(enabled: bool)
signal torch_frozen_changed(frozen: bool)

# -1 = OS/args check, 0 = force disabled (release simulation), 1 = force enabled
static var _test_override_mode: int = -1

var _god_mode: bool = false
var god_mode: bool:
	get:
		return _god_mode
	set(v):
		set_god_mode(v)

var _torch_frozen: bool = false
var torch_frozen: bool:
	get:
		return _torch_frozen
	set(v):
		set_torch_frozen(v)

var panel_visible: bool = false

var _run_manager_override: Node = null
var _save_manager_override: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if not is_debug_enabled():
		return
	if event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_F1:
			toggle_panel()
			if is_inside_tree():
				get_viewport().set_input_as_handled()


static func set_test_override_mode(mode: int) -> void:
	_test_override_mode = mode


static func is_debug_allowed() -> bool:
	if _test_override_mode == 0:
		return false
	if _test_override_mode == 1:
		return true
	return OS.is_debug_build() or OS.has_feature("editor") or ("--hellgate-debug" in OS.get_cmdline_user_args())


func is_debug_enabled() -> bool:
	return is_debug_allowed()


func set_run_manager(rm: Node) -> void:
	_run_manager_override = rm
	_sync_flags_to_run_manager()


func set_save_manager(sm: Node) -> void:
	_save_manager_override = sm


func _get_run_manager() -> Node:
	if is_instance_valid(_run_manager_override):
		return _run_manager_override
	if is_inside_tree():
		return get_node_or_null("/root/RunManager")
	return null


func _get_save_manager() -> Node:
	if is_instance_valid(_save_manager_override):
		return _save_manager_override
	if is_inside_tree():
		return get_node_or_null("/root/SaveManager")
	return null


func _sync_flags_to_run_manager() -> void:
	var rm := _get_run_manager()
	if rm == null:
		return
	rm.set("debug_god_mode", _god_mode)
	rm.set("debug_torch_frozen", _torch_frozen)


func toggle_panel() -> bool:
	if not is_debug_enabled():
		return false
	return set_panel_visible(not panel_visible)


func set_panel_visible(visible: bool) -> bool:
	if not is_debug_enabled():
		panel_visible = false
		return false
	if panel_visible != visible:
		panel_visible = visible
		panel_toggled.emit(panel_visible)
		debug_state_changed.emit(get_debug_state())
	return true


func set_god_mode(enabled: bool) -> bool:
	if not is_debug_enabled():
		_god_mode = false
		_sync_flags_to_run_manager()
		return false
	if _god_mode != enabled:
		_god_mode = enabled
		_sync_flags_to_run_manager()
		god_mode_changed.emit(_god_mode)
		debug_state_changed.emit(get_debug_state())
	else:
		_sync_flags_to_run_manager()
	return true


func toggle_god_mode() -> bool:
	if not is_debug_enabled():
		return false
	set_god_mode(not _god_mode)
	return _god_mode


func is_god_mode() -> bool:
	return is_debug_enabled() and _god_mode


func set_torch_frozen(frozen: bool) -> bool:
	if not is_debug_enabled():
		_torch_frozen = false
		_sync_flags_to_run_manager()
		return false
	if _torch_frozen != frozen:
		_torch_frozen = frozen
		_sync_flags_to_run_manager()
		torch_frozen_changed.emit(_torch_frozen)
		debug_state_changed.emit(get_debug_state())
	else:
		_sync_flags_to_run_manager()
	return true


func toggle_torch_frozen() -> bool:
	if not is_debug_enabled():
		return false
	set_torch_frozen(not _torch_frozen)
	return _torch_frozen


func is_torch_frozen() -> bool:
	return is_debug_enabled() and _torch_frozen


func jump_to_biome(biome_id: int, change_scene: bool = true) -> bool:
	if not is_debug_enabled():
		return false
	if biome_id < 1 or biome_id > _GameData.MAX_BIOME:
		return false

	var rm := _get_run_manager()
	if rm != null:
		if rm.has_method("set_paused") and bool(rm.get("is_paused")):
			rm.call("set_paused", false)
		if rm.has_method("debug_set_biome"):
			rm.call("debug_set_biome", biome_id)
		_sync_flags_to_run_manager()

	biome_jump_requested.emit(biome_id)
	debug_state_changed.emit(get_debug_state())

	if change_scene and is_inside_tree() and get_tree().current_scene != null:
		var info := _GameData.get_biome_info(biome_id)
		var scene_path := str(info.get("scene_path", ""))
		if not scene_path.is_empty() and ResourceLoader.exists(scene_path):
			get_tree().change_scene_to_file(scene_path)

	return true


func request_warp_room(room_type: String) -> Dictionary:
	if not is_debug_enabled():
		return {"ok": false, "reason": "debug_disabled"}

	var norm_key := _Commands.normalize_room_key(room_type)
	var target_pos := Vector2.ZERO
	var room_info: Dictionary = {}
	var has_layout := false

	if is_inside_tree():
		var scene := get_tree().current_scene
		if scene != null and scene.has_method("get_generated_layout"):
			var layout_var: Variant = scene.call("get_generated_layout")
			if layout_var is Dictionary and not (layout_var as Dictionary).is_empty():
				has_layout = true
				var res := _Commands.compute_room_warp_position(layout_var as Dictionary, norm_key)
				if not bool(res.get("ok", false)):
					return res
				target_pos = res.get("pos", Vector2.ZERO)
				room_info = res.get("room", {})
				var player := get_tree().get_first_node_in_group("player") as Node2D
				if player == null:
					player = scene.get_node_or_null("Player") as Node2D
				if player != null:
					player.global_position = target_pos
					var cam := player.get_node_or_null("Camera2D") as Camera2D
					if cam != null:
						cam.reset_smoothing()

	warp_room_requested.emit(norm_key, target_pos, room_info)
	debug_state_changed.emit(get_debug_state())
	return {
		"ok": true,
		"room_type": norm_key,
		"has_layout": has_layout,
		"pos": target_pos,
		"room": room_info,
	}


func warp_to_room(room_key: String) -> Dictionary:
	return request_warp_room(room_key)


func set_torch(pct: float) -> bool:
	if not is_debug_enabled():
		return false
	var rm := _get_run_manager()
	if rm == null:
		return false
	if rm.has_method("debug_set_torch"):
		rm.call("debug_set_torch", pct)
	debug_state_changed.emit(get_debug_state())
	return true


func set_torch_fuel(pct: float) -> bool:
	return set_torch(pct)


func set_hp(val: int) -> bool:
	if not is_debug_enabled():
		return false
	var rm := _get_run_manager()
	if rm == null:
		return false
	if rm.has_method("debug_set_hp"):
		rm.call("debug_set_hp", val)
	debug_state_changed.emit(get_debug_state())
	return true


func heal_full() -> bool:
	if not is_debug_enabled():
		return false
	var rm := _get_run_manager()
	if rm == null:
		return false
	var target_hp := int(rm.get("max_hp")) if rm.get("max_hp") != null else _GameData.PLAYER_MAX_HP
	return set_hp(target_hp)


func add_run_cells(amount: int) -> bool:
	if not is_debug_enabled():
		return false
	var rm := _get_run_manager()
	if rm == null:
		return false
	if int(rm.get("run_state")) != 1:
		rm.call("start_run")
	if amount >= 0:
		rm.call("add_run_cells", amount)
	else:
		var cur := int(rm.get("run_cells"))
		rm.call("debug_set_run_cells", maxi(0, cur + amount))
	debug_state_changed.emit(get_debug_state())
	return true


func set_run_cells(amount: int) -> bool:
	if not is_debug_enabled():
		return false
	var rm := _get_run_manager()
	if rm == null:
		return false
	if rm.has_method("debug_set_run_cells"):
		rm.call("debug_set_run_cells", amount)
	debug_state_changed.emit(get_debug_state())
	return true


func add_meta_cells(amount: int) -> bool:
	if not is_debug_enabled():
		return false
	var sm := _get_save_manager()
	if sm == null:
		return false
	if amount >= 0:
		sm.call("add_cells", amount)
	else:
		sm.call("spend_cells", absi(amount))
	debug_state_changed.emit(get_debug_state())
	return true


func defeat_boss_or_room() -> bool:
	if not is_debug_enabled():
		return false
	if clear_room_requested.get_connections().is_empty() and is_inside_tree():
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(enemy) or enemy.get("is_dead") == true:
				continue
			if enemy.has_method("take_hit"):
				enemy.call("take_hit", {"damage": 99999, "source_pos": Vector2.ZERO, "ignore_invuln": true})
			elif enemy.has_method("die"):
				enemy.call("die")
	clear_room_requested.emit()
	debug_state_changed.emit(get_debug_state())
	return true


func reset_debug_flags() -> bool:
	if not is_debug_enabled():
		return false
	set_god_mode(false)
	set_torch_frozen(false)
	debug_state_changed.emit(get_debug_state())
	return true


func get_debug_state() -> Dictionary:
	var rm := _get_run_manager()
	var sm := _get_save_manager()
	return {
		"enabled": is_debug_enabled(),
		"panel_visible": panel_visible,
		"god_mode": _god_mode,
		"torch_frozen": _torch_frozen,
		"current_biome": int(rm.get("current_biome")) if rm != null else 1,
		"player_hp": int(rm.get("player_hp")) if rm != null else _GameData.PLAYER_MAX_HP,
		"max_hp": int(rm.get("max_hp")) if rm != null else _GameData.PLAYER_MAX_HP,
		"torch_fuel": float(rm.get("torch_fuel")) if rm != null else _GameData.TORCH_MAX_FUEL,
		"run_cells": int(rm.get("run_cells")) if rm != null else 0,
		"meta_cells": int(sm.call("get_cells")) if (sm != null and sm.has_method("get_cells")) else 0,
	}
