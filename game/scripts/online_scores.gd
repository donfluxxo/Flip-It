class_name OnlineScores
extends Node
## Online-Bestenliste über SilentWolf (https://silentwolf.com). Ansehen kann jeder, eintragen nur
## mit Konto (siehe Account): dann geht der beste Highscore automatisch unter dem Kontonamen rein.
## Schlanker eigener Client statt des ganzen Plugins: nur Score eintragen und Top-Liste holen.
## Zugangsdaten liegen in res://secrets/silentwolf.cfg (nicht im Git-Repo, siehe README).
## Fehlt die Datei, ist die Bestenliste einfach ausgeblendet.
##
## Achtung: In einem Web-Build ist der Key immer auslesbar. SilentWolf ist dafür gebaut, schützt
## aber nicht vor gefälschten Scores. Für ein Hobby-Projekt reicht das.

signal scores_loaded(entries: Array)
signal submitted(ok: bool)
signal failed(message: String)

const CONFIG_PATH := "res://secrets/silentwolf.cfg"
const API := "https://api.silentwolf.com"
const BOARD := "main"
## Wird als Plugin-Version mitgeschickt; die API verlangt den Header.
const CLIENT_VERSION := "0.9.7"

var api_key := ""
var game_id := ""
var _get: HTTPRequest
var _post: HTTPRequest


func _ready() -> void:
	load_config(CONFIG_PATH)
	_get = HTTPRequest.new()
	_post = HTTPRequest.new()
	_get.timeout = 10.0
	_post.timeout = 10.0
	add_child(_get)
	add_child(_post)
	_get.request_completed.connect(_on_get_done)
	_post.request_completed.connect(_on_post_done)


func load_config(path: String) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	api_key = str(cfg.get_value("silentwolf", "api_key", ""))
	game_id = str(cfg.get_value("silentwolf", "game_id", ""))


func available() -> bool:
	return api_key != "" and game_id != ""


func _headers(json := false) -> PackedStringArray:
	var h := PackedStringArray()
	if json:
		h.append("Content-Type: application/json")
	h.append("x-api-key: " + api_key)
	h.append("x-sw-game-id: " + game_id)
	h.append("x-sw-plugin-version: " + CLIENT_VERSION)
	h.append("x-sw-godot-version: " + Engine.get_version_info().string)
	return h


## Baut die Anfrage wie das offizielle Plugin, inklusive Prüfsumme über Name, Score und Zeitstempel.
func build_submit(player_name: String, score: int, metadata: Dictionary, timestamp: int, score_id: String) -> Dictionary:
	var payload := {
		"score_id": score_id,
		"player_name": player_name,
		"game_id": game_id,
		"score": score,
		"ldboard_name": BOARD,
		"metadata": metadata,
	}
	var headers := _headers(true)
	headers.append("x-sw-act-tmst: " + str(timestamp))
	headers.append("x-sw-act-dig: " + (player_name + str(score) + str(timestamp)).md5_text())
	return {"url": API + "/save_score", "headers": headers, "body": JSON.stringify(payload)}


func build_fetch(maximum: int) -> Dictionary:
	return {"url": "%s/get_scores/%s?max=%d&ldboard_name=%s&period_offset=0" % [API, game_id, maximum, BOARD], "headers": _headers()}


## Antwort von get_scores in eine schlichte Liste übersetzen.
static func parse_scores(body: String) -> Array:
	var json := JSON.new()
	if json.parse(body) != OK:
		return []
	var data: Variant = json.data
	if typeof(data) != TYPE_DICTIONARY or not data.get("success", false):
		return []
	var out := []
	for s in data.get("top_scores", []):
		if typeof(s) != TYPE_DICTIONARY:
			continue
		# Die API liefert Kurzschlüssel (pn = Name, s = Score, md = Metadaten), wie das
		# offizielle Plugin in translate_score_fields. Die Langform wird zusätzlich akzeptiert.
		var raw_meta: Variant = s.get("md", s.get("metadata", {}))
		if typeof(raw_meta) == TYPE_STRING:
			raw_meta = JSON.parse_string(raw_meta)
		var meta: Dictionary = raw_meta if typeof(raw_meta) == TYPE_DICTIONARY else {}
		var name := str(s.get("pn", s.get("player_name", "?")))
		var score := int(float(str(s.get("s", s.get("score", 0)))))
		out.append({"name": name, "score": score, "meta": meta})
	return out


## Pro Spieler nur der beste Eintrag. Die Liste kommt absteigend sortiert, also zählt der erste.
static func best_per_player(entries: Array, limit := 10) -> Array:
	var seen := {}
	var out := []
	for e in entries:
		var key := str(e.name).to_lower()
		if seen.has(key):
			continue
		seen[key] = true
		out.append(e)
		if out.size() >= limit:
			break
	return out


func fetch(maximum := 10) -> void:
	if not available():
		failed.emit("Bestenliste nicht eingerichtet")
		return
	var r := build_fetch(maximum)
	_get.cancel_request()
	if _get.request(r.url, r.headers) != OK:
		failed.emit("Keine Verbindung")


func submit(player_name: String, score: int, metadata: Dictionary) -> void:
	if not available():
		failed.emit("Bestenliste nicht eingerichtet")
		return
	# Zeitstempel wie im Plugin: Millisekunden-Anteil der aktuellen Sekunde.
	var now := Time.get_unix_time_from_system()
	var ts := int(round((now - floorf(now)) * 1000.0))
	var r := build_submit(player_name, score, metadata, ts, _uuid())
	_post.cancel_request()
	if _post.request(r.url, r.headers, HTTPClient.METHOD_POST, r.body) != OK:
		failed.emit("Keine Verbindung")


func _on_get_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		failed.emit("Bestenliste nicht erreichbar (%d)" % code)
		return
	scores_loaded.emit(parse_scores(body.get_string_from_utf8()))


func _on_post_done(result: int, code: int, _h: PackedStringArray, _body: PackedByteArray) -> void:
	var ok := result == HTTPRequest.RESULT_SUCCESS and code == 200
	submitted.emit(ok)
	if not ok:
		failed.emit("Eintragen fehlgeschlagen (%d)" % code)


static func _uuid() -> String:
	var b := PackedByteArray()
	for i in 16:
		b.append(randi() % 256)
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	var h := b.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]

