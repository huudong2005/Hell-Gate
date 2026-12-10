extends SceneTree

## Headless verification tests for GĐ4 Art & Atmosphere Dark Fantasy:
## - 17 new pixelfx load cleanly via AtmosphereFxBuilder / PixelfxLoader with shared SpriteFrames cache
## - dark_fantasy_props.json (24 props across 3 biomes) & player_lantern_prop.png removed
## - Biome 1/2/3 atmosphere props + ambient FX caps & zero colliders on props
## - Player has NO LanternSprite; TorchLight (PointLight2D + torch_flicker.gd) responds to torch_tier (2/1/0)
## - GameData biome1_intro exact Vietnamese copy & no typos
## - HUD BannerAnchor / Brazier PromptPanel positioning + anti-overlap when banner is visible
## - RuneDoor (RUNE_LOCK) rune-circle FX & ExitGate portal FX
## - 4 combat FX bursts: soul-rise, collect-burst, heal, sword-combo (combo6 without altering SlashFxSprite)

const _AtmosphereFxBuilder := preload("res://scripts/art/atmosphere_fx_builder.gd")
const _PixelfxLoader := preload("res://scripts/pixelfx_loader.gd")
const _GameData := preload("res://scripts/run/game_data.gd")
const _MapGenerator := preload("res://scripts/map/map_generator.gd")

const ALL_17_PIXELFX := [
	"res://fx/fog.json",
	"res://fx/god-rays.json",
	"res://fx/drip.json",
	"res://fx/spore-burst.json",
	"res://fx/bat.json",
	"res://fx/fireflies.json",
	"res://fx/spirit-flame.json",
	"res://fx/wisp.json",
	"res://fx/ghost.json",
	"res://fx/shadow-tendrils.json",
	"res://fx/grasping-hands.json",
	"res://fx/rune-circle.json",
	"res://fx/portal.json",
	"res://fx/soul-rise.json",
	"res://fx/collect-burst.json",
	"res://fx/heal.json",
	"res://fx/sword-combo.json",
]

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run_deferred")


func _run_deferred() -> void:
	var logs: Array[String] = []

	_test_17_pixelfx_and_cache(logs)
	_test_dark_fantasy_props_and_no_lantern_asset(logs)
	_test_biome1_intro_copy(logs)
	await _test_hud_and_brazier_anti_overlap(logs)
	await _test_player_torch_light_and_combat_fx(logs)
	await _test_rune_door_and_exit_gate_fx(logs)
	await _test_biome_atmosphere_builders(logs)

	for line in logs:
		print(line)

	if _failures.size() > 0:
		push_error("GD4 atmosphere tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD4 atmosphere tests PASSED: %d/%d assertions" % [_passed, _passed])
		quit(0)


func _assert_true(cond: bool, label: String, logs: Array[String]) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(label)
		logs.append("[FAIL] %s" % label)


func _assert_eq(actual: Variant, expected: Variant, label: String, logs: Array[String]) -> void:
	if actual == expected:
		_passed += 1
	else:
		var msg := "%s (expected=%s, actual=%s)" % [label, str(expected), str(actual)]
		_failures.append(msg)
		logs.append("[FAIL] %s" % msg)


func _assert_approx(actual: float, expected: float, eps: float, label: String, logs: Array[String]) -> void:
	if absf(actual - expected) <= eps:
		_passed += 1
	else:
		var msg := "%s (expected=%.4f, actual=%.4f)" % [label, expected, actual]
		_failures.append(msg)
		logs.append("[FAIL] %s" % msg)


func _add_test_floor(parent: Node2D, y_top: float = 256.0, width: float = 1200.0) -> void:
	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(width * 0.5, y_top + 16.0)
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 32.0)
	cs.shape = rect
	floor_body.add_child(cs)
	parent.add_child(floor_body)


