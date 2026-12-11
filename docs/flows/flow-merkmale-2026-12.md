# Flow-Merkmale

Stand 11.12.2026, von Tim abgenommen am 11.12.2026 (bis auf die als „von Claude festgelegt“ markierte Auslegung). Art und Schwerpunkt aller 59 Flows unter
`tools/flow-import/flows/`; die Werte stehen als `art` und `fokus` in den Dateien.
Regeln: **Art** – Tabata/HIIT/Intervall mit Sprüngen → `hiit`; Walk/Ausdauer ohne Kraftanteil → `cardio`;
Mobility/Stretch → `mobility`; überwiegend Bauch/Rumpf → `core`; sonst `kraft`.
**Schwerpunkt** – die zwei stärksten Werte, wenn sie zusammen mindestens die Hälfte der Arbeitszeit
erreichen; sonst leer (Ganzkörper).

So ist gerechnet:

- Arbeitszeit = `workS` der Schritte ohne Aufwärmen. Eine Übung zählt für einen Schwerpunkt, wenn einer
  ihrer Hauptmuskeln dazu gehört (wie `FOKUS_MUSKELN` im Generator); zusätzlich zählt `deep_core` als bauch
  und `abductors` (seitlicher Po) als po. Eine Übung kann so für zwei Werte zählen (Kniebeuge: beine und po).
- Schwerpunkt (Tims Regel): die zwei stärksten Werte, wenn sie zusammen mindestens die Hälfte der Arbeitszeit
  erreichen. Gleichstand und Ganzkörper: siehe „Auslegung“ unten.
- Dauer, Equipment und Bereiche kommen aus `flowMerkmale` (`tools/flow-import/flow-sql.ts`), gerechnet mit
  dem Katalog nach `docs/katalog-heim-freigabe-2026-12.md`. Übungen ohne Plan-Merkmale (Sprünge, Burpee,
  Mountain Climber, Plank, Seitstütz, Cardio-Bewegungen im Stand) tragen nichts zu den Bereichen bei; die
  Walk-/Schritt-Flows und `core-im-stand-ohne-gewicht` haben deshalb keine belasteten Bereiche.

## Entschieden am 11.12.2026

1. `pilates-inspirierte-stabilitaet` und `pilates-seitkette-und-beckenstabilitaet`: core statt mobility.
2. `low-impact-intervalle`: cardio statt kraft.
3. Einarmig abgestütztes Rudern und Kickback brauchen keine Bank; `kurzhantel-ruecken-und-bizeps` bleibt Kurzhantel ohne Bank.
4. Kettlebell-Swing ohne Freigabe (betrifft nur den Katalog).
5. Schwerpunkt: die zwei stärksten Werte zusammen mindestens die Hälfte.

Alle anderen Vorschläge gelten wie geschrieben.

**Auslegung bei Gleichstand und Ganzkörper (von Claude festgelegt, nicht von Tim entschieden):**

- Werte mit 0 % zählen nicht.
- Gleichstand um einen Platz: Titel oder Beschreibung entscheiden; geben sie keinen Hinweis, bleibt der Platz
  frei. Ein klarer erster Platz steht dann allein, aber nur, wenn er selbst die Hälfte erreicht.
  - Vom Titel entschieden: `kurzhantel-brust-und-ruecken-ohne-bank` → brust, ruecken (ruecken und schultern je
    25 %, Titel nennt Rücken); `schulter-und-trizeps-am-boden` → arme, schultern (Titel nennt Schulter);
    `stuetz-und-ruecken-im-wechsel` → bauch, ruecken (Titel nennt Rücken).
  - Ohne Hinweis, nur erster Platz: `kurzhantel-oberkoerper` → schultern (50 %; brust und ruecken je 33 %,
    Titel „Zug & Druck“ und Beschreibung „Brust, Rücken und Schultern“ nennen beide);
    `bauch-beine-po-kompakt` → po (Titel nennt beine und bauch gleich); `core-im-stand-ohne-gewicht` → bauch;
    `tabata-zwei-wechselpaare` → beine.
  - Kein Gleichstand, sondern zwei gleich starke erste Werte: `erste-liegestuetze` (brust, bauch je 33 %) und
    `pilates-inspirierte-stabilitaet` (po, bauch je 33 %, beine 17 %) bekommen beide.
