extends SceneTree

## Headless unit tests for GĐ0 seams (Seam 1: PlayerStateMachine, Seam 2: PixelfxLoader, Seam 3: CombatTimingData).
## Run with:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path hell-gate/godot/hell-gate --script res://scripts/tests/test_seams.gd

const _PixelfxLoader := preload("res://scripts/pixelfx_loader.gd")
const _CombatTimingData := preload("res://scripts/combat_timing_data.gd")
const _PlayerStateMachine := preload("res://scripts/player_state_machine.gd")

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	var summary := run_all()
	for line in summary["logs"]:
		print(line)
	if summary["failed"] > 0:
		push_error("Seam tests FAILED: %d passed, %d failed" % [summary["passed"], summary["failed"]])
		quit(1)
	else:
		print("Seam tests PASSED: %d/%d assertions" % [summary["passed"], summary["passed"]])
		quit(0)


func run_all() -> Dictionary:
	_failures.clear()
	_passed = 0
	var logs: Array[String] = []

	_test_pixelfx_torch(logs)
	_test_pixelfx_sword_slash(logs)
	_test_pixelfx_invalid_and_pivot(logs)
	_test_player_locomotion_and_double_jump(logs)
	_test_player_coyote_and_jump_buffer(logs)
	_test_player_dodge(logs)
	_test_player_attack_windup_hitstop_recovery(logs)

	return {
		"passed": _passed,
		"failed": _failures.size(),
		"failures": _failures.duplicate(),
		"logs": logs,
	}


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


func _test_pixelfx_torch(logs: Array[String]) -> void:
	var loaded := _PixelfxLoader.load_json_dict("res://fx/torch.json")
	_assert_true(bool(loaded.get("ok", false)), "torch.json loaded", logs)
	var spec := _PixelfxLoader.parse_spec(loaded.get("data", {}))
	_assert_true(bool(spec.get("ok", false)), "torch parse_spec ok", logs)
	_assert_eq(spec.get("frame_count", -1), 60, "torch has 60 frames", logs)
	_assert_eq((spec.get("frame_rects", []) as Array).size(), 60, "torch frame_rects count == 60", logs)
	_assert_approx(float(spec.get("fps", 0.0)), 30.0, 0.001, "torch fps == 30", logs)
	_assert_eq(spec.get("loop", false), true, "torch loop == true", logs)
	_assert_eq(spec.get("pivot", Vector2.ZERO), Vector2(36, 94), "torch pivot == (36, 94)", logs)
	_assert_eq(spec.get("frame_size", Vector2i.ZERO), Vector2i(72, 120), "torch frame_size == (72, 120)", logs)
	logs.append("[PASS] PixelfxLoader torch.json")


