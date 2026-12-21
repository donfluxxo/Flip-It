# Claude-Variante (`game/`)

Ein unabhängiger erster Aufschlag von Claude Code, wie sich die Vision umsetzen ließe. Er liegt bewusst neben Codex' Sandbox in `_archiv/game_codex/` und ändert dort nichts. So lassen sich beide Stände vergleichen und danach zusammenführen oder einer auswählen. Der [aktuell gültige Entwurf](../design/GAME_DESIGN.md) bleibt unverändert, bis donfluxxo entschieden hat.

![Tisch-Level beim Start](assets/claude-variante/tisch_start.png) ![Griff, Wasser als Fläche](assets/claude-variante/griff_debug.png) ![Titelbildschirm](assets/claude-variante/menu_title.png) ![Fail mit Aura-Abzug](assets/claude-variante/fail_aura.png) ![Doppel-Flip im Flug](assets/claude-variante/flip_popup.png)

## Starten

In Godot 4.8 im Projektmanager **Importieren** wählen und `game/project.godot` öffnen, dann **F5**. Es ist ein eigenes Projekt mit eigenen Einstellungen (540 × 960, Hochformat, 120 Physikticks).

- Flasche mit Maus oder Finger irgendwo greifen, schwingen, loslassen.
- **< / >** wechselt das Level, **Neu** setzt zurück. Nach Erfolg oder Fail startet ein Tippen irgendwo den nächsten Versuch. Nach einem Fail geht es nach 1,6 s auch von allein weiter.
- **F3** (Tastatur) blendet Messwerte, Griffpunkt, Schwerpunkt und Wasserpartikel ein und zeigt den Schalter **Wasser: an/aus** für den A/B-Vergleich. Der **?**-Knopf ist aus dem HUD verschwunden.

## Umfang

Codex hat sich an „erst Meilenstein A“ gehalten. Der Auftrag hier war ein Aufschlag für die ganze Vision. Deshalb ist der komplette Spielkreis drin, im Weekend-Umfang:

