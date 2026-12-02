# HIIT 20 Minuten: Kamera-Zählung frontal (Handy vor der Matte)

Stand 29.11.2026. Spec `docs/superpowers/specs/2026-11-29-flow-frontal-design.md`, Plan `docs/superpowers/plans/2026-11-29-flow-frontal.md`.

Seit diesem Stand gilt der Flow nur noch **frontal**: Das Handy steht hochkant fest vor der Matte, man schaut zur Kamera. Auf dem Bauch und im Stütz liegt man mit dem Kopf zur Kamera, auf dem Rücken mit den Füßen zur Kamera, sitzend mit dem Gesicht zur Kamera. Die App sagt in jedem Kamera-Schritt „Handy vor die Matte – schau zur Kamera“. Die frühere Prüfung an KI-Videos in Seitenansicht (`docs/flows/hiit-20-min-kamera-bericht.md`) bleibt als Beleg, entscheidet aber nicht mehr über den Flow.

## Ablauf der Prüfung

- **Aufnahmen:** Tim, 29.11.2026, iPhone hochkant am Boden vor der Matte, in seiner Wohnung. Die Videos bleiben auf seinem Mac. Im Repo liegen nur die Skelette (`data/koerperbild/frontal/<key>.skelett.json`, gerechnet mit `skelette-rechnen`, Apples Vision wie in der App) und die Wahrheit (`data/koerperbild/frontal/wahrheit.json`).
- **Wahrheit:** von Hand gezählt an Kontaktbögen (2–4 Bilder je Sekunde), dazu ein Blick auf Ellbogenwinkel bzw. Nasenlage. Je Aufnahme ein **Prüfabschnitt**, der beginnt, sobald Tim in der Startlage ist. Im Flow nimmt man die Startlage in der Pause davor ein.
- **Test:** `FlowFrontalAbspielTests` spielt jede Aufnahme einmal über ihren Abschnitt durch den `FlowZaehler` (Tempo 1 / 0 / 1, kein Loop). Wie in der App bekommt der Zähler schon 1,5 s vor dem Abschnitt Bilder (Vorlauf, ohne `start`), so dass die Erkennung beim Start bestanden ist.
  - Zählen besteht bei einer Abweichung von höchstens `max(1, Wahrheit / 10)`.
  - Halten besteht bei 0,9 bis 1,1 × Wahrheit.
  - Ein Schlüssel steht genau dann in `data/koerperbild/flow-zuordnung.json`, wenn er besteht.
- **Auskunft ab 0:** dieselben Fälle über die ganze Aufnahme, inklusive Hinlegen und Aufstellen. Entscheidet nicht.
- **Gegenproben:** Abschnitte aus den Aufnahmen, in denen ein Signal nichts zählen bzw. halten darf.

```bash
cd apps/ios-member/Packages/Koerperbild
swift test --filter FlowFrontalAbspielTests
```

## Ergebnis

| Schritt | Übung | Schlüssel | Profil / Signal / Seite / beginnt mit | Abschnitt | Wahrheit | Gezählt bzw. gehalten | Erkannt | Ab 0 (Auskunft) | Ergebnis |
|---|---|---|---|---|---|---|---|---|---|
| 1 | High Kicks | `bw_high_kicks` | frontal_kopf / fuss_luecke / jede / heben | 1,5–15,0 s | 10 | 10 | 100 % | 10 | bestanden (Hypothese) |
| 4 | Klappmesser | `bw_v_up` | frontal_kopf / kopf_hoehe / beide / heben | 2,7–17,6 s | 6 | 6 | 100 % | 6 | bestanden |
| 8 | Plank | `bw_plank` | frontal_kopf / haltung_plank_frontal / beide | 1,5–14,7 s | 9,5 s | 9,53 s | 88 % | 10,15 s | bestanden (Halten) |
| 10 | Russian Twist | `bw_russian_twist` | frontal_kopf / kopf_seitlich / jede / heben | 2,3–13,0 s | 8 | 8 | 100 % | 8 | bestanden |
| 12 | Liegestütz | `bw_pushup` | oberkoerper / ellbogen / beide / senken | 2,6–14,8 s | 5 | 5 | 100 % | 8 | bestanden |

Gegenproben, alle 0:

| Signal | Aufnahme und Abschnitt | Lage |
|---|---|---|
| `haltung_plank_frontal` | Russian Twist 2,3–13,0 s | Sitzen |
| `haltung_plank_frontal` | High Kicks 1,5–15,0 s | Stehen |
| `haltung_plank_frontal` | Klappmesser 2,3–17,6 s | Rücken, Sitzen |
| `fuss_luecke` | High Kicks 0,3–1,5 s | Gehen zur Startposition |
| `fuss_luecke` | High Kicks 14,8–15,8 s | Stehen |
| `kopf_seitlich` | Liegestütz 2,6–14,8 s | Kopf nickt |
| `kopf_seitlich` | Klappmesser 2,3–17,6 s | keine Drehung |

Beim Plank liegt Tim ab 11,5 s flach auf dem Bauch. Der Abschnitt schließt das ein, und die Zeit bleibt dort stehen.

## Neue Signale und Profil

