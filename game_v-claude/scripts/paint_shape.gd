class_name PaintShape
extends Node2D
## Zeichnet ein Polygon im Paint-Stil (Füllung + krumme Kontur) für Böden, Tische, Wippen.

var points := PackedVector2Array()
var fill := BottleShape.WOOD
var line_width := 3.0
var _wobbled := PackedVector2Array()


func setup(poly: PackedVector2Array, fill_color: Color, seed_value: int) -> PaintShape:
	points = poly
	fill = fill_color
	_wobbled = Paint.wobble(poly, true, 1.2, seed_value, 18.0)
	return self


func _draw() -> void:
	draw_colored_polygon(points, fill)
	draw_polyline(_wobbled, BottleShape.OUTLINE, line_width, true)
