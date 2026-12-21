# Flip It! – Claude-Variante

Godot-4.8-Projekt. `project.godot` in diesem Ordner importieren, **F5** startet. Steuerung, Ansatz, Annahmen und Testergebnisse: [docs/internal/CLAUDE_VARIANTE.md](../docs/internal/CLAUDE_VARIANTE.md).

```powershell
& $godot --headless --fixed-fps 120 --path . --script res://tests/run_tests.gd
```

## Online-Bestenliste (SilentWolf)

Die Zugangsdaten liegen **nicht** im Repo. `secrets/silentwolf.example.cfg` nach `secrets/silentwolf.cfg` kopieren und API-Key und Game-ID eintragen. Die Datei ist gitignored und wird beim Web-Export über den `include_filter` des Presets in die `.pck` gepackt. Fehlt sie, blendet das Spiel die Bestenliste aus.

### Konten (SilentWolf Player Auth)

Konten laufen über dieselben Zugangsdaten. Im SilentWolf-Dashboard muss dafür Player Auth aktiv sein, und zwar **ohne E-Mail-Bestätigung**, weil das Spiel nur Name und Passwort abfragt. Spielstände liegen in SilentWolf Player Data. Für die Bestenliste ist die Einstellung „nur bester Score pro Spieler“ sinnvoll, falls das Dashboard sie anbietet; das Spiel zeigt aber ohnehin nur den besten Eintrag pro Name.

Hinweis: In einem Web-Build lässt sich der Key immer auslesen. Wer will, kann damit gefälschte Scores eintragen. Für ein Hobby-Projekt ist das bei SilentWolf so üblich.