- **Profil `frontal_kopf`:** Pflicht ist nur die Nase, alles Weitere bringt das Signal mit. Hüfte, Knie und Füße sind frontal am Boden fast nie sicher (Plank 0 %, Liegestütz 9 %, Klappmesser 0 %). Gilt nur im Flow. Die Person gilt erst nach **2 s** ohne Pflichtgelenke als verloren (sonst 1 s), weil beim Klappmesser die Füße in der Liegephase bis 1,6 s die ganze Person verdecken. Mit 1 s kostete jede Rückkehr eine Wiederholung (3 statt 6).
- **`kopf_seitlich`:** Nase gegen Schultermitte, geteilt durch die Schulterbreite. Je Seite der Ausschlag zu ihr. In der Drehung ±60 bis ±130, in Ruhe ±5.
- **`kopf_hoehe`:** Nasenhöhe im Bild × 500, ohne Bezug auf die Schultern (beim Klappmesser nur in ~45 % der Bilder sicher). Je Wiederholung etwa 95.
- **`fuss_luecke`:** je Seite 100, wenn der eigene Fuß unsicher ist und der andere sicher, sonst 0. Beide Hüften müssen sicher sein. Der Ausschlag gilt erst, wenn der Fuß mindestens 0,2 s fehlt (Fußgelenke flackern; ein Einzelbild ohne Fuß zählte sonst als Kick). Bilder ohne Wert bis 0,25 s unterbrechen eine Lücke nicht.
- **`haltung_plank_frontal`:** beide Hände mindestens 0,6 Schulterbreiten unter ihrer Schulter (Stütz: 0,92–1,10), Nase höchstens 0,35 Schulterbreiten über der Schultermitte (Stütz 0,13–0,21, Stehen ab 0,41, Sitzen Median 0,56). Keine Ruheregel.
- **Liegestütz** braucht kein neues Signal: Profil `oberkoerper`, Ellbogenwinkel.

## Schritte mit Uhr (bis ihre Frontal-Aufnahme besteht)

Diese Schritte waren bis 29.11.2026 an Seitenansicht-Videos geprüft. Frontal sind sie noch nicht belegt und laufen deshalb mit der Uhr. Ihre Seitenwerte stehen in `data/koerperbild/seitlich-geprueft.json` (gelten weiter im Debug-Training außerhalb des Flows) und in `docs/flows/hiit-20-min-kamera-bericht.md`.

| # | Schritt | Schlüssel | Lage zur Kamera |
|---|---|---|---|
| 2, 6 | Burpee | `bw_burpee_slow` | stehend, Gesicht zur Kamera |
| 3 | Jumping Jack | `bw_jumping_jack` | stehend |
| 5 | Mini Scissor Kicks | `bw_scissor_kicks` | Rücken, Füße zur Kamera |
| 7 | Squat-Pulse | `bw_squat_pulse` | stehend |
| 9 | Rückenstrecken – liegend | `bw_back_extension_floor` | Bauch, Kopf zur Kamera |
| 11 | Ausfallschritt – rückwärts | `bw_reverse_lunge` | stehend |
| 13 | Beinheben – liegend | `bw_leg_raise_lying` | Rücken, Füße zur Kamera |
| 14 | Strecksprung | `bw_squat_jump` | stehend |
| 15 | Kniebeuge mit Bodenberührung | `bw_squat_floor_touch` | stehend |
| 16 | Plank mit Knie zur Brust | `bw_mountain_climber` | Stütz, Kopf zur Kamera |
| 17 | Flutter Kicks | `bw_flutter_kicks` | Rücken, Füße zur Kamera |
| 18 | Skater Jumps | `bw_skater_jump` | stehend |
| 19 | Crunch-Halten | `bw_crunch_hold` | Rücken, Füße zur Kamera |
| 20 | Burpee mit Strecksprung | `bw_burpee_jump` | stehend |

Wie man sie aufnimmt und einträgt: `docs/flows/frontal-aufnahme.md`.

## Vorbehalte

- **Eine Person, ein Raum, eine Kleidung, Gegenlicht.** Alle Schwellen sind an Tims Aufnahmen gemessen. Vor einer Freigabe braucht es weitere Personen.
- **Erste Wiederholung:** Die Erkennung braucht 1 s, bis sie besteht. Die App füttert den Zähler schon im Vorlauf vor dem Schritt; ohne diesen Vorlauf (etwa wenn man erst mit dem Start ins Bild kommt) fiele die erste Wiederholung weg (so zählte der Test ohne Vorlauf Klappmesser 5 statt 6 und Russian Twist 7 statt 8).
- **Liegestütz beim Hinlegen:** Ab Sekunde 0 zählt die Aufnahme 8 statt 5. Beim Hinlegen und beim Wechsel in die Schrägansicht entstehen Fehlzählungen. Im Flow liegt man zu Beginn der Arbeitsphase schon.
- **Liegestütz nur aus ~2 m:** Sehr nah an der Kamera (unter 1 m) wird die Person kaum erkannt, schräg zählt es 2 von 5.
- **High Kicks beruhen auf einer Erkennungslücke,** nicht auf einer Messung. Andere Kleidung, anderes Licht oder ein Kick, der den Fuß sichtbar lässt, kann das kippen. Ein Fuß, der länger als 0,2 s im Gegenlicht verschwindet, zählt als Kick.
- **Plank frontal** unterscheidet nicht, ob man auf den Füßen oder auf den Knien stützt. Ist eine Hand verdeckt, ruht die Zeit (beide Hände sind Pflicht, sonst liefen im Sitzen 0,3 s).
- **Klappmesser ohne Schulterbezug:** Der Wert hängt vom Abstand zur Kamera ab. Bei deutlich weniger als 2 m wird der Ausschlag größer, bei mehr kleiner.
- **2 s bis „nicht erkannt“** bei Frontal-Schritten: Der Hinweis „Kamera sieht dich gerade nicht“ kommt 1 s später als sonst.
- **Simulator:** Die Debug-Abspielquelle spielt im Simulator das KI-Katalogvideo von der Seite. Mit frontalen Profilen zählt der Simulator dort nicht sinnvoll. Geprüft wird am Mac (Test) und am iPhone.
