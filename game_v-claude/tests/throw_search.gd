extends SceneTree
## Werkzeug (kein Pass/Fail-Test): probiert zufällige Handwürfe mit echtem Griff und zählt Ergebnisse.
## Hilft beim Tuning: "Wie oft gelingt ein zufälliger Wurf?"
##   LEVEL=0 N=400 godot --headless --fixed-fps 120 --path . --script res://tests/throw_search.gd
## Ein Wurf = an einer Stelle greifen, zwei gerade Zeigerstrecken mit je eigener Richtung/Tempo, loslassen.

const Lab = preload("res://tests/throw_lab.gd")


func _initialize() -> void:
	_run()


func _run() -> void:
	var lab = Lab.new(self)
	var level := int(OS.get_environment("LEVEL")) if OS.get_environment("LEVEL") != "" else 0
	var n := int(OS.get_environment("N")) if OS.get_environment("N") != "" else 120
	await lab.start(level)
	if OS.get_environment("MODE") != "":
		lab.game.set_mode(int(OS.get_environment("MODE")))
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var counts := {}
	for k in n:
		var gy := rng.randf_range(-65, 75)
		var speed := rng.randf_range(250, 1100)
		var ang := deg_to_rad(rng.randf_range(-150, -30))
		var t1 := rng.randf_range(0.05, 0.25)
		var speed2 := rng.randf_range(0, 1100)
		var ang2 := deg_to_rad(rng.randf_range(-180, 0))
		var ts := rng.randf_range(0.0, 0.2)
		var dir := Vector2.from_angle(ang)
		var dir2 := Vector2.from_angle(ang2)
		var path := func(t: float) -> Vector2:
			return dir * speed * minf(t, t1) + dir2 * speed2 * maxf(0.0, t - t1)
		var r = await lab.throw(Vector2(0, gy), path, t1 + ts)
		counts[r.state] = counts.get(r.state, 0) + 1
		if r.state == "FAIL":
			counts[r.reason] = counts.get(r.reason, 0) + 1
		if r.state != "FAIL":
			print("#%d griff y=%.1f  %.0f px/s @ %.0f° für %.3f s, dann %.0f px/s @ %.0f° für %.3f s -> %s (%.0f°, Flug %.2f s)" % [
				k, gy, speed, rad_to_deg(ang), t1, speed2, rad_to_deg(ang2), ts, r.state, r.rotation_deg, r.airtime])
	print("Level %d, %d Würfe: %s" % [level + 1, n, counts])
	quit(0)
