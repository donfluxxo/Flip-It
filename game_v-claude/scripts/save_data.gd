class_name SaveData
extends RefCounted
## Rekorde und Einstellungen in user:// (ConfigFile). Ein Eintrag pro Level und Schwierigkeit.

var path := "user://flip_it_claude.cfg"
var _cfg := ConfigFile.new()


func _init(file_path := "") -> void:
	if file_path != "":
		path = file_path
	_cfg.load(path)  # Fehlt die Datei, bleibt alles leer.


func _section(level: int, difficulty: int) -> String:
	return "level_%d_%s" % [level, LandingJudge.DIFFICULTY_KEYS[difficulty]]


func best(level: int, difficulty: int) -> Dictionary:
	var s := _section(level, difficulty)
	return {
		"best_throw": _cfg.get_value(s, "best_throw", 0),
		"most_flips": _cfg.get_value(s, "most_flips", 0),
		"wins": _cfg.get_value(s, "wins", 0),
		"megas": _cfg.get_value(s, "megas", 0),
	}


## Highscore eines Modus: Summe der besten Würfe aller Level.
func highscore(difficulty: int, level_count: int) -> int:
	var total := 0
	for i in level_count:
		total += int(best(i, difficulty).best_throw)
	return total


## Trägt einen gewerteten Erfolg ein. Rückgabe: Liste der gebrochenen Rekorde ("throw", "flips").
func record_win(level: int, difficulty: int, throw_aura: int, flips: int, mega: bool) -> Array:
	var s := _section(level, difficulty)
	var b := best(level, difficulty)
	var broken := []
	if throw_aura > b.best_throw:
		_cfg.set_value(s, "best_throw", throw_aura)
		broken.append("throw")
	if flips > b.most_flips:
		_cfg.set_value(s, "most_flips", flips)
		if b.most_flips > 0:
			broken.append("flips")
	_cfg.set_value(s, "megas" if mega else "wins", (b.megas if mega else b.wins) + 1)
	_cfg.save(path)
	return broken


func get_setting(key: String, default_value: Variant) -> Variant:
	return _cfg.get_value("settings", key, default_value)


func set_setting(key: String, value: Variant) -> void:
	_cfg.set_value("settings", key, value)
	_cfg.save(path)


func clear() -> void:
	_cfg.clear()
	_cfg.save(path)