- Schon nach der Regel leer (keine Ausnahme nötig): `ganzkoerper-in-drei-kraftbloecken`,
  `kurzhantel-ganzkoerper-a`, `kettlebell-kraft-und-kurze-swing-bloecke` (zwei stärkste unter der Hälfte),
  `kettlebell-fundament`, `miniband-ganzkoerper-fuer-unterwegs`, `hiit-20-min`, `cardio-rhythmus-im-stand`
  (Gleichstand ohne Hinweis, erster Platz unter der Hälfte), `indoor-walk-tempowechsel` (kein Wert).
- Ausnahme Ganzkörper – Kriterium: Der Titel nennt Ganzkörper **und** der Hauptteil enthält Bein- und
  Drückübungen. Dann bleibt der Schwerpunkt leer, obwohl die Regel po und beine ergäbe (beide erreichen die
  Hälfte nur, weil Kniebeuge und Ausfallschritt den Po als Hauptmuskel tragen). Betroffen:
  `bodyweight-ganzkoerper-a`, `bodyweight-ganzkoerper-b`, `kurzhantel-ganzkoerper-b`,
  `kurzhantel-ganzkoerper-metcon-ohne-spruenge`.
  `kettlebell-ganzkoerper-kraftpyramide-ohne-spruenge` heißt Ganzkörper, hat aber keine Drückübung
  (Kreuzheben, Ausfallschritt, Rudern) und behält beine, po.
- Nicht vom Kriterium gedeckt, derzeit so in den Daten (offen, in dieser Runde nicht geändert):
  `hiit-ohne-wiederholungen` ist leer, obwohl der Titel nicht Ganzkörper nennt (Regel: po, beine);
  `ganzkoerper-halten-und-loesen` hat nur beine, obwohl es keine Drückübung hat (Regel: beine, po).
