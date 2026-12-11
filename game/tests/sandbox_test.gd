extends SceneTree

# godot --headless --fixed-fps 60 --path game --script res://tests/sandbox_test.gd
const BELLY := Vector2.ZERO
const NECK := Vector2(0, -68)

var bottle
var start_position: Vector2
var failures := 0
var release_velocity := Vector2.ZERO
var release_spin := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Ohne Fenster startet der DisplayServer mit einer quadratischen Dummy-Fläche.
	if DisplayServer.get_name() == "headless" and root.size == Vector2i(64, 64):
		root.size = root.content_scale_size
	var scene := load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene
	if scene == null:
		quit(1)
		return
	var sandbox := scene.instantiate()
	root.add_child(sandbox)
	current_scene = sandbox
	bottle = sandbox.get_node("Bottle")
	start_position = bottle.global_position
	var floor_point := Vector2(start_position.x, sandbox.get_node("Floor").global_position.y)
	_check(root.get_visible_rect().has_point(bottle.get_canvas_transform() * floor_point),
			"Der Boden unter der Flasche liegt im sichtbaren Spielfeld.")
	await _ticks(180)
	_check(bottle.global_position.distance_to(start_position) < 3.0,
			"Die Flasche bleibt bis zum ersten Griff an ihrem Startplatz.")
	_check(bottle.contact_count > 0, "Flasche steht auf dem Boden.")
	_check(absf(bottle.global_position.y - 743.0) < 5.0, "Standfläche liegt auf Bodenhöhe.")
	_check(bottle.water.points_local.size() > 0 and bottle.water.effective_inertia > 0.0,
			"Wasser und Modellträgheit sind initialisiert.")

	_mouse_button(Vector2(50, 400), true)
	await _ticks(2)
	_check(not bottle.held, "Klick außerhalb der Flasche greift ins Leere.")
	_mouse_button(Vector2(50, 400), false)
	var belly_spin := await _mouse_throw(BELLY)
	await _settle()
	var neck_spin := await _mouse_throw(NECK)
	_check(neck_spin > belly_spin + 0.1, "Seitlicher Zug am Hals dreht stärker als am Bauch.")
	await _hud_controls()
	await _touch_controls()
	await _stand_on_cap()
	var rigid_spin := await _flight(false)
	var reference_velocity := release_velocity
	var reference_spin := release_spin
	var coupled_spin := await _flight(true)
	_check(reference_velocity.distance_to(release_velocity) < 0.1 and absf(reference_spin - release_spin) < 0.01,
			"Beide A/B-Würfe beginnen mit gleicher Geschwindigkeit und Drehung.")
	_check(absf(coupled_spin - rigid_spin) > 0.05, "Wasser verändert die Rotation im A/B-Wurf.")
	await _fast_touch_throw()
	await _swing_from_base()
	await _recover_outside()
	if failures == 0:
		print("Sandbox-Test bestanden. Griff Bauch/Hals %.2f/%.2f rad/s, Flug Kopplung aus/an %.2f/%.2f rad/s."
				% [belly_spin, neck_spin, rigid_spin, coupled_spin])
	quit(1 if failures else 0)


func _mouse_throw(grip: Vector2) -> float:
	var start := _on_bottle(grip)
	_mouse_button(start, true)
	await _ticks(2)
	_check(bottle.held and bottle.anchor_local.distance_to(grip) < 2.0, "Lokaler Mausgriff stimmt.")
	var end := start
	var peak_spin := 0.0
	for tick in range(1, 10):
		end = start + Vector2(5.0, -12.0) * tick
		_move_mouse(end)
		await _ticks(1)
		peak_spin = maxf(peak_spin, absf(bottle.angular_velocity))
	release_velocity = bottle.linear_velocity
	release_spin = bottle.angular_velocity
	_mouse_button(end, false)
	_check(bottle.linear_velocity.is_equal_approx(release_velocity) and is_equal_approx(bottle.angular_velocity, release_spin),
			"Loslassen setzt keinen zusätzlichen Wurfimpuls.")
	await _ticks(2)
	_check(not bottle.held and release_velocity.y < -10.0, "Losgelassene Flasche fliegt mit aufgebautem Schwung.")
	return peak_spin


