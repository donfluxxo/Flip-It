extends SceneTree
## Werkzeug: Wie reproduzierbar ist ein Wurf je Modus?
## Gleicher Handwurf, 16-mal mit winzigen Abweichungen (Startpunkt ±3 px, Tempo ±2 %).
## Gemessen: Streuung von Drehtempo und Ort 0,4 s nach dem Loslassen (noch im Flug, also ohne
## Aufprall-Chaos), dazu die Siege. Kleinere Streuung = besser reproduzierbar.
##   godot --headless --fixed-fps 120 --path . --script res://tests/spread_check.gd

const Lab = preload("res://tests/throw_lab.gd")


func _initialize() -> void:
	_run()


func _run() -> void:
	var lab = Lab.new(self)
	await lab.start(0)
	var rng := RandomNumberGenerator.new()
	var throws := [
		{"grab": Vector2(0, -34), "a1": -115.0, "s1": 1100.0, "t1": 0.16, "a2": -29.0, "s2": 746.0, "t": 0.21},
		{"grab": Vector2(0, 64), "a1": -141.0, "s1": 676.0, "t1": 0.11, "a2": -104.0, "s2": 502.0, "t": 0.25},
	]
	for mode in LandingJudge.DIFFICULTY_NAMES.size():
		lab.game.set_mode(mode)
		rng.seed = 1
		var line := "%-7s" % LandingJudge.DIFFICULTY_NAMES[mode]
		for th in throws:
			var rots := []
			var xs := []
			var wins := 0
			for k in 16:
				var jitter := Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
				var f := rng.randf_range(0.98, 1.02)
				var d1: Vector2 = Vector2.from_angle(deg_to_rad(th.a1)) * th.s1 * f
				var d2: Vector2 = Vector2.from_angle(deg_to_rad(th.a2)) * th.s2 * f
				var t1: float = th.t1
				var path := func(t: float) -> Vector2:
					return d1 * minf(t, t1) + d2 * maxf(0.0, t - t1)
				var g = lab.game
				g.new_attempt()
				await lab.ticks(30)
				var start: Vector2 = g.bottle.global_transform * (th.grab + jitter)
				g.try_grab(-1, start)
				var n := int(th.t * 120)
				for i in n:
					g.move_pointer(start + path.call((i + 1) / 120.0))
					await physics_frame
				g.release_pointer()
				await lab.ticks(48)
				rots.append(g.bottle.angular_velocity)
				xs.append(g.bottle.global_position.x)
				var waited := 0
				while not g.judge.is_result() and waited < 960:
					await physics_frame
					waited += 1
				if g.judge.state == LandingJudge.State.WIN or g.judge.state == LandingJudge.State.MEGA_WIN:
					wins += 1
			line += " | ω ±%4.2f rad/s  Ort ±%3.0f px  Siege %2d/16" % [_std(rots), _std(xs), wins]
		print(line)
	quit(0)


func _std(values: Array) -> float:
	var m := 0.0
	for v in values:
		m += v
	m /= values.size()
	var s := 0.0
	for v in values:
		s += (v - m) * (v - m)
	return sqrt(s / values.size())
