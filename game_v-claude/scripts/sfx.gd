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

static var instance: Sfx
static var muted := false

var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _headless := DisplayServer.get_name() == "headless"
var _next := 0
## Zuletzt gespielte Klänge, damit Tests sie prüfen können.
var history: Array[String] = []


func _ready() -> void:
	instance = self
	for key in SOUNDS:
		_streams[key] = load(SOUNDS[key])
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func _exit_tree() -> void:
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