func _hud_controls() -> void:
	_click_button("Reset")
	await _ticks(60)
	_check(bottle.global_position.distance_to(start_position) < 3.0 and bottle.contact_count > 0,
			"Der Reset-Button holt die geworfene Flasche zurück.")
	var readout: Label = current_scene.get_node("HUD/Controls/Readout")
	_click_button("Debug")
	await _ticks(2)
	_check(readout.visible and not readout.text.is_empty(), "Messwerte werden nach Klick angezeigt.")
	_mouse_button(_on_bottle(BELLY), true)
	await _ticks(1)
	_check(bottle.held, "Griff vor Release über HUD aktiv.")
	_mouse_button(_button_center("Debug"), false)
	_check(not bottle.held and readout.visible, "Release über dem HUD löst ausschließlich den Griff.")
	_click_button("Debug")
	_check(not readout.visible, "Zweiter Klick schließt die Messwerte.")


func _button_center(button_name: String) -> Vector2:
	var button: Button = current_scene.get_node("HUD/Controls/Footer/Actions/" + button_name)
	return button.get_global_transform_with_canvas() * (button.size / 2.0)


func _click_button(button_name: String) -> void:
	var pos := _button_center(button_name)
	_mouse_button(pos, true)
	_mouse_button(pos, false)


func _touch_controls() -> void:
	var start := _on_bottle(BELLY)
	_touch(start, 2, true)
	await _ticks(2)
	_check(bottle.held, "Ein Touch greift die Flasche.")
	_touch(start, 4, true)
	_touch(start, 4, false)
	_mouse_button(start, false, InputEvent.DEVICE_ID_EMULATION)
	await _ticks(1)
	_check(bottle.held, "Ein zweiter Finger und emulierte Maus lösen den Griff nicht.")
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.position = start + Vector2(10, -95)
	root.push_input(drag, true)
	await _ticks(4)
	_check(bottle.linear_velocity.y < -10.0, "Drag des greifenden Fingers hebt die Flasche.")
	_touch(drag.position, 2, false, true)
	await _ticks(1)
	_check(not bottle.held, "Abgebrochener Touch löst den Griff.")
	await _settle()
	_touch(_on_bottle(BELLY), 3, true)
	await _ticks(2)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _ticks(1)
	_check(not bottle.held, "Fokusverlust beendet den Griff.")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_touch(_on_bottle(BELLY), 4, true)
	await _ticks(2)
	_check(bottle.held, "Nach Rückkehr des Fokus kann ein neuer Finger greifen.")
	bottle.request_reset()
	await _ticks(3)
	_check(not bottle.held and bottle.linear_velocity.length() < 80.0, "Reset während des Griffs stoppt den Versuch.")


func _stand_on_cap() -> void:
	bottle.rotation = PI
	bottle.global_position = Vector2(270, 705)
	bottle.linear_velocity = Vector2.ZERO
	bottle.angular_velocity = 0.0
	await _ticks(60)
	_check(bottle.contact_count > 0 and absf(bottle.global_position.y - 714.0) < 3.0,
			"Die umgedrehte Flasche kann auf dem Deckel stehen.")
	var pos := _on_bottle(Vector2(0, -82))
	_touch(pos, 5, true)
	await _ticks(1)
	_check(bottle.held and bottle.anchor_local.distance_to(Vector2(0, -82)) < 2.0,
			"Auch gedreht trifft der Touch den Deckel.")
	_touch(pos, 5, false)
	await _ticks(1)
	_check(not bottle.held, "Normales Touch-Loslassen beendet den Griff.")


func _flight(coupled: bool) -> float:
	await _settle()
	_click_button("Coupling")
	_check(bottle.water_coupling_enabled == coupled, "Kopplungsbutton schaltet die Wasserwirkung um.")
	await _mouse_throw(NECK)
	await _ticks(22) # _mouse_throw wartet bereits die ersten zwei Flugticks.
	_check(bottle.contact_count == 0, "A/B-Messung erfolgt im freien Flug.")
	var spin: float = bottle.angular_velocity
	_check(is_finite(spin) and spin > 0.0, "Drehrichtung bleibt im Flug stabil.")
	return spin