func _test_17_pixelfx_and_cache(logs: Array[String]) -> void:
	_AtmosphereFxBuilder.clear_caches()
	_assert_eq(ALL_17_PIXELFX.size(), 17, "Testing all 17 new pixelfx files", logs)

	var first_frames: Dictionary = {}
	for path in ALL_17_PIXELFX:
		var direct := _PixelfxLoader.load_pixelfx_json_with_frames(path)
		_assert_eq(bool(direct.get("ok", false)), true, "PixelfxLoader loads %s" % path, logs)

		var cached := _AtmosphereFxBuilder.get_cached_fx(path)
		_assert_eq(bool(cached.get("ok", false)), true, "AtmosphereFxBuilder caches %s" % path, logs)
		var frames: SpriteFrames = cached.get("frames", null)
		var tex: Texture2D = cached.get("texture", null)
		var anim_name := str(cached.get("anim_name", ""))
		_assert_true(frames != null and frames.has_animation(anim_name), "%s has valid SpriteFrames" % path, logs)
		if frames != null and frames.has_animation(anim_name):
			_assert_true(frames.get_frame_count(anim_name) > 0, "%s has >= 1 frame" % path, logs)
		_assert_true(tex != null, "%s has valid Texture2D" % path, logs)
		first_frames[path] = frames

	_assert_eq(_AtmosphereFxBuilder.get_fx_cache_size(), 17, "All 17 pixelfx stored in static cache", logs)
	var hits_before := _AtmosphereFxBuilder.get_fx_cache_hits()
	for path in ALL_17_PIXELFX:
		var second := _AtmosphereFxBuilder.get_cached_fx(path)
		_assert_true(second.get("frames", null) == first_frames[path], "Cache hit reuses identical SpriteFrames for %s" % path, logs)
	_assert_eq(_AtmosphereFxBuilder.get_fx_cache_hits(), hits_before + 17, "Cache hits incremented by 17 on second fetch", logs)
	logs.append("[PASS] All 17 pixelfx valid + shared static SpriteFrames cache")


func _test_dark_fantasy_props_and_no_lantern_asset(logs: Array[String]) -> void:
	var catalog := _AtmosphereFxBuilder.load_props_catalog()
	_assert_eq(bool(catalog.get("ok", false)), true, "dark_fantasy_props.json loads cleanly", logs)
	_assert_eq(int(catalog.get("prop_count", 0)), 24, "dark_fantasy_props.json defines 24 props", logs)
	for bid in [1, 2, 3]:
		var list := _AtmosphereFxBuilder.get_biome_props(bid)
		_assert_eq(list.size(), 8, "Biome %d has 8 props in dark_fantasy_props.json" % bid, logs)
		var spr := _AtmosphereFxBuilder.create_prop_sprite(list[0])
		_assert_true(spr != null and spr is Sprite2D, "create_prop_sprite produces Sprite2D for Biome %d" % bid, logs)
		if spr != null:
			_assert_eq(spr.get_child_count(), 0, "Decorative prop Sprite2D has no colliders/children", logs)
			spr.free()

	_assert_eq(FileAccess.file_exists("res://art/player_lantern_prop.png"), false, "player_lantern_prop.png file no longer exists", logs)
	_assert_eq(ResourceLoader.exists("res://art/player_lantern_prop.png"), false, "player_lantern_prop.png resource no longer exists", logs)
	logs.append("[PASS] dark_fantasy_props.json (24 props, 3 biomes) & player_lantern_prop.png removed")


func _test_biome1_intro_copy(logs: Array[String]) -> void:
	var expected := "Không còn ai sống sót dưới đáy ngục, ngoại trừ lời nguyền đang chảy trong huyết quản. Giữ ngọn đuốc sáng để tìm lối thoát."
	var actual := _GameData.get_copy("biome1_intro")
	_assert_eq(actual, expected, "biome1_intro matches exact copywriter string", logs)
	_assert_true(not actual.contains("ngoài trừ"), "biome1_intro does not contain typo 'ngoài trừ'", logs)
	_assert_true(not actual.contains("lối nguyên"), "biome1_intro does not contain typo 'lối nguyên'", logs)
	logs.append("[PASS] biome1_intro exact Vietnamese copy")


