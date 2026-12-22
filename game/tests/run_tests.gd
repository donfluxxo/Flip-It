extends SceneTree
## Headless-Testsuite. Aufruf (im Ordner game):
##   godot --headless --fixed-fps 120 --path . --script res://tests/run_tests.gd
## Exitcode 0 = alles bestanden, 1 = mindestens eine Prüfung fehlgeschlagen.

const Lab = preload("res://tests/throw_lab.gd")

var lab
var failures := 0
var passes := 0


func _initialize() -> void:
	_run()


func check(name: String, ok: bool, detail := "") -> void:
	if ok:
		passes += 1
		print("  ok    %s  %s" % [name, detail])
	else:
		failures += 1
		print("  FAIL  %s  %s" % [name, detail])


func _run() -> void:
	lab = Lab.new(self)
	print("Flip It! (Claude-Variante) – Tests")
	await test_rest_all_levels()
	await test_water_free_flight()
	await test_angular_momentum()
	await test_water_slows_spin()
	await test_grab_hold_and_shake()
	await test_neck_vs_belly()
	await test_input_events()
	await test_judge_basics()
	await test_reachable_wins()
	await test_hand_flip()
	await test_swipe_damped()
	test_flavor()
	test_flip_bonus()
	await test_flip_popups()
	test_save_data()
	await test_difficulty_and_menu()
	test_water_surface()
	await test_grab_grid()
	await test_polish()
	await test_verdict_matches_final_pose()
	await test_camera_follow()
	await test_progress()
	test_online_scores()
	test_account()
	await test_throw_hint()
	print("%d bestanden, %d fehlgeschlagen" % [passes, failures])
	# Spiel vor dem Beenden abbauen, damit laufende Klänge sauber gestoppt sind.
	lab.game.queue_free()
	for i in 5:
		await process_frame
	quit(1 if failures > 0 else 0)


# --- Hilfen ------------------------------------------------------------------

func system_angular_momentum(b: Bottle) -> float:
	var state := PhysicsServer2D.body_get_direct_state(b.get_rid())
	var mb: float = b.mass
	var cb: Vector2 = b.global_transform * BottleShape.DRY_COM
	var mw: float = b.water.total_mass if b.coupled else 0.0
	var c: Vector2 = (cb * mb + b.water.center_of_mass() * mw) / (mb + mw)
	var l: float = b.angular_velocity / state.inverse_inertia + mb * WaterSim.cross(cb - c, b.linear_velocity)
	if b.coupled:
		l += b.water.angular_momentum_about(c)
	return l


func launch(b: Bottle, pos: Vector2, v: Vector2, w: float) -> void:
	lab.game.new_attempt()
	await lab.ticks(2)
	b.reset_to(Transform2D(0.0, pos), v, w)
	await lab.ticks(4)


## Weltpunkt -> Fensterkoordinaten, wie sie ein echtes Maus-/Touch-Event hätte.
func to_screen(world: Vector2) -> Vector2:
	return root.get_final_transform() * (root.get_canvas_transform() * world)


func water_local_com(b: Bottle) -> Vector2:
	return b.global_transform.affine_inverse() * b.water.center_of_mass()


# --- Tests -------------------------------------------------------------------

func test_rest_all_levels() -> void:
	print("Ruhe: Flasche bleibt in jedem Level am Start stehen")
	for i in Levels.all().size():
		await lab.start(i)
		await lab.ticks(360)
		var b: Bottle = lab.game.bottle
		var drift: float = b.global_position.distance_to(Levels.START)
		var wc := water_local_com(b)
		var finite := true
		for p in b.water.pos:
			finite = finite and p.is_finite()
		check("Level %d steht" % (i + 1), drift < 2.0 and absf(b.rotation) < 0.01 and lab.game.judge.state == LandingJudge.State.READY,
			"Versatz %.2f px, Winkel %.4f" % [drift, b.rotation])
		check("Level %d Wasser unten" % (i + 1), finite and wc.y > 35.0, "Wasser-Schwerpunkt lokal y = %.1f" % wc.y)


func test_water_free_flight() -> void:
	print("Wasser im freien Flug: keine Extra-Schwerkraft relativ zur Flasche")
	await lab.start(0)
	var b: Bottle = lab.game.bottle
	await launch(b, Vector2(270, -3000), Vector2(0, -900), 0.0)
	var before := water_local_com(b)
	await lab.ticks(60)
	var after := water_local_com(b)
	check("Wasser bleibt liegen", before.distance_to(after) < 2.0, "Wasser-Schwerpunkt verschiebt sich um %.2f px" % before.distance_to(after))


func test_angular_momentum() -> void:
	print("Drehimpuls im freien Flug")
	await lab.start(0)
	var b: Bottle = lab.game.bottle
	for coupled in [false, true]:
		b.set_coupled(coupled)
		await launch(b, Vector2(270, -3000), Vector2(0, -600), 8.0)
		var l0 := system_angular_momentum(b)
		await lab.ticks(60)
		var l1 := system_angular_momentum(b)
		var loss := 1.0 - l1 / l0
		var limit := 0.001 if not coupled else 0.08
		check("Kopplung %s: L erhalten" % ("an" if coupled else "aus"), absf(loss) < limit, "Verlust %.2f %% in 0,5 s" % (loss * 100.0))
	b.set_coupled(true)


func test_water_slows_spin() -> void:
	print("Wasser bremst die Drehung (Kern der Vision)")
	await lab.start(0)
	var b: Bottle = lab.game.bottle
	var w_end := {}
	for coupled in [false, true]:
		b.set_coupled(coupled)
		await launch(b, Vector2(270, -3000), Vector2(0, -600), 8.0)
		await lab.ticks(60)
		w_end[coupled] = b.angular_velocity
	b.set_coupled(true)
	check("ω mit Wasser kleiner", w_end[true] < w_end[false] * 0.95, "ω nach 0,5 s: ohne %.2f, mit %.2f rad/s" % [w_end[false], w_end[true]])


