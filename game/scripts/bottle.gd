extends RigidBody2D

signal grab_ended

const WaterModel = preload("res://scripts/water_model.gd")

@export_group("Griff")
@export_range(100.0, 1800.0, 10.0) var spring_stiffness := 650.0
@export_range(2.0, 90.0, 1.0) var spring_damping := 38.0
@export_range(2000.0, 90000.0, 1000.0) var max_grab_force := 12000.0
@export_range(100.0, 1200.0, 10.0, "suffix:px/s") var max_side_speed := 220.0
@export_range(200.0, 2000.0, 10.0, "suffix:px/s") var max_vertical_speed := 680.0
@export_range(2.0, 20.0, 0.5, "suffix:rad/s") var max_grab_spin := 7.0
@export_group("Wasser")
@export var water_coupling_enabled := true:
	set(value):
		water_coupling_enabled = value
		_tracking_free_flight = false

var water := WaterModel.new()
var held := false
var anchor_local := Vector2.ZERO
var contact_count := 0
var last_throw_height := -1.0
var last_throw_distance := 0.0

var _measuring_throw := false
var _release_position := Vector2.ZERO
var _peak_y := 0.0

var _spawn_transform: Transform2D
var _reset_pending := false
var _pointer_world := Vector2.ZERO
var _last_pointer_world := Vector2.ZERO
var _pointer_velocity := Vector2.ZERO
var _tracking_free_flight := false
var _flight_inertia := 0.0


func _ready() -> void:
	_spawn_transform = global_transform
	water.reset(global_transform, linear_velocity, angular_velocity)


func begin_grab(world_point: Vector2) -> bool:
	if held or _reset_pending or not _contains_world_point(world_point):
		return false
	_measuring_throw = false
	held = true
	anchor_local = to_local(world_point)
	_pointer_world = world_point
	_last_pointer_world = world_point
	_pointer_velocity = Vector2.ZERO
	_tracking_free_flight = false
	sleeping = false
	return true


func _contains_world_point(world_point: Vector2) -> bool:
	for collider in get_children():
		if collider is CollisionPolygon2D and not collider.disabled:
			if Geometry2D.is_point_in_polygon(collider.to_local(world_point), collider.polygon):
				return true
		elif collider is CollisionShape2D and not collider.disabled:
			if collider.shape is RectangleShape2D:
				if collider.shape.get_rect().has_point(collider.to_local(world_point)):
					return true
	return false


func move_grab(world_point: Vector2) -> void:
	if held:
		_pointer_world = world_point


func end_grab(released := true) -> void:
	if held:
		held = false
		_measuring_throw = released and contact_count == 0
		_release_position = global_position
		_peak_y = _release_position.y
		grab_ended.emit()


func request_reset() -> void:
	end_grab(false)
	_measuring_throw = false
	_reset_pending = true
	sleeping = false


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _reset_pending:
		state.transform = _spawn_transform
		state.linear_velocity = Vector2.ZERO
		state.angular_velocity = 0.0
		water.reset(_spawn_transform, Vector2.ZERO, 0.0)
		_tracking_free_flight = false
		contact_count = 0
		_reset_pending = false
		return

	contact_count = state.get_contact_count()
	if _measuring_throw:
		_peak_y = minf(_peak_y, state.transform.origin.y)
		if contact_count > 0:
			last_throw_height = _release_position.y - _peak_y
			last_throw_distance = state.transform.origin.x - _release_position.x
			_measuring_throw = false
	if held:
		_apply_grab_force(state)
	water.step(state.step, state.transform, state.linear_velocity, state.angular_velocity,
			state.total_gravity)
	_update_free_flight(state)


func _apply_grab_force(state: PhysicsDirectBodyState2D) -> void:
	var dt := state.step
	var measured_velocity := ((_pointer_world - _last_pointer_world) / dt).limit_length(3000.0)
	_pointer_velocity = _pointer_velocity.lerp(measured_velocity, 1.0 - exp(-35.0 * dt))
	_last_pointer_world = _pointer_world

	var anchor_world := state.transform * anchor_local
	var offset := anchor_world - state.transform.origin
	var arm := offset - state.center_of_mass
	var anchor_velocity := state.linear_velocity + state.angular_velocity * Vector2(-arm.y, arm.x)
	# Implizite Feder: quer zum Hebel bewegt dieselbe Kraft den Griffpunkt stärker
	# (Rotation plus Translation). Der Deckelgriff bleibt so auch bei 60 Hz stabil.
	var response := spring_damping + spring_stiffness * dt
	var target_velocity := _pointer_velocity + (_pointer_world - anchor_world) * (spring_stiffness / response)
	# Der Griffpunkt darf um die Flaschenmitte schwingen. Für den Weg der
	# gesamten Flasche gilt weiter unten ein engeres seitliches Tempolimit.
	var speed_limits := Vector2(max_side_speed, max_vertical_speed)
	var anchor_limits := Vector2(max_side_speed * 1.5, max_vertical_speed)
	target_velocity /= maxf(1.0, (target_velocity / anchor_limits).length())
	var drive := response * (target_velocity - anchor_velocity)
	var radial_direction := arm.normalized()
	var radial_force := radial_direction * drive.dot(radial_direction)
	var inverse_tangent_mass := state.inverse_mass + arm.length_squared() * state.inverse_inertia
	var force := radial_force / (1.0 + dt * response * state.inverse_mass)
	force += (drive - radial_force) / (1.0 + dt * response * inverse_tangent_mass)
	force = force.limit_length(max_grab_force)
	# Am langen Hebel können Griffpunkt und Flaschenmitte entgegengesetzt
	# laufen. Translation und Drehmoment der Feder getrennt dosieren.
	var next_velocity := state.linear_velocity + force * (dt * state.inverse_mass)
	var bounded_velocity := next_velocity / maxf(1.0, (next_velocity / speed_limits).length())
	var linear_force := (bounded_velocity - state.linear_velocity) / (dt * state.inverse_mass)
	state.apply_central_force(linear_force.limit_length(max_grab_force))
	if state.inverse_inertia > 0.0:
		var torque := arm.cross(force)
		var next_spin := state.angular_velocity + torque * dt * state.inverse_inertia
		var spin_limit := maxf(max_grab_spin, absf(state.angular_velocity))
		var bounded_spin := clampf(next_spin, -spin_limit, spin_limit)
		state.apply_torque((bounded_spin - state.angular_velocity) / (dt * state.inverse_inertia))


func _update_free_flight(state: PhysicsDirectBodyState2D) -> void:
	if held or contact_count > 0 or not water_coupling_enabled:
		_tracking_free_flight = false
		return
	var current_inertia: float = water.effective_inertia
	if not _tracking_free_flight:
		_flight_inertia = current_inertia
		_tracking_free_flight = true
		return
	# Referenz nur innerhalb desselben freien Flugabschnitts fortschreiben.
	# Gleichbleibendes I liefert den Faktor 1, auch bei hoher Tickrate.
	var next_inertia := lerpf(_flight_inertia, current_inertia, 1.0 - exp(-24.0 * state.step))
	state.angular_velocity *= _flight_inertia / next_inertia
	_flight_inertia = next_inertia