func _test_hud_and_brazier_anti_overlap(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 401)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 800.0)

	var hud := (load("res://scenes/ui/HUD.tscn") as PackedScene).instantiate()
	arena.add_child(hud)

	var banner_anchor := hud.get_node("RootControl/BannerAnchor") as Control
	var banner_panel := hud.get_node("RootControl/BannerAnchor/BannerPanel") as PanelContainer
	var banner_body := hud.get_node("RootControl/BannerAnchor/BannerPanel/MarginContainer/VBoxContainer/BannerBody") as Label
	_assert_approx(banner_anchor.offset_top, 44.0, 0.1, "HUD BannerAnchor offset_top == 44.0", logs)
	_assert_approx(banner_anchor.offset_bottom, 96.0, 0.1, "HUD BannerAnchor offset_bottom == 96.0", logs)
	_assert_approx(banner_body.custom_minimum_size.x, 272.0, 0.1, "HUD BannerBody custom_minimum_size.x == 272.0", logs)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(200.0, 256.0)
	arena.add_child(player)

	var brazier := (load("res://scenes/props/Brazier.tscn") as PackedScene).instantiate()
	brazier.set("brazier_id", "gd4_overlap_brazier")
	brazier.position = Vector2(216.0, 256.0)
	arena.add_child(brazier)

	var b_prompt := brazier.get_node("PromptPanel") as PanelContainer
	_assert_approx(b_prompt.offset_top, 4.0, 0.1, "Brazier PromptPanel placed below brazier (offset_top == 4.0)", logs)
	_assert_approx(b_prompt.offset_bottom, 20.0, 0.1, "Brazier PromptPanel offset_bottom == 20.0", logs)

	# Show banner -> Brazier prompt MUST stay hidden even when player stands right next to brazier
	hud.call("show_banner", "NGỤC TỐI", _GameData.get_copy("biome1_intro"), 5.0, "biome_intro")
	await process_frame
	_assert_eq(banner_panel.visible, true, "HUD BannerPanel visible during intro", logs)
	_assert_eq(b_prompt.visible, false, "Brazier PromptPanel hidden while HUD BannerPanel is visible (no overlap)", logs)

	# Hide banner -> Brazier prompt appears normally
	banner_panel.visible = false
	await process_frame
	_assert_eq(b_prompt.visible, true, "Brazier PromptPanel appears when HUD BannerPanel hides", logs)

	arena.free()
	rm.call("reset_run", false)
	logs.append("[PASS] HUD BannerAnchor + Brazier PromptPanel anti-overlap")


