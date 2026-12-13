# Flip It! – Claude-Variante

Eigenständiges Godot-4.8-Projekt neben `../game/`. `project.godot` in diesem Ordner importieren, **F5** startet. Steuerung, Ansatz, Annahmen und Testergebnisse: [docs/internal/CLAUDE_VARIANTE.md](../docs/internal/CLAUDE_VARIANTE.md).

```powershell
& $godot --headless --fixed-fps 120 --path . --script res://tests/run_tests.gd
```

## Online-Bestenliste (SilentWolf)

Die Zugangsdaten liegen **nicht** im Repo. `secrets/silentwolf.example.cfg` nach `secrets/silentwolf.cfg` kopieren und API-Key und Game-ID eintragen. Die Datei ist gitignored und wird beim Web-Export über den `include_filter` des Presets in die `.pck` gepackt. Fehlt sie, blendet das Spiel die Bestenliste aus.

Hinweis: In einem Web-Build lässt sich der Key immer auslesen. Wer will, kann damit gefälschte Scores eintragen. Für ein Hobby-Projekt ist das bei SilentWolf so üblich.
