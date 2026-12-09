extends CPUParticles2D

## Self-freeing pixel burst particle effect for combat hits, crits, embers, and dust.

var _elapsed: float = 0.0
var _max_life: float = 0.7


func burst(preset: String = "blood", dir_x: float = 1.0, count_mult: float = 1.0) -> void:
	var spread_dir := Vector2(dir_x, -0.35).normalized()
	direction = spread_dir

	match preset:
		"crit":
			color = Color(1.0, 0.761, 0.239, 1.0)
			amount = 14
			initial_velocity_min = 55.0
			initial_velocity_max = 115.0
			spread = 55.0
			gravity = Vector2(0.0, 220.0)
			lifetime = 0.35
		"fire":
			color = Color(1.0, 0.541, 0.165, 1.0)
			amount = 12
			direction = Vector2(0.0, -1.0)
			initial_velocity_min = 30.0
			initial_velocity_max = 75.0
			spread = 70.0
			gravity = Vector2(0.0, -40.0)
			lifetime = 0.45
		"death":
			color = Color(0.620, 0.106, 0.141, 1.0)
			amount = 20
			direction = Vector2(0.0, -0.6)
			initial_velocity_min = 45.0
			initial_velocity_max = 120.0
			spread = 110.0
			gravity = Vector2(0.0, 280.0)
			lifetime = 0.50
		"dust":
			color = Color(0.420, 0.518, 0.678, 0.75)
			amount = 6
			direction = Vector2(-dir_x, -0.4)
			initial_velocity_min = 18.0
			initial_velocity_max = 40.0
			spread = 45.0
			gravity = Vector2(0.0, 60.0)
			lifetime = 0.25
		_:
			# blood
			color = Color(0.878, 0.235, 0.235, 1.0)
			amount = 10
			initial_velocity_min = 45.0
			initial_velocity_max = 95.0
			spread = 50.0
			gravity = Vector2(0.0, 260.0)
			lifetime = 0.32

	amount = maxi(1, roundi(float(amount) * maxf(0.1, count_mult)))
	_max_life = lifetime + 0.18
	emitting = true


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _max_life:
		queue_free()
