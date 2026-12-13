# Flip It!

Ein kleines Bottle-Flip-Spiel für Handy und Browser, gebaut mit Godot 4.8 und GDScript. Du greifst die Flasche, holst Schwung und lässt los. Das Wasser im Inneren ist simuliert und schwappt mit, darum hängt jeder Wurf davon ab, wo du greifst und wann du loslässt.

## Inhalt

- Zehn Level, vom Boden über Tisch, Wippe und Bücherstapel bis zum fahrenden Rollwagen
- Vier Modi (Leicht, Normal, Schwer, Rogue), Aura-Punkte und Flip-Boni
- Fortschritt: Mit gesammelter Aura werden Level der Reihe nach freigekauft
- Highscore und Trefferquote je Modus, optional eine Online-Bestenliste über SilentWolf
- Synthetische Sounds und Hintergrundmusik, Web-Export für das Handy

## Starten

Das Spiel liegt in [`game/`](game/). In Godot 4.8 `game/project.godot` importieren, **F5** startet. Tests laufen headless:

```sh
godot --headless --fixed-fps 120 --path game --script res://tests/run_tests.gd
```

Für die Online-Bestenliste `game/secrets/silentwolf.example.cfg` nach `silentwolf.cfg` kopieren und eigene Zugangsdaten eintragen. Ohne die Datei blendet das Spiel die Bestenliste aus. Details stehen im [README des Spiels](game/README.md).

## Dokumentation

Entwurf, Technik und Entwicklungsverlauf stehen im [Projektwiki](docs/README.md).

## Lizenz

Flip It! steht unter der [GNU General Public License v3.0](LICENSE). Du darfst das Spiel nutzen, verändern und weitergeben, solange abgeleitete Versionen ebenfalls unter der GPL-3.0 mit Quellcode veröffentlicht werden. Die Godot Engine selbst steht unter der MIT-Lizenz.
