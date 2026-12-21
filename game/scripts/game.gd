extends Node2D
## Spielablauf: Level laden, Eingabe auf die Flasche leiten, Würfe bewerten.

const NO_POINTER := -1000
const MOUSE_POINTER := -1
const FAIL_RESET_DELAY := 1.6
## Obergrenze für das Zeigertempo, das der Griff als Ziel übernimmt. Bremst wilde Wischer,
## damit die Flasche nicht ständig aus dem Bild fliegt (Spieltest-Feedback 2026-12-11).
@export var max_pointer_speed := 750.0
## Glättung des Zeigertempos pro Tick (kleiner = ruhiger, weniger empfindlich für Zittern).
@export var pointer_smoothing := 0.25

var levels: Array = Levels.all()
var level_index := 0
var bottle: Bottle
var judge := LandingJudge.new()
var hud: Hud
var attempts := 0
var wins := 0
var megas := 0
## Aura gilt für die ganze Sitzung über alle Level, Serie zählt Siege in Folge.
var aura := 0
var streak := 0
var flavor := Flavor.new()
var last_flavor := {}

var _level_root: Node2D
var _pointer := NO_POINTER
var _pointer_pos := Vector2.ZERO
var _pointer_prev := Vector2.ZERO
var _pointer_vel := Vector2.ZERO
var _fail_timer := -1.0
## Tatsächliche Bewegung zwischen zwei Ticks. Godots Geschwindigkeit enthält im Ruhezustand die
## Last des Wassers, die der Kontaktlöser erst im nächsten Tick aufhebt; für "steht still" zählt die Bewegung.
var measured_velocity := Vector2.ZERO
var measured_angular := 0.0
var _last_pos := Vector2.ZERO
var _last_rot := 0.0
## Ruhende Flaschen verlieren durch Mikro-Hüpfer einzelne Ticks lang den Kontakt.
## Bis zu CONTACT_GRACE Ticks gilt der letzte Kontakt weiter, damit die Ruhe-Uhr nicht neu startet.
const CONTACT_GRACE := 8
var _last_contacts: Array = []
var _contact_gap := 0
var _debug := false
var fx: Fx
var _flips_shown := 0
var save: SaveData
var menu: Menu
## Tests setzen das vor _ready, damit sie nicht in die echten Rekorde schreiben und ohne Menü starten.
var save_path := ""
var show_menu_on_start := true
var sfx: Sfx
var online: OnlineScores
var account: Account
## Erklär-Animation für ganz neue Spieler (noch kein Sieg in irgendeinem Level).
var hint: ThrowHint
## Erstes Abspielen kurz nach Spielbeginn, danach erst nach längerem Nichtstun wieder.
const HINT_FIRST_DELAY := 1.0
const HINT_IDLE_DELAY := 6.0
var _hint_idle := 0.0
var _hint_wait := HINT_FIRST_DELAY
## Zeit seit dem Ergebnis; erst danach zählt ein Tippen als "nochmal", damit das Loslassen nicht sofort neu startet.
const RESULT_TAP_DELAY := 0.35
var _result_time := 0.0


func _ready() -> void:
	_level_root = Node2D.new()
	add_child(_level_root)
	bottle = Bottle.new()
	add_child(bottle)
	hint = ThrowHint.new()
	add_child(hint)
	fx = Fx.new()
	fx.follow_target = bottle
	add_child(fx)
	sfx = Sfx.new()
	add_child(sfx)
	hud = Hud.new()
	add_child(hud)
	hud.reset_pressed.connect(new_attempt)
	hud.prev_pressed.connect(func(): load_level(_step_unlocked(-1)))
	hud.next_pressed.connect(func(): load_level(_step_unlocked(1)))
	hud.debug_toggled.connect(func(on): _debug = on; bottle.debug_draw = on)
	hud.coupling_toggled.connect(func(on): bottle.set_coupled(on))
	hud.menu_pressed.connect(open_menu)
	save = SaveData.new(save_path)
	judge.set_difficulty(save.get_setting("difficulty", LandingJudge.Difficulty.NORMAL))
	bottle.apply_mode(LandingJudge.DIFFICULTY_SETTINGS[judge.difficulty])
	online = OnlineScores.new()
	add_child(online)
	account = Account.new(online, save, levels.size())
	add_child(account)
	account.state_changed.connect(func(): aura = save.aura(); hud.set_stats(attempts, wins, megas, aura))
	menu = Menu.new(levels, save)
	menu.online = online
	menu.account = account
	menu.difficulty = judge.difficulty
	menu.muted = bool(save.get_setting("muted", false))
	Sfx.set_muted(menu.muted)
	menu.music_muted = bool(save.get_setting("music_muted", false))
	Sfx.set_music_muted(menu.music_muted)
	add_child(menu)
	menu.play_requested.connect(_start_from_menu)
	menu.difficulty_changed.connect(_on_difficulty)
	menu.mute_changed.connect(func(on): Sfx.set_muted(on); save.set_setting("muted", on))
	menu.music_changed.connect(func(on): Sfx.set_music_muted(on); save.set_setting("music_muted", on))
	menu.reset_records_requested.connect(func(): save.clear(); aura = 0; load_level(0))
	aura = save.aura()
	var last := int(save.get_setting("last_level", 0)) % levels.size()
	load_level(last if save.is_unlocked(last) else 0)
	if show_menu_on_start:
		menu.open(level_index)
	else:
		menu.close()


