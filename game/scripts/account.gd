class_name Account
extends Node
## Freiwilliges Spielerkonto über SilentWolf Player Auth (Name + Passwort, keine E-Mail).
## Mit Konto wird der Fortschritt online gesichert und der beste Highscore automatisch in die
## Bestenliste eingetragen. Ohne Konto läuft alles wie vorher nur lokal.
##
## Die Sitzung bleibt über "Angemeldet bleiben" (lookup + validator) im Spielstand, damit man nach
## ein paar Tagen ohne neues Einloggen weiterspielt. Das Passwort wird nie gespeichert.

signal state_changed
signal message(text: String)

## Wie lange "Angemeldet bleiben" gilt.
const REMEMBER_DAYS := 90
## Fortschritt wird gesammelt hochgeladen, nicht nach jedem Wurf.
const PUSH_DELAY := 3.0

var online: OnlineScores
var save: SaveData
var level_count := 0
var username := ""
var busy := false
var _access_token := ""
var _id_token := ""
var _push_timer: Timer
var _after_register := false
## Erst wenn der Online-Stand sicher geladen und zusammengeführt ist, darf hochgeladen werden.
## Sonst würde ein leerer lokaler Stand (neues Gerät, gelöschte Browserdaten) den Online-Stand
## überschreiben. Genau das ist im ersten Live-Test passiert.
var synced := false
var _pull_tries := 0
const PULL_RETRY := 15.0
const PULL_MAX_TRIES := 6
var _pull_timer: Timer


func _init(online_scores: OnlineScores, save_data: SaveData, levels: int) -> void:
	online = online_scores
	save = save_data
	level_count = levels


func _ready() -> void:
	_push_timer = Timer.new()
	_push_timer.one_shot = true
	_push_timer.wait_time = PUSH_DELAY
	_push_timer.timeout.connect(push)
	add_child(_push_timer)
	_pull_timer = Timer.new()
	_pull_timer.one_shot = true
	_pull_timer.wait_time = PULL_RETRY
	_pull_timer.timeout.connect(pull)
	add_child(_pull_timer)
	save.changed.connect(_on_save_changed)
	auto_login()


func available() -> bool:
	return online != null and online.available()


func logged_in() -> bool:
	return username != ""


# --- Anfragen bauen (ohne Netz testbar) ----------------------------------------

func _headers() -> PackedStringArray:
	var h := online._headers(true)
	if _id_token != "":
		h.append("x-sw-id-token: " + _id_token)
	if _access_token != "":
		h.append("x-sw-access-token: " + _access_token)
	return h


func build_register(player_name: String, password: String) -> Dictionary:
	var payload := {"game_id": online.game_id, "player_name": player_name, "password": password, "confirm_password": password}
	return {"url": OnlineScores.API + "/create_new_player", "headers": _headers(), "body": JSON.stringify(payload)}


func build_login(player_name: String, password: String) -> Dictionary:
	var payload := {"game_id": online.game_id, "username": player_name, "password": password,
		"remember_me": "true", "remember_me_expires_in": str(REMEMBER_DAYS)}
	return {"url": OnlineScores.API + "/login_player", "headers": _headers(), "body": JSON.stringify(payload)}


func build_validate(lookup: String, validator: String) -> Dictionary:
	var payload := {"game_id": online.game_id, "lookup": lookup, "validator": validator}
	return {"url": OnlineScores.API + "/validate_remember_me", "headers": _headers(), "body": JSON.stringify(payload)}


func build_pull() -> Dictionary:
	return {"url": "%s/get_player_data/%s/%s" % [OnlineScores.API, online.game_id, username.uri_encode()], "headers": _headers()}


## Wie im Plugin: Prüfsumme über Name, Spielstand als JSON-Text und Zeitstempel.
func build_push(data: Dictionary, timestamp: int) -> Dictionary:
	var payload := {"game_id": online.game_id, "player_name": username, "player_data": data, "overwrite": true}
	var h := _headers()
	h.append("x-sw-act-tmst: " + str(timestamp))
	h.append("x-sw-act-dig: " + (username + JSON.stringify(data) + str(timestamp)).md5_text())
	return {"url": OnlineScores.API + "/push_player_data", "headers": h, "body": JSON.stringify(payload)}