| Bereich | Stand |
| --- | --- |
| Griff | Weicher Positions-Constraint, Maus und Touch, zweiter Finger und Touch-Abbruch abgefangen. Der Griff rastet auf das nächste von 45 Rasterpunkten über Flasche und Deckel ein (13 px Abstand, beim Halten sichtbar). Im Modus Rogue greift man frei an jedem Pixel |
| Wasser | 27 Partikel bei 30 %, zweiseitig mit der Flasche gekoppelt, A/B-Schalter. Gezeichnet per Shader als weiche Dichtefläche über den Partikeln mit heller Kante, wie in Codex' `_archiv/game_codex/` (`shaders/water_surface.gdshader`) |
| Menü | Titelbildschirm, Spielen/Weiter, Levelwahl mit Rekorden, Modus Leicht/Normal/Schwer/Rogue, Highscore des Modus, Rekorde löschen, „Ton: an/aus“ oben rechts. Ohne Erklärtexte. „Menü“ im HUD öffnet es |
| Rekorde | Pro Level und Schwierigkeit: bester Einzelwurf in Aura, meiste Flips, Siege und Deckel. Gespeichert in `user://flip_it_claude.cfg`. „NEUER REKORD!“ mit Fanfare beim Brechen. Highscore je Modus = Summe der besten Würfe aller Level, steht im Menü |
| Wertung | READY → HELD → FLYING → WIN / MEGA WIN / FAIL. Gewertet wird erst, wenn sich die Lage im ganzen Ruhefenster um weniger als 2° ändert. Ein Fail braucht mindestens 1 s Ruhe, damit eine Flasche auf der Kante nicht zu früh verliert. Gründe („Umgefallen“, „Daneben“, „Zu wenig Drehung“, „Aus dem Bild“, „Zu lange unterwegs“) |
| Level | 1 Boden · 2 Tisch · 3 Hocker · 4 Randvoll (Tisch, 55 % Wasser) · 5 Wippe · 6 Bücherstapel (vier lose Bücher, wackelt) · 7 Fast leer (Tisch, 15 %) · 8 Rollwagen (fährt hin und her) · 9 Regal (hoch und schmal) · 10 Endgegner (Wippe, 15 %) |
| Online | Bestenliste über SilentWolf: ansehen kann jeder, eintragen nur mit Konto. Mit Konto geht der beste Highscore über alle Modi automatisch unter dem Kontonamen rein (nur wenn er besser ist als der zuletzt eingetragene), Quote und Modus als Zusatzinfo, ein gemeinsames Board „main“. Die Liste zeigt pro Spieler nur den besten Eintrag (holt 50, zeigt die Top 10). Eigener kleiner Client `scripts/online_scores.gd` statt des ganzen Plugins. Key nur in `secrets/silentwolf.cfg` (gitignored, siehe README). Aus der Cloud-Umgebung nicht live testbar, weil `api.silentwolf.com` dort gesperrt ist; Anfrage-Aufbau und Antwort sind offline getestet |
| Konto | Freiwillig, SilentWolf Player Auth mit Name + Passwort, ohne E-Mail (`scripts/account.gd`). „Angemeldet bleiben“ ist immer an (90 Tage, lookup/validator im Spielstand, nie das Passwort). Beim Anmelden wird der Online-Stand mit dem lokalen zusammengeführt (Maximum je Zahl, freigeschaltete Level vereinigt, Quote vom Stand mit mehr Würfen), danach wird jede Änderung gesammelt nach 3 s hochgeladen. Einstellungen bleiben lokal. Abmelden lässt den Fortschritt auf dem Gerät |
| Fortschritt | Aura ist ein Konto über alle Sitzungen (nie unter 0). Level 1 ist frei, jedes weitere schaltet sich der Reihe nach automatisch frei (nach jedem Wurf, beim Öffnen des Menüs, nach dem Laden eines Online-Stands; das Ergebnisbanner meldet es), sobald das Level davor (in irgendeinem Modus) geschafft ist und das Konto die Schwelle erreicht: 1000, 2000, 3000, 4500, 6000, 8000, 10000, 13000, 16000 Aura. Die Aura wird dabei nicht abgezogen; einmal frei bleibt frei. Alte Spielstände bekommen bezahlte Preise einmal zurück (Spielstand-Version 2). Quote je Modus = erfolgreiche Würfe durch alle Würfe, steht mit Konto und Highscore im Menü. „Fortschritt löschen“ setzt alles außer Einstellungen und Anmeldung zurück |
| HUD | Nur Level, Ziel, Aura und Level-Rekord. Ergebnisbanner mit kurzem Pop, vier Knöpfe |
| Erklärung | `scripts/throw_hint.gd`: Zeigefinger-Hand im Icon-Stil (Hautfarbe, kräftige Kontur) nimmt eine Geisterflasche (liegt hinter der echten) am Deckel, zieht sie ein Stück gerade hoch, dann nach rechts bis etwa zur Bildmitte und leicht aufwärts (Schwung), dann ein Ruck nach links unten mit sofortigem Loslassen (Ablauf nach Beschreibung von donfluxxo). Die Flasche fliegt eine Wurfparabel mit Rückwärts-Flip und landet aufrecht. Gestrichelt ist der Weg des Deckels; durch die Drehung zieht er eine Schleife (vgl. Dekker et al., „Water Bottle Flipping Physics“; das Paper selbst liegt nicht mehr im Repo). Nur auf Level 1, solange in keinem Level und Modus ein Sieg steht; erstes Mal 1 s nach Spielbeginn, danach nach 6 s Ruhe am Start. Greifen blendet sie in 0,2 s aus |
| Kamera | Folgt der Flasche weich auf der x-Achse, sobald sie fliegt. In einem Band von ±140 px um die Mitte bleibt sie stehen, danach zieht sie exponentiell nach (kein Ruckeln). Beim neuen Versuch gleitet sie zurück. „Aus dem Bild“ gibt es nur noch am Bodenende (über 1300 px weit weg) |
| Musik | Ruhiger 40-s-Loop (96 BPM, C-Dur, Zupfarpeggio, Bass, Marimba, leise Percussion), synthetisch erzeugt mit `tools/make_music.py`. Eigener Bus und eigener Schalter „Musik: an/aus“ im Menü |
| Sound | Synthetisch erzeugt (`tools/make_sfx.py`, keine fremden Samples): Knopf-Tick, Plastik-Knistern beim Greifen, Whoosh beim Wurf, Plopp und Schwappen beim Aufprall (lauter bei mehr Tempo), steigender Ton pro Flip, Glocke beim Stehen, Meme-Airhorn beim Deckel, „Wah wah wah“-Posaune beim Fail, Fanfare bei neuem Rekord. Ton aus wird gespeichert |
| Witz | Aura statt Punkte: +500 für Stehen, +2000 für den Deckel, Abzug je nach Fail-Grund. Dazu ein zufälliger Spruch („Skill Issue.“, „Bro ist cooked.“, „Absolute Cinema.“) und Kommentare zu Serien. Ränge von NPC bis Final Boss |
| Flip-Bonus | Jede volle Umdrehung im Flug blendet „+1 FLIP!“, „+2 DOPPEL!“, „+3 TRIPLE!“ … ein, jedes Mal größer, röter und schiefer. Dazu wackelt und zoomt die Kamera kurz, steigend mit der Zahl. Landet der Wurf, gibt es ab zwei Flips Bonus-Aura (2 → +400, 3 → +1200, 4 → +2400) |
| Look | Papierfarbe, krumme Doodle-Konturen, Palette aus der Farbskizze |

