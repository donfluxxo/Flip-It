# Meilenstein A · Physics Sandbox

Eine Flasche steht auf ebenem Boden. Der Daumen oder die linke Maustaste hält sie genau an der berührten Stelle. Schon der Unterschied zwischen einem seitlichen Zug am Bauch und demselben Zug am Hals soll spürbar sein. Loslassen gibt den aufgebauten Schwung frei. Die Sandbox erlaubt sofortiges erneutes Greifen und Zurücksetzen. Verschwindet die freie Flasche vollständig seitlich oder unten aus dem Bild, kehrt sie nach 0,4 Sekunden an den Startplatz zurück. Ein hoher Bogen darf von oben wieder ins Bild fallen.

## In der Sandbox umgesetzt

| Bereich | Aktueller Stand |
| --- | --- |
| Spielfeld | Hochformat für 540 × 960 logische Pixel, freier Raum über einem ebenen Boden. Flaschenkörper und Deckel haben eigene Kollisionsflächen. |
| Griff | Ein aktiver Finger oder die linke Maustaste hält einen festen lokalen Anker. Eine unsichtbare, gedämpfte Feder zieht am Anker. Die Hebellänge verändert die Drehung. |
| Wurf | Sanfte Züge folgen der Feder direkt. Bei schnellen Wischern bleibt nach oben mehr Spielraum als zur Seite. Beim Loslassen fliegt die Flasche mit dem aufgebauten Schwung weiter. |
| Wasser | Modellfüllung von 30 % des angenäherten Bauchquerschnitts. Die 24 Massensamples formen eine hellblaue Wasserfläche. Bei eingeschalteten Messwerten sieht man auch die einzelnen Samples. |
| Vergleich | Die Wasserkopplung lässt sich im Flug oder vor dem Wurf umschalten. In beiden Stellungen bleiben Wassermenge, Teilchenbewegung, Body-Masse und Kollisionsformen gleich. |
| Darstellung | Papierfarbener Hintergrund, dunkle Kontur, hellblaues Wasser und warmer Deckel aus der Farbskizze. Messwerte und Griffpunkt lassen sich für den Spieltest einblenden. |

## Umsetzung in Godot

**Greifen und Loslassen.** Mausklick und Touch werden in Weltkoordinaten übersetzt und gegen die Flaschenkontur und den Deckel geprüft. Der Controller merkt sich den aktiven Pointer. Er verfolgt ihn auch beim Verlassen der Kontur und gibt die Flasche bei Abbruch oder Fokusverlust frei. Emulierte Mausereignisse bleiben für die Bedienknöpfe verfügbar. [Godot-Eingabeereignisse](https://docs.godotengine.org/en/stable/classes/class_inputevent.html)

**Feder.** Der `RigidBody2D` behält Godots normale Gravitation und Kollisionsauflösung. In `_integrate_forces(state)` berücksichtigt die Dämpfung auch die Geschwindigkeit des Griffpunkts durch Rotation. Aus der Federkraft und dem Hebelarm berechnet die Flasche den Vorschub und das Drehmoment. Beide werden während des Griffs getrennt dosiert. Das Kraftlimit und die effektive Masse am Anker begrenzen die Reaktion bei schnellen Richtungswechseln. [PhysicsDirectBodyState2D](https://docs.godotengine.org/en/stable/classes/class_physicsdirectbodystate2d.html)

**Wurfdosierung.** Beim Ausholen am langen Hebel konnte die Flaschenmitte viel schneller werden als der Griffpunkt. Die Feder dosiert ihren Beitrag zur Bewegung der Flaschenmitte jetzt anhand einer Geschwindigkeitsellipse mit 220 px/s seitlich und 680 px/s vertikal. Die Kraftspitze ist auf 12.000 begrenzt. Der Griffpunkt hat seitlich zusätzlichen Spielraum für die Drehung. Die Feder kann bis 7 rad/s Drehung aufbauen. Beim Loslassen übernimmt die freie Physik mit den aufgebauten Geschwindigkeiten. Unter **Messwerte** bleiben Höhe über dem Loslasspunkt und seitlicher Weg bis zum ersten Bodenkontakt für den zuletzt abgeschlossenen Wurf ablesbar.

**Wasser.** Der rechteckige Modellinnenraum umfasst den Bauch der Flasche. Jeder Physiktick hat zwei Wasser-Teilschritte. Darin werden benachbarte Samples auseinandergeschoben und auf den bewegten Innenraum begrenzt. Für das Wasser wirkt die Weltgravitation abzüglich der Translationsbeschleunigung der Flasche. Das Wasser kann sich so in einer gehaltenen, gekippten Flasche absetzen. Im gemeinsamen freien Fall hebt sich diese Beschleunigung auf.

Aus trockener Flasche und Wasser berechnet das Modell einen gemeinsamen Schwerpunkt und die Verteilungsträgheit um diesen Punkt. Die trockene Modellmasse von 0,35 und die Wassermasse von 0,65 ergeben zusammen die Body-Masse 1. Diese Werte dienen dem ersten Spieltest. Godots Kollisionsschwerpunkt und Kollisionsinertie bleiben fest. Nur in einem zusammenhängenden freien Flug wirkt die Änderung der geglätteten Modellträgheit auf die Winkelgeschwindigkeit (`ω × I_vorher / I_jetzt`). Griff, Kontakt, Reset und Umschalten beginnen einen neuen Vergleich. Das ist eine Spielnäherung für die Rotation. Eine Rückwirkung einzelner Wasserstöße auf Landungen ist offen.

**Wasserfläche.** Ein kleiner CanvasItem-Shader zeichnet im Flaschenkörper die Verteilung der simulierten Masse. Wo mehrere Samples nah beieinander liegen, verschmelzen ihre Beiträge zu einer Fläche. Ihre weiche, leicht aufgehellte Kante folgt dem Wasser auch in Seiten- und Kopflage. Die Darstellung liest aus dem bestehenden Modell und funktioniert in beiden Stellungen des Kopplungsschalters. [Godot-CanvasItem-Shader](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/canvas_item_shader.html)

![Drei Bilder desselben Godot-Wurfs. Links ruht das Wasser am Boden, in der Mitte schwappt es beim Ausholen zur Seite, rechts verteilt es sich im Flug.](assets/wasser-im-flip.png)

## Entscheidung nach dem ersten Spieltest

donfluxxo fand Greifen und Physik im ersten Entwurf gut, die Wurfkraft zu hoch. Beim nächsten Spieltest zählen die Reichweite schneller Wischer, die erreichbare Drehung am Hals und die Lesbarkeit der Wasserfläche auf dem Handy. Für das Tuning gibt es [einen kurzen Testablauf](../internal/SANDBOX.md).

Die Vision sieht aufrechte Landungen auf Boden oder Deckel vor. Die automatische Bewertung als Win, Mega Win oder Fail sowie Tisch und Hocker folgen frühestens nach der Sandbox-Abnahme. Wippe, weitere Füllstände und Sound bleiben spätere Ideen.