func _test_pixelfx_sword_slash(logs: Array[String]) -> void:
	var loaded := _PixelfxLoader.load_json_dict("res://fx/sword-slash.json")
	_assert_true(bool(loaded.get("ok", false)), "sword-slash.json loaded", logs)
	var spec := _PixelfxLoader.parse_spec(loaded.get("data", {}))
	_assert_true(bool(spec.get("ok", false)), "sword-slash parse_spec ok", logs)
	_assert_eq(spec.get("frame_count", -1), 24, "sword-slash has 24 frames", logs)
	_assert_eq((spec.get("frame_rects", []) as Array).size(), 24, "sword-slash frame_rects count == 24", logs)
	_assert_approx(float(spec.get("fps", 0.0)), 30.0, 0.001, "sword-slash fps == 30", logs)
	_assert_eq(spec.get("loop", true), false, "sword-slash loop == false", logs)
	_assert_eq(spec.get("pivot", Vector2.ZERO), Vector2(44, 92), "sword-slash pivot == (44, 92)", logs)
	_assert_approx(float(spec.get("hit_stop", 0.0)), 0.14, 0.0001, "sword-slash hit_stop == 0.14", logs)

	var act: Dictionary = spec.get("act", {})
	_assert_true(bool(act.get("has_act", false)), "sword-slash has act data", logs)
	_assert_approx(float(act.get("windup", 0.0)), 0.55, 0.0001, "sword-slash windup == 0.55", logs)
	_assert_approx(float(act.get("hit_time", 0.0)), 0.06, 0.0001, "sword-slash hit_time == 0.06", logs)
	_assert_approx(float(act.get("shake_duration", 0.0)), 0.18, 0.0001, "sword-slash shake_duration == 0.18", logs)
	_assert_approx(float(act.get("shake_amp", 0.0)), 2.0, 0.0001, "sword-slash shake_amp == 2.0", logs)
	_assert_approx(float(act.get("recovery", 0.0)), 0.11, 0.0001, "sword-slash recovery == 0.11", logs)

	var timing := _CombatTimingData.from_pixelfx_spec(spec)
	_assert_approx(timing.hit_stop, 0.14, 0.0001, "CombatTimingData.hit_stop == 0.14", logs)
	_assert_approx(timing.total_timeline_duration(), 1.41, 0.0001, "CombatTimingData total == 1.41", logs)
	logs.append("[PASS] PixelfxLoader sword-slash.json & CombatTimingData")


func _test_pixelfx_invalid_and_pivot(logs: Array[String]) -> void:
	var bad := _PixelfxLoader.parse_spec({})
	_assert_eq(bad.get("ok", true), false, "empty dict rejected", logs)
	_assert_true(not str(bad.get("error", "")).is_empty(), "empty dict produces error message", logs)

	var off_r := _PixelfxLoader.compute_offset_for_pivot(Vector2i(136, 104), Vector2(44, 92), 1, true)
	var off_l := _PixelfxLoader.compute_offset_for_pivot(Vector2i(136, 104), Vector2(44, 92), -1, true)
	_assert_eq(off_r, Vector2(24, -40), "facing +1 pivot offset == (24, -40)", logs)
	_assert_eq(off_l, Vector2(-24, -40), "facing -1 pivot offset == (-24, -40)", logs)
	logs.append("[PASS] PixelfxLoader validation & pivot flip")


func _test_player_locomotion_and_double_jump(logs: Array[String]) -> void:
	var cfg := _PlayerStateMachine.Config.new()
	var st := _PlayerStateMachine.StateSnapshot.new()
	var dt := 1.0 / 60.0

	# IDLE -> RUN
	var res := _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st,
		dt,
		cfg
	)
	st = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.RUN, "IDLE -> RUN on move_x=1", logs)
	_assert_eq(res.next_facing, 1, "facing == 1", logs)
	_assert_true(res.next_velocity.x > 0.0, "RUN velocity.x > 0", logs)

	# RUN -> JUMP
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, true, true, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
		st,
		dt,
		cfg
	)
	st = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.JUMP, "RUN -> JUMP on jump press", logs)
	_assert_true("jumped" in res.events, "emits jumped event", logs)
	_assert_true(res.next_velocity.y < 0.0, "JUMP velocity.y < 0", logs)
	_assert_eq(res.next_air_jumps_left, 1, "air_jumps_left remains 1 after ground jump", logs)

	# JUMP -> FALL when velocity.y reaches >= 0
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(false, Vector2(res.next_velocity.x, 5.0)),
		st,
		dt,
		cfg
	)
	st = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.FALL, "JUMP -> FALL when falling", logs)

	# FALL -> double JUMP
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(-1.0, true, true, false, false),
		_PlayerStateMachine.PhysicsSensors.create(false, res.next_velocity),
		st,
		dt,
		cfg
	)
	st = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.JUMP, "FALL -> JUMP on double jump", logs)
	_assert_true("double_jumped" in res.events, "emits double_jumped event", logs)
	_assert_eq(res.next_air_jumps_left, 0, "air_jumps_left == 0 after double jump", logs)
	_assert_eq(res.next_facing, -1, "facing updated to -1 on air turn", logs)

	# No triple jump when air_jumps_left == 0
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(-1.0, true, true, false, false),
		_PlayerStateMachine.PhysicsSensors.create(false, Vector2(res.next_velocity.x, 10.0)),
		st,
		dt,
		cfg
	)
	st = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.FALL, "cannot triple jump", logs)
	_assert_true(not ("double_jumped" in res.events), "no double_jumped event on 3rd jump", logs)

	# Expire jump_buffer_timer (> 0.10s) before landing so landing does not buffered-jump
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(false, Vector2(0.0, 50.0)),
		st,
		0.12,
		cfg
	)
	st = res.next_snapshot

	# Land -> resets air_jumps_left to 1 and state IDLE
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st,
		dt,
		cfg
	)
	_assert_eq(res.next_state, _PlayerStateMachine.State.IDLE, "land -> IDLE", logs)
	_assert_eq(res.next_air_jumps_left, 1, "landing resets air_jumps_left to 1", logs)
	logs.append("[PASS] PlayerStateMachine locomotion & double jump")


