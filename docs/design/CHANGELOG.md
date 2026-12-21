# Design-Changelog

## 2026-12-11 · Erste Fassung der Sandbox

Die [Sandbox-Beschreibung](GAME_DESIGN.md) hält die Auswahl aus den ursprünglichen Chat-Vorschlägen fest. Der erste Versuch verwendet eine Flasche, einen ebenen Boden und ein beobachtbares, abschaltbar gekoppeltes Wassermodell. Damit lassen sich Griff, Wurf und Wasser getrennt beurteilen. 540 × 960, 30 % Füllung und die Federparameter sind Startwerte für den Spieltest. Landewertung und Levelprogression warten auf dessen Ergebnis. [Übergabe und Tests](../internal/PROGRESS_LOG.md)

## 2026-12-11 · Wurfweite und sichtbare Wasserfläche

donfluxxo konnte die Flasche gut greifen, verlor sie bei schnellen Würfen aber leicht aus dem Blick. Das Zieltempo der Feder ist jetzt im schmalen Hochformat seitlich stärker begrenzt als vertikal. Die Simulation zeichnet Wasser standardmäßig als verformbare Fläche mit einer hellen Kante. Die Punkte sind über **Messwerte** für den Vergleich zugänglich. [Entwurf und Beispielbilder](GAME_DESIGN.md) · [Messungen](../internal/PROGRESS_LOG.md)

## 2026-12-11 · Wurfweite beim Ausholen am langen Hebel

donfluxxo meldete weiterhin zu weite Würfe. Die Feder begrenzt jetzt auch den Vorschub der Flaschenmitte und den Aufbau von Drehung während des Griffs. Für den nächsten Spieltest zeigt die Sandbox Höhe und seitliche Strecke nach der Landung an und holt seitlich oder unten verschwundene Flaschen selbst zurück. [Aktueller Entwurf](GAME_DESIGN.md)

## 2026-12-21 · Freischalten ohne Aura-Abzug, freiwillige Konten, Bestenliste nur mit Konto

Nach Spieltests im Bekanntenkreis (sehr gute Resonanz) wollte donfluxxo drei Änderungen: Level werden nicht mehr freigekauft, sondern freigeschaltet. Die Aura ist nur noch eine Schwelle und bleibt auf dem Konto, außerdem muss das Level davor einmal geschafft sein. Damit man nach ein paar Tagen nicht von vorn anfängt, gibt es ein freiwilliges Konto (Name + Passwort), das den Fortschritt online sichert. In die Bestenliste kommt man nur noch mit Konto, und zwar automatisch mit dem besten Highscore; manuelles Eintragen und Nicknames entfallen. Ansehen kann die Liste jeder. [Details](../internal/CLAUDE_VARIANTE.md) · [Log](../internal/PROGRESS_LOG.md)

## 2026-12-21 · Freischalten passiert automatisch

donfluxxo: Man soll nicht tippen müssen, das Spiel erkennt die Bedingungen selbst. Sobald das Level davor geschafft ist und die Aura-Schwelle erreicht ist, ist das nächste Level frei; das Ergebnisbanner meldet „Level N freigeschaltet“. [Details](../internal/CLAUDE_VARIANTE.md)

## 2026-12-21 · Erklär-Hand für neue Spieler

Manche Spieltester wussten am Anfang nicht, was zu tun ist. Solange noch in keinem Level ein Sieg steht, greift jetzt eine halbtransparente Hand eine Geisterflasche hinter der echten, zieht sie hoch und wirft sie mit einem Flip; Zug- und Wurfbahn erscheinen gestrichelt, nach der Landung blendet alles aus. Nach 6 s Nichtstun kommt sie wieder, greift man selbst, verschwindet sie sofort. [Details](../internal/CLAUDE_VARIANTE.md)
