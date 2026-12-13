extends SceneTree
## Rendert Werbe-Screenshots für die itch.io-Seite (Hochformat). Braucht ein Display:
##   xvfb-run godot --path . --resolution 1080x1920 --script res://tests/itch_shots.gd -- <ordner>
const Lab = preload("res://tests/throw_lab.gd")

var out := "user://"
var lab

func _initialize() -> void:
	_run()

func shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out + "/" + name + ".png")
	print("gespeichert: ", name)

## Wurf ohne Hand; optional Bild beim n-ten Flip im Flug und Bild nach dem Ergebnis.
func throw_capture(s: Vector2, v: Vector2, w: float, flight_name: String, flight_flip: int, result_name: String, want: String) -> String:
	var g = lab.game
	g.new_attempt()
	for i in 2:
		await physics_frame
	g.bottle.reset_to(Transform2D(0.0, s), v, w)
	g._last_pos = s
	g._last_rot = 0.0
	g.judge.on_release()
	var flight_img: Image = null
	var waited := 0
	while not g.judge.is_result() and waited < 900:
		await physics_frame
		waited += 1
		if flight_name != "" and flight_img == null and g._flips_shown >= flight_flip:
			for k in 6:
				await process_frame
			flight_img = root.get_texture().get_image()
	var state: String = LandingJudge.State.keys()[g.judge.state]
	if state == want:
		if flight_img != null:
			flight_img.save_png(out + "/" + flight_name + ".png")
			print("gespeichert: ", flight_name)
		for k in 14:
			await process_frame
		await shot(result_name)
	return state

## Glaubwürdiger Spielstand für die Bilder: sechs Level frei, ein paar Rekorde, eine Quote.
func stage() -> void:
	var g = lab.game
	var sd: SaveData = g.save
	sd.add_aura(30000)
	for i in range(1, 6):
		sd.buy(i, int(g.levels[i].cost), g.levels.size())
	sd.add_aura(-sd.aura() + 2350)
	for r in [[0, 900, 2], [1, 500, 1], [2, 700, 1], [3, 500, 1], [4, 1100, 2]]:
		sd.record_win(r[0], 1, r[1], r[2], false)
	for i in 41:
		sd.add_throw(1, i % 3 == 0)
	g.aura = sd.aura()
	g._update_record()


func search(level: int, h: float, target: Vector2, turns: float, flight_name: String, flight_flip: int, result_name: String, want: String) -> void:
	await lab.start(level)
	stage()
	var s := Levels.START + Vector2(0, -h)
	for tau in [1.0, 1.2, 0.9, 1.1, 1.3]:
		for wf in [1.1, 1.2, 1.0, 1.15, 1.3, 1.45]:
			for dx in [-45.0, -30.0, -15.0]:
				var v: Vector2 = (target + Vector2(dx, 0) - s - Vector2(0, 0.5 * 980.0 * tau * tau)) / tau
				var st := await throw_capture(s, v, TAU * turns / tau * wf, flight_name, flight_flip, result_name, want)
				if st == want:
					return
				lab.game.save.add_aura(400)  # Fails beim Suchen nicht im Bild zeigen
				lab.game.aura = lab.game.save.aura()
	print("nicht gefunden: ", result_name)

## Flugbild mit "+2 DOPPEL!" unabhängig vom Ausgang.
func flight_only(level: int, h: float, target: Vector2, name: String) -> void:
	await lab.start(level)
	stage()
	var s := Levels.START + Vector2(0, -h)
	var tau := 1.1
	var v: Vector2 = (target - s - Vector2(0, 0.5 * 980.0 * tau * tau)) / tau
	await throw_capture(s, v, TAU * 2.0 / tau * 1.1, name, 2, "", "NIE")


func search_cap() -> void:
	await lab.start(0)
	stage()
	var s := Levels.START + Vector2(0, -150.0)
	for tau in [0.7, 0.8, 0.6]:
		for wf in [1.1, 1.2, 1.0, 1.15, 1.05]:
			for dx in [-40.0, -30.0, -50.0, -20.0]:
				var v: Vector2 = (Vector2(330, 794) + Vector2(dx, 0) - s - Vector2(0, 0.5 * 980.0 * tau * tau)) / tau
				if await throw_capture(s, v, TAU * 0.5 / tau * wf, "", 0, "7_deckel", "MEGA_WIN") == "MEGA_WIN":
					return


func _run() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		out = OS.get_cmdline_user_args()[0]
	lab = Lab.new(self)
	if OS.get_environment("SHOTS") == "extra":
		await lab.start(0)
		stage()
		lab.game.menu.visible_once = false
		lab.game.menu.open(0)
		for i in 40:
			await process_frame
		await shot("1_titel")
		await flight_only(0, 200.0, Vector2(330, 795), "3_doppelflip")
		await search_cap()
		quit(0)
		return
	await lab.start(0)
	stage()
	var g = lab.game
	g.menu.visible_once = false
	g.menu.open(0)
	for i in 40:
		await process_frame
	await shot("1_titel")
	g.menu._show_levels()
	await shot("6_level")
	g.menu.close()
	await lab.start(1)
	stage()
	g = lab.game
	var p: Vector2 = g.bottle.global_transform * Vector2(0, -40)
	g.try_grab(-1, p)
	for i in 50:
		g.move_pointer(p + Vector2(2.0 * i, -3.5 * i))
		await physics_frame
	await shot("2_griff")
	g.release_pointer()
	await search(0, 250.0, Vector2(330, 795), 2.0, "3_doppelflip", 2, "4_doppel_sieg", "WIN")
	await search(1, 60.0, Vector2(415, 585), 1.0, "", 0, "5_tisch_sieg", "WIN")
	await search(0, 150.0, Vector2(330, 794), 0.5, "", 0, "7_deckel", "MEGA_WIN")
	await search(5, 60.0, Vector2(360, 699), 1.0, "8_buecher_flug", 1, "9_buecher_sieg", "WIN")
	await search(7, 60.0, Vector2(380, 675), 1.0, "", 0, "10_rollwagen_sieg", "WIN")
	quit(0)
