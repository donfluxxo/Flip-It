# Progresslog

## 2026-12-11 · Codex · Meilenstein A für den ersten Spieltest

- Beide archivierten Markdown-Dokumente und alle sieben SVGs gesichtet. Im Ausgangsstand gab es ein Git-Repository mit README und Projektregeln. Die ursprünglichen Ideen bleiben als Archiv erhalten. Der [aktuelle Entwurf](../design/GAME_DESIGN.md) und das [Design-Changelog](../design/CHANGELOG.md) beschreiben die Auswahl für die Sandbox.
- Unter `game/` sind Bodenszene, Flaschenkollision, Federgriff für Maus/Touch und das Modell mit 24 Wassersamples vorbereitet. Messwerte, Reset und ein A/B-Schalter unterstützen den Spieltest. Die Standardintegration bleibt aktiv, der Wasser-Einfluss auf die Drehung gilt nur im freien Flug. Die Projektdatei legt donfluxxo im Editor an. [Einrichtung und Testablauf](SANDBOX.md)
- In temporären Projekten mit Godot 4.7.2 bestanden Wassertest und Szenentest. Beim gleichen Zug lag die maximale Drehgeschwindigkeit am Bauch bei 0,00 und am Hals bei 3,22 rad/s. Nach 24 freien Physikschritten lagen zwei Würfe mit gleichen Startgeschwindigkeiten bei 2,79 rad/s ohne und 2,29 rad/s mit Kopplung. Der Wassertest prüfte freien Fall, Seitenlage, Rotationsbewegung, Wandbegrenzung und Reset.
- Synthetische Eingaben prüften Greifen, Loslassen, zweiten Finger, Touch-Abbruch, Fokusverlust und HUD-Bedienung. Die Flasche kann auf dem Boden und auf dem Deckel stehen. Ein zusätzlicher Headless-Editorimport konnte im geschützten Prozess die Benutzerverzeichnisse bzw. Editoreinstellungen nicht beschreiben. Desktop-Editorbedienung durch donfluxxo, echter Touch, Mobilperformance und subjektives Wurfgefühl stehen aus.
- Übergabe an donfluxxo zum ersten Blick im Editor. Bis zu seinem Go ruht die weitere Arbeit. Danach zuerst sein Feedback zu Federweg, Nachschwingen und Wurfkontrolle aufnehmen.

## 2026-12-11 · Codex · Sichtbarer Standplatz beim Spielstart

- donfluxxo meldete, dass die Flasche vor dem ersten Griff aus dem Bild fiel. Im angelegten Godot-4.8-Projekt reproduziert. Bei der logischen Fensterhöhe von 648 px fiel die Flasche von y = 227 bis zum Boden bei y = 802. Dort hatte sie Kontakt, war aber außerhalb des Viewports.
- Die Projektdatei enthält nun die vorgesehene Basisauflösung von 540 × 960. Das Desktopfenster startet mit 360 × 640. Die Flasche beginnt auf Bodenhöhe und Reset verwendet denselben Standplatz. [Projektstart](SANDBOX.md)
- Regressionstest startet die konfigurierte Hauptszene und wartet vor dem ersten Griff drei simulierte Sekunden ohne Reset. In Godot 4.8 headless stand die Flasche dann mit zwei Kontaktpunkten sichtbar am Startplatz. Sandbox-Test mit simuliertem Maus-/Touchgriff sowie Wassertest bestanden. Visueller Spieltest im Editor und Hardware-Touch bleiben donfluxxo überlassen.

## 2026-12-11 · Codex · Wurfweite nach donfluxxos erstem Spieltest