func test_grab_hold_and_shake() -> void:
	print("Griff: halten, schütteln, nichts explodiert")
	await lab.start(0)
	var g = lab.game
	var b: Bottle = g.bottle
	var p: Vector2 = b.global_transform * Vector2(0, -62)
	check("Griff am Hals", g.try_grab(-1, p))
	var lift := p + Vector2(0, -300)
	for i in 120:
		g.move_pointer(p.lerp(lift, minf(1.0, i / 60.0)))
		await physics_frame
	await lab.ticks(240)
	var sag: float = b.anchor_world().distance_to(lift)
	check("Hängt ruhig unter dem Finger", sag < 8.0 and absf(b.angular_velocity) < 0.3, "Abstand %.1f px, ω %.2f" % [sag, b.angular_velocity])
	var max_v := 0.0
	var max_w := 0.0
	for i in 240:
		var jitter := Vector2(300.0 if (i / 12) % 2 == 0 else -300.0, 180.0 if (i / 18) % 2 == 0 else -180.0)
		g.move_pointer(lift + jitter)
		await physics_frame
		max_v = maxf(max_v, b.linear_velocity.length())
		max_w = maxf(max_w, absf(b.angular_velocity))
	var finite := b.global_position.is_finite()
	for q in b.water.pos:
		finite = finite and q.is_finite()
	check("Wildes Schütteln bleibt begrenzt", finite and max_v < 6000.0 and max_w < 60.0, "max v %.0f px/s, max ω %.1f rad/s" % [max_v, max_w])
	g.release_pointer()


func test_neck_vs_belly() -> void:
	print("Griffposition verändert die Drehung")
	var result := {}
	for grab_y in [40.0, -62.0]:
		await lab.start(0)
		var g = lab.game
		var b: Bottle = g.bottle
		var p: Vector2 = b.global_transform * Vector2(0, grab_y)
		g.try_grab(-1, p)
		# Erst anheben, dann ruckartig zur Seite.
		for i in 60:
			g.move_pointer(p + Vector2(0, -4.0 * i))
			await physics_frame
		var top: Vector2 = p + Vector2(0, -240)
		var max_w := 0.0
		for i in 40:
			g.move_pointer(top + Vector2(5.0 * i, 0))
			await physics_frame
			max_w = maxf(max_w, absf(b.angular_velocity))
		result[grab_y] = max_w
		g.release_pointer()
	check("Am Hals mehr Drehung als am Gesamtschwerpunkt", result[-62.0] > 1.25 * result[40.0], "max ω Schwerpunkt %.2f, Hals %.2f rad/s" % [result[40.0], result[-62.0]])


func test_input_events() -> void:
	print("Echte Eingabe-Events durch den Viewport")
	await lab.start(0)
	var g = lab.game
	var b: Bottle = g.bottle
	var p: Vector2 = b.global_transform * Vector2(0, 30)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = to_screen(p)
	Input.parse_input_event(down)
	await lab.ticks(2)
	check("Maus greift", g.judge.state == LandingJudge.State.HELD)
	var move := InputEventMouseMotion.new()
	move.position = to_screen(p + Vector2(0, -80))
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(move)
	await lab.ticks(30)
	check("Maus zieht", b.anchor_world().y < p.y - 50.0, "Griffpunkt %.0f px höher" % (p.y - b.anchor_world().y))
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = move.position
	Input.parse_input_event(up)
	await lab.ticks(2)
	check("Maus lässt los", g.judge.state == LandingJudge.State.FLYING and not b.held)

	await lab.start(0)
	g = lab.game
	b = g.bottle
	p = b.global_transform * Vector2(0, 30)
	var t0 := InputEventScreenTouch.new()
	t0.index = 0
	t0.pressed = true
	t0.position = to_screen(p)
	Input.parse_input_event(t0)
	await lab.ticks(2)
	check("Finger greift", g.judge.state == LandingJudge.State.HELD)
	var t1 := InputEventScreenTouch.new()
	t1.index = 1
	t1.pressed = true
	t1.position = to_screen(p + Vector2(0, -40))
	Input.parse_input_event(t1)
	var t1_up := InputEventScreenTouch.new()
	t1_up.index = 1
	t1_up.pressed = false
	t1_up.position = t1.position
	Input.parse_input_event(t1_up)
	await lab.ticks(2)
	check("Zweiter Finger stört nicht", g.judge.state == LandingJudge.State.HELD and b.held)
	var t0_up := InputEventScreenTouch.new()
	t0_up.index = 0
	t0_up.pressed = false
	t0_up.canceled = true
	t0_up.position = to_screen(p)
	Input.parse_input_event(t0_up)
	await lab.ticks(2)
	check("Touch-Abbruch lässt los", not b.held)
	await lab.ticks(200)
	var miss := InputEventMouseButton.new()
	miss.button_index = MOUSE_BUTTON_LEFT
	miss.pressed = true
	miss.position = to_screen(Vector2(480, 200))
	g.new_attempt()
	await lab.ticks(2)
	Input.parse_input_event(miss)
	await lab.ticks(2)
	check("Klick neben die Flasche greift nicht", g.judge.state == LandingJudge.State.READY)
	var miss_up := miss.duplicate()
	miss_up.pressed = false
	Input.parse_input_event(miss_up)
	await lab.ticks(2)