func _test_player_coyote_and_jump_buffer(logs: Array[String]) -> void:
	var cfg := _PlayerStateMachine.Config.new()
	var st := _PlayerStateMachine.StateSnapshot.new()

	# Stand on floor to prime coyote timer
	var res := _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2(100.0, 0.0)),
		st,
		0.016,
		cfg
	)
	st = res.next_snapshot

	# Walk off ledge for 0.05s (< 0.10s coyote_time)
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(false, Vector2(100.0, 10.0)),
		st,
		0.05,
		cfg
	)
	st = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.FALL, "walking off ledge enters FALL", logs)

	# Press jump within coyote window -> normal jump, double jump still preserved!
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, true, true, false, false),
		_PlayerStateMachine.PhysicsSensors.create(false, res.next_velocity),
		st,
		0.016,
		cfg
	)
	st = res.next_snapshot
	_assert_true("jumped" in res.events, "coyote time triggers ground jump", logs)
	_assert_eq(res.next_air_jumps_left, 1, "coyote jump preserves air_jumps_left == 1", logs)

	# Jump buffer: exhaust air jumps, press jump 0.05s before landing, then land
	st.air_jumps_left = 0
	st.coyote_timer = 0.0
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, true, true, false, false),
		_PlayerStateMachine.PhysicsSensors.create(false, Vector2(0.0, 80.0)),
		st,
		0.05,
		cfg
	)
	st = res.next_snapshot
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, true, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st,
		0.016,
		cfg
	)
	_assert_eq(res.next_state, _PlayerStateMachine.State.JUMP, "jump buffer triggers on landing", logs)
	_assert_true("jumped" in res.events, "jump buffer emits jumped", logs)
	logs.append("[PASS] PlayerStateMachine coyote time & jump buffer")


func _test_player_dodge(logs: Array[String]) -> void:
	var cfg := _PlayerStateMachine.Config.new()
	var st := _PlayerStateMachine.StateSnapshot.new()

	var res := _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(-1.0, false, false, true, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st,
		0.016,
		cfg
	)
	st = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.DODGE, "enters DODGE immediately", logs)
	_assert_true("dodged" in res.events, "emits dodged", logs)
	_assert_approx(res.next_velocity.x, -cfg.dodge_speed, 0.01, "dodge velocity matches facing * dodge_speed", logs)

	# Step past dodge_duration
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
		st,
		cfg.dodge_duration,
		cfg
	)
	st = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.IDLE, "exits DODGE to IDLE", logs)
	_assert_true("dodge_finished" in res.events, "emits dodge_finished", logs)
	_assert_true(res.next_dodge_cooldown > 0.0, "dodge cooldown remains active after dodge", logs)

	# Cannot dodge while cooldown active
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(1.0, false, false, true, false),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st,
		0.016,
		cfg
	)
	_assert_true(res.next_state != _PlayerStateMachine.State.DODGE, "dodge blocked during cooldown", logs)
	logs.append("[PASS] PlayerStateMachine dodge & cooldown")


