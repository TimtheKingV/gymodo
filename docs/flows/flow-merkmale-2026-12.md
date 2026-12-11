# Flow-Merkmale

Stand 11.12.2026. Art und Schwerpunkt aller 59 Flows unter `tools/flow-import/flows/`; die Werte stehen als
`art` und `fokus` in den Dateien. Tim hat am 11.12.2026 fünf Punkte entschieden (unten). Die übrigen Zeilen sind
Claudes Vorschlag. Die Spalte Schwerpunkt wird von `tools/flow-import/fokus.ts` nach Punkt 5 berechnet und weicht
in 25 Flows von der Tabelle ab, die Tim am 11.12. gesehen hat (17 inhaltlich, 8 nur in der Reihenfolge); diese
Fassung der Tabelle hat Tim noch nicht gesehen.

### Seit Tims Durchsicht geändert (Schwerpunkt)

Verglichen mit der Tabelle im Vorschlag (Commit `45a990be`). Inhaltlich geändert (17), alt → neu:

| Flow | alt | neu |
|---|---|---|
| `ganzkoerper-halten-und-loesen` | beine | beine, po |
| `kettlebell-hintere-kette-ohne-kniebeugen-und-ausfallschritte` | po | po, ruecken |
| `kettlebell-ruecken-brust-und-core` | Ganzkörper | brust, ruecken |
| `kettlebell-schulter-und-arme-im-stand` | schultern | schultern, arme |
| `kurzhantel-brust-und-ruecken-ohne-bank` | brust | brust, ruecken |
| `kurzhantel-po-und-hintere-kette-ohne-bank` | po | po, beine |
| `kurzhantel-ruecken-und-bizeps` | Ganzkörper | ruecken, arme |
| `liegestuetz-griffwechsel-kompakt` | brust | brust, arme |
| `miniband-po-und-seitliche-huefte` | po | po, beine |
| `ruecken-und-schulterblaetter` | ruecken | ruecken, schultern |
| `schulter-und-trizeps-am-boden` | arme | arme, schultern |
| `stuetz-und-ruecken-im-wechsel` | bauch | bauch, ruecken |
| `core-kontrolle` | bauch | bauch, po |
| `erste-liegestuetze` | Ganzkörper | brust, bauch |
| `pilates-seitkette-und-beckenstabilitaet` | po | po, bauch |
| `pilates-inspirierte-stabilitaet` | Ganzkörper | po, bauch |
| `hiit-ohne-wiederholungen` | Ganzkörper | po, beine |

Nur die Reihenfolge der gleichen Bereiche hat sich geändert (beine, po → po, beine) bei 8 Flows:
`beine-und-balance-im-stand`, `beine-po-basis`, `beine-vorwaerts-und-seitwaerts`, `kettlebell-beine-und-balance`,
`kettlebell-clean-und-press-technik-minuten`, `kettlebell-ganzkoerper-kraftpyramide-ohne-spruenge`,
`kurzhantel-beine-mit-stufe`, `low-impact-intervalle`.

Regeln aus dem Plan (Task 6): **Art** – Tabata/HIIT/Intervall mit Sprüngen → `hiit`; Walk/Ausdauer ohne
Kraftanteil → `cardio`; Mobility/Stretch/Pilates → `mobility`; überwiegend Bauch/Rumpf → `core`; sonst `kraft`.
Für die beiden Pilates-Flows gilt Tims Entscheidung 1 (core).

## So ist gerechnet

**Schwerpunkt (Tims Regel):** die zwei Bereiche mit der meisten Arbeitszeit, wenn sie zusammen mindestens die
Hälfte der Arbeitszeit ausmachen; sonst leer (Ganzkörper).

**Umsetzung (von Claude festgelegt)**, Code in `tools/flow-import/fokus.ts` (`berechneFokus`), Tests in
`tools/flow-import/fokus.test.ts`:

- Arbeitszeit = `workS` der Schritte ohne Aufwärmen, die eine Übung haben.
- Es zählen nur die **Hauptmuskeln** einer Übung (Nebenmuskeln nicht). Zuordnung Muskel → Bereich in
  `FOKUS_MUSKEL_BEREICH`: wie `FOKUS_MUSKELN` im Generator, dazu `deep_core` → bauch und `abductors` → po.
  Ein Schritt zählt für jeden Bereich, den einer seiner Hauptmuskeln trifft (Kniebeuge: po und beine).
