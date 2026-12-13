class_name Fx
extends Camera2D
## Kamera für Effekte: Wackeln und kurzer Zoom. Ohne Effekt zeigt sie genau das Spielfeld,
## also ändert sie nichts an Koordinaten, Eingabe oder Physik.

var _shake := 0.0
var _zoom_kick := 0.0
var _rng := RandomNumberGenerator.new()
var _home := Vector2.ZERO
## Sanftes Mitgehen auf der x-Achse: Die Flasche darf sich in einem Band um die Mitte frei
## bewegen, erst außerhalb zieht die Kamera weich nach. Aus = zurück zur Grundstellung.
## Spieltest 2026-12-13: "dass die Flasche immer aus dem Bildschirm fliegt, nervt".
var follow_target: Node2D
var follow := false
var follow_band := 140.0
var follow_rate := 5.0
var limit_x := Vector2(-1230.0, 1830.0)


func _ready() -> void:
	anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	_recenter()
	get_viewport().size_changed.connect(_recenter)
	make_current()


func _recenter() -> void:
	# Horizontal immer auf die Mitte der Design-Breite (540 px) zentrieren, nicht auf die
	# Fenstermitte. Im Querformat (PC) liegt die Szene sonst links, und die Kamera zieht
	# beim ersten Wurf nach. Mehr Breite zeigt dann einfach links und rechts mehr Boden.
	var design_w := float(ProjectSettings.get_setting("display/window/size/viewport_width", 540))
	_home = Vector2(design_w * 0.5, get_viewport_rect().get_center().y)
	position = _home


## Sofort zurück zur Grundstellung (Levelwechsel, Tests).
func snap_home() -> void:
	position = _home


## strength ~ 1 (leicht) bis 5 (heftig). Überlagert sich mit laufenden Effekten.
func kick(strength: float) -> void:
	_shake = maxf(_shake, 3.0 * strength)
	_zoom_kick = maxf(_zoom_kick, 0.025 * strength)


func _process(delta: float) -> void:
	var want := _home.x
	if follow and follow_target != null:
		var bx := follow_target.global_position.x
		want = clampf(position.x, bx - follow_band, bx + follow_band)
	want = clampf(want, limit_x.x, limit_x.y)
	# Exponentielles Nachziehen: framerate-unabhängig und ohne Ruckeln.
	position.x = lerpf(position.x, want, 1.0 - exp(-follow_rate * delta))
	position.y = _home.y
	_shake = move_toward(_shake, 0.0, delta * 40.0)
	_zoom_kick = move_toward(_zoom_kick, 0.0, delta * 0.25)
	offset = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _shake
	zoom = Vector2.ONE * (1.0 + _zoom_kick)
