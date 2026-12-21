class_name ThrowHint
extends Node2D
## Erklär-Animation für neue Spieler, nach der Beschreibung von donfluxxo: Ein halbtransparenter
## Zeigefinger nimmt eine Geisterflasche am Deckel, zieht sie ein Stück gerade hoch, dann nach rechts
## bis etwa zur Bildmitte und leicht aufwärts (Schwung holen), dann ein Ruck nach links unten und
## sofort loslassen. Die Flasche fliegt mit Rückwärts-Flip weiter und landet aufrecht.
## Zugbahn und Flugbahn erscheinen gestrichelt, danach blendet alles aus. Reine Zeichnung, keine Physik.
## Die Geisterflasche liegt hinter der echten (z_index), die Hand davor (eigene CanvasGroup).
## Wann sie läuft, entscheidet game.gd (nur ohne Scores, nach Nichtstun, nicht beim Greifen).

## Ablauf in Sekunden: einblenden und zum Deckel, hoch, nach rechts, Ruck, Flug, stehen, ausblenden.
const T_FADE_IN := 0.4
const T_TOUCH := 0.9
const T_UP := 1.4
const T_RIGHT := 2.3
const T_RELEASE := 2.45
const T_LAND := 3.45
const T_HOLD := 4.0
const T_END := 4.6
## Schnelles Ausblenden, wenn der Spieler mittendrin selbst greift.
const CANCEL_FADE := 0.2
const ALPHA := 0.55

## Griffpunkt (Deckel) relativ zu seiner Ruhelage: hoch, rechts zur Mitte und leicht aufwärts, Ruck zurück.
const GRIP_UP := Vector2(0, -60)
const GRIP_RIGHT := Vector2(140, -90)
const GRIP_JERK := Vector2(105, -55)
## Neigung der hängenden Flasche: beim Zug nach rechts kippt sie nach rechts, der Ruck dreht sie zurück.
const TILT_RIGHT := 0.35
const TILT_RELEASE := -0.4
## Flug der Flaschenmitte: Bézier mit linearem Parameter = echte Wurfparabel.
const FLY_LIFT := Vector2(20, -340)
const LAND := Vector2(230, 0)
## Deckel relativ zur Flaschenmitte; dort sitzt die Fingerspitze.
const TIP := Vector2(0, -80)
const SKIN := Color("#F6C9A3")

var start := Levels.START
var t := -1.0
var _cancel := -1.0
var _hand: Hand
var _outline := Paint.wobble(BottleShape.SILHOUETTE, true, 0.9, 11)


func _ready() -> void:
	z_index = -1
	# Die Hand liegt in einer CanvasGroup: deckend gezeichnet, als Ganzes durchsichtig.
	var group := CanvasGroup.new()
	group.z_index = 20
	group.z_as_relative = false
	add_child(group)
	_hand = Hand.new()
	_hand.hint = self
	group.add_child(_hand)


func play() -> void:
	t = 0.0
	_cancel = -1.0


func cancel() -> void:
	if playing() and _cancel < 0.0:
		_cancel = CANCEL_FADE


func stop() -> void:
	t = -1.0
	_cancel = -1.0
	queue_redraw()
	_hand.queue_redraw()


func playing() -> bool:
	return t >= 0.0


func _process(delta: float) -> void:
	if not playing():
		return
	t += delta
	if _cancel >= 0.0:
		_cancel -= delta
		if _cancel <= 0.0:
			stop()
			return
	if t >= T_END:
		stop()
		return
	queue_redraw()
	_hand.queue_redraw()


## Gesamt-Deckkraft: ein-, ausblenden, beim Abbrechen schnell weg.
func alpha() -> float:
	if not playing():
		return 0.0
	var a := clampf(t / T_FADE_IN, 0.0, 1.0)
	if t > T_HOLD:
		a *= 1.0 - clampf((t - T_HOLD) / (T_END - T_HOLD), 0.0, 1.0)
	if _cancel >= 0.0:
		a *= _cancel / CANCEL_FADE
	return a * ALPHA


