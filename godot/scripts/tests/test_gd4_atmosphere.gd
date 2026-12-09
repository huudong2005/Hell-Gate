extends SceneTree

## Headless verification tests for GĐ4 Art & Atmosphere Dark Fantasy:
## - 17 new pixelfx load cleanly via AtmosphereFxBuilder / PixelfxLoader with shared SpriteFrames cache
## - dark_fantasy_props.json (24 props across 3 biomes) & player_lantern_prop.png
## - Biome 1/2/3 atmosphere props + ambient FX caps & zero colliders on props
## - Player LanternSprite facing sync & torch_tier (2/1/0) visual states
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
	_test_dark_fantasy_props_and_lantern_tex(logs)
	_test_biome1_intro_copy(logs)
	await _test_hud_and_brazier_anti_overlap(logs)
	await _test_player_lantern_and_combat_fx(logs)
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


func _test_dark_fantasy_props_and_lantern_tex(logs: Array[String]) -> void:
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

	var lantern_tex := load("res://art/player_lantern_prop.png") as Texture2D
	_assert_true(lantern_tex != null, "player_lantern_prop.png loads cleanly", logs)
	if lantern_tex != null:
		_assert_eq(lantern_tex.get_size(), Vector2(16, 16), "player_lantern_prop.png size == 16x16", logs)
	logs.append("[PASS] dark_fantasy_props.json (24 props, 3 biomes) & player_lantern_prop.png")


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


func _test_player_lantern_and_combat_fx(logs: Array[String]) -> void:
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

	# 1. LanternSprite checks
	var lantern := player.get_node_or_null("VisualPivot/LanternSprite") as Sprite2D
	_assert_true(lantern != null, "Player has VisualPivot/LanternSprite", logs)
	if lantern != null:
		_assert_true(lantern.texture != null and lantern.texture.resource_path == "res://art/player_lantern_prop.png", "LanternSprite uses player_lantern_prop.png", logs)
		var st: Variant = player.get("_state")
		st.facing = 1
		player.call("_update_lantern_visual")
		var pos_r := lantern.position.x
		st.facing = -1
		player.call("_update_lantern_visual")
		var pos_l := lantern.position.x
		_assert_true(pos_r * pos_l < 0.0, "LanternSprite X flips with facing (R=%.1f, L=%.1f)" % [pos_r, pos_l], logs)

		rm.call("debug_set_torch", 100.0) # tier 2
		player.call("_update_lantern_visual")
		var lum_strong := lantern.modulate.r + lantern.modulate.g
		rm.call("debug_set_torch", 30.0) # tier 1
		player.call("_update_lantern_visual")
		var lum_dim := lantern.modulate.r + lantern.modulate.g
		rm.call("debug_set_torch", 0.0) # tier 0
		player.call("_update_lantern_visual")
		var lum_out := lantern.modulate.r + lantern.modulate.g
		_assert_true(lum_strong > lum_dim and lum_dim > lum_out, "LanternSprite brightness decreases across torch tiers 2 -> 1 -> 0", logs)

	# 2. Combat FX: sword-combo on warden_blade combo6
	var children_before := arena.get_child_count()
	player.call("_trigger_weapon_slash_fx", 1, 5)
	_assert_true(arena.get_child_count() > children_before, "warden_blade combo6 spawns sword-combo PixelfxBurst", logs)
	var sfx := player.get_node("SlashFxSprite") as AnimatedSprite2D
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
	logs.append("[PASS] Player LanternSprite & 4 combat Pixelfx bursts")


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
	for bid in [1, 2, 3]:
		var layout := _MapGenerator.generate_biome_layout(bid, 8100 + bid)
		var holder := Node2D.new()
		root.add_child(holder)
		var stats := _AtmosphereFxBuilder.build_biome_atmosphere(holder, layout, bid)
		var props_count := int(stats.get("props_count", 0))
		var fx_count := int(stats.get("fx_count", 0))
		_assert_true(props_count > 0 and props_count <= _AtmosphereFxBuilder.MAX_PROPS_PER_BIOME, "Biome %d props_count (%d) within cap" % [bid, props_count], logs)
		_assert_true(fx_count > 0 and fx_count <= _AtmosphereFxBuilder.MAX_FX_PER_BIOME, "Biome %d fx_count (%d) within cap" % [bid, fx_count], logs)
		_assert_true(holder.get_node_or_null("AtmosphereProps") != null, "Biome %d creates AtmosphereProps container" % bid, logs)
		_assert_true(holder.get_node_or_null("AtmosphereFx") != null, "Biome %d creates AtmosphereFx container" % bid, logs)
		holder.free()

	logs.append("[PASS] Biome 1/2/3 AtmosphereFxBuilder props + FX caps")