func _test_player_attack_windup_hitstop_recovery(logs: Array[String]) -> void:
	var spec := _PixelfxLoader.load_spec_from_file("res://fx/sword-slash.json")
	var cfg := _PlayerStateMachine.Config.new()
	cfg.combat_timing = _CombatTimingData.from_pixelfx_spec(spec)
	var st := _PlayerStateMachine.StateSnapshot.new()

	# Press attack -> immediate windup frame 0
	var res := _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, true),
		_PlayerStateMachine.PhysicsSensors.create(true, Vector2.ZERO),
		st,
		0.016,
		cfg
	)
	st = res.next_snapshot
	_assert_eq(res.next_state, _PlayerStateMachine.State.ATTACK, "enters ATTACK immediately", logs)
	_assert_eq(res.attack_phase, "windup", "starts in windup phase", logs)
	_assert_eq(res.attack_frame, 0, "starts on attack frame 0", logs)
	_assert_true("attack_started" in res.events, "emits attack_started", logs)

	# Advance to windup completion (0.55s) -> active FX starts
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
		st,
		0.55,
		cfg
	)
	st = res.next_snapshot
	_assert_true("attack_fx_started" in res.events, "emits attack_fx_started at windup=0.55s", logs)
	_assert_eq(res.attack_phase, "active", "enters active phase", logs)
	_assert_eq(res.attack_frame, 1, "active phase uses attack frame 1", logs)

	# Advance 0.06s to hit -> triggers hit-stop 0.14s
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
		st,
		0.06,
		cfg
	)
	st = res.next_snapshot
	_assert_true("attack_hit" in res.events, "emits attack_hit at t=0.61s", logs)
	_assert_true(res.is_frozen, "hit triggers freeze", logs)
	_assert_approx(res.next_hit_stop_timer, 0.14, 0.0001, "hit_stop_timer == 0.14", logs)
	var frozen_elapsed := res.next_state_elapsed

	# Step 0.10s inside hit-stop -> stays frozen, state_elapsed unchanged
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
		st,
		0.10,
		cfg
	)
	st = res.next_snapshot
	_assert_true(res.is_frozen, "remains frozen inside 0.14s hit-stop", logs)
	_assert_approx(res.next_state_elapsed, frozen_elapsed, 0.0001, "state_elapsed frozen during hit-stop", logs)

	# Finish remaining 0.04s of hit-stop
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
		st,
		0.04,
		cfg
	)
	st = res.next_snapshot
	_assert_true(res.next_hit_stop_timer <= 0.0001, "hit-stop finishes at 0.14s", logs)
	_assert_eq(res.is_frozen, false, "unfreezes cleanly at 0.14s", logs)

	# Advance into recovery (e.g. +0.60s -> state_elapsed ~1.21s < 1.41s)
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
		st,
		0.60,
		cfg
	)
	st = res.next_snapshot
	_assert_eq(res.attack_phase, "recovery", "enters recovery phase", logs)
	_assert_eq(res.attack_frame, 3, "recovery uses attack frame 3", logs)

	# Finish remaining attack duration (+0.25s -> past 1.41s)
	res = _PlayerStateMachine.step(
		_PlayerStateMachine.InputSnapshot.create(0.0, false, false, false, false),
		_PlayerStateMachine.PhysicsSensors.create(true, res.next_velocity),
		st,
		0.25,
		cfg
	)
	_assert_true("attack_finished" in res.events, "emits attack_finished", logs)
	_assert_eq(res.next_state, _PlayerStateMachine.State.IDLE, "returns to IDLE after recovery", logs)
	logs.append("[PASS] PlayerStateMachine attack windup -> hit-stop -> recovery")
