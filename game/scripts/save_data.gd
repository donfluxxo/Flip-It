class_name SaveData
extends RefCounted
## Rekorde und Einstellungen in user:// (ConfigFile). Ein Eintrag pro Level und Schwierigkeit.
## Mit Konto wird der Fortschritt (alles außer Einstellungen und Sitzung) zusätzlich online
## gesichert, siehe Account. Jede Fortschrittsänderung meldet sich über `changed`.

signal changed

var path := "user://flip_it_claude.cfg"
var _cfg := ConfigFile.new()
## Sektionen, die nicht zum Fortschritt gehören und nie hochgeladen werden.
const LOCAL_SECTIONS := ["settings", "account"]
## Ab Version 2 kostet Freischalten keine Aura mehr.
const VERSION := 2


func _init(file_path := "") -> void:
	if file_path != "":
		path = file_path
	_cfg.load(path)  # Fehlt die Datei, bleibt alles leer.
	_migrate()


## Version 1 hat Aura fürs Freikaufen abgezogen. Wer schon Level gekauft hat, bekommt sie zurück.
func _migrate() -> void:
	if int(_cfg.get_value("profile", "version", 1)) >= VERSION:
		return
	var defs := Levels.all()
	var refund := 0
	for i in _unlocked():
		if i >= 0 and i < defs.size():
			refund += int(defs[i].get("cost", 0))
	_cfg.set_value("profile", "version", VERSION)
	if refund > 0:
		_cfg.set_value("profile", "aura", aura() + refund)
	if refund > 0 or FileAccess.file_exists(path):
		_cfg.save(path)


func _commit() -> void:
	_cfg.save(path)
	changed.emit()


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
	_commit()
	return broken


# --- Fortschritt: Aura-Konto, freigekaufte Level, Quote ------------------------

## Aura-Konto über alle Sitzungen. Fails ziehen ab, aber nie unter 0.
func aura() -> int:
	return int(_cfg.get_value("profile", "aura", 0))


func add_aura(delta: int) -> int:
	var a := maxi(0, aura() + delta)
	_cfg.set_value("profile", "aura", a)
	_commit()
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


## Wurde das Level in irgendeinem Modus schon einmal geschafft?
func has_won(level: int) -> bool:
	for d in LandingJudge.DIFFICULTY_KEYS.size():
		var b := best(level, d)
		if int(b.wins) + int(b.megas) > 0:
			return true
	return false


## Warum ein Level (noch) zu ist: "" = frei oder jetzt freischaltbar, "order" = ein anderes ist
## zuerst dran, "previous" = das Level davor ist noch nicht geschafft, "aura" = Konto zu klein.
func unlock_block(level: int, cost: int, level_count: int) -> String:
	if is_unlocked(level):
		return ""
	if level != next_locked(level_count):
		return "order"
	if not has_won(level - 1):
		return "previous"
	if aura() < cost:
		return "aura"
	return ""


## Schaltet das nächste Level frei. Die Aura ist nur eine Schwelle und wird nicht abgezogen;
## außerdem muss das Level davor geschafft sein.
func unlock(level: int, cost: int, level_count: int) -> bool:
	if is_unlocked(level) or unlock_block(level, cost, level_count) != "":
		return false
	var u := _unlocked().duplicate()
	u.append(level)
	_cfg.set_value("profile", "unlocked", u)
	_commit()
	return true


## Schaltet alles frei, wofür die Bedingungen erfüllt sind, der Reihe nach. Wird nach jedem Wurf,
## beim Öffnen des Menüs und nach dem Laden eines Online-Stands aufgerufen; niemand muss tippen.
## Rückgabe: die neu freigeschalteten Level.
func auto_unlock(level_defs: Array) -> Array:
	var fresh := []
	var n := next_locked(level_defs.size())
	while n != -1 and unlock(n, int(level_defs[n].get("cost", 0)), level_defs.size()):
		fresh.append(n)
		n = next_locked(level_defs.size())
	return fresh


## Quote je Modus: erfolgreiche Würfe (stehend oder Deckel) durch alle Würfe.
func add_throw(difficulty: int, success: bool) -> void:
	var key: String = "stats_" + LandingJudge.DIFFICULTY_KEYS[difficulty]
	_cfg.set_value(key, "throws", int(_cfg.get_value(key, "throws", 0)) + 1)
	if success:
		_cfg.set_value(key, "hits", int(_cfg.get_value(key, "hits", 0)) + 1)
	_commit()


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


## Löscht Rekorde und Fortschritt, behält aber Einstellungen (Modus, Ton, Musik) und die Anmeldung.
func clear() -> void:
	var keep := {}
	for sec in LOCAL_SECTIONS:
		if _cfg.has_section(sec):
			for k in _cfg.get_section_keys(sec):
				keep[[sec, k]] = _cfg.get_value(sec, k)
	_cfg.clear()
	for sk in keep:
		_cfg.set_value(sk[0], sk[1], keep[sk])
	_cfg.set_value("profile", "version", VERSION)
	_commit()


# --- Konto: Sitzung und Online-Spielstand --------------------------------------

func get_account(key: String, default_value: Variant) -> Variant:
	return _cfg.get_value("account", key, default_value)


func set_account(key: String, value: Variant) -> void:
	_cfg.set_value("account", key, value)
	_cfg.save(path)


func clear_account() -> void:
	if _cfg.has_section("account"):
		_cfg.erase_section("account")
	_cfg.save(path)


## Fortschritt als JSON-taugliches Dictionary: {Sektion: {Schlüssel: Wert}}.
func to_dict() -> Dictionary:
	var out := {}
	for sec in _cfg.get_sections():
		if sec in LOCAL_SECTIONS:
			continue
		var d := {}
		for k in _cfg.get_section_keys(sec):
			d[k] = _cfg.get_value(sec, k)
		out[sec] = d
	return out


## Führt einen Online-Spielstand mit dem lokalen zusammen, ohne etwas zu verlieren:
## Zahlen nehmen das Maximum, freigeschaltete Level die Vereinigung. Die Quote kommt als Paar
## (Würfe, Treffer) aus dem Stand mit mehr Würfen. Rückgabe: ob sich lokal etwas geändert hat.
func merge(remote: Dictionary) -> bool:
	var before := JSON.stringify(to_dict())
	for sec in remote:
		if sec in LOCAL_SECTIONS or typeof(remote[sec]) != TYPE_DICTIONARY:
			continue
		var r: Dictionary = remote[sec]
		if str(sec).begins_with("stats_"):
			if int(r.get("throws", 0)) > int(_cfg.get_value(sec, "throws", 0)):
				_cfg.set_value(sec, "throws", int(r.get("throws", 0)))
				_cfg.set_value(sec, "hits", int(r.get("hits", 0)))
			continue
		for k in r:
			var v: Variant = r[k]
			if sec == "profile" and k == "unlocked":
				var u: Array = _unlocked().duplicate()
				if typeof(v) == TYPE_ARRAY:
					for i in v:
						if not int(i) in u:
							u.append(int(i))
				u.sort()
				_cfg.set_value(sec, k, u)
			elif typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
				# JSON liefert Zahlen als float; gespeichert wird ganzzahlig.
				_cfg.set_value(sec, k, maxi(int(v), int(_cfg.get_value(sec, k, 0))))
	_cfg.set_value("profile", "version", VERSION)
	var differs := JSON.stringify(to_dict()) != before
	_cfg.save(path)
	return differs