Nicht drin: Haptik, Export-Presets für Android/iOS (Web gibt es, siehe unten). Alle Level sind frei wählbar. Weitere Ideen und ihre Einordnung stehen im [Ideen-Backlog](../design/IDEEN.md).

## Technischer Ansatz und Unterschiede zu `_archiv/game_codex/`

**Wasser mit echter Rückkopplung.** Die Partikel liegen in Weltkoordinaten und fallen wie alles andere. Nur die Flaschenwände halten sie. Trifft ein Partikel auf eine Wand, bekommt es einen Stoß, und die Flasche bekommt den Gegenstoß am Kontaktpunkt (mit reduzierter Masse, Partikel für Partikel). Daraus ergeben sich ohne Sonderregeln Schwerelosigkeit im freien Fall, das Nachschwappen beim Greifen, der Wasseraufprall beim Landen und die gebremste Drehung durch Drehimpulserhaltung. Godots Body trägt dabei nur die trockene Masse von 0,35. Ist die Kopplung aus, trägt der Body starr die ganze Masse von 1,0. `_archiv/game_codex/` nutzt stattdessen die Trägheitsnäherung `ω · I_vorher / I_jetzt` aus dem Briefing. Das Briefing nennt die Wandimpuls-Kopplung als spätere Ausbaustufe, hier ist sie direkt der Kern.

**Griff ohne explizite Feder.** Statt `F = k·Δx + c·Δv` wird ein weicher Constraint wie ein Box2D-Maus-Joint gelöst (Frequenz 3,2 Hz, Dämpfung 0,55, Kraftlimit). Er bleibt auch bei langem Hebel am Hals stabil, weil er die effektive Masse am Griffpunkt mitrechnet. Die Steifigkeit bezieht sich auf die Gesamtmasse. So fühlen sich 15 % und 30 % Füllung gleich straff an.

**Szenen im Code.** Bis auf `main.tscn` baut GDScript Flasche, Level und HUD zusammen. Das war ohne Editor schneller und leichter zu diffen. Level sind Daten in `levels.gd`. Wenn donfluxxo lieber im Editor arbeitet, lassen sich Flasche und Level später in `.tscn` überführen.

| Datei | Aufgabe |
| --- | --- |
| `scripts/bottle.gd` | RigidBody2D, Griff-Constraint und Wasserkopplung in Teilschritten in `_integrate_forces` |
| `scripts/water_sim.gd` | Partikel, Abstands-Constraints, Wandkontakt mit Impulsaustausch |
| `scripts/landing_judge.gd` | Zustandsautomat und Bewertung, ohne Magnet oder Aufrichthilfe |
| `scripts/game.gd` | Eingabe, Ablauf, Messung der Ruhe, Kontaktaufbereitung |
| `scripts/levels.gd` | Leveldaten, Tisch, Hocker, Wippe |
| `scripts/hud.gd`, `paint.gd`, `paint_shape.gd`, `bottle_shape.gd` | Oberfläche, Doodle-Linien, gemeinsame Geometrie und Farben |

