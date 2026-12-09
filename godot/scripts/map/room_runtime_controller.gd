extends Node

## Runtime room-lock controller for procedurally generated Hell Gate levels.
## Locks COMBAT_LOCK doors when Player enters an active combat/boss/elite room,
## and unlocks them when all enemies assigned to that room_id have died.

const _GameData := preload("res://scripts/run/game_data.gd")
const TILE_SIZE_PX := 16.0
const DOOR_MARGIN_X_PX := 24.0
const CONTAINMENT_CHECK_INTERVAL := 0.25

signal room_cleared(room_id: String)

var _rooms_by_id: Dictionary = {} # room_id -> room dict
var _room_enemies: Dictionary = {} # room_id -> Array[Node]
var _room_doors: Dictionary = {} # room_id -> Array[Node]
var _enemy_home_pos: Dictionary = {} # instance_id -> Vector2
var _locked_rooms: Dictionary = {} # room_id -> bool
var _cleared_rooms: Dictionary = {} # room_id -> bool
var _containment_timer: float = 0.0
var _player: Node2D = null
var _hud: Node = null


func setup(rooms: Array, player: Node2D, hud: Node) -> void:
	_rooms_by_id.clear()
	_room_enemies.clear()
	_room_doors.clear()
	_enemy_home_pos.clear()
	_locked_rooms.clear()
	_cleared_rooms.clear()
	_containment_timer = 0.0
	_player = player
	_hud = hud

	for r in rooms:
		if not (r is Dictionary):
			continue
		var rd: Dictionary = r
		if bool(rd.get("locked_on_enter", false)):
			var rid := str(rd.get("room_id", ""))
			_rooms_by_id[rid] = rd
			_room_enemies[rid] = []
			_room_doors[rid] = []


func register_door(lock_id: String, door_node: Node) -> void:
	if not _room_doors.has(lock_id):
		_room_doors[lock_id] = []
	(_room_doors[lock_id] as Array).append(door_node)


func register_enemy(room_id: String, enemy_node: Node) -> void:
	if room_id.is_empty() or enemy_node == null:
		return
	if not _room_enemies.has(room_id):
		_room_enemies[room_id] = []
	var arr: Array = _room_enemies[room_id]
	if enemy_node in arr:
		return
	arr.append(enemy_node)
	if enemy_node is Node2D:
		var home := (enemy_node as Node2D).global_position
		var bounds := _get_room_bounds_px(room_id)
		if bounds.size != Vector2.ZERO and not _is_point_in_bounds(home, bounds):
			home = _clamp_point_to_bounds(home, bounds)
		_enemy_home_pos[enemy_node.get_instance_id()] = home
	if enemy_node.has_signal("died"):
		enemy_node.connect("died", func(_eid: String, _is_elite: bool) -> void:
			_on_room_enemy_died(room_id, enemy_node)
		)


func _process(delta: float) -> void:
	if not _locked_rooms.is_empty():
		_containment_timer += delta
		if _containment_timer >= CONTAINMENT_CHECK_INTERVAL:
			_containment_timer = 0.0
			for locked_rid in _locked_rooms.keys():
				if _locked_rooms.get(locked_rid, false):
					_pull_outside_enemies_into_room(str(locked_rid))

	if _player == null or not is_instance_valid(_player):
		return
	var px := _player.global_position.x
	for rid in _rooms_by_id.keys():
		if _cleared_rooms.has(rid) or _locked_rooms.has(rid):
			continue
		var rd: Dictionary = _rooms_by_id[rid]
		var trig_x := float(rd.get("trigger_x", INF))
		var rect: Rect2i = rd.get("tile_rect", Rect2i())
		var max_x := float(rect.position.x + rect.size.x) * TILE_SIZE_PX
		if px >= trig_x and px <= max_x:
			var alive := _prune_alive(_room_enemies.get(rid, []))
			_room_enemies[rid] = alive
			if not alive.is_empty():
				_lock_room(rid)
			else:
				_cleared_rooms[rid] = true


