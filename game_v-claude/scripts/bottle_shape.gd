class_name BottleShape
extends RefCounted
## Gemeinsame Geometrie der Flasche in lokalen Pixeln (y zeigt nach unten).
## Ursprung = Mitte der Flaschenlänge. Boden bei y = +85, Deckeloberseite bei y = -86.

const PAPER := Color("#FCF9EF")
const OUTLINE := Color("#524B43")
const WATER := Color("#8ECAE0")
const CAP := Color("#E1A171")
const WOOD := Color("#DFBC94")

## Reihenfolge der Kollisionsformen; die Indizes kommen in den Kontaktdaten zurück.
const SHAPE_BODY := 0
const SHAPE_NECK := 1
const SHAPE_CAP := 2

## Konvexer Flaschenkörper inklusive Schulter und Boden.
static var BODY := PackedVector2Array([
	Vector2(-28, -25), Vector2(-12, -55), Vector2(12, -55), Vector2(28, -25),
	Vector2(28, 80), Vector2(23, 85), Vector2(-23, 85), Vector2(-28, 80),
])
const NECK := Rect2(-12, -70, 24, 15)
const CAP_RECT := Rect2(-14, -86, 28, 16)

## Außenkontur für Zeichnung und Treffertest (ohne Deckel).
static var SILHOUETTE := PackedVector2Array([
	Vector2(-23, 85), Vector2(-28, 80), Vector2(-28, -25), Vector2(-12, -55),
	Vector2(-12, -70), Vector2(12, -70), Vector2(12, -55), Vector2(28, -25),
	Vector2(28, 80), Vector2(23, 85),
])

## Innenraum für das Wasser (nicht konvex: Bauch, Schulter, Hals).
static var INTERIOR := PackedVector2Array([
	Vector2(-24, 81), Vector2(-24, -24), Vector2(-9, -52), Vector2(-9, -69),
	Vector2(9, -69), Vector2(9, -52), Vector2(24, -24), Vector2(24, 81),
])

## Schwerpunkt der trockenen Flasche. Annahme: dicker Boden zieht ihn leicht nach unten.
const DRY_COM := Vector2(0, 8)


static func polygon_area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		a += p.x * q.y - q.x * p.y
	return absf(a) * 0.5


static func hit(local_point: Vector2, tolerance: float) -> bool:
	if Geometry2D.is_point_in_polygon(local_point, SILHOUETTE):
		return true
	if CAP_RECT.grow(tolerance).has_point(local_point):
		return true
	for i in SILHOUETTE.size():
		var a := SILHOUETTE[i]
		var b := SILHOUETTE[(i + 1) % SILHOUETTE.size()]
		if Geometry2D.get_closest_point_to_segment(local_point, a, b).distance_to(local_point) <= tolerance:
			return true
	return false
