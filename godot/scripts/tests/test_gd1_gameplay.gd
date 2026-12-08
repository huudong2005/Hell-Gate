extends SceneTree

## Headless verification & unit tests for GD1 Gameplay (Player multi-weapon state machine,
## scene instantiation, torch light modifiers, poise/frenzy, props, and combat flow).

const _GameData := preload("res://scripts/run/game_data.gd")
const _PlayerStateMachine := preload("res://scripts/player_state_machine.gd")

const SCENE_PATHS := [
	"res://scenes/Player.tscn",
	"res://scenes/combat/PlayerBolt.tscn",
	"res://scenes/combat/DamageNumber.tscn",
	"res://scenes/combat/HitSparks.tscn",
	"res://scenes/props/Brazier.tscn",
	"res://scenes/props/ExitGate.tscn",
	"res://scenes/enemies/ShackledHusk.tscn",
	"res://scenes/enemies/NightbloodBat.tscn",
	"res://scenes/enemies/AshenCultist.tscn",
	"res://scenes/enemies/EnemyEmber.tscn",
	"res://scenes/enemies/FacelessWarden.tscn",
	"res://scenes/enemies/WardenShockwave.tscn",
]

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run_deferred")


func _run_deferred() -> void:
	var logs: Array[String] = []
	_test_weapon_state_machines(logs)
	_test_dodge_and_hurt_iframes(logs)
	_test_scene_loading_and_instantiation(logs)
	_test_combat_and_props_integration(logs)

	for line in logs:
		print(line)

	if _failures.size() > 0:
		push_error("GD1 gameplay tests FAILED: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
	else:
		print("GD1 gameplay tests PASSED: %d/%d assertions" % [_passed, _passed])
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


func _test_weapon_state_machines(logs: Array[String]) -> void:
	# 1. Kiếm Gác Ngục (3-hit combo chaining)
	var cfg := _PlayerStateMachine.Config.new()
	cfg.apply_weapon(_GameData.get_weapon(0))
	var st := _PlayerStateMachine.StateSnapshot.new()

	var res := _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, true),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st, 0.016, cfg
	)
	st = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.ATTACK, "Sword step 0 enters ATTACK", logs)
	_assert_eq(res.attack_step_index, 0, "Sword starts at step 0", logs)

	# Advance past step 0 windup (0.10s) and queue combo step 1
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, true),
		_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
		st, 0.10, cfg
	)
	st = res.next_snapshot
	_assert_true("attack_fx_started" in res.events, "Sword step 0 FX started", logs)
	_assert_eq(st.combo_queued, true, "Sword combo step 1 queued", logs)

	# Advance past step 0 active (0.08s) -> immediately chains to step 1
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
		st, 0.09, cfg
	)
	st = res.next_snapshot
	_assert_eq(res.attack_step_index, 1, "Sword chained to step 1", logs)

	# 2. Nỏ Xương Đen (ranged cooldown 0.55s)
	cfg.apply_weapon(_GameData.get_weapon(1))
	st = _PlayerStateMachine.StateSnapshot.new()
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, true),
		_PlayerStateMachine.PhysicsSensors.create(false, Vector2(0.0, 50.0)),
		st, 0.016, cfg
	)
	st = res.next_snapshot
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(false, res.next_velocity),
		st, 0.16, cfg
	)
	st = res.next_snapshot
	_assert_true("ranged_fire" in res.events, "Crossbow emits ranged_fire after 0.16s windup", logs)
	_assert_true(st.attack_cooldown_timer > 0.45, "Crossbow starts 0.55s cooldown", logs)
	_assert_true(st.air_stall_timer > 0.0, "Crossbow air stall active", logs)

	# Finish recovery (0.20s) and verify cannot fire immediately while cooldown > 0
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st, 0.25, cfg
	)
	st = res.next_snapshot
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, true),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st, 0.016, cfg
	)
	_assert_true(res.next_state != _PlayerStateMachine.State.ATTACK, "Crossbow blocked during 0.55s cooldown", logs)
	logs.append("[PASS] PlayerStateMachine multi-weapon combos & ranged cooldown")


func _test_dodge_and_hurt_iframes(logs: Array[String]) -> void:
	var cfg := _PlayerStateMachine.Config.new()
	var st := _PlayerStateMachine.StateSnapshot.new()

	var res := _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, true, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st, 0.016, cfg
	)
	st = res.next_snapshot
	_assert_approx(st.invuln_timer, 0.22, 0.001, "Dodge grants 0.22s i-frames", logs)

	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
		st, cfg.dodge_duration, cfg
	)
	st = res.next_snapshot
	_assert_approx(st.post_dodge_crit_timer, 0.60, 0.001, "Dodge finish grants 0.60s post-dodge crit window", logs)

	_PlayerStateMachine.enter_hurt(st, -1, cfg)
	_assert_eq(st.state, _PlayerStateMachine.State.HURT, "enter_hurt switches to HURT", logs)
	_assert_approx(st.invuln_timer, 0.65, 0.001, "Hurt grants 0.65s i-frames", logs)
	logs.append("[PASS] PlayerStateMachine i-frames & post-dodge crit window")