func _lock_room(room_id: String) -> void:
	_locked_rooms[room_id] = true
	for door in _room_doors.get(room_id, []):
		if is_instance_valid(door) and door.has_method("lock"):
			door.call("lock")
	_pull_outside_enemies_into_room(room_id)

	# Engage HUD boss/elite bar if this room holds Boss or Elite
	if _hud != null and is_instance_valid(_hud):
		for enemy in _room_enemies.get(room_id, []):
			if not is_instance_valid(enemy):
				continue
			var enemy_node := enemy as Node
			var eid := str(enemy_node.get("enemy_id")) if enemy_node.get("enemy_id") != null else ""
			var is_boss: bool = (room_id == "room_boss") or (enemy_node.get("is_boss") == true) or (eid == "malakor") or (eid == "azrael") or enemy_node.is_in_group("bosses")
			if is_boss:
				var boss_spec := _GameData.get_boss(eid if not eid.is_empty() else "malakor")
				var boss_title := str(boss_spec.get("name_vi", "ĐẠI CAI NGỤC MALAKOR")).to_upper()
				var mx := int(enemy_node.get("max_hp")) if enemy_node.get("max_hp") != null else int(boss_spec.get("max_hp", 650))
				var cur := int(enemy_node.get("hp")) if enemy_node.get("hp") != null else mx
				if _hud.has_method("set_boss_engaged"):
					_hud.call("set_boss_engaged", true, boss_title, cur, mx, 1)
				if eid == "azrael" and _hud.has_method("set_boss_phase"):
					_hud.call("set_boss_phase", 1, _GameData.get_copy("boss_azrael_quote_intro", ""))
				var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
				if am != null and am.has_method("play_music"):
					am.call("play_music", "boss")
				break
			elif enemy_node.get("is_elite") == true:
				var mx := int(enemy_node.get("max_hp")) if enemy_node.get("max_hp") != null else 260
				var cur := int(enemy_node.get("hp")) if enemy_node.get("hp") != null else mx
				_engage_elite_hud(eid, cur, mx)
				break


func _engage_elite_hud(enemy_id: String, cur: int, mx: int) -> void:
	if _hud == null or not is_instance_valid(_hud) or not _hud.has_method("set_elite_engaged"):
		return
	var elite_name := "CAI NGỤC VÔ DIỆN"
	if enemy_id == "ashen_inquisitor":
		elite_name = "THẨM PHÁN TRO TÀN"
	elif enemy_id == "obsidian_gatekeeper":
		elite_name = "KẺ GÁC CỔNG HẮC DIỆN"
	if _get_method_arg_count(_hud, "set_elite_engaged") >= 4:
		_hud.call("set_elite_engaged", true, cur, mx, elite_name)
	else:
		_hud.call("set_elite_engaged", true, cur, mx)
		var lbl: Variant = _hud.get("elite_name_label")
		if lbl is Label:
			(lbl as Label).text = elite_name


func _get_method_arg_count(obj: Object, method_name: String) -> int:
	if obj == null:
		return 0
	for m in obj.get_method_list():
		if str(m.get("name", "")) == method_name:
			var args: Array = m.get("args", [])
			return args.size()
	return 0


func _on_room_enemy_died(room_id: String, enemy_node: Node) -> void:
	if is_instance_valid(enemy_node):
		_enemy_home_pos.erase(enemy_node.get_instance_id())
	if not _room_enemies.has(room_id):
		return
	var list: Array = _room_enemies[room_id]
	list.erase(enemy_node)
	list = _prune_alive(list)
	_room_enemies[room_id] = list
	if list.is_empty() and not _cleared_rooms.has(room_id):
		_cleared_rooms[room_id] = true
		_locked_rooms.erase(room_id)
		for door in _room_doors.get(room_id, []):
			if is_instance_valid(door) and door.has_method("unlock"):
				door.call("unlock")
		if _hud != null and is_instance_valid(_hud):
			var eid := str(enemy_node.get("enemy_id")) if is_instance_valid(enemy_node) and enemy_node.get("enemy_id") != null else ""
			var was_boss: bool = (room_id == "room_boss") or (is_instance_valid(enemy_node) and ((enemy_node.get("is_boss") == true) or eid == "malakor" or eid == "azrael" or enemy_node.is_in_group("bosses")))
			if was_boss:
				if _hud.has_method("set_boss_engaged"):
					_hud.call("set_boss_engaged", false)
				var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
				if am != null and am.has_method("play_biome_music"):
					var b_id := int(RunManager.get("current_biome")) if RunManager.get("current_biome") != null else 1
					am.call("play_biome_music", b_id)
			elif room_id == "room_elite" or (is_instance_valid(enemy_node) and (enemy_node.get("is_elite") == true)):
				if _hud.has_method("set_elite_engaged"):
					_hud.call("set_elite_engaged", false)
		room_cleared.emit(room_id)


