class_name ThrowHint
extends Node2D
## Erklär-Animation für neue Spieler: Ein halbtransparenter Zeigefinger tippt auf den Deckel einer
## Geisterflasche, zieht sie langsam hoch, schnippt sie nach oben rechts, die Flasche macht einen
## Flip und landet ein Stück weiter. Die Bahn erscheint gestrichelt, danach blendet alles aus.
## Reine Zeichnung, keine Physik. Vorlage: Bildschirmaufnahme eines echten Wurfs von donfluxxo.
## Die Geisterflasche liegt hinter der echten (z_index), die Hand davor (eigene CanvasGroup).
## Wann sie läuft, entscheidet game.gd (nur ohne Scores, nach Nichtstun, nicht beim Greifen).

## Ablauf in Sekunden.
const T_FADE_IN := 0.4
const T_TOUCH := 0.9
const T_RELEASE := 2.2
const T_LAND := 3.2
const T_HOLD := 3.8
const T_END := 4.4
## Schnelles Ausblenden, wenn der Spieler mittendrin selbst greift.
const CANCEL_FADE := 0.2
const ALPHA := 0.55

## Bahn der Flaschenmitte relativ zum Start (y nach unten). Ziehen: erst gerade hoch, dann
## schneller nach oben rechts (quadratische Bézierkurve mit beschleunigtem Parameter).
## Flug: Bézier mit linearem Parameter = echte Wurfparabel.
const PULL_CTRL := Vector2(0, -110)
const RELEASE := Vector2(40, -150)
const FLY_CTRL := Vector2(150, -330)
const LAND := Vector2(210, 0)
## Drehung beim Loslassen (leicht nach rechts gekippt), danach ein voller Flip im Uhrzeigersinn.
const RELEASE_ANGLE := 0.45
## Fingerspitze sitzt auf dem Deckel.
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


## Ziehen: erst ein Stück ruhig hoch, dann zum Schluss schnell (wie ein Schnipsen).
func _pull_u() -> float:
	var x := clampf((t - T_TOUCH) / (T_RELEASE - T_TOUCH), 0.0, 1.0)
	if x < 0.7:
		return 0.3 * _smooth(x / 0.7)
	var y := (x - 0.7) / 0.3
	return 0.3 + 0.7 * y * y


func _fly_u() -> float:
	return clampf((t - T_RELEASE) / (T_LAND - T_RELEASE), 0.0, 1.0)


func pull_point(u: float) -> Vector2:
	return start + _bezier(Vector2.ZERO, PULL_CTRL, RELEASE, u)


func fly_point(u: float) -> Vector2:
	return start + _bezier(RELEASE, FLY_CTRL, LAND, u)


## Lage der Geisterflasche zur Zeit t: Mitte und Drehung.
func bottle_pose() -> Array:
	if t < T_RELEASE:
		var u := _pull_u()
		return [pull_point(u), RELEASE_ANGLE * u]
	var f := _fly_u()
	# Drehung läuft gleichmäßig weiter und kommt zur Landung sanft aufrecht an.
	var spin := lerpf(f, _smooth(f), f)
	return [fly_point(f), lerpf(RELEASE_ANGLE, TAU, spin)]


## Fingerspitze: kommt von unten rechts, sitzt auf dem Deckel, schwingt nach dem Loslassen kurz nach.
func hand_tip() -> Vector2:
	if t < T_TOUCH:
		var k := _smooth(t / T_TOUCH)
		return start + TIP + Vector2(90, 120) * (1.0 - k)
	if t < T_RELEASE:
		var pose := bottle_pose()
		return pose[0] + TIP.rotated(pose[1])
	var rel := start + RELEASE + TIP.rotated(RELEASE_ANGLE)
	var k := _smooth((t - T_RELEASE) / 0.6)
	return rel + Vector2(10, -25) * k + Vector2(60, 90) * k * k


## Die Hand zieht sich nach dem Loslassen zurück und blendet schneller aus als die Flasche.
func hand_alpha() -> float:
	return alpha() * (1.0 - _smooth((t - T_RELEASE - 0.1) / 0.5))


func _draw() -> void:
	var a := alpha()
	if a <= 0.0:
		return
	var line := Color(BottleShape.OUTLINE, a)
	# Gestrichelte Bahn der Flaschenmitte, wächst mit.
	if t > T_TOUCH:
		var pts := PackedVector2Array()
		var pu := _pull_u()
		for i in 25:
			pts.append(pull_point(pu * i / 24.0))
		var fu := _fly_u()
		if fu > 0.0:
			for i in range(1, 31):
				pts.append(fly_point(fu * i / 30.0))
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
