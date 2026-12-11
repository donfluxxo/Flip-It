class_name Levels
extends RefCounted
## Level als Daten. Jede Zeile führt möglichst nur eine neue Schwierigkeit ein.

const FLOOR_Y := 880.0
const START := Vector2(130, FLOOR_Y - 85.0)


static func all() -> Array:
	return [
		{"name": "Boden", "goal": "Lande stehend auf dem Boden.", "fill": 0.30, "props": []},
		{"name": "Tisch", "goal": "Wirf die Flasche auf den Tisch.", "fill": 0.30,
			"props": [{"type": "table", "x": 320.0, "width": 190.0, "height": 210.0}]},
		{"name": "Hocker", "goal": "Treffe den schmalen Hocker.", "fill": 0.30,
			"props": [{"type": "table", "x": 370.0, "width": 84.0, "height": 150.0}]},
		{"name": "Wippe", "goal": "Bleib auf der Wippe stehen.", "fill": 0.30,
			"props": [{"type": "seesaw", "x": 390.0, "width": 230.0, "height": 110.0}]},
		{"name": "Fast leer", "goal": "Tisch mit nur 15 % Wasser.", "fill": 0.15,
			"props": [{"type": "table", "x": 320.0, "width": 190.0, "height": 210.0}]},
	]


## Baut die Level-Physik unter parent. Ziel-Körper tragen meta "target" = true.
## view = sichtbarer Bereich. Unsichtbare Banden an den Seiten und oben halten die Flasche im Bild.
static func build(def: Dictionary, parent: Node2D, view := Rect2(0, 0, 540, 960)) -> void:
	_build_bounds(parent, view)
	var floor_is_target: bool = def.props.is_empty()
	var floor_body := _static_rect(Rect2(-600, FLOOR_Y, 1800, 1200), floor_is_target)
	floor_body.add_child(PaintShape.new().setup(Paint.rect_points(Rect2(-600, FLOOR_Y, 1800, 1200)), Color("#efe4cf"), 11))
	parent.add_child(floor_body)
	var seed_value := 20
	for prop in def.props:
		seed_value += 7
		match prop.type:
			"table":
				_build_table(parent, prop, seed_value)
			"seesaw":
				_build_seesaw(parent, prop, seed_value)


static func _build_bounds(parent: Node2D, view: Rect2) -> void:
	var t := 200.0
	var ceiling_y := view.position.y - 80.0  # etwas Luft nach oben, die Flasche ragt dann kurz aus dem Bild
	var rects := [
		Rect2(view.position.x - t, ceiling_y - 2000.0, t, 4000.0),
		Rect2(view.end.x, ceiling_y - 2000.0, t, 4000.0),
		Rect2(view.position.x - t, ceiling_y - t, view.size.x + 2.0 * t, t),
	]
	for r in rects:
		var wall := _static_rect(r, false)
		var mat := PhysicsMaterial.new()
		mat.friction = 0.2
		mat.bounce = 0.35
		wall.physics_material_override = mat
		wall.set_meta("bounds", true)
		parent.add_child(wall)


static func _static_rect(r: Rect2, is_target: bool) -> StaticBody2D:
	var body := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	cs.position = r.get_center()
	body.add_child(cs)
	body.set_meta("target", is_target)
	var mat := PhysicsMaterial.new()
	mat.friction = 0.9
	body.physics_material_override = mat
	return body


static func _build_table(parent: Node2D, p: Dictionary, seed_value: int) -> void:
	var top_y: float = FLOOR_Y - p.height
	var slab := Rect2(p.x, top_y, p.width, 16)
	var leg_w := 12.0
	var legs := [Rect2(p.x + 8, top_y + 16, leg_w, p.height - 16), Rect2(p.x + p.width - 8 - leg_w, top_y + 16, leg_w, p.height - 16)]
	for leg in legs:
		var lb := _static_rect(leg, false)
		lb.add_child(PaintShape.new().setup(Paint.rect_points(leg), BottleShape.WOOD.darkened(0.08), seed_value + 1))
		parent.add_child(lb)
	var top := _static_rect(slab, true)
	top.add_child(PaintShape.new().setup(Paint.rect_points(slab), BottleShape.WOOD, seed_value))
	parent.add_child(top)


