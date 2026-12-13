class_name Hud
extends CanvasLayer
## Minimaler HUD im Papier-Look: Level, Ziel, Versuche, Ergebnis, wenige Knöpfe.

signal reset_pressed
signal prev_pressed
signal next_pressed
signal debug_toggled(on: bool)
signal coupling_toggled(on: bool)
signal menu_pressed

var title: Label
var goal: Label
var stats: Label
var banner: Label
var banner_reason: Label
var debug_label: Label
var next_button: Button
var coupling_button: Button
var _debug_on := false
var _coupled := true


func _ready() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = make_theme()
	add_child(root)

	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 20
	top.offset_top = 18
	top.offset_right = -20
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	title = _label(30)
	goal = _label(19)
	stats = _label(19)
	top.add_child(title)
	top.add_child(goal)
	top.add_child(stats)

	debug_label = _label(15)
	debug_label.visible = false
	top.add_child(debug_label)

	banner = _label(64)
	banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.offset_top = 230
	banner.add_theme_constant_override("outline_size", 10)
	banner.add_theme_color_override("font_outline_color", BottleShape.PAPER)
	root.add_child(banner)
	banner_reason = _label(26)
	banner_reason.set_anchors_preset(Control.PRESET_TOP_WIDE)
	banner_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_reason.offset_top = 315
	banner_reason.offset_left = 24
	banner_reason.offset_right = -24
	root.add_child(banner_reason)

	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 16
	bar.offset_right = -16
	bar.offset_top = -70
	bar.offset_bottom = -14
	bar.add_theme_constant_override("separation", 10)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)
	bar.add_child(_button("Menü", menu_pressed.emit))
	bar.add_child(_button("<", prev_pressed.emit))
	bar.add_child(_button("Neu", reset_pressed.emit))
	next_button = _button(">", next_pressed.emit)
	bar.add_child(next_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spacer)
	# Debug (F3) ist nicht mehr im HUD, damit unten nur das Nötigste steht.
	coupling_button = _button("Wasser: an", _toggle_coupling)
	coupling_button.visible = false
	bar.add_child(coupling_button)
	show_result("", "", LandingJudge.State.READY)


func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(64, 52)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): Sfx.play("tap"))
	b.pressed.connect(callback)
	return b


static func make_theme() -> Theme:
	var t := Theme.new()
	t.set_color("font_color", "Label", BottleShape.OUTLINE)
	t.set_color("font_color", "Button", BottleShape.OUTLINE)
	t.set_color("font_hover_color", "Button", BottleShape.OUTLINE)
	t.set_color("font_pressed_color", "Button", BottleShape.OUTLINE)
	t.set_font_size("font_size", "Button", 22)
	for style_name in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = BottleShape.PAPER if style_name == "normal" else BottleShape.WATER.lightened(0.4)
		sb.border_color = BottleShape.OUTLINE
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		t.set_stylebox(style_name, "Button", sb)
	var off := StyleBoxFlat.new()
	off.bg_color = BottleShape.PAPER.darkened(0.04)
	off.border_color = Color(BottleShape.OUTLINE, 0.3)
	off.set_border_width_all(3)
	off.set_corner_radius_all(12)
	off.content_margin_left = 12
	off.content_margin_right = 12
	t.set_stylebox("disabled", "Button", off)
	# Eingabefeld (Nickname) im Papier-Look statt Godot-Grau.
	for style_name in ["normal", "focus"]:
		var le := StyleBoxFlat.new()
		le.bg_color = Color.WHITE
		le.border_color = BottleShape.OUTLINE if style_name == "normal" else Color("#3d7fa0")
		le.set_border_width_all(3)
		le.set_corner_radius_all(12)
		le.content_margin_left = 14
		le.content_margin_right = 14
		t.set_stylebox(style_name, "LineEdit", le)
	t.set_color("font_color", "LineEdit", BottleShape.OUTLINE)
	t.set_color("font_placeholder_color", "LineEdit", Color(BottleShape.OUTLINE, 0.4))
	t.set_color("caret_color", "LineEdit", BottleShape.OUTLINE)
	t.set_color("font_disabled_color", "Button", Color(BottleShape.OUTLINE, 0.4))
	return t


func set_level(index: int, total: int, def: Dictionary) -> void:
	title.text = "%d · %s" % [index + 1, def.name]
	goal.text = def.goal


var record_text := ""


## Nur das Wichtigste: Aura der Sitzung und der Rekord dieses Levels. Versuche & Co. stehen im Debug.
func set_stats(_attempts: int, _wins: int, _megas: int, aura: int) -> void:
	stats.text = "Aura %d%s" % [aura, record_text]


func set_record(best: Dictionary, _difficulty_name: String) -> void:
	record_text = "   ·   Rekord +%d" % best.best_throw if best.best_throw > 0 else ""


func show_result(text: String, line: String, state: LandingJudge.State) -> void:
	banner.text = text
	banner_reason.text = line
	match state:
		LandingJudge.State.WIN:
			banner.add_theme_color_override("font_color", Color("#3d7fa0"))
		LandingJudge.State.MEGA_WIN:
			banner.add_theme_color_override("font_color", Color("#c2703a"))
		_:
			banner.add_theme_color_override("font_color", BottleShape.OUTLINE)
	if text != "":
		# Kurzer Pop, damit das Ergebnis "einschlägt".
		banner.pivot_offset = banner.size * 0.5
		banner.scale = Vector2(1.5, 1.5)
		banner.rotation = deg_to_rad(-6.0 if state == LandingJudge.State.FAIL else 4.0)
		var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(banner, "scale", Vector2.ONE, 0.35)
		tw.parallel().tween_property(banner, "rotation", deg_to_rad(-2.0 if state == LandingJudge.State.FAIL else 0.0), 0.35)


## "+1 FLIP!" im Flug. Je mehr Flips, desto größer, wärmer und schiefer.
func pop_flip(flips: int) -> void:
	var l := _label(40 + 14 * mini(flips, 6))
	l.text = "+%d %s" % [flips, Flavor.flip_call(flips)]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = 150
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var hot := clampf((flips - 1) / 4.0, 0.0, 1.0)
	l.add_theme_color_override("font_color", Color("#3d7fa0").lerp(Color("#d9482b"), hot))
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", BottleShape.PAPER)
	$Root.add_child(l)
	await get_tree().process_frame
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2(0.4, 0.4)
	l.rotation = deg_to_rad((-1.0 if flips % 2 == 0 else 1.0) * (4.0 + 3.0 * flips))
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.25)
	tw.tween_interval(0.35)
	tw.tween_property(l, "offset_top", 90.0, 0.4)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


func set_debug_text(text: String) -> void:
	debug_label.text = text


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_toggle_debug()


func _toggle_debug() -> void:
	_debug_on = not _debug_on
	debug_label.visible = _debug_on
	coupling_button.visible = _debug_on
	debug_toggled.emit(_debug_on)


func _toggle_coupling() -> void:
	_coupled = not _coupled
	coupling_button.text = "Wasser: an" if _coupled else "Wasser: aus"
	coupling_toggled.emit(_coupled)