- „Zusammen“ ist die Arbeitszeit der Schritte, die mindestens einen der beiden Bereiche treffen; jeder Schritt
  zählt einmal (nicht die Summe der beiden Anteile).
- Gleichstand: Zwei gleiche erste Plätze werden beide genommen (Reihenfolge brust, ruecken, schultern, arme,
  po, beine, bauch). Ist Platz 2 mit Platz 3 gleichauf, bleibt Platz 2 frei; teilen sich drei oder mehr Bereiche
  Platz 1, bleibt alles frei. Die genommenen Bereiche müssen die Hälfte erreichen, sonst ist der Schwerpunkt leer.
  Titel und Beschreibung liest die Rechnung nicht.
- Abweichungen vom berechneten Wert gibt es nur über die Liste `FOKUS_AUSNAHMEN` in derselben Datei (unten);
  ein Test prüft alle 59 Dateien dagegen.

Dauer, Equipment und Bereiche kommen aus `flowMerkmale` (`tools/flow-import/flow-sql.ts`), gerechnet mit dem
Katalog nach `docs/katalog-heim-freigabe-2026-12.md`. Übungen ohne Plan-Merkmale (Sprünge, Burpee, Mountain
Climber, Plank, Seitstütz, Cardio-Bewegungen im Stand) tragen nichts zu den Bereichen bei.

## Entschieden von Tim am 11.12.2026

1. `pilates-inspirierte-stabilitaet` und `pilates-seitkette-und-beckenstabilitaet`: core statt mobility.
2. `low-impact-intervalle`: cardio statt kraft.
3. Einarmig abgestütztes Rudern und Kickback brauchen keine Bank; `kurzhantel-ruecken-und-bizeps` bleibt Kurzhantel ohne Bank.
4. Kettlebell-Swing ohne Freigabe (betrifft nur den Katalog).
5. Schwerpunkt: die zwei stärksten Werte zusammen mindestens die Hälfte. Tim hat das mit der Bemerkung angenommen,
   dass die vier Oberkörper-Flows aus Punkt 11 des Vorschlags (`kettlebell-ruecken-brust-und-core`,
   `kurzhantel-ruecken-und-bizeps`, `kurzhantel-oberkoerper`, `kurzhantel-brust-und-ruecken-ohne-bank`) damit zwei
   Werte wie „Brust, Rücken“ bekommen.

## Ausnahmen vom berechneten Schwerpunkt

Von Claude festgelegt; die erste Zeile ist einer der vier Oberkörper-Flows aus Tims Bemerkung zu Punkt 5, der Gleichstand um Platz 2 ist Claudes Entscheid. Stand von `FOKUS_AUSNAHMEN` (von Hand übertragen; ein Test prüft Flow und Grund gegen diese Tabelle).

| Flow | berechnet | gesetzt | Grund |
|---|---|---|---|
| `kurzhantel-brust-und-ruecken-ohne-bank` | brust | brust, ruecken | Einer der vier Oberkörper-Flows, bei denen Tim die Lesart mit zwei Werten übernommen hat (Punkt 5); Platz 2 ist zwischen Rücken und Schultern gleichauf, der Titel nennt Rücken (Gleichstandsentscheid von Claude). |
| `schulter-und-trizeps-am-boden` | arme | arme, schultern | Platz 2 ist zwischen Brust, Schultern und Bauch gleichauf, der Titel nennt Schulter. |
| `stuetz-und-ruecken-im-wechsel` | bauch | bauch, ruecken | Platz 2 ist zwischen Brust und Rücken gleichauf, der Titel nennt Rücken. |
| `bodyweight-ganzkoerper-a` | po, beine | – (leer) | Als Ganzkörper gebaut (Drücken, Rücken, Beine, Rumpf); Po erreicht die Hälfte nur, weil Kniebeuge und Ausfallschritt neben den Beinen auch den Po zählen. |
| `bodyweight-ganzkoerper-b` | po, beine | – (leer) | Als Ganzkörper gebaut (Drücken, Rücken, Beine, Rumpf); Po erreicht die Hälfte nur, weil Kniebeuge und Ausfallschritt neben den Beinen auch den Po zählen. |
| `kurzhantel-ganzkoerper-b` | po, beine | – (leer) | Als Ganzkörper gebaut (Drücken, Ziehen, Beine); Po und Beine erreichen die Hälfte über dieselben Bein-Übungen, die beide Bereiche zählen. |
| `kurzhantel-ganzkoerper-metcon-ohne-spruenge` | beine, po | – (leer) | Als Ganzkörper gebaut (Drücken, Ziehen, Beine); Po und Beine erreichen die Hälfte über dieselben Bein-Übungen, die beide Bereiche zählen. |
| `indoor-walking-einstieg` | po, beine | – (leer) | Schrittfolge ohne Kraftanteil; Po und Beine zählen nur über Step Touch, Step Jack und Fersen zum Gesäß. |

