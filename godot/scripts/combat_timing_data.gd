class_name CombatTimingData
extends RefCounted

## Pure combat timing constants/data parsed from pixelfx JSON (Seam 3).
## Defaults mirror docs/GAME-DESIGN.md and res://fx/sword-slash.json.

const _PixelfxLoader := preload("res://scripts/pixelfx_loader.gd")

var windup: float = 0.55
var active_fx_duration: float = 0.75
var hit_time: float = 0.06
var hit_stop: float = 0.14
var shake_duration: float = 0.18
var shake_amp: float = 2.0
var push: float = 2.8
var recovery: float = 0.11
var follow_through_end: float = 0.58
var post_windup_duration: float = 0.86


func total_timeline_duration() -> float:
	return windup + post_windup_duration


func hit_timestamp_from_start() -> float:
	return windup + hit_time


func recovery_timestamp_from_start() -> float:
	return windup + minf(follow_through_end, post_windup_duration)


static func from_pixelfx_spec(spec: Dictionary) -> CombatTimingData:
	var data := CombatTimingData.new()
	if not bool(spec.get("ok", false)):
		return data

	var act_val: Variant = spec.get("act", null)
	if not (act_val is Dictionary):
		return data
	var act: Dictionary = act_val
	if not bool(act.get("has_act", false)):
		return data

	data.windup = maxf(0.0, float(act.get("windup", data.windup)))
	data.active_fx_duration = maxf(0.0, float(act.get("active_duration", data.active_fx_duration)))
	data.hit_time = maxf(0.0, float(act.get("hit_time", data.hit_time)))
	data.hit_stop = maxf(0.0, float(act.get("hit_stop", data.hit_stop)))
	data.shake_duration = maxf(0.0, float(act.get("shake_duration", data.shake_duration)))
	data.shake_amp = maxf(0.0, float(act.get("shake_amp", data.shake_amp)))
	data.push = float(act.get("push", data.push))
	data.recovery = maxf(0.0, float(act.get("recovery", data.recovery)))
	data.post_windup_duration = maxf(
		data.hit_time + data.recovery,
		float(act.get("post_windup_duration", data.post_windup_duration))
	)

	var poses: Array = act.get("poses", [])
	if poses.size() >= 2:
		# Find the second-to-last pose (start of recovery pull-back) if present
		var rec_pose: Variant = poses[poses.size() - 2]
		if rec_pose is Dictionary:
			var t_rec := float((rec_pose as Dictionary).get("t", data.follow_through_end))
			if t_rec > data.hit_time and t_rec < data.post_windup_duration:
				data.follow_through_end = t_rec

	return data


static func load_from_json(json_path: String = "res://fx/sword-slash.json") -> CombatTimingData:
	var spec := _PixelfxLoader.load_spec_from_file(json_path)
	return from_pixelfx_spec(spec)