func open_menu() -> void:
	_drop_pointer()
	menu.open(level_index)


func _start_from_menu(level: int) -> void:
	menu.close()
	if level != level_index:
		load_level(level)
	else:
		new_attempt()


## Nächstes freigekauftes Level in Richtung dir (gesperrte werden übersprungen).
func _step_unlocked(dir: int) -> int:
	var i := level_index
	for k in levels.size():
		i = posmod(i + dir, levels.size())
		if save.is_unlocked(i):
			return i
	return level_index


func _on_difficulty(d: int) -> void:
	set_mode(d)


## Wechselt Schwierigkeit/Modus: Wertung und Physik, danach frischer Versuch.
func set_mode(d: int) -> void:
	judge.set_difficulty(d)
	bottle.apply_mode(LandingJudge.DIFFICULTY_SETTINGS[d])
	if save != null:
		save.set_setting("difficulty", d)
	_update_record()
	new_attempt()


func _update_record() -> void:
	hud.set_record(save.best(level_index, judge.difficulty), LandingJudge.DIFFICULTY_NAMES[judge.difficulty])
	hud.set_stats(attempts, wins, megas, aura)


func load_level(index: int) -> void:
	level_index = index
	var def: Dictionary = levels[index]
	bottle.setup_water(def.fill)
	attempts = 0
	wins = 0
	megas = 0
	hud.set_level(index, levels.size(), def)
	if save != null:
		save.set_setting("last_level", index)
		_update_record()
	new_attempt()


func new_attempt() -> void:
	_drop_pointer()
	_build_level()
	_fail_timer = -1.0
	bottle.reset_to(Transform2D(0.0, Levels.START))
	_last_pos = Levels.START
	_last_rot = 0.0
	_last_contacts = []
	_contact_gap = CONTACT_GRACE + 1
	measured_velocity = Vector2.ZERO
	measured_angular = 0.0
	judge.reset()
	_result_time = 0.0
	_flips_shown = 0
	hud.show_result("", "", LandingJudge.State.READY)
	hud.set_stats(attempts, wins, megas, aura)


## Baut die Level-Physik neu, damit bewegliche Teile (Wippe) bei jedem Versuch gleich starten.
func _build_level() -> void:
	for child in _level_root.get_children():
		_level_root.remove_child(child)
		child.queue_free()
	Levels.build(levels[level_index], _level_root)