Die Ganzkörper- und Walk-Ausnahmen gelten nur für die aufgeführten Flows. `kettlebell-ganzkoerper-kraftpyramide-ohne-spruenge`, `ganzkoerper-halten-und-loesen`, `hiit-ohne-wiederholungen` und `low-impact-intervalle` behalten den berechneten Wert, obwohl ähnliche Gründe gelten könnten: offen für Tims Durchsicht.

Ebenfalls offen: `kurzhantel-oberkoerper` gehört zu den vier Oberkörper-Flows aus Punkt 5, hat aber weiter nur `schultern`. Brust und Rücken liegen auf Platz 2 gleichauf, und Titel und Beschreibung nennen beide; nach der Gleichstandsregel bleibt der Platz deshalb frei.

## Überblick

| Art | Flows | davon ohne Equipment |
|---|---|---|
| kraft | 37 | 14 |
| core | 12 | 9 |
| hiit | 5 | 5 |
| cardio | 4 | 4 |
| mobility | 1 | 1 |
| **gesamt** | **59** | **33** |

| Equipment (abgeleitet) | Flows |
|---|---|
| ohne | 33 |
| Kurzhantel | 13 |
| Kurzhantel + Bank | 2 |
| Kettlebell | 9 |
| Miniband | 2 |

Kein Flow braucht `studio`.

## Alle Flows

Sortiert nach Art, dann Titel. Dauer in Minuten, gerundet wie beim Import.

