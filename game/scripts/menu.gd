class_name Menu
extends CanvasLayer
## Titelbildschirm und Menü: Spielen, Levelwahl mit Rekorden, Schwierigkeit.
## Liegt über dem Spiel und schluckt alle Eingaben, solange es sichtbar ist.

signal play_requested(level: int)
signal difficulty_changed(difficulty: int)
signal reset_records_requested
signal mute_changed(muted: bool)
signal music_changed(muted: bool)
signal buy_requested(level: int)

var levels: Array = []
var save: SaveData
var difficulty := 1
var current_level := 0

var _root: Control
var _main: VBoxContainer
var _level_page: VBoxContainer
var _level_list: GridContainer
var _difficulty_button: Button
var _play_button: Button
var _reset_button: Button
var _reset_armed := false
var _highscore: Label
var _sound_button: Button
var muted := false
var music_muted := false
var _music_button: Button
## Online-Bestenliste (SilentWolf). Null oder nicht eingerichtet = Knopf ausgeblendet.
var online: OnlineScores
var _board_page: VBoxContainer
var _board_list: VBoxContainer
var _board_status: Label
var _name_edit: LineEdit
var _veil: ColorRect  # deckend, damit nichts vom Spiel durchscheint
var _submit_button: Button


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
	_veil = veil
	veil.color = Color(BottleShape.PAPER, 1.0)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(veil)

	_main = _page()
	var title := _label("Flip It!", 84)
	title.add_theme_color_override("font_color", BottleShape.OUTLINE)
	_main.add_child(title)
	_main.add_child(_label("Bottle Flip mit echtem Wasser", 24))
	var spinner := SpinningBottle.new()
	spinner.custom_minimum_size = Vector2(0, 210)
	_main.add_child(spinner)
	_play_button = _big_button("Spielen", func(): play_requested.emit(current_level))
	_main.add_child(_play_button)
	_main.add_child(_big_button("Level wählen", _show_levels))
	_difficulty_button = _big_button("", _cycle_difficulty)
	_main.add_child(_difficulty_button)
	if online != null and online.available():
		_main.add_child(_big_button("Bestenliste", _show_board))
		_build_board_page()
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
	# Zwei Spalten, damit zehn Level ohne Scrollen passen.
	_level_list = GridContainer.new()
	_level_list.columns = 2
	_level_list.add_theme_constant_override("h_separation", 10)
	_level_list.add_theme_constant_override("v_separation", 10)
	_level_page.add_child(_level_list)
	_reset_button = _big_button("Fortschritt löschen", _reset_records)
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
	var q := save.quote(difficulty)
	var lines := ["Aura: %d" % save.aura()]
	if total > 0:
		lines.append("Highscore: %d" % total)
	if q.throws > 0:
		lines.append("Quote: %d %% (%d von %d)" % [roundi(q.percent), q.hits, q.throws])
	_highscore.text = "\n".join(lines)
	_sound_button.text = "Ton: aus" if muted else "Ton: an"
	_music_button.text = "Musik: aus" if music_muted else "Musik: an"
	for c in _level_list.get_children():
		c.queue_free()
	var next := save.next_locked(levels.size())
	for i in levels.size():
		var b := save.best(i, difficulty)
		var info := "noch kein Sieg"
		if b.best_throw > 0:
			info = "Rekord +%d" % b.best_throw
		var action := func(): play_requested.emit(i)
		var cost := int(levels[i].get("cost", 0))
		if not save.is_unlocked(i):
			if i == next and save.aura() >= cost:
				info = "Kaufen: %d Aura" % cost
				action = func(): buy_requested.emit(i)
			elif i == next:
				info = "Fehlen: %d Aura" % (cost - save.aura())
				action = func(): pass
			else:
				info = "Gesperrt"
				action = func(): pass
		var button := _big_button("%d · %s\n%s" % [i + 1, levels[i].name, info], action)
		button.disabled = not save.is_unlocked(i) and not info.begins_with("Kaufen")
		button.custom_minimum_size = Vector2(0, 76)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 17)
		if info.begins_with("Kaufen"):
			button.add_theme_color_override("font_color", Color("#c2703a"))
		_level_list.add_child(button)
	_reset_armed = false
	_reset_button.text = "Fortschritt löschen"


