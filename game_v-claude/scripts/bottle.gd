class_name Bottle
extends RigidBody2D
## Die Flasche: Godot-RigidBody für Kollisionen + weicher Griff + gekoppeltes Wasser.
##
## Alles, was Flasche, Griff und Wasser miteinander austauschen, passiert in
## _integrate_forces in kleinen Teilschritten, damit nichts zwischen zwei
## Physikticks auseinanderläuft.

@export_group("Masse")
@export var dry_mass := 0.35
## Wassermasse bei 30 % Füllung; andere Füllstände skalieren linear.
@export var water_mass_at_30 := 0.65

@export_group("Griff")
## Eigenfrequenz des weichen Griffs in Hz (höher = straffer).
@export var grab_frequency := 2.6
## Dämpfungsgrad (1 = kritisch gedämpft, kleiner = mehr Nachschwingen).
@export var grab_damping_ratio := 0.7
## Obergrenze der Griffkraft, damit harte Rucke nicht explodieren.
@export var max_grab_force := 5000.0
## Zusätzliche Drehdämpfung nur während des Haltens (Hand dämpft das Pendeln).
@export var held_angular_damp := 1.5

## Drehdämpfung, solange die Flasche etwas berührt und nicht gehalten wird. Wirkt wie eine
## griffige Sohle: Nach dem Aufsetzen kippt sie etwas gutmütiger. Keine Aufrichthilfe,
## die Richtung der Drehung bleibt erhalten. 0 = aus. (Spieltest-Wunsch "etwas leichter")
@export var contact_angular_damp := 6.0

## Landehilfe (nur Leicht/Normal): Steht die Flasche mit dem Boden auf und ist weniger als
## assist_angle_deg gekippt, zieht eine weiche Feder sie aufrecht. 0 = aus (Schwer, Rogue).
## Spieltest 2026-12-13: "auch wenn man nicht so gut ist, sollte man manchmal gewinnen".
@export var assist_angle_deg := 0.0
@export var assist_strength := 0.0

@export_group("Simulation")
@export var substeps := 2

var coupled := true
## Griff rastet auf das Punkteraster ein (aus = frei an jedem Pixel, Rogue-Modus).
var grab_on_grid := true
var water := WaterSim.new()
var held := false
var anchor_local := Vector2.ZERO
var grab_target := Vector2.ZERO
var grab_target_velocity := Vector2.ZERO
## Kontakte des letzten Physikticks: Array von Dictionaries {shape, collider, point, collider_velocity}.
var contacts: Array = []
var debug_draw := false

## Ticks, in denen der Reset-Zustand erzwungen wird. Mehr als einer, weil Godots Kontaktlöser
## sonst gespeicherte Kontaktimpulse der alten Lage auf die neue anwendet.
var _pending_reset := 0
var _reset_xf := Transform2D.IDENTITY
var _reset_v := Vector2.ZERO
var _reset_w := 0.0
var _outline_wobble: PackedVector2Array
var _cap_wobble: PackedVector2Array
## Wasserfläche (Shader über die Partikel) und Konturebene darüber.
var _water_fill: Polygon2D
var _water_material: ShaderMaterial
var _overlay: Node2D
const WATER_SHADER := preload("res://shaders/water_surface.gdshader")
const MAX_WATER_SAMPLES := 64


