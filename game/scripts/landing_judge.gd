class_name LandingJudge
extends RefCounted
## Bewertet einen Wurf: READY -> HELD -> FLYING -> WIN / MEGA_WIN / FAIL.
## Kein Magnet, keine Aufrichthilfe: Der Judge schaut nur zu.

enum State { READY, HELD, FLYING, WIN, MEGA_WIN, FAIL }
enum Difficulty { EASY, NORMAL, HARD, ROGUE }
const DIFFICULTY_KEYS := ["easy", "normal", "hard", "rogue"]
const DIFFICULTY_NAMES := ["Leicht", "Normal", "Schwer", "Rogue"]
## Pro Modus: Wertung (Kipptoleranz in Grad, Ruhezeit, Mindestflug, Aura-Faktor) und Physik
## (Griff-Raster, Partikelabstand, Wandreibung des Wassers, griffige Sohle beim Aufsetzen).
## Gemessen (tests/spread_check.gd): Weniger oder trägere Partikel machten Würfe nicht
## reproduzierbarer, deshalb bleibt das Wasser in allen Modi gleich. Gestaffelt wird über Sohle,
## Griff-Raster und Wertung. Die Felder bleiben, um später andere Wasser-Varianten zu probieren.
## Rogue ist der Stand vom ersten Anspielen: frei greifen, 27 lebhafte Partikel, keine Sohle.
## Alle Werte sind Startwerte (Annahme), gemessen mit tests/spread_check.gd.
const DIFFICULTY_SETTINGS := [
	{"tolerance": 15.0, "hold": 0.5, "airtime": 0.1, "aura": 0.5,
		"grid": true, "spacing": 9.0, "wall_friction": 0.12, "contact_damp": 12.0,
		"assist_angle": 45.0, "assist": 110.0},
	{"tolerance": 15.0, "hold": 0.6, "airtime": 0.15, "aura": 1.0,
		"grid": true, "spacing": 9.0, "wall_friction": 0.12, "contact_damp": 8.0,
		"assist_angle": 33.0, "assist": 75.0},
	{"tolerance": 9.0, "hold": 0.8, "airtime": 0.3, "aura": 1.5,
		"grid": true, "spacing": 9.0, "wall_friction": 0.12, "contact_damp": 2.0},
	{"tolerance": 12.0, "hold": 0.7, "airtime": 0.15, "aura": 2.0,
		"grid": false, "spacing": 9.0, "wall_friction": 0.12, "contact_damp": 0.0},
]

## Startwerte aus dem Briefing, leicht gelockert, weil schwappendes Wasser die Flasche minimal bewegt.
var upright_tolerance_deg := 15.0
var rest_linear := 20.0
var rest_angular := 0.35
var hold_time := 0.6
## Anti-Cheese: kurzer echter Flug und eine sichtbare Drehung, sonst wäre Abstellen ein Sieg.
var min_airtime := 0.15
var min_rotation_deg := 150.0
var timeout := 7.0
## Ruhe heißt auch: die Lage ändert sich nicht. Kippt die Flasche langsam (Kante, griffige Sohle),
## startet die Ruhe-Uhr neu. Spieltest 2026-12-13: Sieg vergeben, obwohl sie danach umfiel, und umgekehrt.
var rest_drift_deg := 2.0
## Ein Fail braucht längere Ruhe als ein Sieg, damit eine wackelnde Flasche auf der Kante nicht zu früh verliert.
var fail_rest_time := 1.0
var _pose_ref := 0.0

var state: State = State.READY
var reason := ""
var airtime := 0.0
var total_rotation := 0.0
var since_release := 0.0
var _hold := 0.0
var _rest := 0.0
var _candidate_kind := State.WIN


var difficulty: Difficulty = Difficulty.NORMAL
var aura_factor := 1.0


func set_difficulty(d: Difficulty) -> void:
	difficulty = d
	var cfg: Dictionary = DIFFICULTY_SETTINGS[d]
	upright_tolerance_deg = cfg.tolerance
	hold_time = cfg.hold
	min_airtime = cfg.airtime
	aura_factor = cfg.aura


func reset() -> void:
	state = State.READY
	reason = ""


func on_grab() -> void:
	state = State.HELD
	reason = ""


