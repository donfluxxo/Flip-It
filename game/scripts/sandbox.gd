extends Node2D

const Bottle = preload("res://scripts/bottle.gd")
const WaterModel = preload("res://scripts/water_model.gd")

@onready var bottle: Bottle = $Bottle
@onready var readout: Label = $HUD/Controls/Readout
@onready var actions: HBoxContainer = $HUD/Controls/Footer/Actions
@onready var coupling: Button = actions.get_node("Coupling")


func _ready() -> void:
	actions.get_node("Reset").pressed.connect(bottle.request_reset)
	actions.get_node("Debug").toggled.connect(_set_debug)
	coupling.toggled.connect(_set_coupling)
	coupling.set_pressed_no_signal(bottle.water_coupling_enabled)
	_set_coupling(bottle.water_coupling_enabled)
	get_viewport().size_changed.connect(queue_redraw)


func _set_coupling(enabled: bool) -> void:
	bottle.water_coupling_enabled = enabled
	coupling.text = "Kopplung an" if enabled else "Kopplung aus"


func _set_debug(enabled: bool) -> void:
	readout.visible = enabled
	$Bottle/Ink.show_measurements = enabled


func _process(_delta: float) -> void:
	if readout.visible:
		var grip := "frei"
		if bottle.held:
			grip = "gegriffen bei (%.0f, %.0f) px" % [bottle.anchor_local.x, bottle.anchor_local.y]
		readout.text = "%s   ·   %d Kontakte\nv  %.0f px/s     ω  %.2f rad/s\nWasser  %.0f %%     I  %.0f" % [
			grip, bottle.contact_count, bottle.linear_velocity.length(), bottle.angular_velocity,
			WaterModel.FILL_FRACTION * 100.0, bottle.water.effective_inertia,
		]


func _draw() -> void:
	var view := get_viewport_rect()
	var floor_y: float = $Floor.position.y
	draw_rect(view, Color("#fcf9ef"))
	draw_rect(Rect2(0, floor_y, view.size.x, maxf(0, view.end.y - floor_y)), Color("#efe7d6"))
	draw_line(Vector2(0, floor_y), Vector2(view.end.x, floor_y), Color("#524b43"), 2.5, true)
