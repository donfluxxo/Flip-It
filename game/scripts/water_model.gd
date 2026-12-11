extends RefCounted

## Gleiche Massensamples im rechteckig angenäherten Flaschenbauch (Pixel).
const HALF_SIZE := Vector2(24, 54)
const FILL_FRACTION := 0.30
const COLUMNS := 6
const ROWS := 4
const COUNT := COLUMNS * ROWS
const SAMPLE_RADIUS := HALF_SIZE.x / COLUMNS
const MIN_DISTANCE := SAMPLE_RADIUS * 2.0
const WALL_LIMIT := HALF_SIZE - Vector2.ONE * SAMPLE_RADIUS
const DRY_MASS := 0.35
const WATER_MASS := 0.65
const TOTAL_MASS := DRY_MASS + WATER_MASS
const SAMPLE_MASS := WATER_MASS / COUNT
# Für den Proxy genügt die Trägheit einer gleichmäßig verteilten Rechteckmasse.
const DRY_INERTIA := DRY_MASS * (HALF_SIZE.x ** 2 + HALF_SIZE.y ** 2) / 3.0
const SUBSTEPS := 2
const SOLVER_PASSES := 3

var points_local := PackedVector2Array()
var model_center := Vector2.ZERO
var effective_inertia := 0.0

# Geschwindigkeiten relativ zur Translation der Flasche, in Weltachsen.
var _velocities := PackedVector2Array()
var _before := PackedVector2Array()
var _previous_body_velocity := Vector2.ZERO
var _previous_angle := 0.0


func reset(body_transform: Transform2D, linear_velocity: Vector2, angular_velocity: float) -> void:
	points_local.resize(COUNT)
	_velocities.resize(COUNT)
	_before.resize(COUNT)
	_previous_angle = body_transform.get_rotation()
	_previous_body_velocity = linear_velocity
	var row_height := 2.0 * HALF_SIZE.y * FILL_FRACTION / ROWS
	for row in ROWS:
		for column in COLUMNS:
			var i := row * COLUMNS + column
			var point := Vector2(
				-HALF_SIZE.x + (column + 0.5) * MIN_DISTANCE,
				HALF_SIZE.y - (row + 0.5) * row_height
			)
			# Ein perfektes Quadratgitter könnte sich bei seitlichem Zug verkeilen.
			point.y -= ((column * 2) % 5) * 0.2
			points_local[i] = point
			var radius_world := point.rotated(_previous_angle)
			_velocities[i] = Vector2(-radius_world.y, radius_world.x) * angular_velocity
	_measure_mass_distribution()


func step(dt: float, body_transform: Transform2D, linear_velocity: Vector2,
		angular_velocity: float, gravity: Vector2) -> void:
	if dt <= 0.0:
		return
	var angle := body_transform.get_rotation()
	# Im freien Fall beschleunigen Wasser und Flasche gleich. Bei Bodenkontakt
	# bleibt dagegen die Erdschwere für das Wasser wirksam.
	var relative_acceleration := gravity - (linear_velocity - _previous_body_velocity) / dt
	var old_frame := Transform2D(_previous_angle, Vector2.ZERO)
	var h := dt / SUBSTEPS
	for substep in SUBSTEPS:
		var fraction := float(substep + 1) / SUBSTEPS
		var frame := Transform2D(lerp_angle(_previous_angle, angle, fraction), Vector2.ZERO)
		for i in COUNT:
			_before[i] = old_frame * points_local[i]
			_velocities[i] += relative_acceleration * h
			var predicted := _before[i] + _velocities[i] * h
			points_local[i] = frame.basis_xform_inv(predicted)
		for iteration in SOLVER_PASSES:
			_separate_samples()
			for i in COUNT:
				points_local[i] = points_local[i].clamp(-WALL_LIMIT, WALL_LIMIT)

		# Aus der korrigierten Position folgt auch der Stoß der bewegten Wand.
		# Eine schwache Reibung dämpft die Bewegung relativ zur Flasche.
		var drag := 1.0 - exp(-1.2 * h)
		for i in COUNT:
			var radius_world := frame * points_local[i]
			var velocity := (radius_world - _before[i]) / h
			var wall_velocity := Vector2(-radius_world.y, radius_world.x) * angular_velocity
			_velocities[i] = velocity.lerp(wall_velocity, drag)
		old_frame = frame
	_previous_body_velocity = linear_velocity
	_previous_angle = angle
	_measure_mass_distribution()


func _separate_samples() -> void:
	for i in COUNT:
		for j in range(i + 1, COUNT):
			var offset := points_local[j] - points_local[i]
			var squared := offset.length_squared()
			if squared >= MIN_DISTANCE * MIN_DISTANCE:
				continue
			var distance := sqrt(squared)
			var normal := offset / distance if distance > 0.0001 else Vector2.RIGHT
			var correction := 0.5 * (MIN_DISTANCE - distance) * normal
			points_local[i] -= correction
			points_local[j] += correction


func _measure_mass_distribution() -> void:
	model_center = Vector2.ZERO
	for point in points_local:
		model_center += SAMPLE_MASS * point
	model_center /= TOTAL_MASS
	# Steiner-Anteil der trockenen Flasche, dann jede Wassermasse um dasselbe Zentrum.
	effective_inertia = DRY_INERTIA + DRY_MASS * model_center.length_squared()
	for point in points_local:
		effective_inertia += SAMPLE_MASS * point.distance_squared_to(model_center)