func _test_player_torch_light_and_combat_fx(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 402)
	rm.call("select_weapon", 0)

	var arena := Node2D.new()
	root.add_child(arena)
	_add_test_floor(arena, 256.0, 800.0)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	player.position = Vector2(200.0, 256.0)
	arena.add_child(player)
	await physics_frame

	# 1. Confirm LanternSprite is completely removed from Player subtree
	var lantern_nodes: Array[Node] = []
	var stack: Array[Node] = [player]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur.name.to_lower().contains("lantern"):
			lantern_nodes.append(cur)
		elif cur is Sprite2D:
			var s := cur as Sprite2D
			if s.texture != null and s.texture.resource_path == "res://art/player_lantern_prop.png":
				lantern_nodes.append(cur)
		for child in cur.get_children():
			stack.append(child)
	_assert_eq(lantern_nodes.size(), 0, "Player has 0 LanternSprite nodes", logs)
	_assert_true(player.get_node_or_null("VisualPivot/LanternSprite") == null, "Player VisualPivot/LanternSprite is null", logs)

	# 1b. Confirm TorchLight (PointLight2D + torch_flicker.gd) remains intact and responds to torch_tier (2 -> 1 -> 0)
	var torch_light := player.get_node_or_null("TorchLight") as PointLight2D
	_assert_true(torch_light != null, "Player retains TorchLight (PointLight2D)", logs)
	if torch_light != null:
		var torch_script: Script = torch_light.get_script() as Script
		_assert_true(torch_script != null and torch_script.resource_path == "res://scripts/torch_flicker.gd", "TorchLight uses torch_flicker.gd", logs)

		rm.call("debug_set_torch", 100.0) # tier 2 (STRONG)
		torch_light.call("_refresh_target_profile", true)
		torch_light.call("_process", 0.016)
		_assert_eq(int(torch_light.call("get_torch_tier")), 2, "TorchLight tier == 2 at 100% fuel", logs)
		_assert_eq(torch_light.enabled, true, "TorchLight enabled at tier 2 (STRONG)", logs)
		var energy_strong := torch_light.energy
		var scale_strong := torch_light.texture_scale

		rm.call("debug_set_torch", 30.0) # tier 1 (DIM)
		torch_light.call("_refresh_target_profile", true)
		torch_light.call("_process", 0.016)
		_assert_eq(int(torch_light.call("get_torch_tier")), 1, "TorchLight tier == 1 at 30% fuel", logs)
		_assert_eq(torch_light.enabled, true, "TorchLight enabled at tier 1 (DIM)", logs)
		var energy_dim := torch_light.energy
		var scale_dim := torch_light.texture_scale

		rm.call("debug_set_torch", 0.0) # tier 0 (OUT)
		torch_light.call("_refresh_target_profile", true)
		torch_light.call("_process", 0.016)
		_assert_eq(int(torch_light.call("get_torch_tier")), 0, "TorchLight tier == 0 at 0% fuel", logs)
		_assert_eq(torch_light.enabled, false, "TorchLight disabled at tier 0 (OUT)", logs)
		_assert_approx(torch_light.energy, 0.0, 0.001, "TorchLight energy == 0.0 at tier 0 (OUT)", logs)

		_assert_true(energy_strong > energy_dim and energy_dim > 0.0, "TorchLight energy decreases across tiers 2 -> 1 -> 0 (%.2f > %.2f > 0)" % [energy_strong, energy_dim], logs)
		_assert_true(scale_strong > scale_dim and scale_dim > 0.0, "TorchLight texture_scale decreases across tiers 2 -> 1 (%.2f > %.2f)" % [scale_strong, scale_dim], logs)

	# 2. Combat FX: warden_blade combo6 (purple_impact only, no extra sword-combo burst; fallback still spawns burst)
	var children_before := arena.get_child_count()
	player.call("_trigger_weapon_slash_fx", 1, 5)
	var sfx := player.get_node("SlashFxSprite") as AnimatedSprite2D
	if bool(player.get("_using_purple_impact_fx")):
		_assert_eq(arena.get_child_count(), children_before, "warden_blade combo6 with purple_impact does not spawn extra sword-combo burst", logs)
		_assert_eq(sfx.visible, true, "SlashFxSprite visible on combo6", logs)
		_assert_eq(sfx.animation, &"purple_impact", "SlashFxSprite animation == purple_impact on combo6", logs)
	else:
		_assert_true(arena.get_child_count() > children_before, "warden_blade combo6 fallback spawns sword-combo PixelfxBurst", logs)
	_assert_eq(sfx.scale, Vector2(1.22, 1.22), "SlashFxSprite combo6 scale preserved (1.22, 1.22)", logs)

	# 3. Combat FX: heal on player_healed
	rm.call("apply_damage", 20)
	var before_heal_children := arena.get_child_count()
	rm.call("heal_player", 15)
	_assert_true(arena.get_child_count() > before_heal_children, "player_healed spawns heal PixelfxBurst", logs)

	# 4. Combat FX: soul-rise on enemy death
	var enemy := (load("res://scenes/enemies/ShackledHusk.tscn") as PackedScene).instantiate()
	enemy.position = Vector2(360.0, 256.0)
	arena.add_child(enemy)
	await physics_frame
	var before_die_children := arena.get_child_count()
	enemy.call("take_hit", {"damage": 999, "source_pos": player.global_position})
	_assert_true(arena.get_child_count() > before_die_children, "Enemy death spawns soul-rise PixelfxBurst (+ drops)", logs)

	# 5. Combat FX: collect-burst on CellPickup collect
	var orb := (load("res://scenes/items/CellPickup.tscn") as PackedScene).instantiate()
	orb.position = Vector2(220.0, 240.0)
	arena.add_child(orb)
	var before_collect_children := arena.get_child_count()
	orb.call("_collect")
	_assert_true(arena.get_child_count() > before_collect_children, "CellPickup collect spawns collect-burst PixelfxBurst", logs)

	arena.free()
	rm.call("reset_run", false)
	logs.append("[PASS] Player TorchLight (no LanternSprite) & 4 combat Pixelfx bursts")