- Die Feder führt schnelle Bewegungen mit einem richtungsabhängigen Zieltempo nach. Seitliche und vertikale Grenzen im Inspector erlauben, Wurfweite und Höhe getrennt abzustimmen. Der lokale Anker und das Loslassen bleiben physikalisch. Begründung und Parameter im [Designwiki](../design/GAME_DESIGN.md).
- Vergleich in Godot 4.8 bei 60 Physikschritten/s, gleiche Startposition und Geste. Ein Wischer am Bauch um 156 px nach rechts und 144 px nach oben in sechs Ticks ergab vorher 2.632 px/s beim Loslassen und nachher 371 px/s. Der erste Bodenkontakt liegt jetzt bei x = 452 im 540 px breiten Feld. Ein sanfter Zug um 18 px nach rechts und 48 px nach oben in 14 Ticks ergab in beiden Fassungen 237 px/s. Maus und synthetischer Touch lieferten mit den neuen Werten dieselben Ergebnisse.
- Der Szenentest enthält den schnellen Touchwurf als Regression. Mit dem alten Griff aus Git schlägt genau diese Prüfung fehl, mit dem neuen Griff besteht sie. Bei einem separaten Schwingversuch am Hals gelang nach dem Loslassen eine Drehung von 1,33 Umdrehungen bis zum Kontakt bei x = 382. Starkes Ausholen und ein langer Hebel können die Flasche weiterhin aus dem Bild tragen. Nächster Spieltest mit kurzen Daumenwischern und bewusstem Ausholen.

## 2026-12-11 · Codex · Wasserfläche aus simulierten Massensamples

- Die Flaschenfüllung erhält die 24 lokalen Samplepositionen aus dem vorhandenen Wassermodell. Ein CanvasItem-Shader zeichnet die geglättete Dichtekontur innerhalb des Flaschenbauchs. **Messwerte** legt die Samplepositionen darüber. [Aufnahmen aus der Sandbox](../design/GAME_DESIGN.md)
- Im Compatibility-Renderer von Godot 4.8 auf der Desktop-Radeon wurden Ruhe, Ausholen und freier Flug direkt aus der Szene gerendert und als Bilder geprüft. In allen drei Aufnahmen lag die blaue Fläche im Innenraum. Ihr sichtbarer Schwerpunkt lag jeweils weniger als 1,4 px vom Mittelwert der Samples entfernt. Ein frischer Projektimport sowie Wasser- und Szenentest bestanden. Leistung, Lesbarkeit und Griffgefühl auf dem echten Mobilgerät sind offen.

## 2026-12-11 · Codex · Zweite Abstimmung der Wurfweite

- donfluxxo meldete weiterhin zu viel Schwung. Beim Ausholen mit Griff am unteren Rand konnte die Flaschenmitte das Tempo des Ankers deutlich überschreiten. Federkraft und Drehmoment werden jetzt getrennt dosiert. [Parameter und Mechanik](../design/GAME_DESIGN.md)
- Vergleich in Godot 4.8 bei 60 Hz. Bei der gleichen Bewegung am unteren Rand sank die seitliche Flugstrecke nach dem Loslassen von 1.108 auf 231 logische Pixel. Ein steiler Zug am Bauch stieg über dem Loslasspunkt 207 statt 375 px. Beim sanften Zug blieb die Steighöhe bei 26 px. Beim Ausholen am Hals mit 14 Ticks Gegenbewegung gelangen 1,25 freie Umdrehungen.
- Neun Kombinationen aus drei Griffpunkten und drei Ausholgeschwindigkeiten getestet. Alle neun erreichten beim ersten Bodenkontakt das 540 px breite Spielfeld. Der neue Szenentest prüft den langen Hebel direkt und begrenzt den maximalen Weg auch vor dem ersten Kontakt.

## 2026-12-11 · Codex · Wiederholen und Vergleichen in der Sandbox

- Unter **Messwerte** bleiben seitliche Strecke und Höhe des letzten abgeschlossenen Wurfs stehen. Abbruch, erneutes Greifen und Reset beenden eine laufende Messung. Nach 0,4 s vollständig außerhalb des seitlichen oder unteren Bildrandes kehrt eine freie Flasche an den Start zurück. Hohe Würfe und gehaltene Flaschen bleiben spielbar.
- Headless geprüft mit Maus und synthetischem Touch, einschließlich Halten außerhalb, Loslassen, Rückkehr und erneutem Touchgriff. Wasser- und Szenentest bestanden. Daumenkomfort am echten Gerät bleibt offen.
- Der gemeinsame Desktop-Ordner wechselte während der Arbeit auf Claudes Branch. Ausgangspunkt für die Ergänzungen ist main bei `e044533`, die weitere Übergabe liegt im separaten Arbeitsverzeichnis `codex/wurfkontrolle`. [Testablauf](SANDBOX.md)

## 2026-12-11 · Claude Code · Unabhängige Variante in `game_v-claude/`