static func _smooth(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func _bezier(a: Vector2, c: Vector2, b: Vector2, u: float) -> Vector2:
	return a.lerp(c, u).lerp(c.lerp(b, u), u)


func _phase(t0: float, t1: float) -> float:
	return clampf((t - t0) / (t1 - t0), 0.0, 1.0)


## Wo der Deckel (Griff) gerade ist und wie die Flasche hängt, solange der Finger sie hält.
func grip_pose() -> Array:
	var rest := start + TIP
	if t < T_UP:
		return [rest + GRIP_UP * _smooth(_phase(T_TOUCH, T_UP)), 0.0]
	if t < T_RIGHT:
		var u := _smooth(_phase(T_UP, T_RIGHT))
		return [rest + GRIP_UP.lerp(GRIP_RIGHT, u) + Vector2(0, -sin(u * PI) * 12.0), TILT_RIGHT * u]
	var j := _phase(T_RIGHT, T_RELEASE)
	j *= j
	return [rest + GRIP_RIGHT.lerp(GRIP_JERK, j), lerpf(TILT_RIGHT, TILT_RELEASE, j)]


func _held_center(grip: Vector2, angle: float) -> Vector2:
	return grip - TIP.rotated(angle)


func release_center() -> Vector2:
	return _held_center(start + TIP + GRIP_JERK, TILT_RELEASE)


func fly_point(u: float) -> Vector2:
	var r := release_center()
	return _bezier(r, r + FLY_LIFT, start + LAND, u)


## Lage der Geisterflasche zur Zeit t: Mitte und Drehung.
func bottle_pose() -> Array:
	if t < T_RELEASE:
		var g := grip_pose()
		return [_held_center(g[0], g[1]), g[1]]
	var f := _phase(T_RELEASE, T_LAND)
	# Rückwärts-Flip: schnell nach dem Ruck, zur Landung langsamer (das Wasser bremst) und genau
	# aufrecht. Der Deckel zieht dabei eine Schleife.
	var spin := 1.0 - (1.0 - f) * (1.0 - f)
	return [fly_point(f), lerpf(TILT_RELEASE, -TAU, spin)]


## Fingerspitze: kommt von unten rechts zum Deckel, hält ihn, schwingt nach dem Ruck kurz nach.
func hand_tip() -> Vector2:
	if t < T_TOUCH:
		var k := _smooth(t / T_TOUCH)
		return start + TIP + Vector2(90, 120) * (1.0 - k)
	if t < T_RELEASE:
		return grip_pose()[0]
	var k := _smooth(_phase(T_RELEASE, T_RELEASE + 0.5))
	return start + TIP + GRIP_JERK + Vector2(-25, 20) * k + Vector2(40, 80) * k * k


## Die Hand zieht sich nach dem Loslassen zurück und blendet schneller aus als die Flasche.
func hand_alpha() -> float:
	return alpha() * (1.0 - _smooth((t - T_RELEASE - 0.1) / 0.5))


func _draw() -> void:
	var a := alpha()
	if a <= 0.0:
		return
	var line := Color(BottleShape.OUTLINE, a)
	# Gestrichelt: der Weg des Deckels. Erst mit dem Finger (hoch, rechts, Ruck zurück), dann im
	# Flug. Weil sich die Flasche schnell dreht, während sie weiterfliegt, zieht der Deckel dabei
	# eine Schleife um die Wurfparabel der Mitte (wie in Dekker et al., „Water Bottle Flipping Physics“).
	if t > T_TOUCH:
		var keep := t
		var pts := PackedVector2Array()
		var n := 70
		for i in n + 1:
			t = lerpf(T_TOUCH, minf(keep, T_LAND), float(i) / n)
			var pose := bottle_pose()
			pts.append(pose[0] + TIP.rotated(pose[1]))
		t = keep
		_dashed(pts, line)
	var pose := bottle_pose()
	draw_set_transform(pose[0], pose[1])
	draw_colored_polygon(BottleShape.SILHOUETTE, Color(1, 1, 1, a))
	var water := PackedVector2Array([Vector2(-24, 30), Vector2(24, 30), Vector2(24, 81), Vector2(-24, 81)])
	draw_colored_polygon(water, Color(BottleShape.WATER, a))
	draw_polyline(_outline, line, 3.0, true)
	draw_colored_polygon(Paint.rect_points(BottleShape.CAP_RECT), Color(BottleShape.CAP, a))
	draw_set_transform(Vector2.ZERO)


## Gestrichelter Linienzug mit gleichmäßigen Strichen über Knicke hinweg.
func _dashed(pts: PackedVector2Array, color: Color, dash := 14.0, gap := 10.0) -> void:
	var on := true
	var left := dash
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		var pos := 0.0
		while pos < seg:
			var step := minf(left, seg - pos)
			if on:
				draw_line(a.lerp(b, pos / seg), a.lerp(b, (pos + step) / seg), color, 3.0, true)
			pos += step
			left -= step
			if left <= 0.0:
				on = not on
				left = dash if on else gap


## Zeigefinger-Hand im Icon-Stil: Hautfarbe, kräftige dunkle Kontur, Zeigefinger nach oben links,
## die übrigen Finger eingerollt, Daumen seitlich, Ärmel unten rechts.
## Alle Formen werden erst etwas größer in Konturfarbe und dann in Hautfarbe gezeichnet. So entsteht
## eine gemeinsame Außenkontur, ohne Polygone vereinigen zu müssen.
class Hand extends Node2D:
	var hint: ThrowHint
	const STROKE := 3.5
	## Formen in lokalen Koordinaten, Fingerspitze bei (0, 0), Hand hängt nach unten.
	## ["c", Mitte, Radius] = Kreis, ["l", von, bis, Radius] = Kapsel, ["r", Rect2] = Rechteck.
	const SHAPES := [
		["l", Vector2(0, 11), Vector2(0, 70), 11.0],
		["c", Vector2(22, 70), 11.0],
		["c", Vector2(40, 74), 10.5],
		["c", Vector2(55, 82), 9.5],
		["r", Rect2(-11, 66, 70, 52)],
		["c", Vector2(3, 112), 14.0],
		["c", Vector2(45, 112), 14.0],
		["l", Vector2(-6, 104), Vector2(-24, 82), 9.0],
	]
	const SLEEVE := Rect2(0, 122, 52, 44)

	func _draw() -> void:
		var a := hint.hand_alpha()
		get_parent().self_modulate.a = a
		if a <= 0.0:
			return
		draw_set_transform(hint.hand_tip(), -0.35, Vector2(0.8, 0.8))
		var ink := BottleShape.OUTLINE
		# Ärmel hinter der Hand.
		draw_rect(SLEEVE.grow(STROKE), ink)
		draw_rect(SLEEVE, Color("#D9E6EC"))
		for s in SHAPES:
			_shape(s, STROKE, ink)
		for s in SHAPES:
			_shape(s, 0.0, ThrowHint.SKIN)
		# Innenlinien: Fingernagel, Falten der eingerollten Finger, Daumenansatz.
		draw_arc(Vector2(0, 12), 6.0, PI * 1.05, PI * 1.95, 8, Color(ink, 0.55), 2.0)
		draw_line(Vector2(0, 46), Vector2(7, 46), Color(ink, 0.7), 2.5)
		for x in [11.0, 31.0, 48.0]:
			draw_line(Vector2(x, 76), Vector2(x + 2, 88), ink, 2.5)
		draw_arc(Vector2(-8, 100), 10.0, -PI * 0.1, PI * 0.5, 8, ink, 2.5)
		draw_set_transform(Vector2.ZERO)

	func _shape(s: Array, grow: float, color: Color) -> void:
		match s[0]:
			"c":
				draw_circle(s[1], s[2] + grow, color)
			"l":
				draw_line(s[1], s[2], color, 2.0 * (s[3] + grow))
				draw_circle(s[1], s[3] + grow, color)
				draw_circle(s[2], s[3] + grow, color)
			"r":
				draw_rect(s[1].grow(grow), color)