func _test_rune_door_and_exit_gate_fx(logs: Array[String]) -> void:
	var rm := root.get_node_or_null("RunManager")
	rm.call("start_run", 403)

	var arena := Node2D.new()
	root.add_child(arena)

	var door := (load("res://scenes/props/RuneDoor.tscn") as PackedScene).instantiate()
	arena.add_child(door)
	door.call("configure", "test_rune", "RUNE_LOCK", "lock_1", true, 1, 224.0)
	var rune_fx := door.get_node_or_null("RuneCircleFx") as AnimatedSprite2D
	_assert_true(rune_fx != null, "RuneDoor (RUNE_LOCK) attaches RuneCircleFx", logs)
	if rune_fx != null:
		_assert_eq(rune_fx.visible, true, "RuneCircleFx visible when RUNE_LOCK door is locked", logs)
		door.call("unlock")
		_assert_eq(rune_fx.visible, false, "RuneCircleFx hidden when RUNE_LOCK door unlocks", logs)

	var gate := (load("res://scenes/props/ExitGate.tscn") as PackedScene).instantiate()
	gate.set("use_final_gate_art", true)
	gate.set("requires_boss_defeated", true)
	arena.add_child(gate)
	var portal_fx := gate.get_node_or_null("PortalFx") as AnimatedSprite2D
	_assert_true(portal_fx != null, "ExitGate attaches PortalFx", logs)
	if portal_fx != null:
		_assert_eq(portal_fx.visible, false, "PortalFx hidden while ExitGate is locked", logs)
		rm.call("register_enemy_killed", "azrael", true)
		_assert_eq(portal_fx.visible, true, "PortalFx visible when ExitGate unlocks", logs)

	arena.free()
	rm.call("reset_run", false)
	logs.append("[PASS] RuneDoor rune-circle FX & ExitGate portal FX")