# --- Eingabe -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	# Greifen erst hier, damit HUD-Knöpfe Vorrang haben.
	if _pointer != NO_POINTER or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var pressed: bool = (event is InputEventScreenTouch and event.pressed) or \
		(event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)
	if pressed and tap_to_retry():
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and event.pressed:
		try_grab(event.index, _to_world(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		try_grab(MOUSE_POINTER, _to_world(event.position))


func _input(event: InputEvent) -> void:
	# Ziehen und Loslassen hier, damit ein Knopf unter dem Finger das Loslassen nicht schluckt.
	if _pointer == NO_POINTER or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenDrag and event.index == _pointer:
		move_pointer(_to_world(event.position))
	elif event is InputEventScreenTouch and event.index == _pointer and not event.pressed:
		release_pointer()
	elif _pointer == MOUSE_POINTER and event is InputEventMouseMotion:
		move_pointer(_to_world(event.position))
	elif _pointer == MOUSE_POINTER and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		release_pointer()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if _pointer != NO_POINTER:
			release_pointer()


func _to_world(screen: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen


## Nach Erfolg oder Fail: irgendwo tippen startet den nächsten Versuch.
func tap_to_retry() -> bool:
	if menu != null and menu.visible:
		return false
	if not judge.is_result() or _result_time < RESULT_TAP_DELAY:
		return false
	new_attempt()
	return true


## Öffentlich, damit Tests ohne Eingabe-Events steuern können.
func try_grab(id: int, world: Vector2) -> bool:
	if menu != null and menu.visible:
		return false
	if judge.state != LandingJudge.State.READY:
		if judge.is_result():
			return false
		if judge.state == LandingJudge.State.FLYING:
			return false
	if not bottle.hit_test(world):
		return false
	_pointer = id
	_pointer_pos = world
	_pointer_prev = world
	_pointer_vel = Vector2.ZERO
	bottle.grab(world)
	hint.cancel()
	_hint_idle = 0.0
	_hint_wait = HINT_IDLE_DELAY
	judge.on_grab()
	Sfx.play("grab")
	return true


func move_pointer(world: Vector2) -> void:
	_pointer_pos = world


func release_pointer() -> void:
	if _pointer == NO_POINTER:
		return
	_pointer = NO_POINTER
	bottle.release()
	var speed := bottle.linear_velocity.length()
	if speed > 150.0:
		Sfx.play("throw", linear_to_db(clampf(speed / 700.0, 0.3, 1.0)), randf_range(0.95, 1.08))
	attempts += 1
	judge.on_release()
	_flips_shown = 0
	hud.set_stats(attempts, wins, megas, aura)


func _drop_pointer() -> void:
	_pointer = NO_POINTER
	bottle.release()


# --- Ablauf ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _pointer != NO_POINTER:
		# Zeigergeschwindigkeit leicht geglättet; bleibt der Finger stehen, fällt sie auf 0.
		var raw := (_pointer_pos - _pointer_prev) / delta
		_pointer_vel = _pointer_vel.lerp(raw, pointer_smoothing).limit_length(max_pointer_speed)
		_pointer_prev = _pointer_pos
		bottle.grab_target = _pointer_pos
		bottle.grab_target_velocity = _pointer_vel

	_impact_speed = measured_velocity.length()
	var pos := bottle.global_position
	var rot := bottle.rotation
	measured_velocity = measured_velocity.lerp((pos - _last_pos) / delta, 0.5)
	var rot_step := angle_difference(_last_rot, rot)
	measured_angular = lerpf(measured_angular, rot_step / delta, 0.5)
	_last_pos = pos
	_last_rot = rot

	var before := judge.state
	var gap_before := _contact_gap
	var contacts := _contact_info()
	if _contact_gap == 0 and gap_before > 3 and _pointer == NO_POINTER:
		_impact_sound()
	if judge.is_result():
		_result_time += delta
	judge.update(delta, rot, measured_velocity, measured_angular, rot_step, contacts, _out_of_bounds())
	if judge.state == LandingJudge.State.FLYING:
		var flips := judge.live_flips()
		if flips > _flips_shown:
			_flips_shown = flips
			hud.pop_flip(flips)
			fx.kick(0.6 + 0.7 * flips)
			Sfx.play("flip", -2.0, 1.0 + 0.12 * mini(flips - 1, 6))
	if judge.state != before and judge.is_result():
		_on_result()
	fx.follow = judge.state == LandingJudge.State.FLYING or judge.is_result()

	if _fail_timer > 0.0:
		_fail_timer -= delta
		if _fail_timer <= 0.0:
			new_attempt()


## Aufprall: dumpfer Plastik-Plopp, bei hartem Aufprall schwappt das Wasser hörbar.
func _impact_sound() -> void:
	var speed := maxf(_impact_speed, measured_velocity.length())
	if speed < 60.0:
		return
	var vol := linear_to_db(clampf(speed / 900.0, 0.15, 1.0))
	Sfx.play("thud", vol, randf_range(0.9, 1.1))
	if speed > 250.0 and bottle.water.count > 0:
		Sfx.play("slosh", vol - 4.0, randf_range(0.9, 1.15))


var _impact_speed := 0.0


func _contact_info() -> Array:
	var now := _raw_contact_info()
	if not now.is_empty():
		_last_contacts = now
		_contact_gap = 0
		return now
	_contact_gap += 1
	if _contact_gap <= CONTACT_GRACE and not _last_contacts.is_empty():
		return _last_contacts
	return now


func _raw_contact_info() -> Array:
	var out := []
	for c in bottle.contacts:
		var collider: Object = c.collider
		if collider == null or not is_instance_valid(collider):
			continue
		var is_target: bool = collider.has_meta("target") and collider.get_meta("target")
		var info := {"shape": c.shape, "target": is_target, "support_rotation": 0.0,
			"support_velocity": Vector2.ZERO, "support_angular": 0.0}
		if collider is RigidBody2D:
			info.support_rotation = collider.global_rotation
			info.support_velocity = c.collider_velocity
			info.support_angular = collider.angular_velocity
		elif collider is AnimatableBody2D:
			info.support_velocity = c.collider_velocity
		out.append(info)
	return out


func _out_of_bounds() -> bool:
	var vr := get_viewport_rect()
	var p := bottle.global_position
	# Die Kamera folgt, deshalb zählt nur noch "ganz weit weg" (Bodenende) als aus dem Bild.
	return p.x < vr.position.x - 1300 or p.x > vr.end.x + 1300 or p.y > Levels.FLOOR_Y + 400


func _on_result() -> void:
	match judge.state:
		LandingJudge.State.WIN:
			wins += 1
			streak += 1
		LandingJudge.State.MEGA_WIN:
			megas += 1
			streak += 1
		_:
			streak = 0
			_fail_timer = FAIL_RESET_DELAY
	var flips := judge.landed_flips() if judge.state != LandingJudge.State.FAIL else 0
	last_flavor = flavor.for_result(judge.state, judge.reason, streak, flips)
	if judge.aura_factor != 1.0:
		last_flavor.aura = int(round(last_flavor.aura * judge.aura_factor))
		last_flavor.title = ("+%d AURA" if last_flavor.aura > 0 else "%d AURA") % last_flavor.aura
	if judge.state != LandingJudge.State.FAIL:
		var broken := save.record_win(level_index, judge.difficulty, last_flavor.aura, flips, judge.state == LandingJudge.State.MEGA_WIN)
		if broken.has("throw"):
			last_flavor.line = "NEUER REKORD! " + last_flavor.line
			fx.kick(4.0)
			get_tree().create_timer(0.45).timeout.connect(func(): Sfx.play("record"))
		_update_record()
	match judge.state:
		LandingJudge.State.FAIL:
			fx.kick(0.8)
			Sfx.play("fail", -3.0)
		LandingJudge.State.WIN:
			fx.kick(1.5 + 1.0 * flips)
			Sfx.play("win")
		_:
			fx.kick(3.0 + 1.0 * flips)
			Sfx.play("mega", -2.0)
	aura = save.add_aura(last_flavor.aura)
	save.add_throw(judge.difficulty, judge.state != LandingJudge.State.FAIL)
	for i in save.auto_unlock(levels):
		last_flavor.line += "\nLevel %d freigeschaltet: %s!" % [i + 1, levels[i].name]
		get_tree().create_timer(0.9).timeout.connect(func(): Sfx.play("record"))
	var hint := "Tippen: nochmal" if judge.state != LandingJudge.State.FAIL else judge.reason
	hud.show_result(last_flavor.title, last_flavor.line + "\n" + hint, judge.state)
	hud.set_stats(attempts, wins, megas, aura)


## Die Erklärung gibt es nur, solange noch nirgends ein Sieg steht, und nur am ruhigen Start.
func hint_allowed() -> bool:
	if save == null or level_index != 0 or (menu != null and menu.visible):
		return false
	if judge.state != LandingJudge.State.READY or _pointer != NO_POINTER:
		return false
	for i in levels.size():
		if save.has_won(i):
			return false
	return true


func _update_hint(delta: float) -> void:
	if not hint_allowed():
		_hint_idle = 0.0
		if hint.playing() and (judge.state != LandingJudge.State.READY or (menu != null and menu.visible)):
			hint.cancel()
		return
	if hint.playing():
		return
	_hint_idle += delta
	if _hint_idle >= _hint_wait:
		hint.play()
		_hint_idle = 0.0
		_hint_wait = HINT_IDLE_DELAY


func _process(delta: float) -> void:
	_update_hint(delta)
	if _debug:
		var wc := bottle.water.center_of_mass()
		var com := bottle.global_transform * BottleShape.DRY_COM
		hud.set_debug_text("Zustand %s · Drehung %.0f° · Flug %.2fs\nv %.0f px/s · ω %.2f rad/s · Wasser %d × %.3f\nI_Wasser %.0f · Kontakte %d · Kopplung %s" % [
			LandingJudge.State.keys()[judge.state], rad_to_deg(judge.total_rotation), judge.airtime,
			bottle.linear_velocity.length(), bottle.angular_velocity, bottle.water.count, bottle.water.particle_mass,
			bottle.water.inertia_about(com), bottle.contacts.size(), "an" if bottle.coupled else "aus"])
	queue_redraw()


func _draw() -> void:
	# Papierhintergrund kommt aus der Clear-Color; hier nur ein paar Doodle-Linien als Wandkante.
	var vr := get_viewport_rect()
	draw_line(Vector2(vr.position.x - 1500, Levels.FLOOR_Y - 330), Vector2(vr.end.x + 1500, Levels.FLOOR_Y - 330), Color(BottleShape.OUTLINE, 0.08), 2.0)
