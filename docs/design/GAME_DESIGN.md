# Meilenstein A · Physics Sandbox

Eine Flasche steht auf ebenem Boden. Der Daumen oder die linke Maustaste hält sie genau an der berührten Stelle. Schon der Unterschied zwischen einem seitlichen Zug am Bauch und demselben Zug am Hals soll spürbar sein. Loslassen gibt den aufgebauten Schwung frei. Die Sandbox erlaubt sofortiges erneutes Greifen und Zurücksetzen.

## In der Sandbox umgesetzt

| Bereich | Aktueller Stand |
| --- | --- |
| Spielfeld | Hochformat für 540 × 960 logische Pixel, freier Raum über einem ebenen Boden. Flaschenkörper und Deckel haben eigene Kollisionsflächen. |
| Griff | Ein aktiver Finger oder die linke Maustaste hält einen festen lokalen Anker. Eine unsichtbare, gedämpfte Feder zieht am Anker. Die Hebellänge verändert die Drehung. |
| Wurf | Beim Loslassen endet der Griff. Lineare und angulare Geschwindigkeit ergeben sich aus der Bewegung bis dahin. |
| Wasser | Modellfüllung von 30 % des angenäherten Bauchquerschnitts. 24 hellblaue Massensamples machen die Verteilung beim Halten, Werfen und Landen sichtbar. |
| Vergleich | Die Wasserkopplung lässt sich im Flug oder vor dem Wurf umschalten. In beiden Stellungen bleiben Wassermenge, Teilchenbewegung, Body-Masse und Kollisionsformen gleich. |
| Darstellung | Papierfarbener Hintergrund, dunkle Kontur, hellblaues Wasser und warmer Deckel aus der Farbskizze. Messwerte und Griffpunkt lassen sich für den Spieltest einblenden. |

## Umsetzung in Godot

**Greifen und Loslassen.** Mausklick und Touch werden in Weltkoordinaten übersetzt und gegen die Flaschenkontur und den Deckel geprüft. Der Controller merkt sich den aktiven Pointer. Er verfolgt ihn auch beim Verlassen der Kontur und gibt die Flasche bei Abbruch oder Fokusverlust frei. Emulierte Mausereignisse bleiben für die Bedienknöpfe verfügbar. [Godot-Eingabeereignisse](https://docs.godotengine.org/en/stable/classes/class_inputevent.html)

**Feder.** Der `RigidBody2D` behält Godots normale Gravitation und Kollisionsauflösung. In `_integrate_forces(state)` berücksichtigt die Dämpfung auch die Geschwindigkeit des Griffpunkts durch Rotation. `apply_force` erhält die Kraft und den vom Body-Ursprung gemessenen Versatz in Weltachsen. Ein Kraftlimit und die effektive Masse am Anker begrenzen die Reaktion bei schnellen Richtungswechseln. [PhysicsDirectBodyState2D](https://docs.godotengine.org/en/stable/classes/class_physicsdirectbodystate2d.html)

**Wasser.** Der rechteckige Modellinnenraum umfasst den Bauch der Flasche. Jeder Physiktick hat zwei Wasser-Teilschritte. Darin werden benachbarte Samples auseinandergeschoben und auf den bewegten Innenraum begrenzt. Für das Wasser wirkt die Weltgravitation abzüglich der Translationsbeschleunigung der Flasche. Das Wasser kann sich so in einer gehaltenen, gekippten Flasche absetzen. Im gemeinsamen freien Fall hebt sich diese Beschleunigung auf.

Aus trockener Flasche und Wasser berechnet das Modell einen gemeinsamen Schwerpunkt und die Verteilungsträgheit um diesen Punkt. Die trockene Modellmasse von 0,35 und die Wassermasse von 0,65 ergeben zusammen die Body-Masse 1. Diese Werte dienen dem ersten Spieltest. Godots Kollisionsschwerpunkt und Kollisionsinertie bleiben fest. Nur in einem zusammenhängenden freien Flug wirkt die Änderung der geglätteten Modellträgheit auf die Winkelgeschwindigkeit (`ω × I_vorher / I_jetzt`). Griff, Kontakt, Reset und Umschalten beginnen einen neuen Vergleich. Das ist eine Spielnäherung für die Rotation. Eine Rückwirkung einzelner Wasserstöße auf Landungen ist offen.

## Entscheidung nach dem ersten Spieltest

donfluxxo beurteilt Federweg, Nachschwingen und Kontrollierbarkeit auf Maus und Touch. Entscheidend für die Wasserkopplung ist, ob der Unterschied bei vergleichbaren Würfen erkennbar und gut spielbar ist. Für das Tuning gibt es [einen kurzen Testablauf](../internal/SANDBOX.md).

Die Vision sieht aufrechte Landungen auf Boden oder Deckel vor. Die automatische Bewertung als Win, Mega Win oder Fail sowie Tisch und Hocker folgen frühestens nach der Sandbox-Abnahme. Wippe, weitere Füllstände und Sound bleiben spätere Ideen.