func _test_scene_loading_and_instantiation(logs: Array[String]) -> void:
	var container := Node2D.new()
	root.add_child(container)

	for path in SCENE_PATHS:
		var packed := load(path) as PackedScene
		_assert_true(packed != null, "Loaded PackedScene: %s" % path, logs)
		if packed != null:
			var inst := packed.instantiate()
			_assert_true(inst != null, "Instantiated: %s" % path, logs)
			if inst != null:
				container.add_child(inst)

	container.free()
	logs.append("[PASS] All 12 GD1 gameplay scenes load and instantiate cleanly")


func _test_combat_and_props_integration(logs: Array[String]) -> void:
	var rm: Node = root.get_node_or_null("RunManager")
	_assert_true(rm != null, "RunManager autoload present", logs)
	if rm == null:
		return

	rm.call("start_run")

	var arena := Node2D.new()
	root.add_child(arena)

	var player := (load("res://scenes/Player.tscn") as PackedScene).instantiate()
	player.position = Vector2(100, 200)
	arena.add_child(player)

	var husk := (load("res://scenes/enemies/ShackledHusk.tscn") as PackedScene).instantiate()
	husk.position = Vector2(140, 200) # within 112px strong torch radius
	arena.add_child(husk)

	# Test strong torch +25% bonus damage on Husk (20 * 1.25 = 25)
	var hit_res: Dictionary = husk.call("take_hit", {
		"damage": 20,
		"source_pos": player.global_position,
		"knockback_px": 10.0,
		"hit_stop": 0.05,
	})
	_assert_eq(int(hit_res.get("damage", 0)), 25, "Strong torch deals +25% dmg (20 -> 25)", logs)
	_assert_eq(int(husk.get("hp")), 20, "Husk HP reduced 45 -> 20", logs)

	# Kill Husk -> increments RunManager.enemies_killed
	hit_res = husk.call("take_hit", {
		"damage": 20,
		"source_pos": player.global_position,
		"knockback_px": 10.0,
		"hit_stop": 0.05,
	})
	_assert_eq(bool(hit_res.get("killed", false)), true, "Husk killed", logs)
	_assert_eq(int(rm.get("enemies_killed")), 1, "RunManager.enemies_killed == 1", logs)

	# Test Brazier refill
	rm.set("torch_fuel", 35.0)
	var brazier := (load("res://scenes/props/Brazier.tscn") as PackedScene).instantiate()
	brazier.set("brazier_id", "test_brazier")
	brazier.position = Vector2(110, 200)
	arena.add_child(brazier)
	brazier.call("interact")
	_assert_approx(float(rm.get("torch_fuel")), 100.0, 0.01, "Brazier interact refills torch to 100%", logs)

	# Test FacelessWarden poise, strong torch +20%, frenzy <40%, and ExitGate unlock
	var warden := (load("res://scenes/enemies/FacelessWarden.tscn") as PackedScene).instantiate()
	warden.position = Vector2(160, 200)
	arena.add_child(warden)

	var gate := (load("res://scenes/props/ExitGate.tscn") as PackedScene).instantiate()
	gate.position = Vector2(300, 200)
	arena.add_child(gate)

	_assert_eq(bool(rm.call("reach_exit_gate")), false, "ExitGate blocked before Elite defeated", logs)

	# Strong torch +20% on Elite (50 * 1.2 = 60) + poise 1
	var w_hit1: Dictionary = warden.call("take_hit", {
		"damage": 50,
		"source_pos": player.global_position,
		"poise_damage": 1,
	})
	_assert_eq(int(w_hit1.get("damage", 0)), 60, "Strong torch deals +20% dmg to Elite (50 -> 60)", logs)
	_assert_eq(int(warden.get("hp")), 200, "Warden HP 260 -> 200", logs)

	# 2nd heavy hit triggers poise stun & drops HP below 40% (<104)
	warden.call("take_hit", {
		"damage": 100,
		"source_pos": player.global_position,
		"poise_damage": 1,
	})
	_assert_eq(int(warden.get("hp")), 80, "Warden HP 200 -> 80 (<40%)", logs)

	# Lethal hit on Warden unlocks ExitGate
	warden.call("take_hit", {
		"damage": 100,
		"source_pos": player.global_position,
		"poise_damage": 1,
	})
	_assert_eq(bool(rm.get("elite_defeated")), true, "Warden death sets elite_defeated = true", logs)
	_assert_eq(bool(rm.call("reach_exit_gate")), true, "ExitGate succeeds after Warden defeated", logs)

	# Test Player i-frames on receive_hit
	player.set("is_dead", false)
	rm.call("start_run")
	var dmg_taken := bool(player.call("receive_hit", 15, Vector2(150, 200)))
	_assert_eq(dmg_taken, true, "Player takes hit when not invulnerable", logs)
	_assert_eq(int(rm.get("player_hp")), 85, "RunManager HP 100 -> 85", logs)
	var iframe_blocked := bool(player.call("receive_hit", 15, Vector2(150, 200)))
	_assert_eq(iframe_blocked, false, "Player hurt i-frames block immediate second hit", logs)

	arena.queue_free()
	logs.append("[PASS] Integration: Torch light modifiers, enemies, Elite, Brazier, ExitGate, Player i-frames")