## Annahmen (beim Spieltest prüfen)

Alles hier sind Startwerte ohne Spieltest:

- **Anti-Cheese:** Ein Sieg braucht mindestens 0,15 s echte Flugzeit und 150° Drehung seit dem Loslassen. Sonst wird Abstellen zu „Zu wenig Drehung“.
- **Ruhe:** 12° Toleranz, Relativtempo unter 20 px/s und 0,35 rad/s, 0,7 s lang. Gemessen wird die tatsächliche Bewegung zwischen zwei Ticks. Godots Geschwindigkeit enthält im Stand die Wasserlast, die der Kontaktlöser erst im nächsten Tick aufhebt. Kontaktaussetzer bis 8 Ticks werden überbrückt.
- **Massen:** trocken 0,35, Wasser 0,65 bei 30 %. Schwerpunkt der leeren Flasche 8 px unter der Mitte.
- **Wippe:** Das Gelenklimit von `PinJoint2D` griff im Test nicht. Deshalb begrenzen zwei Anschläge die Neigung auf etwa 12°. Ein Gegengewicht 30 px unter dem Drehpunkt lässt das Brett wackeln und sich wieder aufrichten. Ohne Gegengewicht kippte es mit jeder Flasche sofort zum Anschlag.
- **Weniger Schwung** (Feedback nach dem ersten Anspielen): Der Griff übernimmt höchstens 750 px/s Zeigertempo und glättet es stärker (Faktor 0,25 pro Tick). Er ist etwas weicher (2,6 Hz, Dämpfung 0,7), und das Kraftlimit liegt bei 5000 statt 14000. Ein kurzer harter Wischer gibt jetzt etwa 600 px/s mit, egal ob der Finger mit 600 oder 3000 px/s wischt. Herausfliegen bleibt möglich. Banden habe ich auf donfluxxos Wunsch wieder entfernt. Die Siegquote der Zufallswürfe liegt wie vorher bei etwa 1 %, Landungen sind also nicht leichter geworden.
- **Sprüche und Aura-Werte** in `scripts/flavor.gd`, Slang-Stand Ende 2026. Sie sind reine Texte und leicht austauschbar.
- **Modi** ändern Wertung und Physik:

  | Modus | Griff | Sohle (Drehdämpfung bei Kontakt) | Landehilfe | Kipptoleranz | Ruhezeit | Mindestflug | Aura |
  | --- | --- | --- | --- | --- | --- | --- | --- |
  | Leicht | Raster | 12 | bis 45°, stark | 15° | 0,5 s | 0,1 s | ×0,5 |
  | Normal | Raster | 8 | bis 33°, mittel | 15° | 0,6 s | 0,15 s | ×1 |
  | Schwer | Raster | 2 | aus | 9° | 0,8 s | 0,3 s | ×1,5 |
  | Rogue | frei | 0 | aus | 12° | 0,7 s | 0,15 s | ×2 |

  Rogue entspricht dem Stand vom ersten Anspielen. Die „Sohle“ dämpft die Drehung nur, solange die Flasche etwas berührt und nicht gehalten wird.
  **Landehilfe** (seit Spieltest 2026-12-13, „auch auf Leicht viel zu schwer“): Steht die Flasche mit dem Boden auf und ist weniger als der Grenzwinkel gekippt, zieht eine kritisch gedämpfte Feder sie aufrecht (Bezug: Unterlage, also auch auf der Wippe). Der Deckel bekommt keine Hilfe. Gemessen mit `tests/window_sweep.gd` (65 ordentliche Würfe, Drehtempo und Abwurftempo im Raster):

  | Modus | Boden vorher | Boden jetzt | Tisch vorher | Tisch jetzt |
  | --- | --- | --- | --- | --- |
  | Leicht | 5/65 | 31/65 | – | 16/65 |
  | Normal | 4/65 | 15/65 | – | 7/65 |
  | Schwer | 2/65 | 3/65 | – | 1/65 |
  | Rogue | 1/65 | 2/65 | – | 1/65 |

  Wild zufällige Handwürfe (`tests/throw_search.gd`, 150 Stück) am Boden: Leicht 7 %, Normal 5 %, vorher etwa 1 %.
