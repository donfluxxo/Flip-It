class_name Flavor
extends RefCounted
## Sprüche und Aura-Punkte. Reine Texte, keine Spiellogik: Die Wertung kommt vom LandingJudge.
## Annahme: Internet-Slang Stand Ende 2026 (Aura, Skill Issue, Cooked, Locked in ...). Leicht austauschbar.

const AURA_WIN := 500
const AURA_MEGA := 2000

const WIN_LINES := [
	"Main Character Energy.",
	"Locked in.",
	"Physik-Abi bestanden.",
	"Sauber. Einfach sauber.",
	"Die Flasche respektiert dich.",
	"Das ist ein W.",
	"Clip das bitte jemand.",
	"Goated.",
]

const MEGA_LINES := [
	"Absolute Cinema.",
	"Das glaubt dir keiner.",
	"Isaac Newton ist verwirrt.",
	"Ehrenrunde für die Flasche.",
	"Unendlich Aura. Rechnerisch.",
	"Die Flasche hat jetzt Fans.",
]

## Pro Fail-Grund: Aura-Abzug und passende Sprüche.
const FAIL := {
	"Umgefallen": [-200, ["Skill Issue.", "Die Flasche hat aufgegeben.", "Gravity said no.", "Hingelegt. Wie ein Sonntag.", "Bro ist cooked."]],
	"Daneben": [-150, ["Knapp daneben ist auch vorbei.", "Richtige Idee, falscher Ort.", "Fast. Also nein."]],
	"Zu wenig Drehung": [-100, ["Das war Abstellen, kein Flip.", "Hat nur gekuschelt.", "Wo Flip, Bro?"]],
	"Aus dem Bild": [-300, ["Ab in den Orbit.", "Flasche hat das Spiel verlassen.", "NASA hat angerufen."]],
	"Zu lange unterwegs": [-50, ["Bro denkt noch nach.", "Die Flasche lädt noch.", "Entscheid dich mal."]],
}

## Bonus ab dem zweiten Flip, wächst quadratisch: 2 -> 400, 3 -> 1200, 4 -> 2400 ...
const FLIP_BONUS := 400
const FLIP_NAMES := ["", "Flip", "Doppel-Flip", "Triple-Flip", "Quad-Flip", "Penta-Flip"]
## Einblendung im Flug, je Anzahl Flips.
const FLIP_CALLS := ["", "FLIP!", "DOPPEL!", "TRIPLE!", "QUAD!!", "UNREAL!!", "ILLEGAL!!!"]


static func flip_bonus(flips: int) -> int:
	if flips < 2:
		return 0
	return FLIP_BONUS * flips * (flips - 1) / 2


static func flip_name(flips: int) -> String:
	if flips < FLIP_NAMES.size():
		return FLIP_NAMES[flips]
	return "%d-fach-Flip" % flips


static func flip_call(flips: int) -> String:
	return FLIP_CALLS[mini(flips, FLIP_CALLS.size() - 1)]


const STREAK_LINES := {
	3: "3er-Serie. Locked in.",
	5: "5er-Serie. Unaufhaltsam.",
	10: "10er-Serie. Bitte geh raus und berühre Gras.",
}

var rng := RandomNumberGenerator.new()
var _last := ""


func _init(seed_value := 0) -> void:
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()


## Liefert {title, line, aura} für ein Ergebnis. streak = Siege in Folge inklusive diesem.
func for_result(state: LandingJudge.State, reason: String, streak: int, flips := 1) -> Dictionary:
	var aura := 0
	var title := ""
	var line := ""
	match state:
		LandingJudge.State.WIN:
			aura = AURA_WIN
			title = "+%d AURA" % aura
			line = _pick(WIN_LINES)
		LandingJudge.State.MEGA_WIN:
			aura = AURA_MEGA
			title = "+%d AURA" % aura
			line = "Auf dem Deckel! " + _pick(MEGA_LINES)
		_:
			var entry: Array = FAIL.get(reason, [-100, ["Hm."]])
			aura = entry[0]
			title = "%d AURA" % aura
			line = _pick(entry[1])
	if state != LandingJudge.State.FAIL and STREAK_LINES.has(streak):
		line = STREAK_LINES[streak]
	var bonus := 0
	if state != LandingJudge.State.FAIL:
		bonus = flip_bonus(flips)
		if bonus > 0:
			aura += bonus
			title = "+%d AURA" % aura
			line = "%s! +%d Bonus. %s" % [flip_name(flips), bonus, line]
	return {"title": title, "line": line, "aura": aura, "bonus": bonus}


func _pick(lines: Array) -> String:
	var line: String = lines[rng.randi_range(0, lines.size() - 1)]
	if line == _last and lines.size() > 1:
		line = lines[(lines.find(line) + 1) % lines.size()]
	_last = line
	return line


static func rank(aura: int) -> String:
	if aura <= -1000:
		return "NPC"
	if aura < 0:
		return "Lost"
	if aura < 1500:
		return "Normalo"
	if aura < 5000:
		return "Sigma"
	return "Final Boss"