- donfluxxo wollte einen eigenen Aufschlag von Claude zur ganzen Vision, um ihn mit Codex' Sandbox zu vergleichen. Neues eigenständiges Godot-Projekt `game_v-claude/`, `game/` und der [gültige Entwurf](../design/GAME_DESIGN.md) blieben unverändert. Deshalb gibt es auch keinen Eintrag im Design-Changelog.
- Umgesetzt: weicher Griff-Constraint, Wasserpartikel mit zweiseitiger Wandimpuls-Kopplung, Landewertung mit Anti-Cheese-Regel, fünf Level (Boden, Tisch, Hocker, Wippe, Tisch mit 15 %), HUD im Papier-Look. Ansatz, Unterschiede und alle Annahmen: [Claude-Variante](CLAUDE_VARIANTE.md).
- Entscheidungen: Impuls nur aus der Relativgeschwindigkeit zur Wand, nicht aus Lagekorrekturen (sonst Explosion der leichten Flasche). Godots Standard-Dämpfung auf 0 gesetzt. Reset erzwingt den Zustand drei Ticks lang, weil der Kontaktlöser sonst alte Kontaktimpulse anwendet. Wippe mit Anschlägen statt `PinJoint2D`-Limit, das im Test nicht griff.
- Tests: Godot 4.8 stable headless unter Linux, `tests/run_tests.gd` 36 von 36 bestanden. Desktop-Editor, echtes Touch, Mobilperformance und Wurfgefühl sind ungetestet.
- Nächster Schritt: donfluxxo spielt beide Varianten an und entscheidet, ob zusammengeführt oder eine ausgewählt wird. Offene Tuningfragen stehen auf der Variantenseite.

## 2026-12-11 · Claude Code · Claude-Variante: weniger Schwung, mehr Witz

- donfluxxos Feedback nach dem Anspielen: Die Flasche fliegt zu leicht aus dem Bild, und das Spiel darf witziger sein (zum Beispiel „-Aura“ bei Fail).
- Schwung: Der Griff übernimmt höchstens 900 px/s Zeigertempo, das Kraftlimit sinkt von 14000 auf 9000. Unsichtbare Banden an den Seiten und knapp über dem Bild sind dazugekommen. Ein Abschneiden der Release-Geschwindigkeit habe ich verworfen, weil das Briefing keinen künstlichen Release-Eingriff will. Von 300 Zufallswürfen flogen vorher 36 % aus dem Bild, jetzt keiner. Die Siegquote auf dem Boden stieg von 1 % auf 3 %.
- Witz: Aura-System mit Sprüchen in `game_v-claude/scripts/flavor.gd`, Rang im HUD, Pop-Animation des Banners. Details auf der [Variantenseite](CLAUDE_VARIANTE.md).
- Tests: `run_tests.gd` 40 von 40 bestanden (Godot 4.8 headless). Ergänzt wurden der Banden-Test und der Spruch-Test. Der Handwurf-Test prüft jetzt mehrere Zufallswürfe statt eines festen Wurfs, weil feste Würfe nach Tuning-Änderungen nicht reproduzierbar bleiben. Wurfgefühl und echtes Touch prüft donfluxxo.

## 2026-12-11 · Claude Code · Claude-Variante: Flip-Bonus, Schwung neu abgestimmt

- Korrektur zum Eintrag davor: donfluxxo will keine Banden. Die Flasche darf aus dem Bild fliegen. Er will nur weniger mitgegebenen Schwung und weniger Empfindlichkeit, aber keine leichteren Landungen (er hatte alle Level nach einigen Versuchen geschafft). Die Banden sind entfernt.
- Schwung: Kraftlimit 5000, Zeigertempo höchstens 750 px/s mit stärkerer Glättung, Griff 2,6 Hz und Dämpfung 0,7. Harte Wischer geben jetzt etwa 600 px/s mit, egal wie schnell der Finger ist. Die Zufallswurf-Siegquote liegt mit etwa 1 % wieder auf dem Ausgangsniveau.
- Neu: Flip-Bonus. Im Flug wird jede volle Umdrehung eingeblendet (+1 FLIP!, +2 DOPPEL! …), mit steigendem Wackeln und Zoom über eine Effektkamera (`scripts/fx.gd`). Beim Landen gibt es ab zwei Flips Bonus-Aura. Details: [Variantenseite](CLAUDE_VARIANTE.md).
- Tests: 47 von 47 bestanden. Der Banden-Test ist durch einen Test der Wischer-Bremse ersetzt, neu sind Flip-Bonus und Einblendung. Wie sich die Effekte anfühlen, prüft donfluxxo.