- **Wasser-Auflösung gemessen, nicht übernommen:** donfluxxos Idee war, über Partikelzahl oder Wasserverhalten reproduzierbarer zu werden. Mit `tests/spread_check.gd` (gleicher Wurf 16-mal, Start ±3 px, Tempo ±2 %) lag die Streuung des Drehtempos 0,4 s nach dem Loslassen bei 15, 22 und 27 Partikeln und mit trägerem Wasser gleich (etwa ±0,2 rad/s). Das Erfolgsfenster staffelte sich dabei nicht sauber. Die Streuung kommt vor allem aus der Hand, deshalb helfen Raster und Zeigerglättung mehr. Das Wasser ist in allen Modi gleich, die Felder dafür bleiben zum Ausprobieren.
- **Wasserfläche:** Kreise um die Partikel werden vereinigt, geglättet und auf den Innenraum zugeschnitten. Das kostet etwa 1 ms pro Bild am Desktop. Auf dem Handy noch nicht gemessen.
- **Timeout** 7 s, Level werden bei jedem Versuch neu aufgebaut (Wippe startet waagerecht).
- Godots Standard-Dämpfung ist im Projekt auf 0 gesetzt. Mit dem Standardwert 1,0 verlor schon die trockene Flasche im Flug in 0,6 s fast die Hälfte ihrer Drehung.

## Tests

Im Ordner `game` (PowerShell wie in [SANDBOX.md](SANDBOX.md), Pfad zu Godot anpassen):

```powershell
& $godot --headless --fixed-fps 120 --path . --script res://tests/run_tests.gd
```

Am 2026-12-21 unter Godot 4.8 stable (Linux, headless) **139 von 139 bestanden** (Stand mit zehn Leveln, Freischalten, Konto und Bestenliste; jedes Level hat einen gefundenen Sieg), ohne Fehler- oder Warnmeldungen:

- Alle 5 Level: Flasche steht 3 s ruhig am Start (Versatz unter 0,3 px), Wasser liegt unten.
- Freier Flug: Wasser verschiebt sich relativ zur Flasche um 1 px (keine Extra-Schwerkraft).
- Drehimpuls im Flug: ohne Kopplung exakt erhalten, mit Kopplung 1,9 % Verlust in 0,5 s (Stoßverluste).
- Wasser bremst die Drehung: Start 8 rad/s, nach 0,5 s ohne Wasser 8,00 und mit Wasser 7,22 rad/s.
- Griff: hängt 5 px unter dem Finger, wildes Schütteln bleibt begrenzt (max. 1001 px/s, 22,2 rad/s).
- Griff am Hals erzeugt beim gleichen Zug mehr Drehung als am Gesamtschwerpunkt (6,9 gegenüber 5,3 rad/s).
- Harter Wischer: 600 px/s Fingertempo ergeben 588 px/s Abwurftempo, 3000 px/s ergeben 610 px/s.
- Aus der Hand: 8 von 60 Zufallswürfen drehen nach dem Loslassen mehr als 300°.
- Flip-Zählung live und beim Landen, Bonusformel, Einblendung im Flug.
- Rekorde: Speichern, Laden, nur Verbesserungen zählen, Schwierigkeiten getrennt.
- Menü blockiert den Griff, Spielen lädt das gewählte Level, Schwer ist strenger als Leicht.
- Wasserfläche: Der Shader bekommt alle Partikel in lokalen Koordinaten.
- Sound und Polish: Greifen, Aufprall und Ergebnis lösen ihre Klänge aus. Tippen startet erst 0,35 s nach dem Ergebnis neu. Highscore summiert je Modus, Ton aus wird gespeichert.
- Griff-Raster: 45 Punkte, zwei nahe Klicks greifen denselben Punkt, Rogue greift frei.
- Jeder Fail-Grund hat Sprüche und einen Aura-Abzug, Serien werden kommentiert.
- Echte Maus- und Touch-Events durch den Viewport: greifen, ziehen, loslassen, zweiter Finger, Touch-Abbruch, Klick daneben.
- Wertung: Abstellen ohne Flip, Seitenlage, Aus dem Bild und Boden statt Tisch werden korrekt als Fail erkannt.
- Lösbarkeit: In einem Raster von Abwurfzuständen fand sich für jedes Level ein WIN und auf dem Boden ein MEGA WIN.

