# Flow-Merkmale – Vorschlag zur Abnahme

Stand 11.12.2026. Vorschlag von Claude für Art und Schwerpunkt aller 59 Flows unter
`tools/flow-import/flows/`; nach Tims Ja wandern die Werte als `art` und `fokus` in die Dateien.
Regeln: **Art** – Tabata/HIIT/Intervall mit Sprüngen → `hiit`; Walk/Ausdauer ohne Kraftanteil → `cardio`;
Mobility/Stretch/Pilates → `mobility`; überwiegend Bauch/Rumpf → `core`; sonst `kraft`.
**Schwerpunkt** – höchstens zwei Werte, nur wenn mindestens die Hälfte der Arbeitszeit darauf entfällt; sonst leer (Ganzkörper).
Rückmeldung bitte als „Zeile nennen, neuer Wert“, z. B. „`low-impact-intervalle`, Art cardio“.

So ist gerechnet:

- Arbeitszeit = `workS` der Schritte ohne Aufwärmen. Eine Übung zählt für einen Schwerpunkt, wenn einer
  ihrer Hauptmuskeln dazu gehört (wie `FOKUS_MUSKELN` im Generator); zusätzlich zählt `deep_core` als bauch
  und `abductors` (seitlicher Po) als po. Eine Übung kann so für zwei Werte zählen (Kniebeuge: beine und po).
- Dauer, Equipment und Bereiche kommen aus `flowMerkmale` (`tools/flow-import/flow-sql.ts`), gerechnet mit
  dem Katalog **nach** dem Vorschlag in `docs/katalog-heim-freigabe-2026-12.md` (Bank-Kennzeichen und neue
  Plan-Merkmale). Übungen ohne Plan-Merkmale tragen nichts zu den Bereichen bei.
- `hiit-20-min` hat Art und Schwerpunkt schon (`hiit`, leer); bleibt so.

## Überblick

| Art | Flows | davon ohne Equipment |
|---|---|---|
| kraft | 38 | 15 |
| core | 10 | 7 |
| hiit | 5 | 5 |
| cardio | 3 | 3 |
| mobility | 3 | 3 |
| **gesamt** | **59** | **33** |

| Equipment (abgeleitet) | Flows |
|---|---|
| ohne | 33 |
| Kurzhantel | 13 |
| Kurzhantel + Bank | 2 |
| Kettlebell | 9 |
| Miniband | 2 |

Kein Flow braucht `studio`.

## Bitte ansehen

**Art**

1. `cardio-trifft-core` – hiit. Hälfte Sprünge, Hälfte Rumpf am Boden; die Sprünge entscheiden nach der Regel. Alternative core.
2. `low-impact-intervalle` – kraft. Intervall-Charakter, aber ohne Sprünge und mit 40 % Kniebeuge/Ausfallschritt; weder hiit noch cardio nach der Regel. Alternative cardio, dann zählt er für das Cardio-Ziel. Es ist der einzige Intervall-Flow für Einsteiger.
3. `kurzhantel-ganzkoerper-metcon-ohne-spruenge` – kraft. „MetCon“ mit 30-s-Intervallen, aber ohne Sprünge. Alternative hiit.
4. `erste-liegestuetze` – core. Zwei Drittel der Zeit sind Unterarmstütz und Rückenstrecken, der Titel nennt Liegestütze. Alternative kraft (zählt in der Woche gleich).
5. `stuetz-und-ruecken-im-wechsel` – kraft. Rumpf genau 50 % (Handlauf, Schultertippen), also nicht „überwiegend“. Alternative core.
6. `core-im-stand-ohne-gewicht` – core. Diagonales Knieheben und Marschieren im Stand liegen nah an cardio; der Titel und der Rumpfanteil (50 %) sprechen für core.
7. `pilates-inspirierte-stabilitaet`, `pilates-seitkette-und-beckenstabilitaet` – mobility nach der Pilates-Regel. Inhaltlich sind es Kraftübungen für Rumpf und Hüfte (Dead Bug, Clamshell, Seitstütz); als mobility zählen sie nur als Bonus, nicht für das Kraft-Ziel. Alternative core.