static func _build_seesaw(parent: Node2D, p: Dictionary, seed_value: int) -> void:
	var pivot := Vector2(p.x, FLOOR_Y - p.height)
	# Bock als Dreieck, kein Ziel.
	var stand := StaticBody2D.new()
	stand.set_meta("target", false)
	var tri := PackedVector2Array([pivot + Vector2(0, 6), pivot + Vector2(38, p.height), pivot + Vector2(-38, p.height)])
	var cp := CollisionPolygon2D.new()
	cp.polygon = tri
	stand.add_child(cp)
	# Sichtbar als Bock aus zwei Beinen, damit das Gegengewicht dazwischen zu sehen ist.
	var legs := [
		PackedVector2Array([pivot + Vector2(-4, 4), pivot + Vector2(5, 4), pivot + Vector2(-26, p.height), pivot + Vector2(-40, p.height)]),
		PackedVector2Array([pivot + Vector2(-5, 4), pivot + Vector2(4, 4), pivot + Vector2(40, p.height), pivot + Vector2(26, p.height)]),
	]
	for leg in legs:
		stand.add_child(PaintShape.new().setup(leg, BottleShape.WOOD.darkened(0.08), seed_value + 1))
	parent.add_child(stand)

	# Brett mit Gegengewicht unter dem Drehpunkt: Es wackelt, richtet sich aber selbst wieder auf,
	# solange die Flasche nicht zu weit außen steht. (Annahme für den ersten Spieltest.)
	var board := RigidBody2D.new()
	board.set_meta("target", true)
	board.position = pivot
	board.mass = 4.0
	board.angular_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	board.angular_damp = 0.8
	board.can_sleep = false
	var mat := PhysicsMaterial.new()
	mat.friction = 0.9
	board.physics_material_override = mat
	var r := Rect2(-p.width * 0.5, -14, p.width, 14)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	cs.position = r.get_center()
	board.add_child(cs)
	board.add_child(PaintShape.new().setup(Paint.rect_points(r), BottleShape.WOOD, seed_value))
	# Gegengewicht als Zeichnung: Stange und Kugel unter dem Drehpunkt (ohne Kollision).
	var rod := PaintShape.new().setup(Paint.rect_points(Rect2(-2, 0, 4, 34)), BottleShape.OUTLINE, seed_value + 2)
	rod.z_index = 1
	board.add_child(rod)
	var weight := PaintShape.new().setup(_circle(Vector2(0, 40), 10.0), BottleShape.CAP, seed_value + 3)
	weight.z_index = 1
	board.add_child(weight)
	board.center_of_mass_mode = RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
	board.center_of_mass = Vector2(0, 30)
	parent.add_child(board)

	# Anschläge unter den Brettenden begrenzen die Neigung auf etwa 12°.
	var stop_dx: float = p.width * 0.5 - 14.0
	var stop_top: float = pivot.y + stop_dx * tan(deg_to_rad(12.0))
	for sx in [-1.0, 1.0]:
		var post := Rect2(pivot.x + sx * stop_dx - 6.0, stop_top, 12.0, FLOOR_Y - stop_top)
		var pb := _static_rect(post, false)
		pb.add_child(PaintShape.new().setup(Paint.rect_points(post), BottleShape.WOOD.darkened(0.15), seed_value + 4))
		parent.add_child(pb)

	var joint := PinJoint2D.new()
	joint.position = pivot
	parent.add_child(joint)
	joint.node_a = joint.get_path_to(stand)
	joint.node_b = joint.get_path_to(board)
	joint.disable_collision = true


static func _circle(c: Vector2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 16:
		pts.append(c + Vector2.from_angle(TAU * i / 16.0) * radius)
	return pts