func _init() -> void:
	_add_shape(_convex(BottleShape.BODY))
	_add_shape(_convex(Paint.rect_points(BottleShape.NECK)))
	_add_shape(_convex(Paint.rect_points(BottleShape.CAP_RECT)))
	contact_monitor = true
	max_contacts_reported = 12
	can_sleep = false
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	center_of_mass_mode = RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = BottleShape.DRY_COM
	var mat := PhysicsMaterial.new()
	mat.friction = 0.8
	mat.bounce = 0.05
	physics_material_override = mat
	_outline_wobble = Paint.wobble(BottleShape.SILHOUETTE, true, 0.9, 7)
	_cap_wobble = Paint.wobble(Paint.rect_points(BottleShape.CAP_RECT), true, 0.7, 3, 8.0)
	_water_material = ShaderMaterial.new()
	_water_material.shader = WATER_SHADER
	_water_material.set_shader_parameter("water", BottleShape.WATER)
	_water_material.set_shader_parameter("surface", BottleShape.WATER.lightened(0.35))
	_water_fill = Polygon2D.new()
	_water_fill.polygon = BottleShape.INTERIOR
	_water_fill.material = _water_material
	add_child(_water_fill)
	_overlay = Node2D.new()
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	setup_water(0.30)


func _convex(points: PackedVector2Array) -> ConvexPolygonShape2D:
	var s := ConvexPolygonShape2D.new()
	s.points = points
	return s


func _add_shape(shape: Shape2D) -> void:
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)


func setup_water(fill: float) -> void:
	water.setup(fill, water_mass_at_30)
	_update_mass()
	var xf := global_transform if is_inside_tree() else transform
	water.place(xf, Vector2.ZERO, 0.0, xf * BottleShape.DRY_COM)


## Übernimmt die Physik-Werte eines Modus (siehe LandingJudge.DIFFICULTY_SETTINGS).
func apply_mode(cfg: Dictionary) -> void:
	grab_on_grid = cfg.grid
	water.spacing = cfg.spacing
	water.radius = cfg.spacing * 0.5
	water.wall_friction = cfg.wall_friction
	contact_angular_damp = cfg.contact_damp
	assist_angle_deg = cfg.get("assist_angle", 0.0)
	assist_strength = cfg.get("assist", 0.0)
	setup_water(water.fill)


func total_mass() -> float:
	return dry_mass + water.total_mass


func set_coupled(on: bool) -> void:
	coupled = on
	_update_mass()


func _update_mass() -> void:
	# Gekoppelt trägt Godots Body nur die trockene Masse; das Wasser wirkt über Wandimpulse.
	# Entkoppelt ist das Wasser nur Optik und seine Masse steckt starr im Body.
	mass = dry_mass if coupled else total_mass()


## Setzt die Flasche beim nächsten Physiktick an xf zurück (Wasser unten).
## v und w beschreiben das Gesamtsystem Flasche + Wasser: Es fliegt mit v und dreht sich
## mit w um den gemeinsamen Schwerpunkt (für Tests und spätere Replays).
func reset_to(xf: Transform2D, v := Vector2.ZERO, w := 0.0) -> void:
	held = false
	_pending_reset = 3
	_reset_xf = xf
	_reset_v = v
	_reset_w = w
	global_transform = xf
	linear_velocity = _place_water_rigid(xf, v, w)
	angular_velocity = w
	contacts.clear()


## Legt das Wasser unten in die Flasche, gibt allem eine gemeinsame Starrkörperbewegung
## und liefert die passende Geschwindigkeit für Godots Body zurück.
func _place_water_rigid(xf: Transform2D, v: Vector2, w: float) -> Vector2:
	var com_body := xf * BottleShape.DRY_COM
	water.place(xf, Vector2.ZERO, 0.0, com_body)
	var c := com_body
	if coupled:
		c = (com_body * dry_mass + water.center_of_mass() * water.total_mass) / total_mass()
	for i in water.count:
		water.vel[i] = WaterSim.point_velocity(v, w, water.pos[i] - c)
	return WaterSim.point_velocity(v, w, com_body - c)


func hit_test(world_point: Vector2, tolerance: float = 14.0) -> bool:
	return BottleShape.hit(global_transform.affine_inverse() * world_point, tolerance)


func grab(world_point: Vector2) -> void:
	held = true
	var local := global_transform.affine_inverse() * world_point
	anchor_local = BottleShape.nearest_grab_point(local) if grab_on_grid else local
	grab_target = world_point
	grab_target_velocity = Vector2.ZERO
	sleeping = false