**Schwerpunkt**

8. `bodyweight-ganzkoerper-a`, `bodyweight-ganzkoerper-b`, `kurzhantel-ganzkoerper-b`, `kurzhantel-ganzkoerper-metcon-ohne-spruenge` – leer statt po (bzw. beine, po). po erreicht genau 50 % nur, weil Kniebeuge und Ausfallschritt den Po als Hauptmuskel tragen; die Flows heißen Ganzkörper und decken Druck, Zug und Rumpf mit ab.
9. `ganzkoerper-halten-und-loesen` – beine statt beine, po; gleicher Grund (po 52 % nur über Kniebeuge und Ausfallschritt). Die Beine haben 67 %.
10. `bauch-beine-po-kompakt` – po. Der Titel nennt drei Bereiche; nur po erreicht die Hälfte (71 %), beine und bauch je 29 %.
11. Oberkörper-Flows ohne Wert über 50 %: `kettlebell-ruecken-brust-und-core` (brust 40, ruecken 40) und `kurzhantel-ruecken-und-bizeps` (ruecken 40, arme 40) bleiben leer; `kurzhantel-oberkoerper` bekommt nur schultern (50), `kurzhantel-brust-und-ruecken-ohne-bank` nur brust (50). Liest man die Regel als „zwei Werte zusammen mindestens die Hälfte“, bekämen sie brust, ruecken bzw. ruecken, arme.

**Abgeleitete Werte**