func _test_biome_atmosphere_builders(logs: Array[String]) -> void:
	_assert_eq(_AtmosphereFxBuilder.MAX_FX_PER_ROOM, 2, "GĐ4 Polish MAX_FX_PER_ROOM == 2", logs)
	_assert_eq(_AtmosphereFxBuilder.MAX_FX_PER_BIOME, 14, "GĐ4 Polish MAX_FX_PER_BIOME == 14", logs)
	_assert_eq(_AtmosphereFxBuilder.MAX_PROPS_PER_ROOM, 3, "GĐ4 Polish MAX_PROPS_PER_ROOM == 3", logs)
	_assert_eq(_AtmosphereFxBuilder.MAX_PROPS_PER_BIOME, 24, "GĐ4 Polish MAX_PROPS_PER_BIOME == 24", logs)
	_assert_eq(_AtmosphereFxBuilder.MAX_FIREFLIES_PER_BIOME, 3, "GĐ4 Polish MAX_FIREFLIES_PER_BIOME == 3", logs)

	for bid in [1, 2, 3]:
		var layout := _MapGenerator.generate_biome_layout(bid, 8100 + bid)
		var holder := Node2D.new()
		root.add_child(holder)
		var stats := _AtmosphereFxBuilder.build_biome_atmosphere(holder, layout, bid)
		var props_count := int(stats.get("props_count", 0))
		var fx_count := int(stats.get("fx_count", 0))
		var fireflies_count := int(stats.get("fireflies_count", 0))
		_assert_true(props_count > 0 and props_count <= 24, "Biome %d props_count (%d) <= 24" % [bid, props_count], logs)
		_assert_true(fx_count > 0 and fx_count <= 14, "Biome %d fx_count (%d) <= 14" % [bid, fx_count], logs)
		_assert_true(fireflies_count <= 3, "Biome %d fireflies_count (%d) <= 3" % [bid, fireflies_count], logs)

		var props_container := holder.get_node_or_null("AtmosphereProps")
		var fx_container := holder.get_node_or_null("AtmosphereFx")
		_assert_true(props_container != null, "Biome %d creates AtmosphereProps container" % bid, logs)
		_assert_true(fx_container != null, "Biome %d creates AtmosphereFx container" % bid, logs)

		# Verify every floor prop has z_index >= 1 and exact floor_y bottom alignment
		var floor_props_checked := 0
		var room_prop_tallies: Dictionary = {}
		if props_container != null:
			for child in props_container.get_children():
				if not (child is Sprite2D):
					continue
				var spr := child as Sprite2D
				var anchor := str(spr.get_meta("anchor", ""))
				var rid := str(spr.get_meta("room_id", "unknown"))
				room_prop_tallies[rid] = int(room_prop_tallies.get(rid, 0)) + 1
				var reg_h := float(spr.get_meta("region_height", 32.0))
				if anchor == "floor":
					floor_props_checked += 1
					_assert_true(spr.z_index >= 1, "Biome %d floor prop %s z_index (%d) >= 1" % [bid, spr.name, spr.z_index], logs)
					var bottom_pad := float(spr.get_meta("bottom_pad", 0.0))
					var floor_y := float(spr.get_meta("floor_y", 256.0))
					var computed_bottom := spr.position.y + (reg_h * 0.5 - bottom_pad) * spr.scale.y
					_assert_approx(computed_bottom, floor_y, 0.5, "Biome %d floor prop %s bottom == floor_y" % [bid, spr.name], logs)
				elif anchor == "ceiling" or anchor == "ceiling_corner":
					var top_pad := float(spr.get_meta("top_pad", 0.0))
					var ceil_y := float(spr.get_meta("ceil_y", 32.0))
					var computed_top := spr.position.y - (reg_h * 0.5 - top_pad) * spr.scale.y
					_assert_approx(computed_top, ceil_y, 0.5, "Biome %d ceiling prop %s top == ceil_y" % [bid, spr.name], logs)
		_assert_true(floor_props_checked > 0, "Biome %d verified >= 1 floor prop" % bid, logs)
		for rid in room_prop_tallies.keys():
			_assert_true(int(room_prop_tallies[rid]) <= 3, "Biome %d room %s props (%d) <= 3" % [bid, rid, int(room_prop_tallies[rid])], logs)

		# Verify per-room FX caps by room_type & fireflies visual tuning
		var room_fx_tallies: Dictionary = {}
		var room_types_by_id: Dictionary = {}
		var firefly_room_indices: Array[int] = []
		if fx_container != null:
			for child in fx_container.get_children():
				if not (child is AnimatedSprite2D):
					continue
				var fx_spr := child as AnimatedSprite2D
				var rid := str(fx_spr.get_meta("room_id", "unknown"))
				var rtype := str(fx_spr.get_meta("room_type", "COMBAT")).to_upper()
				room_fx_tallies[rid] = int(room_fx_tallies.get(rid, 0)) + 1
				room_types_by_id[rid] = rtype
				if str(fx_spr.get_meta("fx_path", "")) == _AtmosphereFxBuilder.FX_FIREFLIES:
					firefly_room_indices.append(int(fx_spr.get_meta("room_idx", -99)))
					_assert_true(fx_spr.modulate.a >= 0.39 and fx_spr.modulate.a <= 0.49, "Biome %d fireflies alpha (%.2f) in [0.40, 0.48]" % [bid, fx_spr.modulate.a], logs)
					_assert_true(fx_spr.speed_scale >= 0.59 and fx_spr.speed_scale <= 0.71, "Biome %d fireflies speed_scale (%.2f) in [0.60, 0.70]" % [bid, fx_spr.speed_scale], logs)

		for rid in room_fx_tallies.keys():
			var cnt := int(room_fx_tallies[rid])
			var rtype := str(room_types_by_id.get(rid, "COMBAT"))
			_assert_true(cnt <= 2, "Biome %d room %s FX (%d) <= 2" % [bid, rid, cnt], logs)
			if rtype == "START" or rtype == "EXIT" or rtype == "COMBAT" or rtype == "TRANSIT" or rtype == "SHOP" or rtype == "REST" or rtype == "RUNE_LOCK":
				_assert_true(cnt <= 1, "Biome %d %s room %s FX (%d) <= 1" % [bid, rtype, rid, cnt], logs)
			elif rtype == "BOSS" or rtype == "ELITE" or rtype == "SECRET":
				_assert_true(cnt <= 2, "Biome %d %s room %s FX (%d) <= 2" % [bid, rtype, rid, cnt], logs)

		for i in range(1, firefly_room_indices.size()):
			_assert_true(abs(firefly_room_indices[i] - firefly_room_indices[i - 1]) > 1, "Biome %d fireflies not placed in consecutive rooms" % bid, logs)

		holder.free()

	logs.append("[PASS] Biome 1/2/3 AtmosphereFxBuilder §24.6 caps, floor anchoring & z_index >= 1")