func _show_main() -> void:
	_main.visible = true
	_level_page.visible = false
	if _board_page != null:
		_board_page.visible = false


func _show_levels() -> void:
	refresh()
	_main.visible = false
	_level_page.visible = true


# --- Online-Bestenliste --------------------------------------------------------

## Was eingetragen wird: Highscore des aktuellen Modus (Summe der besten Würfe, schon mit
## Modus-Faktor gewichtet). Quote und Modus gehen als Zusatzinfo mit.
func online_score() -> Dictionary:
	var q := save.quote(difficulty)
	return {
		"score": save.highscore(difficulty, levels.size()),
		"meta": {"mode": LandingJudge.DIFFICULTY_NAMES[difficulty], "quote": roundi(q.percent), "throws": q.throws},
	}


func _build_board_page() -> void:
	_board_page = _page()
	_board_page.add_child(_label("Bestenliste", 48))
	_board_list = VBoxContainer.new()
	_board_list.add_theme_constant_override("separation", 4)
	_board_page.add_child(_board_list)
	_board_status = _label("", 18)
	_board_page.add_child(_board_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Dein Name"
	_name_edit.max_length = 16
	_name_edit.custom_minimum_size = Vector2(0, 60)
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.add_theme_font_size_override("font_size", 24)
	row.add_child(_name_edit)
	_name_edit.text_changed.connect(_remember_name)
	var dice := _big_button("Zufall", func():
		_name_edit.text = OnlineScores.random_name()
		_remember_name(_name_edit.text))
	dice.custom_minimum_size = Vector2(110, 60)
	dice.add_theme_font_size_override("font_size", 20)
	row.add_child(dice)
	_board_page.add_child(row)
	_submit_button = _big_button("", _submit_score)
	_board_page.add_child(_submit_button)
	_board_page.add_child(_big_button("Zurück", _show_main))
	online.scores_loaded.connect(_show_entries)
	online.submitted.connect(func(ok): if ok: _board_status.text = "Eingetragen!"; online.fetch())
	online.failed.connect(func(msg): _board_status.text = msg)
	_board_page.visible = false


func _show_board() -> void:
	_main.visible = false
	_level_page.visible = false
	_board_page.visible = true
	var nick := str(save.get_setting("nickname", ""))
	if nick == "":
		# Zufallsname nur beim allerersten Mal; danach bleibt der Name stehen.
		nick = OnlineScores.random_name()
		_remember_name(nick)
	_name_edit.text = nick
	var s := online_score()
	_submit_button.text = "Eintragen: %d (%s)" % [s.score, s.meta.mode]
	_submit_button.disabled = s.score <= 0
	_board_status.text = "Lädt …"
	online.fetch(10)


func _show_entries(entries: Array) -> void:
	for c in _board_list.get_children():
		c.queue_free()
	_board_status.text = "" if not entries.is_empty() else "Noch keine Einträge. Sei die erste Flasche!"
	for i in entries.size():
		var e: Dictionary = entries[i]
		var meta: Dictionary = e.meta
		var extra := ""
		if meta.has("quote"):
			extra = "  ·  %s %%  ·  %s" % [str(meta.quote), str(meta.get("mode", ""))]
		var l := _label("%d. %s  %d%s" % [i + 1, e.name, e.score, extra], 20)
		_board_list.add_child(l)


## Merkt sich jeden Namen sofort, auch ohne Eintragen. Leere Eingaben werden nicht gespeichert.
func _remember_name(text: String) -> void:
	var nick := text.strip_edges()
	if nick != "":
		save.set_setting("nickname", nick)


func _submit_score() -> void:
	var nick := _name_edit.text.strip_edges()
	if nick == "":
		nick = OnlineScores.random_name()
		_name_edit.text = nick
	save.set_setting("nickname", nick)
	var s := online_score()
	_board_status.text = "Wird eingetragen …"
	online.submit(nick, s.score, s.meta)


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