func test_judge_basics() -> void:
	print("Landewertung")
	await lab.start(0)
	var r = await lab.drop(Vector2(260, 780), 0.0, Vector2.ZERO, 0.0)
	check("Abstellen ohne Flip zählt nicht", r.state == "FAIL" and r.reason == "Zu wenig Drehung", "%s / %s" % [r.state, r.reason])
	r = await lab.drop(Vector2(260, 800), PI * 0.5, Vector2.ZERO, 0.0)
	check("Seitlich liegend ist Fail", r.state == "FAIL" and r.reason == "Umgefallen", "%s / %s" % [r.state, r.reason])
	r = await lab.drop(Vector2(260, 2400), 0.0, Vector2(0, 0), 0.0, 3.0)
	check("Aus dem Bild ist Fail", r.state == "FAIL" and r.reason == "Aus dem Bild", "%s / %s" % [r.state, r.reason])
	await lab.start(1)
	r = await lab.drop(Vector2(200, 780), 0.0, Vector2.ZERO, 0.0)
	check("Tisch-Level: Boden ist daneben", r.state == "FAIL" and r.reason == "Daneben", "%s / %s" % [r.state, r.reason])


## Sucht in einem kleinen Raster von Abwurfzuständen mindestens einen Sieg.
## Das prüft, dass jedes Level physikalisch lösbar ist – nicht, wie leicht es ist.
func search_win(level: int, release_height: float, target: Vector2, taus: Array, wfs: Array, dxs: Array, turns := 1.0) -> Dictionary:
	await lab.start(level)
	var s := Levels.START + Vector2(0, -release_height)
	var tried := 0
	for tau: float in taus:
		for wf: float in wfs:
			for dx: float in dxs:
				var v: Vector2 = (target + Vector2(dx, 0) - s - Vector2(0, 0.5 * 980.0 * tau * tau)) / tau
				var w: float = TAU * turns / tau * wf
				var r = await lab.drop(s, 0.0, v, w)
				tried += 1
				if r.state.contains("WIN"):
					r["tried"] = tried
					return r
	return {"state": "FAIL", "tried": tried}


func test_reachable_wins() -> void:
	print("Jedes Level ist lösbar (Raster über Abwurfzustände)")
	var taus := [1.0, 1.2, 1.4, 0.9, 1.1, 1.3]
	var wfs := [1.1, 1.2, 1.0, 1.15, 1.05, 1.3]
	var dxs := [-45.0, -30.0, -60.0, -15.0, 0.0]
	var cases := [
		[0, 250.0, Vector2(330, 795), taus, wfs, dxs, 1.0, "WIN"],
		[1, 60.0, Vector2(415, 585), taus, wfs, dxs, 1.0, "WIN"],
		[2, 60.0, Vector2(412, 645), taus, wfs, dxs, 1.0, "WIN"],
		[3, 60.0, Vector2(415, 585), taus, [1.3, 1.45, 1.6, 1.2, 1.75], dxs, 1.0, "WIN"],
		[4, 60.0, Vector2(390, 671), taus, wfs, dxs, 1.0, "WIN"],
		[5, 60.0, Vector2(360, 699), taus, wfs, dxs, 1.0, "WIN"],
		[6, 60.0, Vector2(415, 585), taus, wfs, dxs, 1.0, "WIN"],
		[7, 60.0, Vector2(380, 675), taus, wfs, dxs, 1.0, "WIN"],
		[8, 60.0, Vector2(427, 465), taus, wfs, dxs, 1.0, "WIN"],
		[9, 60.0, Vector2(390, 671), taus, wfs, dxs, 1.0, "WIN"],
		[0, 150.0, Vector2(330, 794), [0.7, 0.8, 0.6], [1.1, 1.2, 1.0, 1.15, 1.05], [-40.0, -30.0, -50.0, -20.0], 0.5, "MEGA_WIN"],
	]
	for c in cases:
		var r = await search_win(c[0], c[1], c[2], c[3], c[4], c[5], c[6])
		check("Level %d: %s erreichbar" % [c[0] + 1, c[7]], r.state == c[7], "%s nach %d Versuchen" % [r.state, r.tried])


