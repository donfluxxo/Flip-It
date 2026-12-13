extends SceneTree
## Werkzeug: Wie breit ist das Erfolgsfenster? Fester Abwurf, Drehtempo und Abwurfwinkel werden
## in einem Raster variiert, gezählt werden Siege pro Modus.
##   MODES=0,1 LEVEL=0 godot --headless --fixed-fps 120 --path . --script res://tests/window_sweep.gd
const Lab = preload("res://tests/throw_lab.gd")

func _initialize() -> void:
	_run()

func _run() -> void:
	var lab = Lab.new(self)
	var level := int(OS.get_environment("LEVEL")) if OS.get_environment("LEVEL") != "" else 0
	var modes := (OS.get_environment("MODES") if OS.get_environment("MODES") != "" else "0,1,2,3").split(",")
	await lab.start(level)
	var g = lab.game
	var targets := {0: Vector2(330, 880), 1: Vector2(320, 670), 2: Vector2(370, 730), 3: Vector2(390, 671), 4: Vector2(320, 670)}
	for m in modes:
		g.set_mode(int(m))
		var wins := 0
		var total := 0
		var reasons := {}
		var t_flight := 0.75
		var s := Levels.START + Vector2(0, -60)
		var target: Vector2 = targets[level] + Vector2(0, -90)
		var v := (target - s - Vector2(0, 0.5 * 980.0 * t_flight * t_flight)) / t_flight
		for wi in 13:
			for vi in 5:
				var w := 6.0 + wi * 0.5
				var vv := v * (0.9 + 0.05 * vi)
				var r = await lab.drop(s, 0.0, vv, w)
				total += 1
				if r.state != "FAIL":
					wins += 1
				else:
					reasons[r.reason] = reasons.get(r.reason, 0) + 1
		print("Modus %s Level %d: %d/%d Siege  %s" % [LandingJudge.DIFFICULTY_NAMES[int(m)], level + 1, wins, total, reasons])
	quit(0)
