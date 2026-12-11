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
