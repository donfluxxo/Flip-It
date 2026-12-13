class_name Paint
extends RefCounted
## Hilfen für den Paint-/Doodle-Look: leicht krumme, aber stabile Linien.


## Unterteilt einen Linienzug und verschiebt die Zwischenpunkte deterministisch.
## Gleicher seed = gleiche Linie in jedem Frame, damit nichts flimmert.
static func wobble(points: PackedVector2Array, closed: bool, amplitude: float, seed_value: int, step: float = 14.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	var segments := n if closed else n - 1
	var k := 0
	for i in segments:
		var a := points[i]
		var b := points[(i + 1) % n]
		var length := a.distance_to(b)
		var parts := maxi(1, int(length / step))
		var normal := (b - a).normalized().orthogonal()
		for j in parts:
			var t := float(j) / parts
			var offset := 0.0
			if j > 0:
				offset = amplitude * sin(float(seed_value) * 12.9898 + float(k) * 78.233)
			out.append(a.lerp(b, t) + normal * offset)
			k += 1
	if not closed:
		out.append(points[n - 1])
	else:
		out.append(out[0])
	return out


static func rect_points(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
