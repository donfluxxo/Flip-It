# Sandbox starten und testen

## Start im Godot-Editor

1. In Godot **4.8 Standard** das Projekt **Flip It!** öffnen. Beim ersten Öffnen im Projektmanager **Importieren** wählen und `game/project.godot` auswählen.
2. **F5** startet die eingetragene Hauptszene `res://scenes/main.tscn` mit Flasche, Boden und Steuerung. Eine laufende Sitzung mit **F8** beenden, bevor Änderungen am Projektfenster ausprobiert werden.

Das Desktopfenster startet bei 360 × 640 Pixeln. Godot skaliert das logische Spielfeld von 540 × 960 passend zur Fenstergröße. Diese Einstellungen sind bereits im Projekt hinterlegt.

| Projekteinstellung | Wert |
| --- | --- |
| `display/window/size/viewport_width` und `viewport_height` | `540` und `960` |
| `display/window/stretch/mode` | `canvas_items` |
| `display/window/stretch/aspect` | `expand` |
| `display/window/handheld/orientation` | `portrait` |
| `input_devices/pointing/emulate_mouse_from_touch` | an (für die Bedienknöpfe) |
| `input_devices/pointing/emulate_touch_from_mouse` | aus |

Die Projektanlage und die Skalierung sind in der Godot-Dokumentation beschrieben. [Projektmanager](https://docs.godotengine.org/en/stable/tutorials/editor/project_manager.html) · [Fenster und Auflösung](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html)

## Erster Spieltest

1. Die Flasche mit der linken Maustaste oder einem Finger mittig am Bauch greifen. Schräg nach oben ziehen und während der Bewegung loslassen. Dann zurücksetzen und denselben Zug am Hals wiederholen. Wie gut lässt sich die zusätzliche Drehung dosieren?
2. Am Hals halten, die Richtung wechseln und den Zeiger anhalten. Die Flasche soll kurz nachschwingen und sich unter dem Griffpunkt beruhigen. Zu großer Abstand beim Tragen spricht für mehr `spring_stiffness`, langes Nachschwingen für mehr `spring_damping`. `max_grab_force` begrenzt harte, schnelle Züge. Diese drei Werte stehen am **Bottle**-Knoten im Inspector. Je Vergleich nur einen ändern.
3. **Messwerte** zeigt Griffposition, Bodenkontakte, Tempo, Winkelgeschwindigkeit, Füllgrad und Modellträgheit. Der dunkle Punkt markiert den Modellschwerpunkt, der orange Ring den Griff. Die blauen Punkte sind die Wassermassen. Beim Kippen soll sich das Wasser zur tieferen Wand bewegen.
4. **Kopplung aus/an** schaltet den Einfluss des Wassers auf die Rotation um. Vor jedem Vergleich **Zurücksetzen** drücken und den Zug wiederholen. Für exakt gleiche Anfangsbedingungen gibt es den automatischen Vergleich unten. **Zurücksetzen** holt auch eine aus dem Bild geworfene Flasche zurück.
5. Auf dem Touchscreen dieselben Griffe probieren, beim Halten einen zweiten Finger auf die Spielfläche setzen und die App einmal verlassen. Bei Rückkehr soll ein neuer Griff möglich sein. Das Spielgefühl und die Bildrate auf dem Zielgerät sind Teil der Abnahme durch donfluxxo.

## Automatisierte Prüfung

Im Repository-Stamm in PowerShell ausführen. Die Tests verwenden die lokale Godot-Standardversion und benötigen keine Add-ons.

```powershell
$godot = "$env:USERPROFILE\Desktop\Games\Godot_v4.8-stable_win64.exe"
& $godot --headless --path game --script res://tests/water_test.gd | Out-Host
& $godot --headless --fixed-fps 60 --path game --script res://tests/sandbox_test.gd | Out-Host
```

Der Wassertest prüft Schwerelosigkeit im freien Fall, Absetzen bei gehaltener Seitenlage, Wandbegrenzung unter Rotation und reproduzierbaren Reset. Der Szenentest führt Maus- und Touchereignisse durch den Godot-Viewport, prüft Boden- und Deckelkontakt und vergleicht die Rotation mit beiden Kopplungszuständen. Jeder Test meldet sein Ergebnis und liefert bei fehlgeschlagenen Prüfungen Exitcode 1.
