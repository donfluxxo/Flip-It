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


# --- Fortschritt: Aura-Konto, freigekaufte Level, Quote ------------------------

## Aura-Konto über alle Sitzungen. Fails ziehen ab, aber nie unter 0.
func aura() -> int:
	return int(_cfg.get_value("profile", "aura", 0))


func add_aura(delta: int) -> int:
	var a := maxi(0, aura() + delta)
	_cfg.set_value("profile", "aura", a)
	_cfg.save(path)
	return a


func is_unlocked(level: int) -> bool:
	return level == 0 or level in _unlocked()


func _unlocked() -> Array:
	return _cfg.get_value("profile", "unlocked", [])


## Das nächste gesperrte Level (der Reihe nach) oder -1, wenn alles frei ist.
func next_locked(level_count: int) -> int:
	for i in level_count:
		if not is_unlocked(i):
			return i
	return -1


## Kauft ein Level frei, wenn es das nächste gesperrte ist und das Konto reicht.
func buy(level: int, cost: int, level_count: int) -> bool:
	if level != next_locked(level_count) or aura() < cost:
		return false
	var u := _unlocked().duplicate()
	u.append(level)
	_cfg.set_value("profile", "unlocked", u)
	_cfg.set_value("profile", "aura", aura() - cost)
	_cfg.save(path)
	return true


## Quote je Modus: erfolgreiche Würfe (stehend oder Deckel) durch alle Würfe.
func add_throw(difficulty: int, success: bool) -> void:
	var key: String = "stats_" + LandingJudge.DIFFICULTY_KEYS[difficulty]
	_cfg.set_value(key, "throws", int(_cfg.get_value(key, "throws", 0)) + 1)
	if success:
		_cfg.set_value(key, "hits", int(_cfg.get_value(key, "hits", 0)) + 1)
	_cfg.save(path)


func quote(difficulty: int) -> Dictionary:
	var key: String = "stats_" + LandingJudge.DIFFICULTY_KEYS[difficulty]
	var t := int(_cfg.get_value(key, "throws", 0))
	var h := int(_cfg.get_value(key, "hits", 0))
	return {"throws": t, "hits": h, "percent": 100.0 * h / t if t > 0 else 0.0}


func get_setting(key: String, default_value: Variant) -> Variant:
	return _cfg.get_value("settings", key, default_value)


func set_setting(key: String, value: Variant) -> void:
	_cfg.set_value("settings", key, value)
	_cfg.save(path)


## Löscht Rekorde und Fortschritt, behält aber Einstellungen (Modus, Ton, Musik).
func clear() -> void:
	var keep := {}
	if _cfg.has_section("settings"):
		for k in _cfg.get_section_keys("settings"):
			keep[k] = _cfg.get_value("settings", k)
	_cfg.clear()
	for k in keep:
		_cfg.set_value("settings", k, keep[k])
	_cfg.save(path)
