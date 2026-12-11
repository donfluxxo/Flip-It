extends RefCounted
## Gemeinsame Hilfen für Tests: Szene laden, Würfe skripten, Ergebnis abwarten.

var tree: SceneTree
var game


func _init(t: SceneTree) -> void:
	tree = t


func start(level := 0):
	if game != null:
		game.queue_free()
		await tree.process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_save.cfg"))
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://test_save.cfg"
	game.show_menu_on_start = false
	tree.root.add_child(game)
	await tree.physics_frame
	if game.level_index != level:
		game.load_level(level)
	await ticks(30)
	return game


func ticks(n: int) -> void:
	for i in n:
		await tree.physics_frame


## Wurf: an lokalem Punkt greifen, Zeiger auf einer Bahn bewegen, loslassen, Ergebnis abwarten.
## path: Callable(t: float) -> Vector2 Versatz zum Griffpunkt; hold_s: Dauer bis zum Loslassen.
func throw(grab_local: Vector2, path: Callable, hold_s: float, max_wait_s := 8.0) -> Dictionary:
	game.new_attempt()
	await ticks(30)
	var start_point: Vector2 = game.bottle.global_transform * grab_local
	if not game.try_grab(-1, start_point):
		return {"state": "NO_GRAB", "reason": ""}
	var n := int(hold_s * Engine.physics_ticks_per_second)
	for i in n:
		var t := float(i + 1) / Engine.physics_ticks_per_second
		game.move_pointer(start_point + path.call(t))
		await tree.physics_frame
	var w_release: float = game.bottle.angular_velocity
	var v_release: Vector2 = game.bottle.linear_velocity
	game.release_pointer()
	var waited := 0
	var max_ticks := int(max_wait_s * Engine.physics_ticks_per_second)
	var max_w := 0.0
	while not game.judge.is_result() and waited < max_ticks:
		await tree.physics_frame
		max_w = maxf(max_w, absf(game.bottle.angular_velocity))
		waited += 1
	return {
		"state": LandingJudge.State.keys()[game.judge.state],
		"reason": game.judge.reason,
		"rotation_deg": rad_to_deg(game.judge.total_rotation),
		"airtime": game.judge.airtime,
		"w_release": w_release,
		"v_release": v_release,
	}


## Setzt die Flasche direkt in einen Flugzustand (ohne Griff) und wartet auf das Urteil.
## Simuliert einen Wurf, der mit genau diesen Werten losgelassen wurde.
func drop(pos: Vector2, angle: float, v: Vector2, w: float, max_wait_s := 8.0) -> Dictionary:
	game.new_attempt()
	await ticks(2)
	game.bottle.reset_to(Transform2D(angle, pos), v, w)
	game._last_pos = pos
	game._last_rot = angle
	game.judge.on_release()
	var waited := 0
	var max_ticks := int(max_wait_s * Engine.physics_ticks_per_second)
	while not game.judge.is_result() and waited < max_ticks:
		await tree.physics_frame
		waited += 1
	return {
		"state": LandingJudge.State.keys()[game.judge.state],
		"reason": game.judge.reason,
		"rotation_deg": rad_to_deg(game.judge.total_rotation),
		"airtime": game.judge.airtime,
		"pos": game.bottle.global_position,
	}
