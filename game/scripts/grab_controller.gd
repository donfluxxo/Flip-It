extends Node

const Bottle = preload("res://scripts/bottle.gd")
const NO_POINTER := -2
const MOUSE_POINTER := -1

@onready var _bottle: Bottle = $"../Bottle"
var _owner := NO_POINTER  # Touch-IDs sind nichtnegativ.


func _ready() -> void:
	_bottle.grab_ended.connect(_clear_owner)


func _unhandled_input(event: InputEvent) -> void:
	# Ein neuer Griff beginnt erst, nachdem die HUD-Buttons das Event gesehen haben.
	if _owner != NO_POINTER or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_try_grab(event.index, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not event.canceled:
			_try_grab(MOUSE_POINTER, event.position)


func _input(event: InputEvent) -> void:
	# Beim Ziehen darf das HUD das Loslassen auch über einem Button nicht verschlucken.
	if _owner == NO_POINTER or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenDrag and event.index == _owner:
		_bottle.move_grab(_world_point(event.position))
	elif event is InputEventScreenTouch and event.index == _owner:
		if event.canceled or not event.pressed:
			_bottle.end_grab(not event.canceled)
	elif _owner == MOUSE_POINTER and event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_bottle.move_grab(_world_point(event.position))
		else:
			_bottle.end_grab(false)
	elif _owner == MOUSE_POINTER and event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.canceled or not event.pressed:
			_bottle.end_grab(not event.canceled)
	else:
		return
	get_viewport().set_input_as_handled()


func _try_grab(pointer: int, viewport_point: Vector2) -> void:
	if _bottle.begin_grab(_world_point(viewport_point)):
		_owner = pointer
		get_viewport().set_input_as_handled()


func _world_point(viewport_point: Vector2) -> Vector2:
	return _bottle.get_canvas_transform().affine_inverse() * viewport_point


func _clear_owner() -> void:
	_owner = NO_POINTER


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			if _owner != NO_POINTER and is_instance_valid(_bottle):
				_bottle.end_grab(false)