## 2026-12-11 · Claude Code · Claude-Variante: Menü, Rekorde, Schwierigkeit, Wasserfläche

- donfluxxo hat eine Ideensammlung geschickt und mich die Reihenfolge entscheiden lassen. Jetzt umgesetzt habe ich, was das Spiel sofort runder macht und klein bleibt: Titel und Menü, Rekorde pro Level und Schwierigkeit, einstellbare Schwierigkeit (nur Wertung, nicht Physik) und Wasser als geglättete Fläche wie in den Konzeptskizzen. Sound, weitere Level, umfallende Objekte und der Computer-wirft-Modus stehen mit Einordnung im [Ideen-Backlog](../design/IDEEN.md).
- Neue Dateien: `scripts/menu.gd`, `scripts/save_data.gd`. Die Tests schreiben in eine eigene Speicherdatei und starten ohne Menü.
- Tests: 56 von 56 bestanden (Godot 4.8 headless), dazu gerenderte Screenshots unter xvfb geprüft. Performance der Wasserfläche auf dem Handy ist ungemessen.

## 2026-12-11 · Claude Code · Claude-Variante: Modi, Griff-Raster, Rogue, etwas leichter

- donfluxxo wollte es etwas leichter, aber nicht so, dass es immer klappt. Zusätzlich soll die Schwierigkeit mehr als nur die Wertung ändern, der Griff auf ein grobes Raster (~50 Punkte) einrasten und das bisherige Verhalten als Modus „Rogue“ bleiben.
- Umgesetzt: eine griffige Sohle (Drehdämpfung nur bei Kontakt, keine Aufrichthilfe), Toleranz Normal 15°, ein Raster mit 45 Griffpunkten und vier Modi mit gestaffelter Sohle, Raster und Wertung. Rogue entspricht dem ersten Stand. Tabelle und Messwerte: [Variantenseite](CLAUDE_VARIANTE.md).
- Verworfen nach Messung: Wasser-Auflösung je Modus (15/22/27 Partikel, trägeres Wasser). Die Streuung gleicher Würfe blieb gleich, und das Erfolgsfenster staffelte sich nicht sauber. Ebenfalls verworfen: tieferer Schwerpunkt und null Abprall, weil das Erfolgsfenster am Boden dadurch kleiner wurde. Neues Werkzeug `tests/spread_check.gd`.
- Tests: 59 von 59 bestanden. Touch mit dem Daumen testet donfluxxo.


## 2026-12-11 · Claude Code · Claude-Variante: Web-Export fürs Handy