## Prüft Name und Passwort vor dem Senden, damit Fehler gleich auf Deutsch kommen.
## Namen nur aus a–z, 0–9, _ und -: Umlaute und Sonderzeichen machen beim Server Ärger.
## Passwortregeln wie bei SilentWolf: ab 8 Zeichen, Groß- und Kleinbuchstaben und eine Ziffer.
static func check_input(player_name: String, password: String) -> String:
	if player_name.length() < 3 or player_name.length() > 16:
		return "Name: 3 bis 16 Zeichen"
	var name_rx := RegEx.create_from_string("^[A-Za-z0-9_-]+$")
	if name_rx.search(player_name) == null:
		return "Name: nur Buchstaben ohne Umlaute, Ziffern, _ und -"
	if password.length() < 8:
		return "Passwort: mindestens 8 Zeichen"
	for rule in [["[a-z]", "einen Kleinbuchstaben"], ["[A-Z]", "einen Großbuchstaben"], ["[0-9]", "eine Ziffer"]]:
		if RegEx.create_from_string(rule[0]).search(password) == null:
			return "Passwort braucht %s" % rule[1]
	return ""


## Antwort lesen: {ok, data, error}. SilentWolf meldet Fehler mal per Statuscode, mal per success=false.
static func parse_response(result: int, code: int, body: String) -> Dictionary:
	if result != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "data": {}, "error": "Keine Verbindung"}
	var json := JSON.new()
	var data: Variant = json.data if json.parse(body) == OK else null
	if typeof(data) != TYPE_DICTIONARY:
		return {"ok": false, "data": {}, "error": "Server antwortet komisch (%d)" % code}
	if code != 200 or not data.get("success", false):
		return {"ok": false, "data": data, "error": translate_error(str(data.get("error", "Fehler %d" % code)))}
	return {"ok": true, "data": data, "error": ""}


## Bekannte Fehler auf Deutsch. Alles andere kommt mit dem Originaltext, damit man es melden kann.
static func translate_error(text: String) -> String:
	var t := text.to_lower()
	if "not confirmed" in t:
		return "Konto noch nicht bestätigt (im SilentWolf-Dashboard E-Mail-Bestätigung ausschalten)"
	if "does not exist" in t or "not found" in t or "no user" in t:
		return "Diesen Namen gibt es noch nicht. Erst „Neues Konto anlegen“."
	if "already" in t or "taken" in t or "exists" in t:
		return "Den Namen gibt es schon"
	if "incorrect username or password" in t or "wrong password" in t or "incorrect password" in t:
		return "Name oder Passwort falsch"
	if "password" in t and ("policy" in t or "conform" in t or "length" in t or "weak" in t):
		return "Passwort zu schwach: ab 8 Zeichen, Groß- und Kleinbuchstaben und eine Ziffer (%s)" % text
	return "Fehler vom Server: %s" % text


# --- Ablauf --------------------------------------------------------------------

func _send(r: Dictionary, callback: Callable, method := HTTPClient.METHOD_POST) -> void:
	var req := HTTPRequest.new()
	req.timeout = 12.0
	add_child(req)
	req.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray):
		req.queue_free()
		callback.call(parse_response(result, code, body.get_string_from_utf8())))
	var err: int
	if method == HTTPClient.METHOD_GET:
		err = req.request(r.url, r.headers)
	else:
		err = req.request(r.url, r.headers, method, r.body)
	if err != OK:
		req.queue_free()
		callback.call({"ok": false, "data": {}, "error": "Keine Verbindung"})


func _set_busy(on: bool) -> void:
	busy = on
	state_changed.emit()


func register(player_name: String, password: String) -> void:
	player_name = player_name.strip_edges()
	var problem := check_input(player_name, password)
	if problem != "":
		message.emit(problem)
		return
	_set_busy(true)
	message.emit("Konto wird angelegt …")
	_send(build_register(player_name, password), func(res: Dictionary):
		if not res.ok:
			_set_busy(false)
			message.emit("Konto anlegen fehlgeschlagen: " + res.error)
			return
		_after_register = true
		login(player_name, password))


func login(player_name: String, password: String) -> void:
	player_name = player_name.strip_edges()
	if player_name == "" or password == "":
		message.emit("Name und Passwort eingeben")
		return
	_set_busy(true)
	message.emit("Anmelden …")
	_send(build_login(player_name, password), func(res: Dictionary):
		var fresh := _after_register
		_after_register = false
		if not res.ok:
			_set_busy(false)
			message.emit(("Konto angelegt, aber Anmelden fehlgeschlagen: " if fresh else "") + res.error)
			return
		var d: Dictionary = res.data
		_access_token = str(d.get("swtoken", ""))
		_id_token = str(d.get("swidtoken", ""))
		if d.has("lookup") and d.has("validator"):
			save.set_account("lookup", str(d.lookup))
			save.set_account("validator", str(d.validator))
		_logged_in(str(d.get("player_name", player_name))))


