extends SceneTree
## Nahaufnahme der Wasserfläche während eines Wurfs (xvfb-run, Ausgabeordner als Argument).
const Lab = preload("res://tests/throw_lab.gd")

func _initialize() -> void:
	_run()

func _run() -> void:
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var lab = Lab.new(self)
	await lab.start(0)
	var g = lab.game
	var b: Bottle = g.bottle
	var p: Vector2 = b.global_transform * Vector2(0, 30)
	g.try_grab(-1, p)
	for i in 40:
		g.move_pointer(p + Vector2(3.0 * i, -5.0 * i))
		await physics_frame
	for k in 3:
		await process_frame
		var img := root.get_texture().get_image()
		img.save_png(out + "/wasser_%d.png" % k)
		for i in 6:
			g.move_pointer(p + Vector2(120 - 8.0 * i * (k + 1), -200 + 4.0 * i))
			await physics_frame
	g.release_pointer()
	quit(0)
