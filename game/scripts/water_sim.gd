class_name WaterSim
extends RefCounted
## Wasser als kleine Massenpartikel in Weltkoordinaten (Position-Based-Dynamics-Stil).
##
## Kerngedanke dieser Variante: Die Partikel kennen keine "lokale Schwerkraft".
## Sie fallen wie alles andere in der Welt, und nur die Flaschenwände halten sie fest.
## Jede Wandkorrektur ist ein Impuls auf das Wasser; den Gegenimpuls bekommt die Flasche
## am Kontaktpunkt (zweiseitige Kopplung). Dadurch entstehen ohne Sonderregeln:
## - Schwerelosigkeit des Wassers im freien Fall,
## - Wandern nach außen bei Rotation und damit gebremste Drehung (Drehimpulserhaltung),
## - das Nachschwappen beim Greifen und die "Stoßdämpfung" beim Landen.

var radius := 4.5
var spacing := 9.0
var pair_iterations := 2
var wall_friction := 0.12
var viscosity := 0.0

var count := 0
var fill := 0.30
var total_mass := 0.0
var particle_mass := 0.0
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var inset := PackedVector2Array()

var _old := PackedVector2Array()
var _wall_dx := PackedVector2Array()
var _wall_n := PackedVector2Array()


## fill = Anteil der Innenfläche, mass_at_30 = Wassermasse bei 30 % Füllung.
func setup(fill_ratio: float, mass_at_30: float) -> void:
	fill = fill_ratio
	var polys := Geometry2D.offset_polygon(BottleShape.INTERIOR, -radius)
	inset = polys[0]
	var area := BottleShape.polygon_area(BottleShape.INTERIOR)
	count = maxi(1, roundi(fill * area / (0.866 * spacing * spacing)))
	total_mass = mass_at_30 * fill / 0.30
	particle_mass = total_mass / count
	pos.resize(count)
	vel.resize(count)
	_old.resize(count)
	_wall_dx.resize(count)
	_wall_n.resize(count)


## Füllt die Partikel als Wabengitter vom Flaschenboden aufwärts ein.
func place(xf: Transform2D, body_v: Vector2, body_w: float, com: Vector2) -> void:
	var placed := 0
	var row := 0
	var y := inset_bottom()
	while placed < count and y > -90.0:
		var x0 := -30.0 + (spacing * 0.5 if row % 2 == 1 else 0.0)
		var x := x0
		while x < 30.0 and placed < count:
			var lp := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(lp, inset):
				var wp := xf * lp
				pos[placed] = wp
				vel[placed] = point_velocity(body_v, body_w, wp - com)
				placed += 1
			x += spacing
		y -= spacing * 0.866
		row += 1
	# Falls die Geometrie zu knapp ist, die Reste in die Mitte legen.
	while placed < count:
		pos[placed] = xf * Vector2(0, 40)
		vel[placed] = body_v
		placed += 1


func inset_bottom() -> float:
	var m := -INF
	for p in inset:
		m = maxf(m, p.y)
	return m - 0.01


## Geschwindigkeit eines Punktes auf dem starren Körper. Godot: y nach unten, w positiv = im Uhrzeigersinn.
static func point_velocity(v: Vector2, w: float, r: Vector2) -> Vector2:
	return v + Vector2(-w * r.y, w * r.x)


static func cross(a: Vector2, b: Vector2) -> float:
	return a.x * b.y - a.y * b.x