- donfluxxo wollte einen Web-Export und eine Anleitung zum Testen auf dem Handy.
- Neu: Preset „Web“ ohne Threads (`game_v-claude/export_presets.cfg`), `build/` ist ignoriert. HUD-Knöpfe ohne Sonderzeichen, weil die Web-Schrift ☰ ◀ ↺ ▶ nicht kennt. Anleitung auf der [Variantenseite](CLAUDE_VARIANTE.md#web-export-und-handy-test).
- Ein Claude-Artifact als Link ging nicht, weil `.pck`-Dateien dort nicht ausgeliefert werden. GitHub Pages ist für das private Repo nicht aktiv. Das Zip liegt deshalb in den Projektdateien, zum Hochladen auf itch.io oder Netlify Drop.
- Geprüft: 59 von 59 Tests, Build lädt in Chromium mit Handy-Emulation, Touch-Wurf funktioniert. Echtes Handy ungetestet.

## 2026-12-11 · Claude Code · Claude-Variante: Sound, Highscore, weniger Text, Wasser-Shader

- donfluxxo testet auf itch.io und wollte als Polish: Sound (unbedingt), Highscores, weniger Infos (im Menü keine Modus-Beschreibungen), Ton-Schalter, Wasser so smooth wie in Codex' Version und nach Erfolg/Fail irgendwo tippen zum Neustart. Schriften bleiben wie sie sind (donfluxxo hat das zurückgenommen).
- Umgesetzt: zehn synthetische Klänge (`tools/make_sfx.py`, `scripts/sfx.gd`), „Ton: an/aus“ im Menü (gespeichert), Highscore je Modus im Menü, HUD nur noch mit Level, Ziel, Aura und Rekord, Debug auf F3. Wasser per Dichte-Shader nach dem Vorbild von `game/shaders/water_surface.gdshader`; die alte Polygon-Fläche ist entfernt. Tippen nach dem Ergebnis startet neu.
- Tests: 67 von 67 bestanden. Neuer Web-Export geprüft in Chromium mit Handy-Emulation. Wie die Klänge auf dem Handy klingen, ist ungetestet.

## 2026-12-13 · Claude Code · Claude-Variante: Landehilfe, Kamera, Musik, Ruhe-Erkennung

- Spieltest-Feedback von donfluxxo: Leicht/Normal viel zu schwer (Schwer/Rogue bleiben), Flasche fliegt ständig aus dem Bild, Hintergrundmusik gewünscht, zweimal falsche Wertung auf der Kante (Fail, obwohl sie zurückkippte; Sieg, obwohl sie danach umfiel).
- Umgesetzt: Landehilfe in Leicht (bis 45°) und Normal (bis 33°), Normal-Sohle 8, Leicht-Toleranz 15° statt 20° (20° lag fast am Kippwinkel der Flasche). Kamera folgt weich auf der x-Achse, Boden auf 3600 px verlängert. Synthetischer Musik-Loop (`tools/make_music.py`) mit eigenem Bus und Schalter. Wertung erst, wenn sich die Lage im Ruhefenster um weniger als 2° ändert; Fail braucht mindestens 1 s Ruhe.
- Messungen auf der [Variantenseite](CLAUDE_VARIANTE.md). Neuer Test „Urteil = Endlage“ (70 Kanten-Landungen je Modus); mit den alten Leicht-Werten fand er einen falschen Fail. Neues Werkzeug `tests/window_sweep.gd`.
- Tests: 76 von 76 bestanden. Web-Export in Chromium mit Handy-Emulation geprüft. Wie Musik und Landehilfe sich anfühlen, prüft donfluxxo.

## 2026-12-13 · Claude Code · Claude-Variante: zehn Level, Freikaufen, Quote, itch.io-Bilder

- donfluxxo findet es releasefähig und wünscht Screenshots für itch.io, mehr Level und einen Fortschritt: Aura sammeln, Level freikaufen. Die Quote ist auf donfluxxos Wunsch Treffer durch Würfe, nicht zeitbasiert. Online-Highscores werden erst besprochen.
- Neu: fünf Level (Randvoll, Bücherstapel, Rollwagen, Regal, Endgegner) mit den Bauteilen `books` (lose RigidBodies) und `cart` (AnimatableBody, Kontaktgeschwindigkeit geht in die Ruhe-Prüfung). Aura-Konto, Kaufen der Reihe nach, Quote je Modus und „Fortschritt löschen“ in `save_data.gd`; Levelwahl zweispaltig mit Preisen.
- Neues Werkzeug `tests/itch_shots.gd` für Werbebilder in 1080 × 1920.
- Tests: 101 von 101 bestanden, darunter je ein gefundener Sieg für alle zehn Level.

## 2026-12-13 · Claude Code · Claude-Variante: Online-Bestenliste (SilentWolf)

- donfluxxo hat sich für SilentWolf entschieden. Eingebaut: Bestenliste im Menü mit Nickname (Zufallsname möglich), Eintragen des Modus-Highscores mit Quote als Zusatzinfo, Top 10. Eigener schlanker Client (`scripts/online_scores.gd`), der die Anfrage wie das offizielle Plugin aufbaut (inklusive Prüfsumme).
- Der Key liegt nur in `game_v-claude/secrets/silentwolf.cfg` (gitignored) und wird per `include_filter` exportiert. Virtuelle Tastatur im Web-Preset eingeschaltet.
- Nicht live getestet: Die Cloud-Umgebung erreicht `api.silentwolf.com` nicht. Offline-Tests für Anfrage und Antwort: 108 von 108 bestanden.

## 2026-12-13 · Claude Code · Repo für Public vorbereitet

- Auf donfluxxos Wunsch Historie bereinigt (`git filter-repo`): `Vorbereitung-chatgpt/` (Konzeptchat, fremdes Paper-PDF, Skizzen) aus allen Commits entfernt, Autor-Mail auf GitHub-noreply umgestellt. Alle drei Branches per Force-Push ersetzt. Vorher: keine Keys oder Passwörter in der Historie gefunden.
- Toter Link im README entfernt. `main` hat denselben Link noch, bis dieser Branch gemergt ist.

## 2026-12-13 · Claude Code · Alles auf main zusammengeführt

- Der Stand der Claude-Variante ist in `main` gemergt. `game_v-claude/` ist die einzige veröffentlichte Version. Codex' Sandbox `game/` und ein lokaler Ordner `public/` sind per `.gitignore` ausgeschlossen und bleiben nur lokal. Der Code von `game/` steckt weiter in der Historie.
- README für die Öffentlichkeit neu geschrieben, Wiki-Startseite angepasst.
- Auf Wunsch von donfluxxo nochmals Historie umgeschrieben: Vorname durch „donfluxxo“ ersetzt, Arbeitstitel „Zuschauer-Modus“ in „Zuschauer-Modus“ umbenannt, Claude-Session-Links aus den Commit-Nachrichten entfernt, letzte private Autor-Mail auf GitHub-noreply umgestellt. Danach bleibt nur `main`; die Branches `codex/wurfkontrolle` und `claude/project-thread-c79isq` sind gemergt und gelöscht.

## 2026-12-13 · Claude Code · Spielordner heißt jetzt `game/`

- Auf Wunsch von donfluxxo heißt `game_v-claude/` jetzt `game/`. README, Wiki und Testaufruf sind angepasst; ältere Einträge oben nennen noch den alten Namen.
- Codex' frühe Sandbox liegt lokal unter `_archiv/game_codex/`. `_archiv/` und `public/` sind ignoriert.

## 2026-12-13 · Claude Code · Lizenz und erster Release

- GPL-3.0 als `LICENSE` ergänzt, Hinweis im README. Drittkomponenten passen dazu: Godot (MIT), eingebaute Standardschrift von Godot (Open Sans, SIL OFL 1.1, darf mit GPL-Software gebündelt werden), SilentWolf ohne Plugin über einen eigenen Client, Sounds und Musik selbst synthetisiert.
- Ein versehentlich committetes Web-Zip (enthielt den SilentWolf-Key) und die private Autor-Mail an zwei Commits per `git filter-repo` entfernt, solange das Repo noch privat war. `*.zip` ist jetzt ignoriert; Builds gehören in GitHub-Releases.
- Erster Release `v1.0.0` mit dem Web-Build als Asset.

## 2026-12-13 · Claude Code · README für GitHub aufgehübscht

- Root-README als Portfolio-Seite neu: Pitch, Badges, Screenshots (`docs/media/`, verkleinert auf 405 × 720), Features, Technik-Tabelle, Abschnitt zur KI-gestützten Entwicklung, Bauen/Testen, Lizenz.
- Offen: itch.io-Link eintragen, sobald die Seite live ist (Platzhalter im README).

## 2026-12-13 · Claude Code · Nickname bleibt, Kamera im Querformat mittig

- Nickname: Jede Eingabe wird sofort gespeichert, auch ohne „Eintragen“. Ein Zufallsname kommt nur beim allerersten Öffnen der Bestenliste und bleibt danach ebenfalls stehen.
- Kamera: Die Grundstellung zentriert horizontal auf die Design-Breite (540 px) statt auf die Fenstermitte. Am PC im Querformat startet die Flasche dadurch mittig, links und rechts ist einfach mehr Boden zu sehen; vorher zog die Kamera beim ersten Wurf nach. Im Hochformat ändert sich nichts.
- Tests: 110 von 110 bestanden (neu: zwei Nickname-Tests). Querformat 1600 × 900 per Screenshot geprüft. Web-Zip neu gebaut.

## 2026-12-13 · Claude Code · Bestenliste lädt Namen und Scores

- Fehler aus dem ersten Live-Test auf itch.io: Die Liste zeigte „? 0“. Senden klappte (im SilentWolf-Dashboard sichtbar), aber `get_scores` liefert Kurzschlüssel (`pn` Name, `s` Score, `md` Metadaten, `sid`), die das offizielle Plugin in `translate_score_fields` übersetzt. `parse_scores` liest jetzt beide Formen; Metadaten als JSON-Text werden ebenfalls verstanden.
- Menü ist jetzt deckend statt halbtransparent (Wunsch von donfluxxo), damit das Ergebnisbanner nicht durchscheint.
- Tests: 112 von 112 bestanden (neu: echte Antwort mit Kurzschlüsseln, Menü deckend). Web-Zip neu gebaut.

## 2026-12-21 · Claude Code · Freischalten, Konten, Bestenliste mit Konto

- **Freischalten:** `SaveData.unlock` statt `buy`. Bedingungen: nächstes gesperrtes Level, Level davor in irgendeinem Modus geschafft (`has_won`), Aura ≥ Schwelle. Es wird nichts abgezogen. `unlock_block` liefert den Grund fürs Menü („Erst Level N schaffen“, „Ab X Aura“). Spielstand-Version 2: alte Stände mit gekauften Leveln bekommen die Preise einmal zurück.
- **Konto** (`scripts/account.gd`): SilentWolf Player Auth ohne Plugin, Name + Passwort ohne E-Mail, „Angemeldet bleiben“ über `validate_remember_me`. Spielstand über `push_player_data`/`get_player_data`, Prüfsumme wie im Plugin. Beim Anmelden `SaveData.merge` (nichts geht verloren), danach Upload 3 s nach jeder Änderung (`SaveData.changed`). Sitzung in Sektion `account`, Einstellungen bleiben lokal.
- **Bestenliste:** nur mit Konto, automatisch mit dem besten Highscore über alle Modi, nur wenn er den zuletzt eingetragenen schlägt. Anzeige dedupliziert pro Name (`OnlineScores.best_per_player`). Nickname-Feld, Zufallsnamen und „Eintragen“ entfernt.
- **Bekannte Grenze:** Aura nimmt beim Zusammenführen das Maximum. Wer auf zwei Geräten spielt, kann dadurch Fail-Abzüge eines Geräts „verlieren“. Für ein Hobby-Spiel in Kauf genommen.
- **Nicht live getestet:** `api.silentwolf.com` ist aus der Cloud-Umgebung gesperrt. Anfrage-Aufbau, Zusammenführen und Fehlertexte sind offline getestet; Feldnamen folgen dem offiziellen Plugin 0.9.7. Im Dashboard muss Player Auth ohne E-Mail-Bestätigung aktiv sein.
- Tests: 129 von 129 bestanden (neu u. a. Freischalt-Regeln, Rückerstattung, Konto-Anfragen, Zusammenführen, Dedupe). Menüseiten per Screenshot geprüft.

## 2026-12-21 · Claude Code · Automatisch freischalten

- `SaveData.auto_unlock` schaltet der Reihe nach alles frei, wofür die Bedingungen erfüllt sind. Aufrufe: nach jedem Wurf (Banner „Level N freigeschaltet: Name!“ mit Fanfare) und in `Menu.refresh` (deckt Spielstart, alte Stände und das Zusammenführen mit dem Online-Stand ab). Der Freischalt-Knopf im Menü ist weg; gesperrte Level zeigen weiter den Grund.
- Tests: 132 von 132 bestanden.

## 2026-12-21 · Claude Code · Konto-Fehler aus dem ersten iPhone-Test

- Befund (itch.io, iPhone Safari): „Neues Konto anlegen“ mit `xXdrachntötaxX` meldete „Name oder Passwort falsch“, und beim Tippen war das Bild nach rechts abgeschnitten.
- Ursache 1: `check_input` erlaubte Passwörter ab 6 Zeichen; SilentWolf verlangt laut Doku mindestens 8 mit Groß-, Kleinbuchstaben und Ziffer. Die Serverfehler wurden zudem pauschal übersetzt; „User does not exist“ wäre sogar als „Den Namen gibt es schon“ erschienen. Jetzt: Passwortregel vorab geprüft, Namen nur `A–Z a–z 0–9 _ -` (Umlaute vorsichtshalber raus), unbekannte Serverfehler kommen mit Originaltext, Fehler beim Anlegen und beim Anmelden direkt danach sind getrennt benannt.
- Ursache 2: iOS zoomt beim Fokus auf ein Eingabefeld unter 16 px Schrift. Godots verstecktes Eingabefeld hat keine Schriftgröße. `head_include` setzt jetzt `font-size: 16px` für `input`/`textarea` und `maximum-scale=1`.
- Noch nicht live bestätigt: Die echte Fehlermeldung des Servers kennen wir nicht, weil die API aus der Cloud gesperrt ist. Der nächste Test zeigt sie, falls es weiter hakt.
- Tests: 135 von 135 bestanden.

## 2026-12-21 · Claude Code · Erklär-Hand

- Neu: `ThrowHint` (reine Zeichnung, keine Physik), gesteuert in `game.gd` (`hint_allowed`, `_update_hint`). Bedingung „noch keine Scores“ = kein Sieg in irgendeinem Level/Modus (`SaveData.has_won`).
- Erkenntnis: Ein `draw`-Signal eines anderen Knotens kann nicht in dessen Canvas zeichnen; die Hand ist deshalb eine innere Klasse. Halbtransparenz per CanvasGroup statt Farb-Alpha, sonst werden überlappende Finger dunkel.
- Tests: 139 von 139 bestanden (neu: startet ohne Siege, Greifen blendet aus, nach dem ersten Sieg nicht mehr). Einzelbilder per xvfb geprüft.

## 2026-12-21 · Claude Code · Erklär-Hand überarbeitet

- Feedback von donfluxxo: Die erste Hand sah seltsam aus. Vorlage waren Touch-Gesten-Icons (Zeigefinger, Hautfarbe, dicke Kontur, ohne Effekte drumherum) und eine Bildschirmaufnahme eines echten Wurfs (am Deckel greifen, ruhig hoch, schnippen, Flip im Uhrzeigersinn, kurze Landung rechts).
- Neu: Hand aus Kreisen/Kapseln, die erst vergrößert in Konturfarbe und dann in Hautfarbe gezeichnet werden (gemeinsame Außenkontur ohne Polygon-Union). Bahn aus zwei quadratischen Bézierkurven: Ziehen mit beschleunigtem Parameter, Flug mit linearem Parameter (= Wurfparabel).
- Tests: 139 von 139 bestanden. Ablauf als GIF in den Projektdateien geprüft.

## 2026-12-21 · Claude Code · Erklär-Hand: Wurfbewegung nach Beschreibung

- donfluxxo beschrieb den Wurf: am Deckel nehmen, kurz gerade hoch, nach rechts bis zur Bildmitte und leicht aufwärts, Ruck nach links unten und loslassen; die Bahn hat eine Schleife („Paper zum perfekten Bottle Flip“).
- Umgesetzt als Griffbahn in drei Phasen mit hängender Flasche (Neigung folgt der Bewegung), danach Wurfparabel mit Rückwärts-Flip. Gestrichelt wird der Weg des Deckels, der durch die Drehung eine Schleife zieht.
- Das Paper liegt nicht mehr im Repo (am 13.12. mit `Vorbereitung-chatgpt/` aus der Historie entfernt) und war auch nicht in den Projektdateien; die Schleife ist nach Beschreibung gebaut, nicht nach einer Abbildung.
- Tests: 139 von 139 bestanden.

## 2026-12-22 · Claude Code · Fortschritt ging beim Neu-Anmelden verloren

- Befund (itch.io, iPhone): Nach erneutem Anmelden Aura 0 und Highscore 0, die Bestenliste hatte noch 15600. Der lokale Stand war weg (Ursache auf dem Gerät unklar; Safari kann Website-Daten löschen, ein anderes Gerät oder gelöschte Browserdaten wirken genauso).
- Fehler im Sync: `pull` hat nach jeder Antwort hochgeladen, auch wenn der Online-Stand nicht gelesen werden konnte (Fehler oder Spielstand als JSON-Text statt Dictionary). Dann überschrieb der leere lokale Stand (`overwrite: true`) den Online-Stand.
- Fix: `Account.synced` wird erst nach erfolgreichem Laden gesetzt; vorher lädt `push` nichts hoch und Änderungen starten keinen Upload. Ladefehler werden angezeigt und bis zu sechsmal im Abstand von 15 s wiederholt. `read_player_data` unterscheidet „data“, „empty“ (neues Konto) und „error“ und versteht Spielstände als Dictionary oder JSON-Text.
- Der überschriebene Spielstand von donfluxxos Testkonto ist online vermutlich weg; laut donfluxxo nicht wichtig.
- Tests: 144 von 144 bestanden.