func test_hand_flip() -> void:
	print("Würfe aus der Hand schaffen volle Umdrehungen")
	await lab.start(0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var flips := 0
	var best := 0.0
	var n := 60
	for k in n:
		# Gleiche Wurf-Familie wie tests/throw_search.gd.
		var gy := rng.randf_range(-65, 75)
		var speed := rng.randf_range(250, 1100)
		var dir := Vector2.from_angle(deg_to_rad(rng.randf_range(-150, -30)))
		var t1 := rng.randf_range(0.05, 0.25)
		var speed2 := rng.randf_range(0, 1100)
		var dir2 := Vector2.from_angle(deg_to_rad(rng.randf_range(-180, 0)))
		var ts := rng.randf_range(0.0, 0.2)
		var path := func(t: float) -> Vector2:
			return dir * speed * minf(t, t1) + dir2 * speed2 * maxf(0.0, t - t1)
		var r = await lab.throw(Vector2(0, gy), path, t1 + ts)
		best = maxf(best, absf(r.rotation_deg))
		if absf(r.rotation_deg) > 300.0 and r.airtime > 0.4:
			flips += 1
	check("Mehrere volle Umdrehungen", flips >= 2, "%d von %d Zufallswürfen > 300°, maximal %.0f°" % [flips, n, best])


## Misst, wie viel Tempo ein harter Wischer der Flasche mitgibt (Gesamtimpuls / Gesamtmasse).
func release_speed(swipe_speed: float) -> float:
	await lab.start(0)
	var g = lab.game
	var b: Bottle = g.bottle
	var p: Vector2 = b.global_transform * Vector2(0, -40)
	g.try_grab(-1, p)
	var dir := Vector2(0.6, -1).normalized()
	for i in 18:
		g.move_pointer(p + dir * swipe_speed * (i + 1) / 120.0)
		await physics_frame
	g.release_pointer()
	await physics_frame
	var momentum: Vector2 = b.linear_velocity * b.mass + b.water.momentum()
	return momentum.length() / b.total_mass()


func test_swipe_damped() -> void:
	print("Harte Wischer werden gebremst")
	var slow := await release_speed(600.0)
	var fast := await release_speed(3000.0)
	check("Fünffacher Wischer gibt höchstens doppeltes Tempo", fast < 2.0 * slow and fast < 1300.0, "Abwurftempo bei 600 px/s: %.0f, bei 3000 px/s: %.0f px/s" % [slow, fast])


func test_flavor() -> void:
	print("Sprüche und Aura")
	var f := Flavor.new(7)
	var reasons := ["Umgefallen", "Daneben", "Zu wenig Drehung", "Aus dem Bild", "Zu lange unterwegs"]
	var all_ok := true
	for r in reasons:
		var d := f.for_result(LandingJudge.State.FAIL, r, 0)
		all_ok = all_ok and d.aura < 0 and d.line != "" and d.line != "Hm."
	check("Jeder Fail-Grund hat Sprüche und Aura-Abzug", all_ok)
	var w := f.for_result(LandingJudge.State.WIN, "Steht!", 3)
	check("Serie wird kommentiert", w.aura == Flavor.AURA_WIN and w.line.contains("Serie"), w.line)
	var m := f.for_result(LandingJudge.State.MEGA_WIN, "Auf dem Deckel!", 1)
	check("Mega Win gibt mehr Aura", m.aura > w.aura, "%s / %s" % [m.title, m.line])


func test_flip_bonus() -> void:
	print("Flip-Bonus")
	var f := Flavor.new(3)
	var one := f.for_result(LandingJudge.State.WIN, "Steht!", 1, 1)
	var three := f.for_result(LandingJudge.State.WIN, "Steht!", 1, 3)
	check("Ein Flip ohne Bonus", one.bonus == 0 and one.aura == Flavor.AURA_WIN, one.title)
	check("Triple-Flip mit Bonus", three.bonus == 1200 and three.aura == Flavor.AURA_WIN + 1200 and three.line.begins_with("Triple-Flip"), "%s / %s" % [three.title, three.line])
	var fail := f.for_result(LandingJudge.State.FAIL, "Umgefallen", 0, 3)
	check("Fail bekommt keinen Bonus", fail.bonus == 0 and fail.aura < 0)
	var j := LandingJudge.new()
	j.on_release()
	j.total_rotation = deg_to_rad(345.0)
	check("Knapper Flip zählt live", j.live_flips() == 1)
	j.total_rotation = deg_to_rad(-1075.0)
	j.state = LandingJudge.State.WIN
	check("Gelandete Flips gerundet", j.landed_flips() == 3)
	j.total_rotation = deg_to_rad(540.0)
	j.state = LandingJudge.State.MEGA_WIN
	check("Deckel: halbe Drehung zählt nicht", j.landed_flips() == 1)


func test_flip_popups() -> void:
	print("Flip-Einblendung im Flug")
	await lab.start(0)
	var g = lab.game
	g.new_attempt()
	await lab.ticks(2)
	g.bottle.reset_to(Transform2D(0.0, Vector2(270, 560)), Vector2(0, -550), 20.0)
	g._last_pos = Vector2(270, 560)
	g._last_rot = 0.0
	g.judge.on_release()
	g._flips_shown = 0
	var popups := 0
	for i in 150:
		await physics_frame
		for c in g.hud.get_node("Root").get_children():
			if c is Label and c.text.begins_with("+") and c.text.contains("!"):
				popups = maxi(popups, int(c.text.substr(1, 1)))
	check("Zählt Flips hoch und blendet ein", g._flips_shown >= 2 and popups >= 2, "Flips %d, höchste Einblendung +%d" % [g._flips_shown, popups])


func test_save_data() -> void:
	print("Rekorde")
	var path := "user://test_records.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var sd := SaveData.new(path)
	var first := sd.record_win(2, 1, 500, 1, false)
	var worse := sd.record_win(2, 1, 300, 1, false)
	var better := sd.record_win(2, 1, 1700, 3, false)
	var reloaded := SaveData.new(path).best(2, 1)
	check("Erster Sieg ist Rekord", first.has("throw"))
	check("Schlechterer Wurf ist kein Rekord", worse.is_empty())
	check("Besserer Wurf und mehr Flips sind Rekord", better.has("throw") and better.has("flips"))
	check("Rekorde überleben Neustart", reloaded.best_throw == 1700 and reloaded.most_flips == 3 and reloaded.wins == 3, str(reloaded))
	check("Schwierigkeiten getrennt", SaveData.new(path).best(2, 2).best_throw == 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_difficulty_and_menu() -> void:
	print("Schwierigkeit und Menü")
	var j := LandingJudge.new()
	j.set_difficulty(LandingJudge.Difficulty.EASY)
	var easy := j.upright_tolerance_deg
	j.set_difficulty(LandingJudge.Difficulty.HARD)
	check("Schwer ist strenger als Leicht", j.upright_tolerance_deg < easy and j.hold_time > 0.7, "%.0f° gegen %.0f°" % [j.upright_tolerance_deg, easy])
	await lab.start(0)
	var g = lab.game
	g.open_menu()
	var p: Vector2 = g.bottle.global_transform * Vector2(0, 30)
	check("Offenes Menü blockiert den Griff", not g.try_grab(-1, p))
	g._start_from_menu(1)
	await lab.ticks(2)
	check("Spielen aus dem Menü lädt das Level", not g.menu.visible and g.level_index == 1)
	g.load_level(0)


func test_water_surface() -> void:
	print("Wasser als Fläche (Shader)")
	var b: Bottle = lab.game.bottle
	b._update_water_shader()
	var n: int = b._water_material.get_shader_parameter("count")
	var pts: PackedVector2Array = b._water_material.get_shader_parameter("samples")
	var inside := true
	for i in n:
		inside = inside and Geometry2D.is_point_in_polygon(pts[i], BottleShape.INTERIOR)
	check("Shader bekommt alle Partikel in lokalen Koordinaten", n == b.water.pos.size() and inside, "%d von %d" % [n, b.water.pos.size()])


func test_grab_grid() -> void:
	print("Griff-Raster und Rogue")
	var n := BottleShape.grab_points().size()
	check("Rund 50 Griffpunkte", n >= 35 and n <= 65, "%d Punkte" % n)
	await lab.start(0)
	var g = lab.game
	g.set_mode(LandingJudge.Difficulty.NORMAL)
	var b: Bottle = g.bottle
	var a := []
	for off in [Vector2(-1.5, 1.0), Vector2(1.5, -1.0)]:
		b.grab(b.global_transform * (Vector2(3, 24) + off))
		a.append(b.anchor_local)
		b.release()
	check("Raster: zwei nahe Klicks greifen denselben Punkt", a[0] == a[1], str(a))
	g.set_mode(LandingJudge.Difficulty.ROGUE)
	b.grab(b.global_transform * Vector2(3, 20))
	check("Rogue: frei greifen", b.anchor_local.distance_to(Vector2(3, 20)) < 0.01, str(b.anchor_local))
	b.release()
	g.set_mode(LandingJudge.Difficulty.NORMAL)


func test_polish() -> void:
	print("Sound, Neustart per Tippen, Highscore, Ton aus")
	await lab.start(0)
	var g = lab.game
	var b: Bottle = g.bottle
	g.sfx.history.clear()
	var p: Vector2 = b.global_transform * Vector2(0, 30)
	g.try_grab(-1, p)
	check("Greifen spielt einen Klang", g.sfx.history.has("grab"), str(g.sfx.history))
	g.release_pointer()
	# Ein sicherer Fail: kopfüber fallen lassen.
	var r: Dictionary = await lab.drop(Levels.START + Vector2(0, -200), PI * 0.5, Vector2.ZERO, 0.0)
	check("Ergebnis spielt seinen Klang", g.sfx.history.has("fail") or g.sfx.history.has("win") or g.sfx.history.has("mega"), "%s %s" % [r.state, str(g.sfx.history)])
	check("Aufprall ist hörbar", g.sfx.history.has("thud"), str(g.sfx.history))
	check("Direkt nach dem Ergebnis startet Tippen noch nicht neu", not g.tap_to_retry())
	await lab.ticks(60)
	if g.judge.is_result():
		check("Tippen irgendwo startet neu", g.tap_to_retry() and g.judge.state == LandingJudge.State.READY)
	else:
		check("Tippen irgendwo startet neu", false, "kein Ergebnis mehr: %s" % LandingJudge.State.keys()[g.judge.state])
	var path := "user://test_hs.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var sd := SaveData.new(path)
	sd.record_win(0, 1, 500, 1, false)
	sd.record_win(2, 1, 1200, 2, false)
	sd.record_win(2, 2, 9999, 2, false)
	check("Highscore summiert die besten Würfe je Modus", sd.highscore(1, 5) == 1700, str(sd.highscore(1, 5)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	g.menu._toggle_sound()
	check("Ton aus wird gespeichert", Sfx.muted and bool(g.save.get_setting("muted", false)) and AudioServer.is_bus_mute(0))
	g.menu._toggle_sound()
	check("Ton wieder an", not Sfx.muted and not AudioServer.is_bus_mute(0))
	check("Musik läuft als Schleife auf eigenem Bus", g.sfx.music.bus == "Music" and (g.sfx.music.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD)
	g.menu._toggle_music()
	var mi := AudioServer.get_bus_index("Music")
	check("Musik aus wird gespeichert, Effekte bleiben an", AudioServer.is_bus_mute(mi) and bool(g.save.get_setting("music_muted", false)) and not AudioServer.is_bus_mute(0))
	g.menu._toggle_music()


## Spieltest 2026-12-13: Sieg vergeben, obwohl die Flasche danach umfiel, und umgekehrt.
## Landungen auf der Kante in allen Modi: Das Urteil muss zur Lage passen, in der sie am Ende liegt.
func test_verdict_matches_final_pose() -> void:
	print("Urteil passt zur Endlage (Kanten-Landungen)")
	await lab.start(0)
	var g = lab.game
	var b: Bottle = g.bottle
	for m in 4:
		g.set_mode(m)
		var wrong := []
		var n := 0
		for tilt_deg in range(4, 44, 3):
			for w in [-3.0, -1.5, 0.0, 1.5, 3.0]:
				g.new_attempt()
				await lab.ticks(2)
				var tilt := deg_to_rad(tilt_deg)
				var pos := Vector2(300, Levels.FLOOR_Y - 92)
				b.reset_to(Transform2D(tilt, pos), Vector2(0, 150), w)
				g._last_pos = pos
				g._last_rot = tilt
				g.judge.on_release()
				g.judge.airtime = 1.0
				g.judge.total_rotation = TAU
				var waited := 0
				while not g.judge.is_result() and waited < 900:
					await physics_frame
					waited += 1
				var verdict: int = g.judge.state
				var reason: String = g.judge.reason
				g._fail_timer = -1.0  # kein automatischer Neustart, wir wollen die Endlage sehen
				await lab.ticks(300)
				var final_tilt := absf(angle_difference(0.0, b.rotation))
				var upright_now := final_tilt < deg_to_rad(g.judge.upright_tolerance_deg)
				var won := verdict == LandingJudge.State.WIN
				n += 1
				if won != upright_now:
					wrong.append("%d°/%.1f: %s (%s nach %.2f s), am Ende %.0f°" % [tilt_deg, w, LandingJudge.State.keys()[verdict], reason, waited / 120.0, rad_to_deg(final_tilt)])
		check("%s: Urteil = Endlage" % LandingJudge.DIFFICULTY_NAMES[m], wrong.is_empty(), "%d Landungen, falsch: %s" % [n, str(wrong)])
	g.set_mode(LandingJudge.Difficulty.NORMAL)


func test_camera_follow() -> void:
	print("Kamera folgt auf der x-Achse")
	await lab.start(0)
	var g = lab.game
	var home: float = g.fx.position.x
	var r: Dictionary = await lab.drop(Levels.START + Vector2(0, -100), 0.0, Vector2(900, -500), 1.0)
	var cam_x: float = g.fx.position.x
	var bx: float = g.bottle.global_position.x
	check("Weiter Wurf landet nicht mehr aus dem Bild", r.reason != "Aus dem Bild", "%s / %s bei x=%.0f" % [r.state, r.reason, bx])
	check("Kamera hält die Flasche im Bild", absf(cam_x - bx) < 270.0 and cam_x > home + 100.0, "Kamera %.0f, Flasche %.0f" % [cam_x, bx])
	g.new_attempt()
	await lab.ticks(240)
	check("Neuer Versuch: Kamera gleitet zurück", absf(g.fx.position.x - home) < 5.0, "%.1f gegen %.1f" % [g.fx.position.x, home])


func test_progress() -> void:
	print("Fortschritt: Aura-Konto, Freikaufen, Quote")
	var path := "user://test_progress.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var sd := SaveData.new(path)
	var n := Levels.all().size()
	check("Am Anfang ist nur Level 1 frei", sd.is_unlocked(0) and not sd.is_unlocked(1) and sd.next_locked(n) == 1)
	check("Aura fällt nie unter 0", sd.add_aura(-300) == 0)
	sd.add_aura(1200)
	check("Ohne Sieg im Level davor kein Freischalten", sd.unlock_block(1, 1000, n) == "previous" and not sd.unlock(1, 1000, n))
	sd.record_win(0, 2, 300, 1, false)
	check("Sieg zählt in jedem Modus", sd.has_won(0) and not sd.has_won(1))
	check("Nur das nächste Level ist freischaltbar", not sd.unlock(2, 0, n) and sd.unlock_block(2, 0, n) == "order")
	check("Freischalten kostet keine Aura", sd.unlock(1, 1000, n) and sd.aura() == 1200 and sd.is_unlocked(1), "Konto %d" % sd.aura())
	sd.record_win(1, 1, 300, 1, false)
	check("Aura ist nur Schwelle", sd.unlock_block(2, 2000, n) == "aura" and not sd.unlock(2, 2000, n) and not sd.is_unlocked(2))
	sd.add_aura(-1000)
	check("Freigeschaltet bleibt frei, auch wenn die Aura wieder sinkt", sd.is_unlocked(1))
	sd.add_throw(1, true)
	sd.add_throw(1, false)
	sd.add_throw(1, false)
	sd.add_throw(1, true)
	var q := sd.quote(1)
	check("Quote = Treffer durch Würfe", q.hits == 2 and q.throws == 4 and is_equal_approx(q.percent, 50.0), str(q))
	sd.set_setting("muted", true)
	sd.clear()
	check("Fortschritt löschen behält Einstellungen", sd.aura() == 0 and not sd.is_unlocked(1) and bool(sd.get_setting("muted", false)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var costs := []
	for d in Levels.all():
		costs.append(int(d.get("cost", -1)))
	var rising: bool = costs[0] == 0
	for i in range(1, costs.size()):
		rising = rising and costs[i] > costs[i - 1]
	check("Level-Preise steigen", rising, str(costs))
	# Im Spiel: Fail zieht ab, Sieg zählt in die Quote, < > überspringt gesperrte Level.
	await lab.start(0)
	var g = lab.game
	g.save.add_aura(5000)
	g.aura = g.save.aura()
	await lab.drop(Levels.START + Vector2(0, -200), PI * 0.5, Vector2.ZERO, 0.0)
	check("Fail zieht vom Konto ab und zählt als Wurf", g.save.aura() < 5000 and g.save.quote(g.judge.difficulty).throws == 1, "Konto %d" % g.save.aura())
	g.load_level(0)
	check("Weiter-Knopf überspringt gesperrte Level", g._step_unlocked(1) == 0)
	var before_aura: int = g.save.aura()
	g.save.record_win(0, g.judge.difficulty, 100, 1, false)
	g.menu.refresh()
	check("Menü schaltet automatisch frei, ohne Aura abzuziehen", g.save.is_unlocked(1) and g._step_unlocked(1) == 1 and g.save.aura() == before_aura)
	var auto_path := "user://test_auto.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(auto_path))
	var au := SaveData.new(auto_path)
	var defs := Levels.all()
	au.add_aura(100000)
	check("Ohne Siege schaltet nichts frei", au.auto_unlock(defs).is_empty())
	au.record_win(0, 1, 100, 1, false)
	au.record_win(1, 0, 100, 1, false)
	check("Automatisch der Reihe nach, bis ein Sieg fehlt", au.auto_unlock(defs) == [1, 2] and not au.is_unlocked(3), str(au.auto_unlock(defs)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(auto_path))
	# Alte Spielstände: gekaufte Level bleiben frei, die bezahlte Aura kommt einmal zurück.
	var old_path := "user://test_migrate.cfg"
	var old := ConfigFile.new()
	old.set_value("profile", "aura", 50)
	old.set_value("profile", "unlocked", [1, 2])
	old.save(old_path)
	var migrated := SaveData.new(old_path)
	var refund := int(Levels.all()[1].cost) + int(Levels.all()[2].cost)
	check("Alter Stand bekommt Kaufpreise zurück", migrated.aura() == 50 + refund and migrated.is_unlocked(2), "Konto %d" % migrated.aura())
	check("Rückerstattung nur einmal", SaveData.new(old_path).aura() == 50 + refund)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(old_path))


## Ohne Netz: Anfrage-Aufbau wie das offizielle SilentWolf-Plugin und Auswertung der Antwort.
func test_online_scores() -> void:
	print("Online-Bestenliste (ohne Netz)")
	var o := OnlineScores.new()
	o.load_config("res://does_not_exist.cfg")
	check("Ohne Zugangsdaten ausgeblendet", not o.available())
	o.api_key = "KEY"
	o.game_id = "flipit"
	var r := o.build_submit("AuraBro7", 4200, {"mode": "Normal", "quote": 31}, 123, "id-1")
	var h: PackedStringArray = r.headers
	var body: Dictionary = JSON.parse_string(r.body)
	check("Eintragen: richtige Adresse, Key, Spiel und Prüfsumme", r.url.ends_with("/save_score") and "x-api-key: KEY" in h and "x-sw-game-id: flipit" in h \
		and ("x-sw-act-dig: " + "AuraBro74200123".md5_text()) in h and "x-sw-act-tmst: 123" in h, str(h))
	check("Eintragen: Name, Score, Quote im Body", body.player_name == "AuraBro7" and int(body.score) == 4200 and int(body.metadata.quote) == 31 and body.ldboard_name == "main")
	var f := o.build_fetch(10)
	check("Top-Liste: richtige Adresse", f.url.contains("/get_scores/flipit?max=10"), f.url)
	var parsed := OnlineScores.parse_scores('{"success": true, "top_scores": [{"player_name": "A", "score": 900.0, "metadata": {"quote": 40}}, {"player_name": "B", "score": 500}]}')
	check("Antwort wird gelesen", parsed.size() == 2 and parsed[0].name == "A" and parsed[0].score == 900 and parsed[0].meta.quote == 40 and parsed[1].meta.is_empty(), str(parsed))
	var short := OnlineScores.parse_scores('{"success": true, "top_scores": [{"sid": "x", "pn": "FlaschenFux", "s": 3700, "md": {"quote": 34, "mode": "Normal"}, "position": 1}]}')
	check("Echte API-Antwort mit Kurzschlüsseln (pn, s, md)", short.size() == 1 and short[0].name == "FlaschenFux" and short[0].score == 3700 and short[0].meta.quote == 34, str(short))
	check("Kaputte Antwort ergibt leere Liste", OnlineScores.parse_scores("kein json").is_empty())
	var dupes := [{"name": "Fux", "score": 900, "meta": {}}, {"name": "fux", "score": 800, "meta": {}}, {"name": "B", "score": 700, "meta": {}}, {"name": "C", "score": 600, "meta": {}}]
	var best := OnlineScores.best_per_player(dupes, 2)
	check("Bestenliste: pro Spieler nur der beste Score", best.size() == 2 and best[0].score == 900 and best[1].name == "B", str(best))
	o.free()


## Konto ohne Netz: Anfragen wie das Plugin, Spielstand zusammenführen, Menü für Gäste.
func test_account() -> void:
	print("Konto und Online-Spielstand (ohne Netz)")
	var path := "user://test_account.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var sd := SaveData.new(path)
	var o := OnlineScores.new()
	o.api_key = "KEY"
	o.game_id = "flipit"
	var acc := Account.new(o, sd, Levels.all().size())
	check("Eingaben prüfen", Account.check_input("ab", "Geheim123") != "" and Account.check_input("Fux", "Ge1") != "" and Account.check_input("Fux", "geheim123") != "" \
		and Account.check_input("Fux", "GEHEIMNIS1") != "" and Account.check_input("Fux", "Geheimnis") != "" and Account.check_input("Fux_99", "Geheim123") == "")
	check("Umlaute im Namen werden abgefangen", Account.check_input("xXdrachntötaxX", "Geheim123").contains("Umlaute"))
	check("Unbekannter Name heißt nicht „gibt es schon“", Account.translate_error("User does not exist.").contains("noch nicht") and Account.translate_error("Username already exists").contains("schon"))
	check("Unbekannte Fehler zeigen den Originaltext", Account.translate_error("Something odd").contains("Something odd"))
	var reg: Dictionary = acc.build_register("Fux", "geheim1")
	var rb: Dictionary = JSON.parse_string(reg.body)
	check("Registrieren: Name + Passwort, keine E-Mail", reg.url.ends_with("/create_new_player") and rb.player_name == "Fux" and rb.confirm_password == "geheim1" and not rb.has("email"))
	var lg: Dictionary = acc.build_login("Fux", "geheim1")
	var lb: Dictionary = JSON.parse_string(lg.body)
	check("Anmelden bleibt gespeichert (remember me)", lg.url.ends_with("/login_player") and lb.username == "Fux" and lb.remember_me == "true")
	acc.username = "Fux"
	sd.add_aura(700)
	var data := sd.to_dict()
	var push: Dictionary = acc.build_push(data, 42)
	var ph: PackedStringArray = push.headers
	check("Hochladen mit Prüfsumme wie im Plugin", push.url.ends_with("/push_player_data") and ("x-sw-act-dig: " + ("Fux" + JSON.stringify(data) + "42").md5_text()) in ph)
	check("Spielstand holen", acc.build_pull().url.ends_with("/get_player_data/flipit/Fux"))
	sd.set_setting("muted", true)
	sd.set_account("lookup", "geheim")
	check("Einstellungen und Sitzung werden nicht hochgeladen", not sd.to_dict().has("settings") and not sd.to_dict().has("account") and sd.to_dict().profile.aura == 700)
	# Online-Stand von einem anderen Gerät, wie er aus JSON zurückkommt (Zahlen als float).
	var remote: Dictionary = JSON.parse_string(JSON.stringify({"profile": {"aura": 3000.0, "unlocked": [1.0, 2.0], "version": 2}, "level_0_normal": {"best_throw": 900, "wins": 3},
		"stats_normal": {"throws": 40, "hits": 10}}))
	sd.record_win(0, 1, 1200, 2, false)
	check("Zusammenführen ändert etwas", sd.merge(remote))
	var b0 := sd.best(0, 1)
	check("Zusammenführen verliert nichts", sd.aura() == 3000 and sd.is_unlocked(2) and b0.best_throw == 1200 and b0.wins == 3 and b0.most_flips == 2, "%d %s" % [sd.aura(), str(b0)])
	check("Quote kommt als Paar vom Stand mit mehr Würfen", sd.quote(1).throws == 40 and sd.quote(1).hits == 10)
	check("Nochmal zusammenführen ändert nichts", not sd.merge(remote))
	var sb := acc.best_score()
	check("Bester Highscore über alle Modi", sb.score == sd.highscore(1, Levels.all().size()) and sb.meta.mode == "Normal", str(sb))
	sd.clear()
	check("Fortschritt löschen behält die Anmeldung", str(sd.get_account("lookup", "")) == "geheim" and sd.aura() == 0)
	check("Fehlertexte", Account.parse_response(HTTPRequest.RESULT_SUCCESS, 200, '{"success": false, "error": "Incorrect username or password."}').error == "Name oder Passwort falsch" \
		and Account.parse_response(HTTPRequest.RESULT_CANT_CONNECT, 0, "").error == "Keine Verbindung" and Account.parse_response(HTTPRequest.RESULT_SUCCESS, 200, '{"success": true}').ok)
	# Sync-Schutz: Ohne sicher geladenen Online-Stand wird nie hochgeladen (Live-Fehler 2026-12-22).
	var safe := Account.new(o, sd, Levels.all().size())
	safe.username = "Fux"
	check("Vor dem Laden wird nichts hochgeladen", not safe.push())
	var fail := Account.parse_response(HTTPRequest.RESULT_CANT_CONNECT, 0, "")
	check("Ladefehler gilt als Fehler", Account.read_player_data(fail).state == "error")
	check("Kaputte Antwort gilt als Fehler", Account.read_player_data(Account.parse_response(HTTPRequest.RESULT_SUCCESS, 502, "<html>")).state == "error")
	var as_text := Account.parse_response(HTTPRequest.RESULT_SUCCESS, 200, JSON.stringify({"success": true, "player_data": JSON.stringify({"profile": {"aura": 5}})}))
	check("Spielstand als JSON-Text wird gelesen", Account.read_player_data(as_text).state == "data" and Account.read_player_data(as_text).data.profile.aura == 5)
	check("Neues Konto ohne Daten ist leer, kein Fehler", Account.read_player_data(Account.parse_response(HTTPRequest.RESULT_SUCCESS, 200, '{"success": true, "player_data": {}}')).state == "empty" \
		and Account.read_player_data(Account.parse_response(HTTPRequest.RESULT_SUCCESS, 200, '{"success": true}')).state == "empty")
	acc.free()
	safe.free()
	o.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Menü: Gäste sehen die Liste, können sich aber nicht eintragen.
	var m = lab.game.menu
	if m.online != null and m._board_page != null:
		m.online.api_key = ""  # kein Netz im Test
		m._show_board()
		check("Gast: Hinweis statt Eintragen", m._board_me.text.contains("nur mit Konto"))
	check("Menü deckt das Spiel ganz ab", m._veil.color.a >= 0.999, str(m._veil.color.a))
	m._show_main()


## Erklär-Animation: nur ohne Siege, nach kurzer Pause, beim Greifen sofort weg.
func test_throw_hint() -> void:
	print("Erklär-Hand für neue Spieler")
	await lab.start(0)
	var g = lab.game
	g.save.clear()
	g.hint.stop()
	g._hint_idle = 0.0
	g._hint_wait = g.HINT_FIRST_DELAY
	for i in 150:
		await process_frame
	check("Ohne Siege startet die Erklärung von selbst", g.hint.playing())
	var grip: Vector2 = g.bottle.global_transform * Vector2(0, 20)
	g.try_grab(-1, grip)
	for i in 30:
		await process_frame
	check("Greifen blendet sie schnell aus", not g.hint.playing())
	g.release_pointer()
	g.new_attempt()
	g.hint.t = 1.0
	check("Bahnen und Flasche liegen im Bild", g.hint.fly_point(0.5).y < Levels.START.y and g.hint.bottle_pose()[0].y <= Levels.START.y)
	g.hint.stop()
	g.save.record_win(0, 1, 100, 1, false)
	g._hint_idle = 0.0
	for i in 150:
		await process_frame
	check("Nach dem ersten Sieg kommt sie nicht mehr", not g.hint.playing() and not g.hint_allowed())
	g.save.clear()
