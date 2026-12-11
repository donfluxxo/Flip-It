class_name Fx
extends Camera2D
## Kamera für Effekte: Wackeln und kurzer Zoom. Ohne Effekt zeigt sie genau das Spielfeld,
## also ändert sie nichts an Koordinaten, Eingabe oder Physik.

var _shake := 0.0
var _zoom_kick := 0.0
var _rng := RandomNumberGenerator.new()
var _home := Vector2.ZERO


func _ready() -> void:
	anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	_recenter()
	get_viewport().size_changed.connect(_recenter)
	make_current()


func _recenter() -> void:
	_home = get_viewport_rect().get_center()
	position = _home


## strength ~ 1 (leicht) bis 5 (heftig). Überlagert sich mit laufenden Effekten.
func kick(strength: float) -> void:
	_shake = maxf(_shake, 3.0 * strength)
	_zoom_kick = maxf(_zoom_kick, 0.025 * strength)


func _process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 40.0)
	_zoom_kick = move_toward(_zoom_kick, 0.0, delta * 0.25)
	offset = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _shake
	zoom = Vector2.ONE * (1.0 + _zoom_kick)
