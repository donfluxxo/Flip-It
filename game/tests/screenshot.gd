extends SceneTree
## Rendert ein paar Bilder für die Doku (braucht ein Display, z. B. xvfb-run).
##   xvfb-run godot --path . --script res://tests/screenshot.gd -- <ausgabeordner>
const Lab = preload("res://tests/throw_lab.gd")

func _initialize() -> void:
	_run()

func shot(path: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(path)
	print("gespeichert: ", path)

func _run() -> void:
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var lab = Lab.new(self)
	await lab.start(1)
	await shot(out + "/tisch_start.png")
	var g = lab.game
	var b: Bottle = g.bottle
	var p: Vector2 = b.global_transform * Vector2(0, -60)
	g.try_grab(-1, p)
	g.hud._toggle_debug()
	for i in 50:
		g.move_pointer(p + Vector2(4.0 * i, -6.0 * i))
		await physics_frame
	await shot(out + "/griff_debug.png")
	g.hud._toggle_debug()
	g.release_pointer()
	await lab.start(3)
	await shot(out + "/wippe.png")
	var s := Levels.START + Vector2(0, -60)
	for dx in [-45.0]:
		var r = await lab.drop(s, 0.0, (Vector2(390 + dx, 671) - s - Vector2(0, 0.5 * 980.0)) / 1.0, TAU * 1.1)
		print(r)
		if r.state == "WIN":
			break
	await shot(out + "/wippe_ergebnis.png")
	quit(0)