`tests/throw_search.gd` probiert zusätzlich zufällige Handwürfe mit echtem Griff. Mit dem weicheren Griff gelangen auf dem Boden 3 von 300 Zufallswürfen, auf dem Tisch 1 von 300. Etwa ein Drittel fliegt aus dem Bild, das ist bei seitlichen Würfen auf 540 px Breite zu erwarten. `tests/screenshot.gd` rendert die Bilder oben (braucht ein Display).

**Nicht getestet:** Bedienung im Desktop-Editor, echtes Touch-Gerät, Bildrate auf dem Handy, subjektives Wurfgefühl. Die Lösbarkeitstests setzen Abwurfzustände direkt. Wie leicht ein Mensch sie mit der Hand trifft, zeigt erst der Spieltest.

## Web-Export und Handy-Test

- Preset „Web“ in `game/export_presets.cfg`: ohne Thread-Unterstützung, damit kein SharedArrayBuffer und keine COOP/COEP-Header nötig sind. Läuft damit auf jedem normalen Webspace und auf itch.io. Tests und `build/` sind vom Export ausgeschlossen.
- Bauen (Export-Vorlagen 4.8 installiert, im Editor über *Editor → Export-Vorlagen verwalten*):
  `godot --headless --path game --export-release "Web" build/web/index.html` (Ordner `build/web` muss existieren). Ergebnis ist rund 32 MB, gezippt rund 10 MB, fast alles die Engine (`index.wasm`).
- Auf dem Handy testen, drei Wege:
  1. **itch.io (dauerhafter Link):** Projekt anlegen, Typ *HTML*, Zip hochladen, „This file will be played in the browser“ anhaken, *Mobile friendly* an, Ausrichtung Hochformat, SharedArrayBuffer aus lassen. Sichtbarkeit *Draft* oder *Restricted* reicht zum Testen.
  2. **Netlify Drop (schnell, ohne Konto):** entpackten Ordner auf app.netlify.com/drop ziehen, Link aufs Handy schicken. Ohne Konto verfällt der Link nach etwa einer Stunde.
  3. **Lokal im WLAN:** im entpackten Ordner `python -m http.server 8000`, am Handy `http://<IP des PCs>:8000` öffnen. Die Datei direkt öffnen (`file://`) geht nicht.
- Auf dem Web fehlen die Symbole ☰ ◀ ↺ ▶ in der Standardschrift. Die Knöpfe heißen deshalb jetzt „Menü“, „<“, „Neu“, „>“.
- Geprüft in Chromium mit Pixel-7-Emulation: lädt ohne Fehler, Menü per Tippen, Wurf per Touch-Wischen. Ein echtes Handy (Daumen, Bildrate, Safari auf iOS) ist ungetestet.

## Offene Punkte

- Der Wassereffekt auf die Drehung ist mit etwa 10 % in 0,5 s eher schwach. Größter Hebel: Wassermasse und Wandreibung.
- Mega Win war in der Zufallssuche ähnlich häufig wie ein normaler Sieg. Vielleicht sollte die Deckellandung strenger sein.
- Landungen auf Hocker und Wippe sind eng. Ob das Herausforderung oder Frust ist, entscheidet der Spieltest.
- Keine Android/iOS-Presets (siehe [Ideen-Backlog](../design/IDEEN.md)).

## Zum Vergleich mit `_archiv/game_codex/`

Gute Vergleichspunkte: Griffgefühl (expliziter Feder-Dämpfer gegen weichen Constraint), sichtbares Wasser im Flug, Unterschied mit und ohne Kopplung, Stabilität beim wilden Schütteln. Beim Zusammenführen ließe sich zum Beispiel Codex' Sandbox-Struktur behalten und das Wassermodell oder Landewertung und Level von hier übernehmen.
