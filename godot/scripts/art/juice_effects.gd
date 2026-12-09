class_name JuiceEffects
extends RefCounted

## Pure calculation helpers for Art Pass Squash & Stretch and secondary motion
## (applied strictly to VisualPivot so physics/hurtbox colliders stay intact).


static func compute_squash_target(event_name: String, impact_vy: float = 0.0) -> Vector2:
	match event_name:
		"jump_anticipation":
			return Vector2(1.14, 0.86)
		"jumped", "double_jumped":
			return Vector2(0.84, 1.18)
		"landed":
			var t := clampf(impact_vy / 360.0, 0.3, 1.0)
			return Vector2(lerpf(1.12, 1.26, t), lerpf(0.88, 0.76, t))
		"dodged":
			return Vector2(1.18, 0.84)
		"attack_windup":
			return Vector2(0.92, 1.08)
		"attack_active":
			return Vector2(1.10, 0.92)
		"hurt":
			return Vector2(0.86, 1.14)
		_:
			return Vector2.ONE


static func step_squash(current: Vector2, delta: float, recovery_speed: float = 14.0) -> Vector2:
	var alpha := minf(1.0, maxf(0.0, delta) * recovery_speed)
	return current.lerp(Vector2.ONE, alpha)


static func compute_cape_points(facing: int, velocity: Vector2, elapsed: float) -> PackedVector2Array:
	var dir_x := -1.0 if facing >= 0 else 1.0
	var speed_ratio := clampf(velocity.length() / 220.0, 0.0, 1.0)
	var trail_len := lerpf(5.0, 13.0, speed_ratio)
	var lift_y := clampf(-velocity.y * 0.03, -6.0, 6.0)
	var flutter := sin(elapsed * (12.0 if speed_ratio > 0.15 else 4.5)) * (1.5 + speed_ratio * 1.5)

	var shoulder := Vector2(dir_x * 2.0, -20.0)
	var pts := PackedVector2Array()
	for i in range(5):
		var u := float(i) / 4.0
		var px := shoulder.x + dir_x * (trail_len * u) - clampf(velocity.x * 0.025 * u, -6.0, 6.0)
		var py := shoulder.y + (6.0 * u) + lift_y * u + flutter * u
		pts.append(Vector2(roundf(px), roundf(py)))
	return pts
