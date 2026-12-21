<div align="center">

# Flip It!

**Bottle Flip mit echtem Wasser.** Ein kleines Physikspiel für Handy und Browser.

[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org)
[![GDScript](https://img.shields.io/badge/GDScript-100%25-355570)](game/scripts)
[![Tests](https://img.shields.io/badge/Tests-112%20bestanden-3c9a5f)](game/tests/run_tests.gd)
[![Lizenz: GPL-3.0](https://img.shields.io/badge/Lizenz-GPL--3.0-c0392b)](LICENSE)

<!-- itch.io-Link hier eintragen, sobald die Seite live ist -->
**Im Browser spielen auf itch.io** (Link folgt) · **[Download (Web-Build)](https://github.com/donfluxxo/Flip-It/releases/latest)**

<img src="docs/media/titel.png" width="200" alt="Titelbildschirm"> <img src="docs/media/greifen.png" width="200" alt="Flasche greifen und schwingen"> <img src="docs/media/flip.png" width="200" alt="Flip-Bonus im Flug"> <img src="docs/media/deckel.png" width="200" alt="Landung auf dem Deckel">

</div>

## Worum es geht

Greif die Flasche irgendwo, hol Schwung und lass los. Im Inneren schwappt simuliertes Wasser, das die Flasche bremst, kippt und beim Aufprall nachdrückt. Ob sie stehen bleibt, hängt davon ab, wo du greifst, wie weit du ausholst und wann du loslässt. Steht sie, gibt es Aura. Fällt sie um, gibt es Aura-Abzug und einen Spruch dazu.

## Features

- **Zehn Level:** Boden, Tisch, Hocker, randvolle und fast leere Flasche, Wippe, wackelnder Bücherstapel, fahrender Rollwagen, Regal und ein Endgegner
- **Vier Modi:** Leicht und Normal mit sanfter Landehilfe, Schwer ohne Hilfe, Rogue ohne Griffraster, dafür mit doppelter Aura
- **Aura statt Punkte:** +500 fürs Stehen, +2000 für eine Landung auf dem Deckel, Flip-Boni im Flug („+2 DOPPEL!“) und Sprüche wie „Skill Issue.“ oder „Absolute Cinema.“
- **Fortschritt:** Gesammelte Aura schaltet die Level der Reihe nach frei
- **Statistik:** Highscore und Trefferquote je Modus, dazu eine Online-Bestenliste (SilentWolf). Mit freiwilligem Konto wird der Fortschritt online gesichert und der beste Highscore automatisch eingetragen
- **Sound:** Effekte und Hintergrundmusik, komplett per Skript synthetisiert, ohne fremde Samples
- **Mobile first:** Hochformat, Touch und Maus, läuft im Handy-Browser

<p align="center">
<img src="docs/media/rollwagen.png" width="220" alt="Level Rollwagen"> <img src="docs/media/levelwahl.png" width="220" alt="Levelwahl mit Aura-Preisen">
</p>

## Technik

| Bereich | Umsetzung |
| --- | --- |
| Wasser | 27 Partikel mit Position-Based Dynamics in Weltkoordinaten. Treffen sie eine Wand, geht der Gegenstoß an die Flasche zurück. Schwerelosigkeit im Flug, Nachschwappen und gebremste Drehung entstehen daraus ohne Sonderregeln |
| Darstellung | Wasser als weiche Dichtefläche (Metaball-Shader), Papierlook mit krummen Doodle-Konturen |
| Griff | Weicher Positions-Constraint am gegriffenen Punkt, Tempo begrenzt, damit Würfe kontrollierbar bleiben |
| Wertung | Zustandsautomat von Halten über Flug bis Ergebnis. Gewertet wird erst, wenn die Flasche wirklich ruht, damit Kantenfälle stimmen |
| Kamera | Folgt der Flasche weich auf der x-Achse, Wackeln und Zoom bei Flips |
| Audio | `tools/make_sfx.py` und `tools/make_music.py` erzeugen alle Klänge als WAV |
| Tests | 112 Headless-Tests für Physik, Wertung, Fortschritt und Online-Anfragen, darunter ein gefundener Sieg für jedes Level |

Mehr zu Ansatz, Messwerten und Abstimmung steht in der [Projektdoku](docs/internal/CLAUDE_VARIANTE.md).

## Wie es entstanden ist

Flip It! ist ein Wochenendprojekt und zugleich ein Experiment mit KI-gestützter Entwicklung. Idee, Spieldesign, Playtests und alle Entscheidungen kommen von mir ([donfluxxo](https://github.com/donfluxxo)). Den Code haben KI-Agenten geschrieben: Zuerst baute Codex eine Physik-Sandbox, danach Claude Code das komplette Spiel. Gesteuert wurde das über kurze Feedbackrunden („zu schwer“, „die Flasche fliegt aus dem Bild“, „mehr Humor“).

Damit mehrere Agenten sauber zusammenarbeiten, gibt es feste Regeln in [AGENTS.md](AGENTS.md) und ein lebendes Wiki in [`docs/`](docs/README.md) mit Entwurf, Design-Changelog und einem [Progresslog](docs/internal/PROGRESS_LOG.md), in dem jeder Schritt mit Begründung und Testergebnis steht.

## Selbst bauen

1. [Godot 4.8](https://godotengine.org/download) installieren.
2. `game/project.godot` im Projektmanager importieren und mit **F5** starten. **F3** blendet Debug-Werte ein.
3. Tests headless ausführen:

   ```sh
   godot --headless --fixed-fps 120 --path game --script res://tests/run_tests.gd
   ```

4. Web-Build: Export-Vorlagen für 4.8 installieren, dann

   ```sh
   godot --headless --path game --export-release "Web" build/web/index.html
   ```

Für die Online-Bestenliste `game/secrets/silentwolf.example.cfg` nach `silentwolf.cfg` kopieren und eigene [SilentWolf](https://silentwolf.com)-Zugangsdaten eintragen. Die Datei ist gitignored. Ohne sie blendet das Spiel die Bestenliste aus. Details im [README des Spiels](game/README.md).

## Lizenz

Flip It! steht unter der [GNU General Public License v3.0](LICENSE). Du darfst das Spiel nutzen, verändern und weitergeben, solange abgeleitete Versionen ebenfalls unter der GPL-3.0 mit Quellcode erscheinen. Die Godot Engine steht unter der MIT-Lizenz.
