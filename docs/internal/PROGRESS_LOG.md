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
