class_name Menu
extends CanvasLayer
## Titelbildschirm und Menü: Spielen, Levelwahl mit Rekorden, Schwierigkeit.
## Liegt über dem Spiel und schluckt alle Eingaben, solange es sichtbar ist.

signal play_requested(level: int)
signal difficulty_changed(difficulty: int)
signal reset_records_requested
signal mute_changed(muted: bool)
signal music_changed(muted: bool)

var levels: Array = []
var save: SaveData
var difficulty := 1
var current_level := 0

var _root: Control
var _main: VBoxContainer
var _level_page: VBoxContainer
var _level_list: VBoxContainer
var _difficulty_button: Button
var _play_button: Button
var _reset_button: Button
var _reset_armed := false
var _highscore: Label
var _sound_button: Button
var muted := false
var music_muted := false
var _music_button: Button


func _init(level_defs: Array, save_data: SaveData) -> void:
	levels = level_defs
	save = save_data
	layer = 10


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = Hud.make_theme()
	add_child(_root)
	var veil := ColorRect.new()
	veil.color = Color(BottleShape.PAPER, 0.93)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(veil)

	_main = _page()
	var title := _label("Flip It!", 84)
	title.add_theme_color_override("font_color", BottleShape.OUTLINE)
	_main.add_child(title)
	_main.add_child(_label("Bottle Flip mit echtem Wasser", 24))
	var spinner := SpinningBottle.new()
	spinner.custom_minimum_size = Vector2(0, 260)
	_main.add_child(spinner)
	_play_button = _big_button("Spielen", func(): play_requested.emit(current_level))
	_main.add_child(_play_button)
	_main.add_child(_big_button("Level wählen", _show_levels))
	_difficulty_button = _big_button("", _cycle_difficulty)
	_main.add_child(_difficulty_button)
	_highscore = _label("", 22)
	_main.add_child(_highscore)

	# Ton an/aus klein oben rechts, auf jeder Menüseite.
	_sound_button = _big_button("", _toggle_sound)
	_sound_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_sound_button.offset_left = -150
	_sound_button.offset_right = -16
	_sound_button.offset_top = 16
	_sound_button.offset_bottom = 68
	_sound_button.add_theme_font_size_override("font_size", 20)
	_root.add_child(_sound_button)
	# Musik getrennt schaltbar, klein oben links.
	_music_button = _big_button("", _toggle_music)
	_music_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_music_button.offset_left = 16
	_music_button.offset_right = 170
	_music_button.offset_top = 16
	_music_button.offset_bottom = 68
	_music_button.add_theme_font_size_override("font_size", 20)
	_root.add_child(_music_button)

	_level_page = _page()
	_level_page.add_child(_label("Level & Rekorde", 48))
	_level_list = VBoxContainer.new()
	_level_list.add_theme_constant_override("separation", 10)
	_level_page.add_child(_level_list)
	_reset_button = _big_button("Rekorde löschen", _reset_records)
	_level_page.add_child(_reset_button)
	_level_page.add_child(_big_button("Zurück", _show_main))
	refresh()
	_show_main()


func _page() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 40
	v.offset_right = -40
	v.offset_top = 70
	v.offset_bottom = -40
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	_root.add_child(v)
	return v


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	return l


func _big_button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 64)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(func(): Sfx.play("tap"))
	b.pressed.connect(callback)
	return b


func open(level: int) -> void:
	current_level = level
	_play_button.text = "Weiter: %d · %s" % [level + 1, levels[level].name] if visible_once else "Spielen"
	refresh()
	_show_main()
	visible = true


var visible_once := false


func close() -> void:
	visible = false
	visible_once = true


func refresh() -> void:
	_difficulty_button.text = "Modus: %s" % LandingJudge.DIFFICULTY_NAMES[difficulty]
	var total := save.highscore(difficulty, levels.size())
	_highscore.text = "Highscore %s: %d" % [LandingJudge.DIFFICULTY_NAMES[difficulty], total] if total > 0 else ""
	_sound_button.text = "Ton: aus" if muted else "Ton: an"
	_music_button.text = "Musik: aus" if music_muted else "Musik: an"
	for c in _level_list.get_children():
		c.queue_free()
	for i in levels.size():
		var b := save.best(i, difficulty)
		var info := "noch kein Sieg"
		if b.best_throw > 0:
			info = "Rekord +%d · %d Flips" % [b.best_throw, b.most_flips]
		var button := _big_button("%d · %s\n%s" % [i + 1, levels[i].name, info], func(): play_requested.emit(i))
		button.custom_minimum_size = Vector2(0, 78)
		button.add_theme_font_size_override("font_size", 20)
		_level_list.add_child(button)
	_reset_armed = false
	_reset_button.text = "Rekorde löschen"


func _show_main() -> void:
	_main.visible = true
	_level_page.visible = false


func _show_levels() -> void:
	refresh()
	_main.visible = false
	_level_page.visible = true


func _cycle_difficulty() -> void:
	difficulty = (difficulty + 1) % LandingJudge.DIFFICULTY_NAMES.size()
	difficulty_changed.emit(difficulty)
	refresh()


func _toggle_sound() -> void:
	muted = not muted
	mute_changed.emit(muted)
	refresh()


func _toggle_music() -> void:
	music_muted = not music_muted
	music_changed.emit(music_muted)
	refresh()


func _reset_records() -> void:
	# Zweimal tippen, damit niemand aus Versehen alles löscht.
	if not _reset_armed:
		_reset_armed = true
		_reset_button.text = "Wirklich? Nochmal tippen"
		return
	reset_records_requested.emit()
	refresh()


## Kleine sich drehende Flasche für den Titel. Reine Zeichnung, keine Physik.
class SpinningBottle extends Control:
	var _t := 0.0
	var _outline := Paint.wobble(BottleShape.SILHOUETTE, true, 0.9, 7)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		# Wurfbahn als Bogen, Flasche dreht sich darauf einmal pro Sekunde.
		var phase := fmod(_t, 2.0) / 2.0
		var pos := c + Vector2(lerpf(-110, 110, phase), -sin(phase * PI) * 70.0 + 40.0)
		var angle := phase * TAU
		draw_set_transform(pos, angle, Vector2(0.8, 0.8))
		draw_colored_polygon(BottleShape.SILHOUETTE, Color(1, 1, 1, 0.8))
		# Wasser schwappt nach außen: im Flug Richtung Boden der Flasche.
		var water := PackedVector2Array([Vector2(-24, 20), Vector2(24, 20), Vector2(24, 81), Vector2(-24, 81)])
		draw_colored_polygon(water, BottleShape.WATER)
		draw_polyline(_outline, BottleShape.OUTLINE, 3.0, true)
		draw_colored_polygon(Paint.rect_points(BottleShape.CAP_RECT), BottleShape.CAP)
		draw_set_transform(Vector2.ZERO)
		draw_line(c + Vector2(-150, 130), c + Vector2(150, 130), BottleShape.OUTLINE, 3.0)