func release() -> void:
	held = false


func anchor_world() -> Vector2:
	return global_transform * anchor_local


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _pending_reset > 0:
		_pending_reset -= 1
		state.transform = _reset_xf
		state.linear_velocity = _place_water_rigid(_reset_xf, _reset_v, _reset_w)
		state.angular_velocity = _reset_w
		# Godot bewegt den Body nach diesem Callback noch um einen Tick weiter.
		# Das Wasser muss mitgehen, sonst steht es im nächsten Tick versetzt in der Flasche.
		for i in water.count:
			water.vel[i] += state.total_gravity * state.step
			water.pos[i] += water.vel[i] * state.step
		contacts.clear()
		return

	var dt := state.step
	var h := dt / substeps
	var inv_m := state.inverse_mass
	var inv_i := state.inverse_inertia
	var v := state.linear_velocity
	var w := state.angular_velocity
	var rot := state.transform.get_rotation()
	var com_local := BottleShape.DRY_COM
	var com := state.transform * com_local
	var g := state.total_gravity

	# Griffsteifigkeit bezieht sich auf die Gesamtmasse, damit sich 15 % und 55 % gleich straff anfühlen.
	var m_ref := total_mass()
	var omega := TAU * grab_frequency
	var k := m_ref * omega * omega
	var c := 2.0 * m_ref * grab_damping_ratio * omega
	var gamma := 1.0 / (h * (c + h * k))
	var beta := h * k * gamma

	for _s in substeps:
		rot += w * h
		com += v * h
		var xf := Transform2D(rot, Vector2.ZERO)
		xf.origin = com - xf.basis_xform(com_local)

		if held:
			# Weicher Positions-Constraint (wie ein Maus-Joint in Box2D) statt expliziter Feder:
			# Steifigkeit/Dämpfung bleiben auch bei langem Hebel am Hals stabil.
			var r := xf.basis_xform(anchor_local - com_local)
			var anchor := com + r
			var cdot := WaterSim.point_velocity(v, w, r) - grab_target_velocity
			var err := anchor - grab_target
			var k11 := inv_m + inv_i * r.y * r.y + gamma
			var k12 := -inv_i * r.x * r.y
			var k22 := inv_m + inv_i * r.x * r.x + gamma
			var det := k11 * k22 - k12 * k12
			var rhs := -(cdot + err * beta)
			var impulse := Vector2((k22 * rhs.x - k12 * rhs.y) / det, (k11 * rhs.y - k12 * rhs.x) / det)
			impulse = impulse.limit_length(max_grab_force * h)
			v += impulse * inv_m
			w += WaterSim.cross(r, impulse) * inv_i
			w /= 1.0 + held_angular_damp * h

		var body := {"v": v, "w": w, "inv_m": inv_m, "inv_i": inv_i, "com": com}
		water.step(h, g, xf, body, coupled)
		v = body.v
		w = body.w

	if not held and contact_angular_damp > 0.0 and state.get_contact_count() > 0:
		w /= 1.0 + contact_angular_damp * dt

	if not held and assist_strength > 0.0:
		w = _landing_assist(state, w, dt)

	if not (v.is_finite() and is_finite(w)):
		# Notbremse: sollte nie passieren. Lieber zurücksetzen als mit NaN weiterrechnen.
		push_warning("Bottle: ungültige Geschwindigkeit, setze zurück")
		v = Vector2.ZERO
		w = 0.0
		water.place(state.transform, v, w, state.transform * com_local)
	state.linear_velocity = v
	state.angular_velocity = w

	contacts.clear()
	for i in state.get_contact_count():
		contacts.append({
			"shape": state.get_contact_local_shape(i),
			"collider": state.get_contact_collider_object(i),
			"point": state.get_contact_collider_position(i),
			"collider_velocity": state.get_contact_collider_velocity_at_position(i),
		})


