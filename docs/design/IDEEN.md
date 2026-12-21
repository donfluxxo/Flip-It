# Ideen-Backlog

Ideen von donfluxxo aus dem Spieltest der [Claude-Variante](../internal/CLAUDE_VARIANTE.md) vom 2026-12-11, mit Einordnung. Das ist kein gültiger Entwurf, sondern eine Sammelstelle. Was umgesetzt wird, wandert in den Entwurf bzw. die Variantenseite.

## Umgesetzt (in `game/`)

- **Mehr Level und Fortschritt:** zehn Level (Füllstände, Bücherstapel, Rollwagen, Regal, Endgegner), Aura-Konto, Level der Reihe nach freischalten (Aura als Schwelle, Level davor geschafft), Quote Treffer/Würfe.

- **Highscores:** Rekord pro Level und Schwierigkeit (bester Einzelwurf in Aura, meiste Flips, Anzahl Siege und Deckel). Gespeichert in `user://`.
- **Titel und Menü:** Titelbildschirm mit fliegender Flasche, Spielen/Weiter, Levelwahl mit Rekorden, Schwierigkeit, Rekorde löschen (zweimal tippen). Der Knopf „Menü“ im HUD öffnet das Menü.
- **Modi Leicht/Normal/Schwer/Rogue:** ändern Wertung, Griff (Raster oder frei) und eine griffige Sohle beim Aufsetzen. Rogue ist das wilde Original. Details auf der Variantenseite.
- **Griff-Raster:** ca. 50 feste Griffpunkte (umgesetzt: 45), der Klick rastet auf den nächsten ein.
- **Wasser-Auflösung je Schwierigkeit:** ausprobiert und gemessen, brachte keine bessere Reproduzierbarkeit. Verworfen, die Messung steht auf der Variantenseite.
- **Wasser als Fläche:** Die Partikel bleiben die Simulation. Gezeichnet wird eine geglättete Fläche, die sich an die Partikel anpasst. Gezeichnet per Shader wie in Codex' Version, mit **F3** sieht man weiter die einzelnen Partikel.
- **Soundeffekte:** synthetisch erzeugt, Mischung aus echt (Plopp, Schwappen, Whoosh) und Meme (Airhorn beim Deckel, Posaune beim Fail). Ton an/aus im Menü. Später ggf. durch echte Aufnahmen ersetzen.

## Als Nächstes sinnvoll

1. **Online-Highscores:** donfluxxo schaut sich Dienste an (Stand 2026-12-13), danach entscheiden wir. Gebaut wird erst nach Absprache.
2. **Weitere Level:** Glas als Ziel, Hindernisse im Flug, Level mit Wind. Level sind Daten in `levels.gd`, neue Bauteile sind je eine kleine Funktion.

## Später / eigener Modus

- **Zuschauer-Modus (Arbeitstitel):** Der Computer wirft immer denselben Wurf, der Spieler stellt vorher nur den Wasserstand ein (Schieberegler 5–60 %), damit der Wurf steht. Technisch machbar, weil Würfe schon skriptbar sind (`tests/throw_lab.gd`). Offen ist die Reproduzierbarkeit: Die Physik ist nicht bitgenau deterministisch, ein Wurf kann bei gleichem Füllstand leicht anders ausgehen. Lösung wäre ein Wurf mit großem Erfolgsfenster oder eine Bewertung über mehrere Würfe.
- Weitere Modi besprechen wir, wenn donfluxxo Ideen hat (zum Beispiel Zeitangriff, Serie ohne Fehlwurf, tägliche Herausforderung).
- Haptik auf dem Handy, Export-Presets für Android/iOS (Web ist umgesetzt).