| Flow-Key | Titel | Dauer (min) | Level | Art | Schwerpunkt | Equipment (abgeleitet) | belastete Bereiche (abgeleitet) |
|---|---|---|---|---|---|---|---|
| `bauch-beine-po-kompakt` | Bauch, Beine, Po kompakt | 14 | Einsteiger | kraft | po | ohne | Knie, Hüfte, unterer Rücken |
| `beine-und-balance-im-stand` | Beine & Balance im Stand | 12 | Einsteiger | kraft | po, beine | ohne | Knie, Hüfte |
| `beine-po-basis` | Beine & Po: Kraft ohne Sprünge | 19 | Mittel | kraft | po, beine | Kurzhantel | Knie, Hüfte, unterer Rücken |
| `beine-beuge-und-ausfallschritt` | Beine · Beuge & Ausfallschritt | 12 | Einsteiger | kraft | beine, po | ohne | Knie, Hüfte |
| `beine-vorwaerts-und-seitwaerts` | Beine · Vorwärts & seitwärts | 12 | Mittel | kraft | po, beine | ohne | Knie, Hüfte, unterer Rücken |
| `bodyweight-ganzkoerper-a` | Bodyweight Ganzkörper A | 13 | Einsteiger | kraft | – (Ganzkörper) | ohne | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `bodyweight-ganzkoerper-b` | Bodyweight Ganzkörper B | 13 | Mittel | kraft | – (Ganzkörper) | ohne | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `einbein-power` | Einbein-Power | 13 | Mittel | kraft | po, beine | ohne | Knie, Hüfte, unterer Rücken |
| `ganzkoerper-in-drei-kraftbloecken` | Ganzkörper in drei Kraftblöcken | 16 | Mittel | kraft | – (Ganzkörper) | ohne | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `ganzkoerper-halten-und-loesen` | Ganzkörper · Halten & Lösen | 8 | Mittel | kraft | beine, po | ohne | Knie, Hüfte |
| `kettlebell-fundament` | Kettlebell Fundament | 17 | Einsteiger | kraft | – (Ganzkörper) | Kettlebell | Knie, Hüfte, unterer Rücken, Schulter |
| `kettlebell-beine-und-balance` | Kettlebell · Beine & Balance | 12 | Mittel | kraft | po, beine | Kettlebell | Knie, Hüfte, unterer Rücken |
| `kettlebell-clean-und-press-technik-minuten` | Kettlebell · Clean & Press · Technik-Minuten | 18 | Mittel | kraft | po, beine | Kettlebell | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kettlebell-ganzkoerper-kraftpyramide-ohne-spruenge` | Kettlebell · Ganzkörper · Kraftpyramide ohne Sprünge | 13 | Mittel | kraft | po, beine | Kettlebell | Knie, Hüfte, unterer Rücken, Schulter |
| `kettlebell-hintere-kette-ohne-kniebeugen-und-ausfallschritte` | Kettlebell · Hintere Kette ohne Kniebeugen & Ausfallschritte | 13 | Mittel | kraft | po, ruecken | Kettlebell | Knie, Hüfte, unterer Rücken, Schulter |
| `kettlebell-kraft-und-kurze-swing-bloecke` | Kettlebell · Kraft & kurze Swing-Blöcke | 12 | Fortgeschritten | kraft | – (Ganzkörper) | Kettlebell | Knie, Hüfte, unterer Rücken, Schulter |
| `kettlebell-ruecken-brust-und-core` | Kettlebell · Rücken, Brust & Core | 10 | Mittel | kraft | brust, ruecken | Kettlebell | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kettlebell-schulter-und-arme-im-stand` | Kettlebell · Schulter & Arme im Stand | 12 | Mittel | kraft | schultern, arme | Kettlebell | Knie, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-arme-kompakt` | Kurzhantel Arme kompakt | 11 | Einsteiger | kraft | arme | Kurzhantel + Bank | Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-ganzkoerper-a` | Kurzhantel Ganzkörper A | 19 | Einsteiger | kraft | – (Ganzkörper) | Kurzhantel | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-ganzkoerper-b` | Kurzhantel Ganzkörper B | 21 | Mittel | kraft | – (Ganzkörper) | Kurzhantel | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-oberkoerper` | Kurzhantel Oberkörper: Zug & Druck | 15 | Mittel | kraft | schultern | Kurzhantel + Bank | unterer Rücken, Schulter |
| `kurzhantel-beine-mit-stufe` | Kurzhantel · Beine mit Stufe | 12 | Mittel | kraft | po, beine | Kurzhantel | Knie, Hüfte, unterer Rücken |
| `kurzhantel-beine-seite-und-waden` | Kurzhantel · Beine · Seite & Waden | 12 | Mittel | kraft | beine, po | Kurzhantel | Knie, Hüfte |
| `kurzhantel-brust-und-ruecken-ohne-bank` | Kurzhantel · Brust & Rücken ohne Bank | 8 | Mittel | kraft | brust, ruecken | Kurzhantel | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-brust-und-trizeps-bodennah` | Kurzhantel · Brust & Trizeps · Bodennah | 8 | Mittel | kraft | brust, arme | Kurzhantel | Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-ganzkoerper-metcon-ohne-spruenge` | Kurzhantel · Ganzkörper-MetCon ohne Sprünge | 10 | Mittel | kraft | – (Ganzkörper) | Kurzhantel | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-po-und-hintere-kette-ohne-bank` | Kurzhantel · Po & hintere Kette ohne Bank | 11 | Mittel | kraft | po, beine | Kurzhantel | Knie, Hüfte, unterer Rücken |
| `kurzhantel-ruecken-und-bizeps` | Kurzhantel · Rücken & Bizeps | 10 | Mittel | kraft | ruecken, arme | Kurzhantel | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-schulter-in-drei-richtungen` | Kurzhantel · Schulter in drei Richtungen | 9 | Mittel | kraft | schultern | Kurzhantel | unterer Rücken, Schulter |
| `liegestuetz-griffwechsel-kompakt` | Liegestütz · Griffwechsel kompakt | 5 | Fortgeschritten | kraft | brust, arme | ohne | Schulter, Ellenbogen/Handgelenk |
| `miniband-ganzkoerper-fuer-unterwegs` | Miniband · Ganzkörper für unterwegs | 5 | Einsteiger | kraft | – (Ganzkörper) | Miniband | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `miniband-po-und-seitliche-huefte` | Miniband · Po & seitliche Hüfte | 9 | Mittel | kraft | po, beine | Miniband | Knie, Hüfte, unterer Rücken |
| `po-auf-der-matte` | Po auf der Matte | 13 | Einsteiger | kraft | po | ohne | Hüfte, unterer Rücken |
| `ruecken-und-schulterblaetter` | Rücken & Schulterblätter | 10 | Einsteiger | kraft | ruecken, schultern | ohne | unterer Rücken, Schulter |
| `schulter-und-trizeps-am-boden` | Schulter & Trizeps am Boden | 10 | Fortgeschritten | kraft | arme, schultern | ohne | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `stuetz-und-ruecken-im-wechsel` | Stütz & Rücken im Wechsel | 7 | Mittel | kraft | bauch, ruecken | ohne | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `bauch-finisher-6` | Bauch-Finisher 6 | 6 | Mittel | core | bauch | ohne | unterer Rücken |
| `core-im-stand-ohne-gewicht` | Core im Stand ohne Gewicht | 6 | Mittel | core | bauch | ohne | – |
| `core-fersentippen-und-beckenkippe` | Core · Fersentippen & Beckenkippe | 6 | Mittel | core | bauch | ohne | Hüfte, unterer Rücken |
| `core-kontrolle` | Core: Kontrolle statt Tempo | 10 | Einsteiger | core | bauch, po | ohne | Hüfte, unterer Rücken |
| `dynamischer-core` | Dynamischer Core | 10 | Mittel | core | bauch | ohne | Hüfte, unterer Rücken |
| `erste-liegestuetze` | Erste Liegestütze | 8 | Einsteiger | core | brust, bauch | ohne | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kettlebell-rumpf-tragen-neigen-drehen` | Kettlebell · Rumpf · Tragen, Neigen, Drehen | 11 | Fortgeschritten | core | bauch | Kettlebell | Hüfte, unterer Rücken, Schulter |
| `kurzhantel-core-auf-der-matte-no-repeat` | Kurzhantel · Core auf der Matte · No Repeat | 6 | Mittel | core | bauch | Kurzhantel | unterer Rücken |
| `kurzhantel-core-im-stand` | Kurzhantel · Core im Stand | 9 | Mittel | core | bauch | Kurzhantel | unterer Rücken, Schulter |
| `pilates-seitkette-und-beckenstabilitaet` | Pilates · Seitkette & Beckenstabilität | 11 | Mittel | core | po, bauch | ohne | Hüfte, Schulter |
| `pilates-inspirierte-stabilitaet` | Pilates-inspirierte Stabilität | 10 | Einsteiger | core | po, bauch | ohne | Hüfte, unterer Rücken |
| `seitstuetz-basis` | Seitstütz-Basis | 8 | Einsteiger | core | bauch | ohne | unterer Rücken |
| `cardio-trifft-core` | Cardio trifft Core | 13 | Mittel | hiit | beine, bauch | ohne | Knie, Hüfte, unterer Rücken |
| `cardio-sprints-10` | Cardio-Sprints 10 | 11 | Mittel | hiit | beine, po | ohne | Knie, Hüfte |
| `hiit-20-min` | HIIT 20 Minuten | 20 | Mittel | hiit | – (Ganzkörper) | ohne | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `hiit-ohne-wiederholungen` | HIIT ohne Wiederholungen | 13 | Mittel | hiit | po, beine | ohne | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `tabata-zwei-wechselpaare` | Tabata · Zwei Wechselpaare | 8 | Fortgeschritten | hiit | beine | ohne | Schulter, Ellenbogen/Handgelenk |
| `cardio-rhythmus-im-stand` | Cardio-Rhythmus im Stand | 13 | Mittel | cardio | – (Ganzkörper) | ohne | – |
| `indoor-walk-tempowechsel` | Indoor-Walk · Tempowechsel | 10 | Einsteiger | cardio | – (Ganzkörper) | ohne | – |
| `indoor-walking-einstieg` | Indoor-Walking Einstieg | 12 | Einsteiger | cardio | – (Ganzkörper) | ohne | – |
| `low-impact-intervalle` | Low-Impact-Intervalle ohne Sprünge | 15 | Einsteiger | cardio | po, beine | ohne | Knie, Hüfte |
| `mobilitaet-huefte-und-brustwirbelsaeule` | Mobilität · Hüfte & Brustwirbelsäule | 6 | Einsteiger | mobility | ruecken, po | ohne | Knie, Hüfte |

## Inhaltslücken

- hiit, cardio und mobility gibt es nur ohne Equipment, zusammen 10 Flows. mobility hat einen einzigen Flow (`mobilitaet-huefte-und-brustwirbelsaeule`).
- Kein hiit-Flow für Einsteiger (4 × mittel, 1 × fortgeschritten).
- Miniband hat 2 Flows, Kurzhantel + Bank 2. Kettlebell hat keinen core-Flow für Einsteiger (nur `kettlebell-rumpf-tragen-neigen-drehen`, fortgeschritten).
- Die waehleFlow-Regel bildet je Art einen Kreis aus drei Flows; für mobility gibt es nur einen.

Wenn Inhalt nachkommt, zuerst: mobility, dann cardio.
