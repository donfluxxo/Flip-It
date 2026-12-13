class_name Levels
extends RefCounted
## Level als Daten. Jede Zeile führt möglichst nur eine neue Schwierigkeit ein.

const FLOOR_Y := 880.0
const START := Vector2(130, FLOOR_Y - 85.0)


## "cost": Aura, die man zum Freikaufen braucht (Level 1 ist frei). Annahme fürs erste Balancing:
## Ein Sieg auf Normal bringt 500, Fails kosten 50–300. Die Kosten steigen, damit man länger spielt.
static func all() -> Array:
	return [
		{"name": "Boden", "goal": "Lande stehend auf dem Boden.", "fill": 0.30, "cost": 0, "props": []},
		{"name": "Tisch", "goal": "Wirf die Flasche auf den Tisch.", "fill": 0.30, "cost": 1000,
			"props": [{"type": "table", "x": 320.0, "width": 190.0, "height": 210.0}]},
		{"name": "Hocker", "goal": "Treffe den schmalen Hocker.", "fill": 0.30, "cost": 2000,
			"props": [{"type": "table", "x": 370.0, "width": 84.0, "height": 150.0}]},
		{"name": "Randvoll", "goal": "Tisch, aber die Flasche ist halb voll.", "fill": 0.55, "cost": 3000,
			"props": [{"type": "table", "x": 320.0, "width": 190.0, "height": 210.0}]},
		{"name": "Wippe", "goal": "Bleib auf der Wippe stehen.", "fill": 0.30, "cost": 4500,
			"props": [{"type": "seesaw", "x": 390.0, "width": 230.0, "height": 110.0}]},
		{"name": "Bücherstapel", "goal": "Oben auf den Stapel. Er wackelt.", "fill": 0.30, "cost": 6000,
			"props": [{"type": "books", "x": 360.0, "count": 4}]},
		{"name": "Fast leer", "goal": "Tisch mit nur 15 % Wasser.", "fill": 0.15, "cost": 8000,
			"props": [{"type": "table", "x": 320.0, "width": 190.0, "height": 210.0}]},
		{"name": "Rollwagen", "goal": "Der Wagen fährt hin und her.", "fill": 0.30, "cost": 10000,
			"props": [{"type": "cart", "x": 380.0, "width": 150.0, "height": 120.0, "range": 70.0, "period": 3.2}]},
		{"name": "Regal", "goal": "Ganz oben aufs schmale Brett.", "fill": 0.30, "cost": 13000,
			"props": [{"type": "table", "x": 390.0, "width": 74.0, "height": 330.0}]},
		{"name": "Endgegner", "goal": "Wippe, fast leer. Viel Glück.", "fill": 0.15, "cost": 16000,
			"props": [{"type": "seesaw", "x": 390.0, "width": 230.0, "height": 110.0}]},
	]


## Baut die Level-Physik unter parent. Ziel-Körper tragen meta "target" = true.
static func build(def: Dictionary, parent: Node2D) -> void:
	var floor_is_target: bool = def.props.is_empty()
	var floor_body := _static_rect(Rect2(-1500, FLOOR_Y, 3600, 1200), floor_is_target)
	floor_body.add_child(PaintShape.new().setup(Paint.rect_points(Rect2(-1500, FLOOR_Y, 3600, 1200)), Color("#efe4cf"), 11))
	parent.add_child(floor_body)
	var seed_value := 20
	for prop in def.props:
		seed_value += 7
		match prop.type:
			"table":
				_build_table(parent, prop, seed_value)
			"seesaw":
				_build_seesaw(parent, prop, seed_value)
			"books":
				_build_books(parent, prop, seed_value)
			"cart":
				_build_cart(parent, prop, seed_value)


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


## Stapel loser Bücher (RigidBodies). Jedes Buch ist Ziel; wackelt der Stapel, fällt die Flasche mit.
static func _build_books(parent: Node2D, p: Dictionary, seed_value: int) -> void:
	var colors := [Color("#c96f53"), Color("#6f9fb0"), Color("#d9b45a"), Color("#8b7aa8"), Color("#7aa86f")]
	var y := FLOOR_Y
	for i in int(p.count):
		var w := 150.0 - 12.0 * i + (6.0 if i % 2 == 1 else 0.0)
		var h := 26.0 if i % 2 == 0 else 22.0
		var off := (-6.0 if i % 2 == 0 else 7.0) * (1 if i > 0 else 0)
		y -= h
		var book := RigidBody2D.new()
		book.set_meta("target", true)
		book.position = Vector2(float(p.x) + off, y + h * 0.5)
		book.mass = 0.8
		book.can_sleep = false
		var mat := PhysicsMaterial.new()
		mat.friction = 1.0
		book.physics_material_override = mat
		var r := Rect2(-w * 0.5, -h * 0.5, w, h)
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = r.size
		cs.shape = shape
		book.add_child(cs)
		book.add_child(PaintShape.new().setup(Paint.rect_points(r), colors[i % colors.size()], seed_value + i))
		# Seitenlinie wie Buchseiten.
		book.add_child(PaintShape.new().setup(Paint.rect_points(Rect2(r.position.x + 6, -2, w - 18, 3)), BottleShape.PAPER, seed_value + 10 + i))
		parent.add_child(book)


## Rollwagen: Tischplatte auf Rädern, fährt gleichmäßig hin und her (kinematisch, schiebt die Flasche mit).
static func _build_cart(parent: Node2D, p: Dictionary, seed_value: int) -> void:
	var cart := Cart.new()
	cart.set_meta("target", true)
	cart.base = Vector2(float(p.x), FLOOR_Y - float(p.height))
	cart.span = float(p.range)
	cart.period = float(p.period)
	cart.position = cart.base
	var w: float = p.width
	var top := Rect2(-w * 0.5, 0, w, 16)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = top.size
	cs.shape = shape
	cs.position = top.get_center()
	cart.add_child(cs)
	var mat := PhysicsMaterial.new()
	mat.friction = 0.9
	cart.physics_material_override = mat
	var h: float = p.height
	cart.add_child(PaintShape.new().setup(Paint.rect_points(Rect2(-w * 0.5 + 14, 16, 10, h - 36)), BottleShape.WOOD.darkened(0.08), seed_value + 1))
	cart.add_child(PaintShape.new().setup(Paint.rect_points(Rect2(w * 0.5 - 24, 16, 10, h - 36)), BottleShape.WOOD.darkened(0.08), seed_value + 2))
	cart.add_child(PaintShape.new().setup(Paint.rect_points(Rect2(-w * 0.5 + 10, h - 30, w - 20, 8)), BottleShape.WOOD.darkened(0.15), seed_value + 3))
	for sx in [-1.0, 1.0]:
		cart.add_child(PaintShape.new().setup(_circle(Vector2(sx * (w * 0.5 - 22), h - 10), 10.0), BottleShape.OUTLINE, seed_value + 4))
	cart.add_child(PaintShape.new().setup(Paint.rect_points(top), BottleShape.WOOD, seed_value))
	parent.add_child(cart)


class Cart extends AnimatableBody2D:
	var base := Vector2.ZERO
	var span := 70.0
	var period := 3.0
	var _t := 0.0

	func _ready() -> void:
		sync_to_physics = true

	func _physics_process(delta: float) -> void:
		_t += delta
		position = base + Vector2(sin(_t * TAU / period) * span, 0.0)


static func _circle(c: Vector2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 16:
		pts.append(c + Vector2.from_angle(TAU * i / 16.0) * radius)
	return pts