func on_release() -> void:
	state = State.FLYING
	airtime = 0.0
	total_rotation = 0.0
	since_release = 0.0
	_hold = 0.0
	_rest = 0.0
	_pose_ref = 0.0


## Volle Umdrehungen seit dem Loslassen, live im Flug. 20° Kulanz, damit ein knapper Flip zählt.
func live_flips() -> int:
	return int((absf(total_rotation) + deg_to_rad(20.0)) / TAU)


## Volle Umdrehungen eines gewerteten Wurfs. Steht die Flasche, liegt die Drehung nahe einem
## Vielfachen von 360°. Beim Deckel zählt die halbe Drehung nicht als Flip.
func landed_flips() -> int:
	var turns := absf(total_rotation) / TAU
	if state == State.MEGA_WIN:
		return maxi(0, roundi(turns - 0.5))
	return roundi(turns)


func is_result() -> bool:
	return state == State.WIN or state == State.MEGA_WIN or state == State.FAIL


## contacts: Array von {shape:int, target:bool, support_rotation:float, support_velocity:Vector2, support_angular:float}
## rotation_step = tatsächliche Drehung seit dem letzten Tick (ungefiltert), für die Flip-Zählung.
func update(dt: float, rotation: float, lin_vel: Vector2, ang_vel: float, rotation_step: float, contacts: Array, out_of_bounds: bool) -> void:
	if state != State.FLYING:
		return
	since_release += dt
	total_rotation += rotation_step
	if contacts.is_empty():
		airtime += dt
	if out_of_bounds:
		_finish(State.FAIL, "Aus dem Bild")
		return
	if since_release > timeout:
		_finish(State.FAIL, "Zu lange unterwegs")
		return

	# Bezugsfläche: das berührte Ziel (z. B. die Wippe), sonst die Welt.
	var support_rot := 0.0
	var support_vel := Vector2.ZERO
	var support_ang := 0.0
	var on_bottom := false
	var on_cap := false
	var touches_other := false
	for c in contacts:
		if c.target:
			support_rot = c.support_rotation
			support_vel = c.support_velocity
			support_ang = c.support_angular
			if c.shape == BottleShape.SHAPE_BODY:
				on_bottom = true
			elif c.shape == BottleShape.SHAPE_CAP:
				on_cap = true
		else:
			touches_other = true

	var rel_lin := (lin_vel - support_vel).length()
	var rel_ang := absf(ang_vel - support_ang)
	var quiet := rel_lin < rest_linear and rel_ang < rest_angular and not contacts.is_empty()
	var tilt := absf(angle_difference(support_rot, rotation))
	var tol := deg_to_rad(upright_tolerance_deg)
	var upright := tilt < tol
	var inverted := tilt > PI - tol
	var flipped := airtime >= min_airtime and absf(total_rotation) >= deg_to_rad(min_rotation_deg)

	# Lage über das ganze Ruhefenster vergleichen, nicht nur das momentane Tempo.
	if _hold == 0.0 and _rest == 0.0:
		_pose_ref = rotation
	elif absf(angle_difference(_pose_ref, rotation)) > deg_to_rad(rest_drift_deg):
		_hold = 0.0
		_rest = 0.0
		_pose_ref = rotation
		return

	var candidate := false
	if quiet and not touches_other:
		if upright and on_bottom:
			candidate = true
			_candidate_kind = State.WIN
		elif inverted and on_cap:
			candidate = true
			_candidate_kind = State.MEGA_WIN
	if candidate and flipped:
		_rest = 0.0
		_hold += dt
		if _hold >= hold_time:
			_finish(_candidate_kind, "Auf dem Deckel!" if _candidate_kind == State.MEGA_WIN else "Steht!")
		return
	_hold = 0.0

	if quiet:
		_rest += dt
		if _rest >= maxf(hold_time, fail_rest_time):
			if candidate:
				_finish(State.FAIL, "Zu wenig Drehung")
			elif upright or inverted:
				_finish(State.FAIL, "Daneben")
			else:
				_finish(State.FAIL, "Umgefallen")
	else:
		_rest = 0.0


func _finish(result: State, text: String) -> void:
	state = result
	reason = text