func _fast_touch_throw() -> void:
	await _settle()
	var start := _on_bottle(BELLY)
	var swipe := Vector2(156, -144)
	_touch(start, 0, true)
	await _ticks(2)
	_check(bottle.held, "Der schnelle Testwisch greift am Bauch.")
	for tick in range(1, 7):
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = start + swipe * (tick / 6.0)
		root.push_input(drag, true)
		await _ticks(1)
	var release_y: float = bottle.position.y
	var release_speed: float = bottle.linear_velocity.length()
	_touch(start + swipe, 0, false)
	var apex_y := release_y
	for tick in 180:
		await _ticks(1)
		apex_y = minf(apex_y, bottle.position.y)
		if tick > 2 and bottle.contact_count > 0:
			break
	_check(release_y - apex_y > 15.0, "Auch ein kurzer, schneller Touchwisch hebt die Flasche ab.")
	var playfield := Rect2(Vector2.ZERO, Vector2(root.content_scale_size))
	_check(bottle.contact_count > 0 and playfield.has_point(bottle.position),
			"Der schnelle diagonale Wurf aus der Mitte landet im Hochformat-Spielfeld.")
	print("Schneller Touchwurf mit %.0f px/s, Endposition x = %.0f px." % [release_speed, bottle.position.x])


func _move_mouse(position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)


func _swing_from_base() -> void:
	await _settle()
	var start := _on_bottle(Vector2(-23, 50))
	var wrist := Vector2(260, 440)
	_mouse_button(start, true)
	for tick in range(1, 41):
		_move_mouse(start.lerp(wrist, tick / 40.0))
		await _ticks(1)
	await _ticks(30)
	var backswing := wrist + Vector2(-100, 30)
	for tick in range(1, 19):
		_move_mouse(wrist.lerp(backswing, tick / 18.0))
		await _ticks(1)
	var end := wrist + Vector2(30, -150)
	for tick in range(1, 22):
		_move_mouse(backswing.lerp(end, tick / 21.0))
		await _ticks(1)
	_check(bottle.held and bottle.contact_count == 0, "Griff am Boden holt frei aus.")
	var release_x: float = bottle.position.x
	_mouse_button(end, false)
	var max_distance := 0.0
	for tick in 240:
		await _ticks(1)
		max_distance = maxf(max_distance, absf(bottle.position.x - release_x))
		if bottle.contact_count > 0:
			break
	_check(bottle.contact_count > 0 and max_distance < 300.0, "Auch am langen Hebel bleibt die Flugweite dosierbar.")
	_check(absf(bottle.last_throw_distance - (bottle.position.x - release_x)) < 8.0 and bottle.last_throw_height > 5.0,
			"Messwerte erfassen die Flugstrecke und Höhe bis zum ersten Kontakt.")


func _recover_outside() -> void:
	await _settle()
	var previous_distance: float = bottle.last_throw_distance
	_mouse_button(_on_bottle(BELLY), true)
	_move_mouse(Vector2(-160, 450))
	await _ticks(240)
	_check(bottle.held and bottle.position.x < -90.0, "Ein gehaltener Griff außerhalb bleibt aktiv.")
	_mouse_button(Vector2(-160, 450), false)
	await _ticks(12)
	_check(bottle.position.x < 0.0, "Kurzes Verlassen des Bildes unterbricht einen Wurf noch nicht.")
	await _ticks(48)
	_check(bottle.position.distance_to(start_position) < 3.0 and bottle.contact_count > 0,
			"Eine vollständig verschwundene Flasche kehrt auf den Boden zurück.")
	_check(is_equal_approx(previous_distance, bottle.last_throw_distance), "Rückkehr zählt nicht als Landekontakt.")
	_touch(_on_bottle(BELLY), 7, true)
	_check(bottle.held, "Nach der Rückkehr kann ein Finger sofort wieder greifen.")
	_touch(_on_bottle(BELLY), 7, false)


func _settle() -> void:
	bottle.request_reset()
	await _ticks(60)


func _ticks(count: int) -> void:
	for _i in range(count):
		await physics_frame


func _on_bottle(local_point: Vector2) -> Vector2:
	return bottle.get_global_transform_with_canvas() * local_point


func _mouse_button(pos: Vector2, down: bool, device_id := 0) -> void:
	var event := InputEventMouseButton.new()
	event.device = device_id
	event.position = pos
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event, true)


func _touch(pos: Vector2, index: int, down: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pos
	event.pressed = down
	event.canceled = canceled
	root.push_input(event, true)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)
