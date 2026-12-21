class_name ThrowHint
extends Node2D
## Erklär-Animation für neue Spieler: Eine halbtransparente Hand greift eine Geisterflasche,
## zieht sie nach oben, wirft sie mit einem Flip, die Flasche landet, alles blendet aus.
## Zug- und Wurfbahn erscheinen als gestrichelte Linien. Reine Zeichnung, keine Physik.
## Die Geisterflasche liegt hinter der echten (z_index), die Hand davor (eigener Knoten).
## Wann sie läuft, entscheidet game.gd (nur ohne Scores, nach Nichtstun, nicht beim Greifen).

## Ablauf in Sekunden.
const T_FADE_IN := 0.4
const T_GRAB := 0.8
const T_PULL := 1.7
const T_FLY := 2.9
const T_HOLD := 3.5
const T_END := 4.1
## Schnelles Ausblenden, wenn der Spieler mittendrin selbst greift.
const CANCEL_FADE := 0.2
const ALPHA := 0.45

## Griffpunkt relativ zur Flaschenmitte (Bauch), Zug nach oben, Landung rechts davon.
const GRIP := Vector2(0, 20)
const PULL := Vector2(30, -230)
const LAND := Vector2(250, 0)
const ARC_HEIGHT := 230.0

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


static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


## Punkt der Zugbahn (0..1): leicht gebogen nach oben.
func pull_point(u: float) -> Vector2:
	var p := start + PULL * u
	p.x += sin(u * PI) * -18.0
	return p


## Punkt der Wurfbahn (0..1): Parabel von oben bis zur Landung.
func fly_point(u: float) -> Vector2:
	var a := start + PULL
	var b := start + LAND
	var p := a.lerp(b, u)
	p.y -= sin(u * PI) * ARC_HEIGHT * (1.0 - u * 0.35)
	return p


## Lage der Geisterflasche zur Zeit t: Mitte und Drehung.
func bottle_pose() -> Array:
	if t < T_GRAB:
		return [start, 0.0]
	if t < T_PULL:
		var u := _ease((t - T_GRAB) / (T_PULL - T_GRAB))
		return [pull_point(u), -0.25 * u]
	if t < T_FLY:
		var u := (t - T_PULL) / (T_FLY - T_PULL)
		# Ein voller Flip im Flug, am Ende wieder aufrecht.
		return [fly_point(u), -0.25 + (TAU + 0.25) * _ease(u)]
	return [start + LAND, TAU]


## Wo die Hand ist: erst über dem Griff, dann mit der Flasche, nach dem Wurf bleibt sie stehen.
func hand_pose() -> Array:
	var closed := t >= T_GRAB - 0.15 and t < T_PULL
	if t < T_GRAB:
		return [start + GRIP + Vector2(0, -30) * (1.0 - clampf(t / T_GRAB, 0.0, 1.0)), closed]
	if t < T_PULL:
		var pose := bottle_pose()
		return [pose[0] + GRIP.rotated(pose[1]), closed]
	return [pull_point(1.0) + GRIP.rotated(-0.25), false]


func _draw() -> void:
	var a := alpha()
	if a <= 0.0:
		return
	var line := Color(BottleShape.OUTLINE, a)
	# Zugbahn wächst mit, danach bleibt sie stehen.
	var pull_u := clampf((t - T_GRAB) / (T_PULL - T_GRAB), 0.0, 1.0)
	if pull_u > 0.0:
		_dashed(_path(func(u): return pull_point(u) + GRIP, _ease(pull_u)), line)
	var fly_u := clampf((t - T_PULL) / (T_FLY - T_PULL), 0.0, 1.0)
	if fly_u > 0.0:
		_dashed(_path(fly_point, fly_u), line)
		# Kleiner Pfeil am Ende der fertigen Bahn.
		if fly_u >= 1.0:
			var tip := start + LAND + Vector2(0, -100)
			draw_line(tip, tip + Vector2(-10, -14), line, 3.0)
			draw_line(tip, tip + Vector2(10, -14), line, 3.0)
	var pose := bottle_pose()
	draw_set_transform(pose[0], pose[1])
	draw_colored_polygon(BottleShape.SILHOUETTE, Color(1, 1, 1, a))
	var water := PackedVector2Array([Vector2(-24, 30), Vector2(24, 30), Vector2(24, 81), Vector2(-24, 81)])
	draw_colored_polygon(water, Color(BottleShape.WATER, a))
	draw_polyline(_outline, line, 3.0, true)
	draw_colored_polygon(Paint.rect_points(BottleShape.CAP_RECT), Color(BottleShape.CAP, a))
	draw_set_transform(Vector2.ZERO)


func _path(f: Callable, upto: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := maxi(2, int(40 * upto))
	for i in n + 1:
		pts.append(f.call(upto * i / n))
	return pts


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
			var p0 := a.lerp(b, pos / seg)
			var p1 := a.lerp(b, (pos + step) / seg)
			if on:
				draw_line(p0, p1, color, 3.0, true)
			pos += step
			left -= step
			if left <= 0.0:
				on = not on
				left = dash if on else gap


## Die Hand liegt als eigener Knoten vor der echten Flasche, die Geisterflasche dahinter.
class Hand extends Node2D:
	var hint: ThrowHint

	func _draw() -> void:
		# Deckend zeichnen und als Ganzes durchsichtig machen, damit sich Striche nicht stapeln.
		var a := hint.alpha()
		get_parent().self_modulate.a = a
		if a <= 0.0:
			return
		a = 1.0
		var pose: Array = hint.hand_pose()
		var p: Vector2 = pose[0]
		var closed: bool = pose[1]
		var fill := Color(BottleShape.PAPER, a)
		var line := Color(BottleShape.OUTLINE, a)
		# Doodle-Hand von rechts: Handfläche, vier Finger nach links, Daumen oben.
		var palm := Rect2(p + Vector2(18, -26), Vector2(46, 52))
		var reach := 14.0 if closed else 34.0
		for i in 4:
			var y := p.y - 19.0 + i * 13.0
			var from := Vector2(palm.position.x + 6, y)
			var to := Vector2(palm.position.x - reach + absf(i - 1.5) * 3.0, y)
			_finger(from, to, fill, line)
		var thumb_to := p + (Vector2(4, -36) if closed else Vector2(-6, -48))
		_finger(Vector2(palm.position.x + 12, palm.position.y + 4), thumb_to, fill, line)
		draw_rect(palm, fill)
		draw_rect(palm, line, false, 3.0)
		# Ärmel als Andeutung.
		draw_line(Vector2(palm.end.x, palm.position.y + 6), Vector2(palm.end.x + 40, palm.position.y + 14), line, 3.0)
		draw_line(Vector2(palm.end.x, palm.end.y - 6), Vector2(palm.end.x + 40, palm.end.y + 2), line, 3.0)


	func _finger(from: Vector2, to: Vector2, fill: Color, line: Color) -> void:
		draw_line(from, to, line, 14.0)
		draw_circle(to, 7.0, line)
		draw_line(from, to, fill, 9.0)
		draw_circle(to, 4.5, fill)
