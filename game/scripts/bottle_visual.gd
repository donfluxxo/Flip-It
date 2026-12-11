extends Node2D

const Bottle = preload("res://scripts/bottle.gd")
const WaterModel = preload("res://scripts/water_model.gd")
const INK := Color("#524b43")
const SAMPLE_INK := Color("#39778f")
const CAP_COLOR := Color("#e1a171")

@onready var bottle: Bottle = get_parent()
@onready var hull: CollisionPolygon2D = $"../Hull"
@onready var cap: CollisionShape2D = $"../Cap"
@onready var fill: Polygon2D = $"../Fill"
@onready var liquid_material: ShaderMaterial = fill.material

var show_measurements := false


func _ready() -> void:
	fill.polygon = hull.polygon
	liquid_material.set_shader_parameter("half_size", WaterModel.HALF_SIZE)
	liquid_material.set_shader_parameter("kernel_radius", 3.5 * WaterModel.SAMPLE_RADIUS)


func _physics_process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	# Die gezeichnete Kontur folgt den beiden greifbaren Kollisionsformen.
	liquid_material.set_shader_parameter("samples", bottle.water.points_local)
	var outline := hull.polygon
	outline.append(outline[0])
	draw_polyline(outline, INK, 2.5, true)
	var cap_size := (cap.shape as RectangleShape2D).size
	var lid := Rect2(cap.position - cap_size * 0.5, cap_size)
	draw_rect(lid, CAP_COLOR)
	draw_rect(lid, INK, false, 2.5)
	for x in [-6, 0, 6]:
		draw_line(cap.position + Vector2(x, -3), cap.position + Vector2(x, 3), INK, 1.0)

	if show_measurements:
		for point in bottle.water.points_local:
			draw_circle(point, 1.25, SAMPLE_INK)
		draw_circle(bottle.water.model_center, 4.0, INK)
		if bottle.held:
			draw_arc(bottle.anchor_local, 6.0, 0.0, TAU, 20, CAP_COLOR, 2.5, true)
