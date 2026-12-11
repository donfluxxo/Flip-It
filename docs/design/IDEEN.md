# Ideen-Backlog

Ideen von donfluxxo aus dem Spieltest der [Claude-Variante](../internal/CLAUDE_VARIANTE.md) vom 2026-12-11, mit Einordnung. Das ist kein gültiger Entwurf, sondern eine Sammelstelle. Was umgesetzt wird, wandert in den Entwurf bzw. die Variantenseite.

## Umgesetzt (in `game_v-claude/`)

- **Highscores:** Rekord pro Level und Schwierigkeit (bester Einzelwurf in Aura, meiste Flips, Anzahl Siege und Deckel). Gespeichert in `user://`.
- **Titel und Menü:** Titelbildschirm mit fliegender Flasche, Spielen/Weiter, Levelwahl mit Rekorden, Schwierigkeit, Rekorde löschen (zweimal tippen). Der Knopf „Menü“ im HUD öffnet das Menü.
- **Modi Leicht/Normal/Schwer/Rogue:** ändern Wertung, Griff (Raster oder frei) und eine griffige Sohle beim Aufsetzen. Rogue ist das wilde Original. Details auf der Variantenseite.
- **Griff-Raster:** ca. 50 feste Griffpunkte (umgesetzt: 45), der Klick rastet auf den nächsten ein.
- **Wasser-Auflösung je Schwierigkeit:** ausprobiert und gemessen, brachte keine bessere Reproduzierbarkeit. Verworfen, die Messung steht auf der Variantenseite.
- **Wasser als Fläche:** Die Partikel bleiben die Simulation. Gezeichnet wird eine geglättete Fläche, die sich an die Partikel anpasst. Mit **?** sieht man weiter die einzelnen Partikel.

## Als Nächstes sinnvoll

1. **Soundeffekte:** Plopp beim Landen, Wasserschwappen abhängig vom Wassertempo, Plastik-Klonk bei harten Kontakten, Fanfare/Vine-Boom bei Mega Win, Mini-Posaune bei Fail. Kurz und leicht ersetzbar, zuerst als generierte oder freie Samples. Braucht donfluxxos Wahl beim Stil.
2. **Mehr Level über Füllstand:** Viel Wasser (55 %) auf dem Hocker, fast leer auf der Wippe. Kostet fast nichts, weil Level Daten sind. Pro Level nur eine neue Schwierigkeit.
3. **Objekte, die umfallen können:** zum Beispiel ein Bücherstapel oder ein Glas als Ziel, das selbst kippen kann, oder Hindernisse im Weg. Ein RigidBody pro Objekt, das Ziel-Meta gibt es schon.

## Später / eigener Modus

- **Zuschauer-Modus (Arbeitstitel):** Der Computer wirft immer denselben Wurf, der Spieler stellt vorher nur den Wasserstand ein (Schieberegler 5–60 %), damit der Wurf steht. Technisch machbar, weil Würfe schon skriptbar sind (`tests/throw_lab.gd`). Offen ist die Reproduzierbarkeit: Die Physik ist nicht bitgenau deterministisch, ein Wurf kann bei gleichem Füllstand leicht anders ausgehen. Lösung wäre ein Wurf mit großem Erfolgsfenster oder eine Bewertung über mehrere Würfe.
- Weitere Modi besprechen wir, wenn donfluxxo Ideen hat (zum Beispiel Zeitangriff, Serie ohne Fehlwurf, tägliche Herausforderung).
- Haptik auf dem Handy, Export-Presets für Android/iOS (Web ist umgesetzt).