## Weiche Aufrichtfeder, solange der Flaschenboden auf etwas steht. Bezug ist die Drehung der
## Unterlage (Wippe), sonst die Welt. Gekritisch gedämpft, damit nichts nachschwingt.
func _landing_assist(state: PhysicsDirectBodyState2D, w: float, dt: float) -> float:
	var support_rot := 0.0
	var on_bottom := false
	for i in state.get_contact_count():
		if state.get_contact_local_shape(i) != BottleShape.SHAPE_BODY:
			continue
		on_bottom = true
		var other := state.get_contact_collider_object(i)
		if other is Node2D:
			support_rot = (other as Node2D).global_rotation
	if not on_bottom:
		return w
	var tilt := angle_difference(support_rot, state.transform.get_rotation())
	if absf(tilt) > deg_to_rad(assist_angle_deg):
		return w
	var k := assist_strength
	var c := 2.0 * sqrt(k)
	return w + (-k * tilt - c * w) * dt


func _process(_delta: float) -> void:
	_update_water_shader()
	queue_redraw()
	_overlay.queue_redraw()


func _update_water_shader() -> void:
	var inv := global_transform.affine_inverse()
	var pts := PackedVector2Array()
	var n := mini(water.pos.size(), MAX_WATER_SAMPLES)
	pts.resize(MAX_WATER_SAMPLES)
	for i in n:
		pts[i] = inv * water.pos[i]
	_water_material.set_shader_parameter("samples", pts)
	_water_material.set_shader_parameter("count", n)
	_water_material.set_shader_parameter("kernel_radius", water.spacing * 1.6)
	_water_fill.visible = not debug_draw


func _draw() -> void:
	# Flaschenkörper leicht durchscheinend; das Wasser zeichnet der Shader-Kindknoten darüber.
	draw_colored_polygon(BottleShape.SILHOUETTE, Color(1, 1, 1, 0.55))
	if debug_draw:
		var inv := global_transform.affine_inverse()
		for p in water.pos:
			draw_circle(inv * p, water.radius * 1.55, BottleShape.WATER)


func _draw_overlay() -> void:
	var o := _overlay
	var inv := global_transform.affine_inverse()
	o.draw_polyline(_outline_wobble, BottleShape.OUTLINE, 3.0, true)
	o.draw_colored_polygon(Paint.rect_points(BottleShape.CAP_RECT), BottleShape.CAP)
	o.draw_polyline(_cap_wobble, BottleShape.OUTLINE, 3.0, true)
	# Etikett-Strich für die Lesbarkeit der Drehung.
	o.draw_line(Vector2(-28, 10), Vector2(28, 10), Color(BottleShape.OUTLINE, 0.35), 2.0)
	o.draw_line(Vector2(-28, 40), Vector2(28, 40), Color(BottleShape.OUTLINE, 0.35), 2.0)

	if debug_draw:
		o.draw_circle(BottleShape.DRY_COM, 4.0, BottleShape.OUTLINE)
		var wc := inv * water.center_of_mass()
		o.draw_circle(wc, 4.0, Color("#3d7fa0"))
		for p in water.pos:
			o.draw_arc(inv * p, water.radius, 0, TAU, 10, Color(0.2, 0.4, 0.6, 0.6), 1.0)
	if grab_on_grid and (held or debug_draw):
		# Rasterpunkte dezent zeigen, damit man sieht, wo man greifen kann.
		for p in BottleShape.grab_points():
			o.draw_circle(p, 1.6, Color(BottleShape.OUTLINE, 0.28))
	if held:
		o.draw_arc(anchor_local, 9.0, 0, TAU, 20, BottleShape.CAP, 3.0)
		if debug_draw:
			o.draw_line(anchor_local, inv * grab_target, Color(BottleShape.CAP, 0.8), 2.0)