## Gespeicherte Sitzung prüfen. Klappt es nicht (abgelaufen, offline), bleibt man einfach Gast.
func auto_login() -> void:
	var lookup := str(save.get_account("lookup", ""))
	var validator := str(save.get_account("validator", ""))
	if not available() or lookup == "" or validator == "":
		return
	_set_busy(true)
	_send(build_validate(lookup, validator), func(res: Dictionary):
		if not res.ok:
			_set_busy(false)
			# Nur bei klarer Absage vergessen; offline bleibt die Sitzung für den nächsten Start.
			if not res.data.is_empty():
				save.clear_account()
			return
		_access_token = str(res.data.get("swtoken", ""))
		_id_token = str(res.data.get("swidtoken", ""))
		_logged_in(str(res.data.get("player_name", save.get_account("name", "")))))


func _logged_in(player_name: String) -> void:
	username = player_name
	synced = false
	_pull_tries = 0
	save.set_account("name", username)
	message.emit("Angemeldet als %s" % username)
	pull()


func logout() -> void:
	_push_timer.stop()
	_pull_timer.stop()
	synced = false
	username = ""
	_access_token = ""
	_id_token = ""
	save.clear_account()
	busy = false
	message.emit("Abgemeldet. Dein Fortschritt bleibt auf diesem Gerät.")
	state_changed.emit()


## Online-Spielstand holen, mit dem lokalen zusammenführen und erst dann das Ergebnis zurückschreiben.
func pull() -> void:
	if not logged_in():
		return
	_pull_tries += 1
	_set_busy(true)
	_send(build_pull(), on_pull, HTTPClient.METHOD_GET)


## Antwort auf get_player_data. Öffentlich, damit Tests sie ohne Netz durchspielen können.
func on_pull(res: Dictionary) -> void:
	_set_busy(false)
	if not logged_in():
		return
	var outcome := read_player_data(res)
	if outcome.state == "error":
		# Nicht hochladen. Später nochmal versuchen; bis dahin bleibt der Online-Stand unangetastet.
		message.emit("Online-Fortschritt konnte nicht geladen werden (%s). Neuer Versuch gleich." % res.error)
		if _pull_tries < PULL_MAX_TRIES:
			_pull_timer.start()
		return
	if outcome.state == "data" and save.merge(outcome.data):
		message.emit("Fortschritt geladen")
	synced = true
	state_changed.emit()
	push()


## Was get_player_data geliefert hat: "data" (Spielstand), "empty" (Konto hat noch keinen) oder
## "error" (Verbindung, Server, unklare Antwort). Spielstände kommen je nach Server als
## Dictionary oder als JSON-Text.
static func read_player_data(res: Dictionary) -> Dictionary:
	if not res.ok:
		var err := str(res.get("data", {}).get("error", "")).to_lower()
		if "no player data" in err or "no data" in err:
			return {"state": "empty", "data": {}}
		return {"state": "error", "data": {}}
	var raw: Variant = res.data.get("player_data")
	if typeof(raw) == TYPE_STRING and str(raw) != "":
		var json := JSON.new()
		raw = json.data if json.parse(raw) == OK else 0
	if typeof(raw) == TYPE_DICTIONARY:
		return {"state": "data" if not raw.is_empty() else "empty", "data": raw}
	if raw == null:
		return {"state": "empty", "data": {}}
	return {"state": "error", "data": {}}


func _on_save_changed() -> void:
	if logged_in() and synced:
		_push_timer.start()


## Lädt den lokalen Stand hoch. Rückgabe: ob gesendet wurde (nur nach erfolgreichem Laden).
func push() -> bool:
	if not logged_in() or not synced:
		return false
	var now := Time.get_unix_time_from_system()
	var ts := int(round((now - floorf(now)) * 1000.0))
	_send(build_push(save.to_dict(), ts), func(res: Dictionary):
		if not res.ok:
			message.emit("Online speichern fehlgeschlagen (%s)" % res.error)
		submit_best())
	return true


## Bester Highscore über alle Modi, mit Modus als Zusatzinfo.
func best_score() -> Dictionary:
	var best := {"score": 0, "difficulty": 0}
	for d in LandingJudge.DIFFICULTY_KEYS.size():
		var s := save.highscore(d, level_count)
		if s > best.score:
			best = {"score": s, "difficulty": d}
	var q := save.quote(best.difficulty)
	return {"score": best.score, "meta": {"mode": LandingJudge.DIFFICULTY_NAMES[best.difficulty], "quote": roundi(q.percent), "throws": q.throws}}


## Trägt den Highscore automatisch ein, aber nur wenn er besser ist als der zuletzt eingetragene.
func submit_best() -> void:
	if not logged_in():
		return
	var b := best_score()
	if b.score <= int(save.get_account("submitted", 0)):
		return
	save.set_account("submitted", b.score)
	online.submit(username, b.score, b.meta)