## Ein Teilschritt. xf = Flaschenlage am Ende des Teilschritts, body = {v, w, inv_m, inv_i, com}.
## Bei coupled = true werden die Wandstöße einzeln mit reduzierter Masse auf die Flasche
## übertragen und body.v / body.w direkt angepasst. Sonst wirkt die Flasche unendlich schwer.
##
## Wichtig für die Stabilität: Positionskorrekturen an der Wand sind reine Lagekorrekturen.
## Impuls wird nur aus der Relativgeschwindigkeit zur Wand übertragen (wie bei einem Stoß),
## sonst würde jede Lagekorrektur als Riesenimpuls auf die leichte Flasche durchschlagen.
func step(h: float, gravity: Vector2, xf: Transform2D, body: Dictionary, coupled: bool) -> void:
	var inv := xf.affine_inverse()
	for i in count:
		vel[i] += gravity * h
		_old[i] = pos[i]
		pos[i] += vel[i] * h
		_wall_dx[i] = Vector2.ZERO
		_wall_n[i] = Vector2.ZERO

	for _it in pair_iterations:
		_solve_pairs()
		_solve_walls(xf, inv)

	var inv_mp := 1.0 / particle_mass
	var inv_m: float = body.inv_m if coupled else 0.0
	var inv_i: float = body.inv_i if coupled else 0.0
	var com: Vector2 = body.com
	for i in count:
		# Geschwindigkeit aus der Bewegung, aber ohne den "Teleport" durch die Wandprojektion.
		vel[i] = (pos[i] - _old[i] - _wall_dx[i]) / h
		var n := _wall_n[i]
		if n == Vector2.ZERO:
			continue
		var r := pos[i] - com
		var rel := vel[i] - point_velocity(body.v, body.w, r)
		var rn := rel.dot(n)
		if rn >= 0.0:
			continue
		var rxn := cross(r, n)
		var k_n := inv_mp + inv_m + inv_i * rxn * rxn
		var lambda_n := -rn / k_n
		var t := n.orthogonal()
		var rt := rel.dot(t)
		var rxt := cross(r, t)
		var k_t := inv_mp + inv_m + inv_i * rxt * rxt
		var lambda_t := clampf(-rt / k_t * wall_friction, -lambda_n, lambda_n)
		var j := n * lambda_n + t * lambda_t
		vel[i] += j * inv_mp
		if coupled:
			body.v -= j * inv_m
			body.w -= cross(r, j) * inv_i

	_apply_viscosity()


func _solve_pairs() -> void:
	var d2 := spacing * spacing
	for i in count:
		for k in range(i + 1, count):
			var delta := pos[k] - pos[i]
			var dist2 := delta.length_squared()
			if dist2 < d2 and dist2 > 0.000001:
				var dist := sqrt(dist2)
				var corr := delta * ((spacing - dist) * 0.5 / dist)
				pos[i] -= corr
				pos[k] += corr


func _solve_walls(xf: Transform2D, inv: Transform2D) -> void:
	var n_pts := inset.size()
	for i in count:
		var lp := inv * pos[i]
		if Geometry2D.is_point_in_polygon(lp, inset):
			continue
		var best := lp
		var best_d := INF
		for e in n_pts:
			var c := Geometry2D.get_closest_point_to_segment(lp, inset[e], inset[(e + 1) % n_pts])
			var d := c.distance_squared_to(lp)
			if d < best_d:
				best_d = d
				best = c
		var target := xf * best
		var dx := target - pos[i]
		pos[i] = target
		_wall_dx[i] += dx
		if dx.length_squared() > 0.0:
			_wall_n[i] = dx.normalized()


func _apply_viscosity() -> void:
	if viscosity <= 0.0:
		return
	var reach2 := (spacing * 1.5) * (spacing * 1.5)
	var dv := PackedVector2Array()
	dv.resize(count)
	for i in count:
		for k in range(i + 1, count):
			if pos[i].distance_squared_to(pos[k]) < reach2:
				var diff := (vel[k] - vel[i]) * (viscosity * 0.5)
				dv[i] += diff
				dv[k] -= diff
	for i in count:
		vel[i] += dv[i]


## Schwerpunkt und Trägheitsmoment des Wassers (nur für Debug und Tests).
func center_of_mass() -> Vector2:
	var c := Vector2.ZERO
	for p in pos:
		c += p
	return c / maxf(1.0, float(count))


func inertia_about(point: Vector2) -> float:
	var i_sum := 0.0
	for p in pos:
		i_sum += particle_mass * p.distance_squared_to(point)
	return i_sum


func momentum() -> Vector2:
	var m := Vector2.ZERO
	for v in vel:
		m += v * particle_mass
	return m


func angular_momentum_about(point: Vector2) -> float:
	var l := 0.0
	for i in count:
		l += cross(pos[i] - point, vel[i] * particle_mass)
	return l