- Ausnahme Walk/Schritt ohne Kraftanteil: `indoor-walking-einstieg` bleibt leer (Regel: po, beine über Step Touch,
  Step Jack und Fersen zum Gesäß).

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
| `beine-und-balance-im-stand` | Beine & Balance im Stand | 12 | Einsteiger | kraft | beine, po | ohne | Knie, Hüfte |
| `beine-po-basis` | Beine & Po: Kraft ohne Sprünge | 19 | Mittel | kraft | beine, po | Kurzhantel | Knie, Hüfte, unterer Rücken |
| `beine-beuge-und-ausfallschritt` | Beine · Beuge & Ausfallschritt | 12 | Einsteiger | kraft | beine, po | ohne | Knie, Hüfte |
| `beine-vorwaerts-und-seitwaerts` | Beine · Vorwärts & seitwärts | 12 | Mittel | kraft | beine, po | ohne | Knie, Hüfte, unterer Rücken |
| `bodyweight-ganzkoerper-a` | Bodyweight Ganzkörper A | 13 | Einsteiger | kraft | – (Ganzkörper) | ohne | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `bodyweight-ganzkoerper-b` | Bodyweight Ganzkörper B | 13 | Mittel | kraft | – (Ganzkörper) | ohne | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `einbein-power` | Einbein-Power | 13 | Mittel | kraft | po, beine | ohne | Knie, Hüfte, unterer Rücken |
| `ganzkoerper-in-drei-kraftbloecken` | Ganzkörper in drei Kraftblöcken | 16 | Mittel | kraft | – (Ganzkörper) | ohne | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `ganzkoerper-halten-und-loesen` | Ganzkörper · Halten & Lösen | 8 | Mittel | kraft | beine | ohne | Knie, Hüfte |
| `kettlebell-fundament` | Kettlebell Fundament | 17 | Einsteiger | kraft | – (Ganzkörper) | Kettlebell | Knie, Hüfte, unterer Rücken, Schulter |
| `kettlebell-beine-und-balance` | Kettlebell · Beine & Balance | 12 | Mittel | kraft | beine, po | Kettlebell | Knie, Hüfte, unterer Rücken |
| `kettlebell-clean-und-press-technik-minuten` | Kettlebell · Clean & Press · Technik-Minuten | 18 | Mittel | kraft | beine, po | Kettlebell | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kettlebell-ganzkoerper-kraftpyramide-ohne-spruenge` | Kettlebell · Ganzkörper · Kraftpyramide ohne Sprünge | 13 | Mittel | kraft | beine, po | Kettlebell | Knie, Hüfte, unterer Rücken, Schulter |
| `kettlebell-hintere-kette-ohne-kniebeugen-und-ausfallschritte` | Kettlebell · Hintere Kette ohne Kniebeugen & Ausfallschritte | 13 | Mittel | kraft | po, ruecken | Kettlebell | Knie, Hüfte, unterer Rücken, Schulter |
| `kettlebell-kraft-und-kurze-swing-bloecke` | Kettlebell · Kraft & kurze Swing-Blöcke | 12 | Fortgeschritten | kraft | – (Ganzkörper) | Kettlebell | Knie, Hüfte, unterer Rücken, Schulter |
| `kettlebell-ruecken-brust-und-core` | Kettlebell · Rücken, Brust & Core | 10 | Mittel | kraft | brust, ruecken | Kettlebell | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kettlebell-schulter-und-arme-im-stand` | Kettlebell · Schulter & Arme im Stand | 12 | Mittel | kraft | schultern, arme | Kettlebell | Knie, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-arme-kompakt` | Kurzhantel Arme kompakt | 11 | Einsteiger | kraft | arme | Kurzhantel + Bank | Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-ganzkoerper-a` | Kurzhantel Ganzkörper A | 19 | Einsteiger | kraft | – (Ganzkörper) | Kurzhantel | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-ganzkoerper-b` | Kurzhantel Ganzkörper B | 21 | Mittel | kraft | – (Ganzkörper) | Kurzhantel | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-oberkoerper` | Kurzhantel Oberkörper: Zug & Druck | 15 | Mittel | kraft | schultern | Kurzhantel + Bank | unterer Rücken, Schulter |
| `kurzhantel-beine-mit-stufe` | Kurzhantel · Beine mit Stufe | 12 | Mittel | kraft | beine, po | Kurzhantel | Knie, Hüfte, unterer Rücken |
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
| `hiit-ohne-wiederholungen` | HIIT ohne Wiederholungen | 13 | Mittel | hiit | – (Ganzkörper) | ohne | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `tabata-zwei-wechselpaare` | Tabata · Zwei Wechselpaare | 8 | Fortgeschritten | hiit | beine | ohne | Schulter, Ellenbogen/Handgelenk |
| `cardio-rhythmus-im-stand` | Cardio-Rhythmus im Stand | 13 | Mittel | cardio | – (Ganzkörper) | ohne | – |
| `indoor-walk-tempowechsel` | Indoor-Walk · Tempowechsel | 10 | Einsteiger | cardio | – (Ganzkörper) | ohne | – |
| `indoor-walking-einstieg` | Indoor-Walking Einstieg | 12 | Einsteiger | cardio | – (Ganzkörper) | ohne | – |
| `low-impact-intervalle` | Low-Impact-Intervalle ohne Sprünge | 15 | Einsteiger | cardio | beine, po | ohne | Knie, Hüfte |
| `mobilitaet-huefte-und-brustwirbelsaeule` | Mobilität · Hüfte & Brustwirbelsäule | 6 | Einsteiger | mobility | ruecken, po | ohne | Knie, Hüfte |

## Inhaltslücken

- hiit, cardio und mobility gibt es nur ohne Equipment, zusammen 10 Flows. mobility hat einen einzigen Flow (`mobilitaet-huefte-und-brustwirbelsaeule`).
- Kein hiit-Flow für Einsteiger (4 × mittel, 1 × fortgeschritten).
- Miniband hat 2 Flows, Kurzhantel + Bank 2. Kettlebell hat keinen core-Flow für Einsteiger (nur `kettlebell-rumpf-tragen-neigen-drehen`, fortgeschritten).
- Die waehleFlow-Regel bildet je Art einen Kreis aus drei Flows; für mobility gibt es nur einen.

Wenn Inhalt nachkommt, zuerst: mobility, dann cardio.