func _get_room_bounds_px(room_id: String) -> Rect2:
	if not _rooms_by_id.has(room_id):
		return Rect2()
	var rd: Dictionary = _rooms_by_id[room_id]
	var rect: Rect2i = rd.get("tile_rect", Rect2i())
	if rect.size.x <= 0 or rect.size.y <= 0:
		return Rect2()
	var x0 := float(rect.position.x) * TILE_SIZE_PX
	var y0 := float(rect.position.y) * TILE_SIZE_PX
	var w := float(rect.size.x) * TILE_SIZE_PX
	var h := float(rect.size.y) * TILE_SIZE_PX
	var margin_x := DOOR_MARGIN_X_PX if w > DOOR_MARGIN_X_PX * 2.0 + TILE_SIZE_PX else 0.0
	return Rect2(x0 + margin_x, y0, w - margin_x * 2.0, h)


func _is_point_in_bounds(pos: Vector2, bounds: Rect2) -> bool:
	if bounds.size == Vector2.ZERO:
		return true
	return (
		pos.x >= bounds.position.x
		and pos.x <= bounds.end.x
		and pos.y >= bounds.position.y
		and pos.y <= bounds.end.y
	)


func _clamp_point_to_bounds(pos: Vector2, bounds: Rect2) -> Vector2:
	var pad_x := minf(TILE_SIZE_PX, bounds.size.x * 0.25)
	var pad_y := minf(TILE_SIZE_PX, bounds.size.y * 0.25)
	return Vector2(
		clampf(pos.x, bounds.position.x + pad_x, bounds.end.x - pad_x),
		clampf(pos.y, bounds.position.y + pad_y, bounds.end.y - pad_y)
	)


func _pull_outside_enemies_into_room(room_id: String) -> void:
	var bounds := _get_room_bounds_px(room_id)
	if bounds.size == Vector2.ZERO:
		return
	for raw_enemy in _room_enemies.get(room_id, []):
		var enemy := raw_enemy as Node
		if enemy == null or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		if enemy.get("is_dead") == true:
			continue
		if not (enemy is Node2D):
			continue
		var e2d := enemy as Node2D
		if _is_point_in_bounds(e2d.global_position, bounds):
			continue
		var iid: int = enemy.get_instance_id()
		var target_pos: Vector2 = _enemy_home_pos.get(iid, bounds.get_center())
		if not _is_point_in_bounds(target_pos, bounds):
			target_pos = _clamp_point_to_bounds(target_pos, bounds)
			if not _is_point_in_bounds(target_pos, bounds):
				target_pos = bounds.get_center()
		e2d.global_position = target_pos
		if enemy is CharacterBody2D:
			(enemy as CharacterBody2D).velocity = Vector2.ZERO
		elif enemy.get("velocity") is Vector2:
			enemy.set("velocity", Vector2.ZERO)
		if enemy.get("_knockback_vel") is Vector2:
			enemy.set("_knockback_vel", Vector2.ZERO)
		if enemy.get("_knockback_timer") != null:
			enemy.set("_knockback_timer", 0.0)


func _prune_alive(list: Array) -> Array:
	var out: Array = []
	for e in list:
		if is_instance_valid(e) and not e.is_queued_for_deletion() and e.get("is_dead") != true:
			out.append(e)
	return out
