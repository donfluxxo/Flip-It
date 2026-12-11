# AGENTS.md — Flip It!

Gemeinsame Arbeitsregeln für Codex, Claude Code und weitere Contributors.

## 1\. Projekt und Zusammenarbeit

* Godot 4 / GDScript; kleines Mobile-First-Bottle-Flip-Spiel mit Maussteuerung. Weekend-Scope und Game Feel haben Vorrang. Keine unnötigen Plugins, Abhängigkeiten oder Features.
* Vor jeder Aufgabe die relevanten Design-Seiten, die letzten Progresslog-Einträge und den aktuellen Code-/Git-Stand prüfen. Bestehende Entscheidungen berücksichtigen; bei Widersprüchen nicht stillschweigend überschreiben.
* In kleinen, nachvollziehbaren Schritten arbeiten. Änderungen möglichst lokal halten, fremde/uncommittete Arbeit respektieren und parallele Änderungen an denselben Dateien vermeiden. Keine destruktiven Git-Operationen oder Commits ohne Auftrag.
* Änderungen angemessen testen (insbesondere Maus/Touch und Physik bei entsprechenden Änderungen). Nicht ausgeführte Tests und offene Probleme ausdrücklich kennzeichnen. Keine erfundenen Ergebnisse.
* Größere Designänderungen, Scope-Erweiterungen und grundlegende Architekturentscheidungen mit donfluxxo abstimmen; reversible Detailentscheidungen selbstständig treffen und bei Bedarf begründen.

## 2\. Lebende Projektdokumentation (`docs/`)

`docs/` ist die gemeinsame, versionierte Wissensbasis und zugleich ein eigenständig öffnbarer Obsidian-Vault. Markdown, relative Links und eingebettete Assets genügen; keine Obsidian-Plugins oder MCP-Anbindung voraussetzen.

```text
AGENTS.md
docs/
  README.md                 # Wiki-Startseite und Navigation
  design/
    GAME\_DESIGN.md          # Einstieg und aktuelles Game Design
    CHANGELOG.md            # Wesentliche Designänderungen
    ...                     # Themenseiten nach Bedarf
  internal/
    PROGRESS\_LOG.md         # Gemeinsames Entwicklungs- und Entscheidungslog
```

Vorhandene Dokumentation bei Bedarf in diese Struktur integrieren und Links erhalten. Keine zweite konkurrierende Design-Doku anlegen. Originalkonzepte können als historische Referenz bestehen bleiben. Lokale Obsidian-Einstellungen (z. B. Workspace-Dateien) nicht ungefragt versionieren.

### Game Design Wiki

* Beschreibt den aktuell gültigen Entwurf: Vision, Mechaniken, Steuerung, Physik, Level, UX, Art Direction und Scope. Entwurf, implementiert und verworfen klar unterscheiden.
* Bei wachsenden Themen eigene verlinkte Seiten anlegen, statt ein monolithisches Dokument aufzublähen. Relative Markdown-Links bevorzugen (Obsidian- und GitHub-kompatibel).
* Bei relevanten Designänderungen die betroffenen Seiten direkt aktualisieren und im Design-Changelog Datum, Änderung, Grund und ggf. Link zur Entscheidung festhalten. Überholte Entwürfe nicht als aktuellen Stand stehen lassen.

### Interner Progresslog

* Nach jedem sinnvollen Arbeitsschritt einen kurzen, chronologischen Eintrag ergänzen (Datum, Agent/Mensch, Aufgabe). Kein Log pro Kleinständerung.
* Festhalten: erledigte Arbeit und betroffene Komponenten, wichtige Entscheidungen mit Begründung und ggf. verworfenen Alternativen, Auswirkungen auf zukünftige Arbeit, daraus abgeleitete Regeln/Konventionen, Tests/Ergebnisse, offene Punkte und nächste Schritte.
* Historie erhalten; spätere Korrekturen als neue Einträge mit Verweis auf die alte Entscheidung dokumentieren. Keine vertraulichen Daten oder Schlüssel eintragen.
* Designänderungen im Wiki und Changelog pflegen; dauerhafte Arbeitsregeln in diese AGENTS.md übernehmen. Im Log darauf verlinken, statt Inhalte unnötig zu duplizieren.

## 3\. Diese Regeln weiterentwickeln

Diese Datei ist lebendig. Codex und Claude Code dürfen sie bei neuen, dauerhaft relevanten Erkenntnissen zur Zusammenarbeit oder Projektkonventionen ergänzen bzw. präzisieren. Änderungen im Progresslog kurz begründen. Bestehende Vorgaben nicht eigenmächtig lockern oder entfernen; grundlegende Änderungen mit donfluxxo abstimmen.

## 4\. Abschluss jeder Aufgabe

Code und relevante Doku synchron halten, Tests bzw. deren Grenzen festhalten und einen kurzen Übergabestand hinterlassen. Der nächste Agent soll ohne Kenntnis vorheriger Chats weiterarbeiten können.