12. `kurzhantel-ruecken-und-bizeps` – Equipment nur Kurzhantel, obwohl die Beschreibung eine Trainingsbank zum Abstützen nennt. Grund: Das Katalog-Dokument schlägt für `db_row_supported` keine Bank vor (Stuhl oder Sofa reicht). Folgt Tim dort „Bank“, wird der Flow Kurzhantel + Bank.
13. Bereiche fehlen, wo Übungen keine Plan-Merkmale haben: Sprünge (`bw_squat_jump`, `bw_skater_jump`, `bw_burpee_jump`), Burpee, Mountain Climber, Plank, Seitstütz und alle Cardio-Bewegungen im Stand. Folge: Die drei Cardio-Flows und `core-im-stand-ohne-gewicht` haben gar keine belasteten Bereiche und fallen bei Beschwerden nie heraus; Sprung-Flows zeigen Knie nur, wenn zusätzlich eine Kniebeuge drin ist; `tabata-zwei-wechselpaare` (Kniebeugensprung) hat deshalb nur Schulter und Ellenbogen/Handgelenk.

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
| `kettlebell-hintere-kette-ohne-kniebeugen-und-ausfallschritte` | Kettlebell · Hintere Kette ohne Kniebeugen & Ausfallschritte | 13 | Mittel | kraft | po | Kettlebell | Knie, Hüfte, unterer Rücken, Schulter |
| `kettlebell-kraft-und-kurze-swing-bloecke` | Kettlebell · Kraft & kurze Swing-Blöcke | 12 | Fortgeschritten | kraft | – (Ganzkörper) | Kettlebell | Knie, Hüfte, unterer Rücken, Schulter |
| `kettlebell-ruecken-brust-und-core` | Kettlebell · Rücken, Brust & Core | 10 | Mittel | kraft | – (Ganzkörper) | Kettlebell | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kettlebell-schulter-und-arme-im-stand` | Kettlebell · Schulter & Arme im Stand | 12 | Mittel | kraft | schultern | Kettlebell | Knie, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-arme-kompakt` | Kurzhantel Arme kompakt | 11 | Einsteiger | kraft | arme | Kurzhantel + Bank | Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-ganzkoerper-a` | Kurzhantel Ganzkörper A | 19 | Einsteiger | kraft | – (Ganzkörper) | Kurzhantel | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-ganzkoerper-b` | Kurzhantel Ganzkörper B | 21 | Mittel | kraft | – (Ganzkörper) | Kurzhantel | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-oberkoerper` | Kurzhantel Oberkörper: Zug & Druck | 15 | Mittel | kraft | schultern | Kurzhantel + Bank | unterer Rücken, Schulter |
| `kurzhantel-beine-mit-stufe` | Kurzhantel · Beine mit Stufe | 12 | Mittel | kraft | beine, po | Kurzhantel | Knie, Hüfte, unterer Rücken |
| `kurzhantel-beine-seite-und-waden` | Kurzhantel · Beine · Seite & Waden | 12 | Mittel | kraft | beine, po | Kurzhantel | Knie, Hüfte |
| `kurzhantel-brust-und-ruecken-ohne-bank` | Kurzhantel · Brust & Rücken ohne Bank | 8 | Mittel | kraft | brust | Kurzhantel | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-brust-und-trizeps-bodennah` | Kurzhantel · Brust & Trizeps · Bodennah | 8 | Mittel | kraft | brust, arme | Kurzhantel | Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-ganzkoerper-metcon-ohne-spruenge` | Kurzhantel · Ganzkörper-MetCon ohne Sprünge | 10 | Mittel | kraft | – (Ganzkörper) | Kurzhantel | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-po-und-hintere-kette-ohne-bank` | Kurzhantel · Po & hintere Kette ohne Bank | 11 | Mittel | kraft | po | Kurzhantel | Knie, Hüfte, unterer Rücken |
| `kurzhantel-ruecken-und-bizeps` | Kurzhantel · Rücken & Bizeps | 10 | Mittel | kraft | – (Ganzkörper) | Kurzhantel | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kurzhantel-schulter-in-drei-richtungen` | Kurzhantel · Schulter in drei Richtungen | 9 | Mittel | kraft | schultern | Kurzhantel | unterer Rücken, Schulter |
| `liegestuetz-griffwechsel-kompakt` | Liegestütz · Griffwechsel kompakt | 5 | Fortgeschritten | kraft | brust | ohne | Schulter, Ellenbogen/Handgelenk |
| `low-impact-intervalle` | Low-Impact-Intervalle ohne Sprünge | 15 | Einsteiger | kraft | beine, po | ohne | Knie, Hüfte |
| `miniband-ganzkoerper-fuer-unterwegs` | Miniband · Ganzkörper für unterwegs | 5 | Einsteiger | kraft | – (Ganzkörper) | Miniband | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `miniband-po-und-seitliche-huefte` | Miniband · Po & seitliche Hüfte | 9 | Mittel | kraft | po | Miniband | Knie, Hüfte, unterer Rücken |
| `po-auf-der-matte` | Po auf der Matte | 13 | Einsteiger | kraft | po | ohne | Hüfte, unterer Rücken |
| `ruecken-und-schulterblaetter` | Rücken & Schulterblätter | 10 | Einsteiger | kraft | ruecken | ohne | unterer Rücken, Schulter |
| `schulter-und-trizeps-am-boden` | Schulter & Trizeps am Boden | 10 | Fortgeschritten | kraft | arme | ohne | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `stuetz-und-ruecken-im-wechsel` | Stütz & Rücken im Wechsel | 7 | Mittel | kraft | bauch | ohne | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `bauch-finisher-6` | Bauch-Finisher 6 | 6 | Mittel | core | bauch | ohne | unterer Rücken |
| `core-im-stand-ohne-gewicht` | Core im Stand ohne Gewicht | 6 | Mittel | core | bauch | ohne | – |
| `core-fersentippen-und-beckenkippe` | Core · Fersentippen & Beckenkippe | 6 | Mittel | core | bauch | ohne | Hüfte, unterer Rücken |
| `core-kontrolle` | Core: Kontrolle statt Tempo | 10 | Einsteiger | core | bauch | ohne | Hüfte, unterer Rücken |
| `dynamischer-core` | Dynamischer Core | 10 | Mittel | core | bauch | ohne | Hüfte, unterer Rücken |
| `erste-liegestuetze` | Erste Liegestütze | 8 | Einsteiger | core | – (Ganzkörper) | ohne | unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `kettlebell-rumpf-tragen-neigen-drehen` | Kettlebell · Rumpf · Tragen, Neigen, Drehen | 11 | Fortgeschritten | core | bauch | Kettlebell | Hüfte, unterer Rücken, Schulter |
| `kurzhantel-core-auf-der-matte-no-repeat` | Kurzhantel · Core auf der Matte · No Repeat | 6 | Mittel | core | bauch | Kurzhantel | unterer Rücken |
| `kurzhantel-core-im-stand` | Kurzhantel · Core im Stand | 9 | Mittel | core | bauch | Kurzhantel | unterer Rücken, Schulter |
| `seitstuetz-basis` | Seitstütz-Basis | 8 | Einsteiger | core | bauch | ohne | unterer Rücken |
| `cardio-trifft-core` | Cardio trifft Core | 13 | Mittel | hiit | beine, bauch | ohne | Knie, Hüfte, unterer Rücken |
| `cardio-sprints-10` | Cardio-Sprints 10 | 11 | Mittel | hiit | beine, po | ohne | Knie, Hüfte |
| `hiit-20-min` | HIIT 20 Minuten | 20 | Mittel | hiit | – (Ganzkörper) | ohne | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `hiit-ohne-wiederholungen` | HIIT ohne Wiederholungen | 13 | Mittel | hiit | – (Ganzkörper) | ohne | Knie, Hüfte, unterer Rücken, Schulter, Ellenbogen/Handgelenk |
| `tabata-zwei-wechselpaare` | Tabata · Zwei Wechselpaare | 8 | Fortgeschritten | hiit | beine | ohne | Schulter, Ellenbogen/Handgelenk |
| `cardio-rhythmus-im-stand` | Cardio-Rhythmus im Stand | 13 | Mittel | cardio | – (Ganzkörper) | ohne | – |
| `indoor-walk-tempowechsel` | Indoor-Walk · Tempowechsel | 10 | Einsteiger | cardio | – (Ganzkörper) | ohne | – |
| `indoor-walking-einstieg` | Indoor-Walking Einstieg | 12 | Einsteiger | cardio | – (Ganzkörper) | ohne | – |
| `mobilitaet-huefte-und-brustwirbelsaeule` | Mobilität · Hüfte & Brustwirbelsäule | 6 | Einsteiger | mobility | ruecken, po | ohne | Knie, Hüfte |
| `pilates-seitkette-und-beckenstabilitaet` | Pilates · Seitkette & Beckenstabilität | 11 | Mittel | mobility | po | ohne | Hüfte, Schulter |
| `pilates-inspirierte-stabilitaet` | Pilates-inspirierte Stabilität | 10 | Einsteiger | mobility | – (Ganzkörper) | ohne | Hüfte, unterer Rücken |

## Inhaltslücken

- hiit, cardio und mobility gibt es nur ohne Equipment, zusammen 11 Flows. Davon ist ein einziger reiner Mobility-Flow (`mobilitaet-huefte-und-brustwirbelsaeule`); die beiden anderen sind Pilates.
- Kein hiit-Flow für Einsteiger (4 × mittel, 1 × fortgeschritten).
- Miniband hat 2 Flows, Kurzhantel + Bank 2. Kettlebell hat keinen core-Flow für Einsteiger (nur `kettlebell-rumpf-tragen-neigen-drehen`, fortgeschritten).
- Die waehleFlow-Regel bildet je Art einen Kreis aus drei Flows; für cardio und mobility ist das schon der ganze Bestand.

Wenn Inhalt nachkommt, zuerst: cardio und mobility, je mindestens drei weitere.
