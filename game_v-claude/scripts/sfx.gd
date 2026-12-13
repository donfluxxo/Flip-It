class_name Sfx
extends Node
## Soundeffekte. Die Klänge sind synthetisch erzeugt (tools/make_sfx.py), keine fremden Samples.
## Statischer Zugriff, damit HUD, Menü und Spiel ohne Verdrahtung abspielen können.

const SOUNDS := {
	"tap": "res://audio/tap.wav",
	"grab": "res://audio/grab.wav",
	"throw": "res://audio/throw.wav",
	"thud": "res://audio/thud.wav",
	"slosh": "res://audio/slosh.wav",
	"flip": "res://audio/flip.wav",
	"win": "res://audio/win.wav",
	"mega": "res://audio/mega.wav",
	"fail": "res://audio/fail.wav",
	"record": "res://audio/record.wav",
}
const VOICES := 8

const MUSIC := "res://audio/music_loop.wav"
## Musik leiser als die Effekte, damit Plopp und Airhorn vorne bleiben.
const MUSIC_DB := -9.0

static var instance: Sfx
static var muted := false
static var music_muted := false

var music: AudioStreamPlayer

var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _headless := DisplayServer.get_name() == "headless"
var _next := 0
## Zuletzt gespielte Klänge, damit Tests sie prüfen können.
var history: Array[String] = []


func _ready() -> void:
	instance = self
	_ensure_bus("Music")
	_ensure_bus("Sfx")
	music = AudioStreamPlayer.new()
	music.stream = load(MUSIC)  # im Import als Schleife markiert
	music.bus = "Music"
	music.volume_db = MUSIC_DB
	add_child(music)
	if not _headless:
		music.play()
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), music_muted)
	for key in SOUNDS:
		_streams[key] = load(SOUNDS[key])
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_players.append(p)


static func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, "Master")


func _exit_tree() -> void:
	music.stop()
	music.stream = null
	for p in _players:
		p.stop()
		p.stream = null
	_streams.clear()
	if instance == self:
		instance = null


static func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if instance == null or not SOUNDS.has(sound):
		return
	instance.history.append(sound)
	if instance.history.size() > 32:
		instance.history.pop_front()
	# Headless (Tests) ohne echte Wiedergabe: der Dummy-Audiotreiber räumt Wiedergaben nie ab.
	if muted or instance._headless:
		return
	var p: AudioStreamPlayer = instance._players[instance._next]
	instance._next = (instance._next + 1) % VOICES
	p.stream = instance._streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


static func set_muted(on: bool) -> void:
	muted = on
	AudioServer.set_bus_mute(0, on)


static func set_music_muted(on: bool) -> void:
	music_muted = on
	var i := AudioServer.get_bus_index("Music")
	if i != -1:
		AudioServer.set_bus_mute(i, on)
