# Alle Flows: Kamera-Zählung gegen die Übungsvideos (erster Schuss)

Stand 11.12.2026. Frage: Wie gut kann der `FlowZaehler` die Übungen der 59 Flows zählen, wenn man nur die Übungsvideos aus dem Katalog nimmt? Bisher zählt im Flow nur, was in `data/koerperbild/flow-zuordnung.json` steht (HIIT, frontal an Tims Aufnahmen geprüft). Alle anderen Flows laufen auf der Uhr.

Das ist eine Prüfung am KI-Video, keine Freigabe. Was hier besteht, entspricht dem Stand von `seitlich-geprueft.json` beim HIIT-Flow: Das Signal trägt am Video. Ob es am Handy-Aufstellort im Flow und an einem echten Menschen trägt, ist offen (siehe „Was das nicht beweist“).

## Ergebnis in Zahlen

- 115 Übungen kommen in den Flows vor, alle haben Video und Skelettdatei.
- **91 bestehen** (Zählung am Video innerhalb der Toleranz), 12 fallen durch, 9 sind Halteübungen, bei 3 ist die Zahl im Video selbst nicht eindeutig. Ohne die zwei neuen Signale (unten) waren es 87.
- Auf die Schritte gerechnet: **632 von 738 Flow-Schritten (86 %)** würden zählen (vorher 582, 79 %) (Plank und Crunch-Halten messen die Haltezeit wie im HIIT-Flow).
- 30 Flows zählen vollständig, 14 zu mindestens 75 %, 12 zu mindestens 50 %, 3 darunter (vorher 19 / 17 / 19 / 4).
- Kontrolle: Die HIIT-Übungen kommen genau wie im Bericht vom 29.11.2026 heraus (z. B. Jumping Jack 17/17, High Kicks 15/16, Burpee 6/6, Scissor und Flutter durchgefallen).

## Ablauf

1. **Suchlauf** (`FlowSuchlaufTests`, Paket `Koerperbild`, läuft nur mit Umgebungsvariable): Jedes Skelett wird wie in `FlowZaehlerAbspielTests` ab t = 0 in Schleife 40 s lang durch den `FlowZaehler` gespielt, für jede Kombination aus 5 Profilen × 12 Signalen × Seite (beide/jede) × Beginn (senken/heben), Tempo 1/0/1. 27.600 Läufe, rund 2,5 Minuten.

       FLOW_SUCHLAUF=<schluessel.txt> FLOW_SUCHLAUF_AUS=<suchlauf.tsv> swift test -c release --filter FlowSuchlaufTests

2. **Erwartung unabhängig vom Zähler**: Wiederholungen je Schleife aus den Videobildern selbst (Abstand jedes Bildes zum Startbild, `tools/kamera-zuordnung/video-zyklen.py`). Die 60 Videos vom 11.12. sind als „hin und zurück“ gebaut (`loop_bau.py`), zeigen also eine Bewegung je Schleife. Wo der Zähler genau das Doppelte fand, habe ich die Kontaktbögen Bild für Bild angesehen: Marschieren, Knieheben, Boxschlag, Bicycle Crunch, Thread the Needle und Trizeps über Kopf zeigen wirklich zwei Wiederholungen je Schleife (erwartet also 2). Knie diagonal und Wadenheben zeigen eine.
3. **Auswahl ohne Rosinenpicken** (`tools/kamera-zuordnung/flow-suchlauf-auswertung.py`): Je Übung ein Profil nach Körperlage (stehend, Oberkörper, Stütz, liegend) und eine feste Reihenfolge anatomisch passender Signale (Kniebeuge: knie, dann huefte …; Curl: ellbogen, dann schulter …). Gewählt wird das erste Signal dieser Reihenfolge, das besteht. Ein Signal, das nur zufällig die richtige Zahl liefert, aber nicht zur Bewegung passt, zählt nicht. „Ersatzsignal“ heißt: Das erste Signal der Reihenfolge fiel durch, ein späteres bestand.
4. **Toleranz wie im HIIT-Bericht**: höchstens 1 daneben, ab 20 erwarteten höchstens ein Zehntel. Zusätzlich muss der Zähler die Person in mindestens 80 % der Zeit erkannt haben.

## Neue Signale ohne sichere Hüfte (11.12.2026)

In Rückenlage meldet Vision die Hüfte fast nie sicher (Glute Bridge: rechts 19 %, links 0 % der Bilder ab Sicherheit 0,3; Dead Bug: 0 %). Schulter, Knie und Fuß sind dagegen meist sicher. Alle bisherigen Signale für liegende Übungen brauchen die Hüfte. Deshalb gibt es zwei neue Signale im Paket `Koerperbild` (`Signal.swift`, Tests in `SignalTests`):

- **`becken_hoehe`** für alle Brücken: Höhe des Beckens über der Linie Schulter–Fuß, bezogen auf die halbe Länge Schulter–Fuß (× 100, größer = Becken höher, egal wo der Kopf liegt). Die Hüfte meldet Vision mit Sicherheit 0,1–0,3, ihre Lage stimmt aber. Nur für dieses Signal reicht deshalb 0,1 (`beckenMindestSicherheit`); alle anderen Signale bleiben bei 0,3. Becken und Schulter kommen nur von der eigenen Seite, der Fuß zur Not von der Gegenseite. Pflicht für die Erkennung ist nur die Schulter.
- **`schulter_knie_fuss`** für den Dead Bug: Winkel am Knie zwischen Schulter und Fuß, die Schulter steht für die Hüfte. Das Bein streckt sich und öffnet den Winkel (131° → 176°).

Ergebnis: Glute Bridge 16/17, Miniband-Brücke 16/17, lange Brücke 12/13, Brücke mit Kurzhantel 14/14, Brücke mit Marschieren 12/12, Dead Bug 13/12. Das sind 50 Flow-Schritte mehr.

Gegenproben (still halten muss 0 ergeben): Plank, Knie-Plank, Seitstütz auf Knien, Crunch-Halten, Hollow Hold, Kindhaltung und Hüfte 90/90 zählen mit beiden neuen Signalen 0. Der erste Entwurf nahm die sicherste der beiden Hüften oder die Wurzel. Er zählte beim Seitstütz 73 Scheinwiederholungen, weil der Wert zwischen den zwei Hüftpunkten sprang. Deshalb gilt jetzt nur die Hüfte der eigenen Seite.

Vorbehalt: Eine Hüfte mit Sicherheit 0,1 ist am KI-Video brauchbar. Ob das bei echter Kleidung und echtem Licht trägt, zeigt erst ein Gerätetest. Beim Dead Bug gilt die Person in 85 % der Zeit als erkannt, knapp über der Grenze von 80 %.

## Woran es scheitert

- **Einbeinige Brücke (16 Schritte) und Reverse Crunch (11 Schritte):** Auch mit dem neuen Beckensignal nicht. Bei der einbeinigen Brücke ist das angehobene Bein das nahe, die Linie Schulter–Fuß kippt mit ihm. Der Fuß am Boden ist nur knapp sicher (0,34), ein Wechsel auf ihn springt (81 statt 14). Beim Reverse Crunch sind Schulter, Knie und Fuß zusammen nur in rund 10 % der Bilder sicher.
- **Kleine Bewegungen:** Y-Heben und Reverse Fly in Bauchlage, Wadenheben mit Kurzhantel: Person immer erkannt, aber der Ausschlag liegt unter der Untergrenze des Zählers, gezählt 0.
- **Falsch gezählt:** Wadenheben ohne Gewicht und Knie diagonal zählen doppelt (Mitbewegung der Arme bzw. beider Beine), Russian Twist mit Kurzhantel 12 statt 14.
- **Erkennung lückenhaft:** Pullover und Trizeps liegend (Vision findet die Person in 61 % bzw. 74 % der Bilder), Scissor und Flutter Kicks wie schon im HIIT-Bericht.
- **Video unklar:** Kettlebell-Rudern (vorgebeugt und gestützt) und Push Press zeigen in einer Schleife zwei bis drei unvollständige Wiederholungen; der Zähler findet etwa 3 je Schleife. Rudern vorgebeugt steht in 18 Schritten, das ist die drittgrößte Lücke. Hier hilft nur ein sauberes neues Video oder Tims Aufnahme.
- **Halteübungen** (Seitstütz auf Knien in 10 Schritten, Suitcase Carry, Hüfte 90/90, Squat halten, Knie-Plank, Hollow Hold, Kindhaltung): Der Haltezähler kennt nur Plank und Crunch-Halten. Diese laufen weiter auf der Uhr, bis es eigene Haltungen gibt.

## Im Debug-Flow (15.12.2026)

Auf Tims Wunsch zählen die bestandenen Übungen jetzt im Debug-Build mit eingeschalteten Kamera-Testprofilen auch im Flow. Sie stehen in `data/koerperbild/flow-video-geprueft.json` (87 Einträge; Pushup, High Kicks, Russian Twist und V-Up sind schon frontal geprüft und bleiben so). `tools/kamera-zuordnung/testprofile.py` übernimmt sie mit `"flow": true`. Die frontal geprüfte `flow-zuordnung.json` bleibt unverändert und geht vor.

Die App findet Flow-Übungen nur über den Namen. Deshalb gilt je Name ein Eintrag: frontal geprüft vor Video, sonst der erste Schlüssel. Bei den doppelten Namen (Kniebeuge, Goblet Squat, Glute Bridge, Ausfallschritt rückwärts und seitlich, einbeiniges Kreuzheben) sind die Profile gleich. Nur beim seitlichen Ausfallschritt gilt `beide` statt `jede`, und beim Russian Twist mit Kettlebell gilt das frontale Profil.

## Was das nicht beweist

- **Blickwinkel.** Die Videos sind gemischt gefilmt (Spalte „Blick im Video“, geschätzt aus Schulterbreite zu Rumpflänge: frontal, schräg, seitlich). Seit 29.11.2026 prüft der HIIT-Flow nur noch frontal an Tims Aufnahmen, und nach Tims Fahrplan (7.12.) soll jeder Flow eine feste Handyposition bekommen. Ein seitlich gefilmtes Video, das besteht, sagt nichts darüber, ob es von vorn zählt. Von den 91 bestandenen sind 48 frontal gefilmt (vor allem Stand- und Armübungen, passt zur Frontal-Richtung), 19 schräg, 18 seitlich, 6 nicht bestimmbar (liegend); liegende und Stütz-Übungen sind meist seitlich oder schräg.
- **KI-Figur gegen echten Menschen.** Eine saubere Wiederholung in Schleife ist der leichteste Fall: gleiche Amplitude, kein Wackeln, keine Pause.
- **Toleranz und Robustheit.** Bei allen 91 bestandenen hängt das Ergebnis nicht davon ab, ob man mit „senken“ oder „heben“ beginnt (beide Varianten bestehen).

## Alle Übungen

„Schritte“ = wie oft die Übung in allen 59 Flows vorkommt. Erwartet = Wiederholungen je Schleife × Durchläufe in 40 s.

| Übung | Schlüssel | Schritte | Blick im Video | Profil / Signal / Seite | Erwartet | Gezählt | Erkannt | Ergebnis |
|---|---|---|---|---|---|---|---|---|
| Kniebeuge | `bw_squat` | 37 | seitlich | ganzkoerper_stehend / knie / beide | 11 | 11 | 100% | bestanden |
| Ausfallschritt – rückwärts | `bw_reverse_lunge` | 32 | schräg | ganzkoerper_stehend / knie / beide | 14 | 14 | 100% | bestanden |
| Glute Bridge | `bw_glute_bridge` | 26 | ? | liegend / becken_hoehe / beide | 17 | 16 | 100% | bestanden |
| Liegestütz – kniend | `bw_pushup_knee` | 23 | seitlich | stuetz_boden / ellbogen / beide | 12 | 12 | 100% | bestanden |
| Dead Bug | `bw_dead_bug` | 20 | ? | liegend / schulter_knie_fuss / beide | 12 | 13 | 85% | bestanden |
| Marschieren am Platz | `bw_march_in_place` | 19 | frontal | ganzkoerper_stehend / knie / beide | 24 | 23 | 100% | bestanden |
| Rückenstrecken – liegend | `bw_back_extension_floor` | 16 | seitlich | liegend / huefte / beide | 13 | 13 | 100% | bestanden |
| Bird Dog | `bw_bird_dog` | 15 | seitlich | stuetz_boden / huefte / beide | 15 | 14 | 100% | bestanden |
| Schulterdrücken – einarmig | `kb_press_single` | 14 | frontal | oberkoerper / ellbogen / beide | 9 | 9 | 100% | bestanden |
| Ausfallschritt – rückwärts | `db_reverse_lunge` | 13 | schräg | ganzkoerper_stehend / knie / beide | 13 | 13 | 100% | bestanden |
| High Kicks | `bw_high_kicks` | 12 | schräg | ganzkoerper_stehend / fuss_zu_schulter / jede | 16 | 15 | 100% | bestanden |
| Rudern – vorgebeugt | `db_row_bent` | 12 | schräg | oberkoerper / ellbogen / beide | 14 | 14 | 100% | bestanden |
| Kreuzheben | `kb_deadlift` | 12 | frontal | ganzkoerper_stehend / huefte / beide | 11 | 11 | 100% | bestanden |
| Jumping Jack | `bw_jumping_jack` | 11 | frontal | oberkoerper / schulter / beide | 17 | 17 | 100% | bestanden |
| Strecksprung | `bw_squat_jump` | 11 | seitlich | ganzkoerper_stehend / knie / beide | 18 | 17 | 100% | bestanden |
| Schulterdrücken – stehend | `db_press_standing` | 11 | frontal | oberkoerper / ellbogen / beide | 14 | 14 | 100% | bestanden |
| Rumänisches Kreuzheben | `db_romanian_deadlift` | 11 | schräg | ganzkoerper_stehend / huefte / beide | 10 | 10 | 100% | bestanden |
| Mountain Climber | `bw_mountain_climber` | 10 | frontal | stuetz_boden / knie_zu_schulter / jede | 14 | 14 | 100% | bestanden |
| Goblet Squat | `db_goblet_squat` | 10 | frontal | ganzkoerper_stehend / knie / beide | 11 | 11 | 100% | bestanden |
| Ausfallschritt – rückwärts | `kb_reverse_lunge` | 10 | frontal | ganzkoerper_stehend / knie / beide | 10 | 10 | 100% | bestanden |
| Ausfallschritt – seitlich | `bw_lateral_lunge` | 9 | frontal | ganzkoerper_stehend / knie / beide | 19 | 19 | 100% | bestanden |
| Reverse Flys – vorgebeugt | `db_reverse_fly` | 9 | frontal | oberkoerper / schulter / beide | 10 | 10 | 100% | bestanden |
| Goblet Squat | `kb_goblet_squat` | 9 | frontal | ganzkoerper_stehend / knie / beide | 10 | 10 | 100% | bestanden |
| Clamshell | `bw_clamshell` | 8 | frontal | liegend / huefte / beide | 8 | 8 | 100% | bestanden |
| Hüftabduktion – Seitlage | `bw_side_leg_raise` | 8 | frontal | liegend / huefte / beide | 14 | 13 | 100% | bestanden |
| Step Touch | `bw_step_touch` | 8 | frontal | ganzkoerper_stehend / huefte / beide | 12 | 11 | 100% | bestanden (Ersatzsignal) |
| Ausfallschritt – seitlich | `db_lateral_lunge` | 8 | frontal | ganzkoerper_stehend / knie / jede | 14 | 14 | 100% | bestanden |
| Burpee | `bw_burpee_slow` | 7 | seitlich | ganzkoerper_stehend / hand_hoehe / beide | 6 | 6 | 100% | bestanden |
| Crunch | `bw_crunch` | 7 | schräg | liegend / schulter / beide | 15 | 15 | 100% | bestanden |
| Liegestütz | `bw_pushup` | 7 | schräg | stuetz_boden / ellbogen / beide | 11 | 11 | 100% | bestanden |
| Russian Twist | `bw_russian_twist` | 7 | frontal | oberkoerper / haende_seitlich / jede | 12 | 11 | 100% | bestanden |
| Skater Jump | `bw_skater_jump` | 7 | frontal | ganzkoerper_frontal / fuss_hoehe / jede | 22 | 22 | 100% | bestanden |
| Liegestütz – eng | `bw_pushup_close` | 6 | frontal | stuetz_boden / ellbogen / beide | 11 | 11 | 100% | bestanden |
| Squat-Pulse | `bw_squat_pulse` | 6 | schräg | ganzkoerper_stehend / knie / beide | 15 | 15 | 100% | bestanden |
| Step Jack | `bw_step_jack` | 6 | frontal | ganzkoerper_frontal / schulter / beide | 24 | 24 | 100% | bestanden |
| Bizepscurl | `db_curl_standing` | 6 | frontal | oberkoerper / ellbogen / beide | 12 | 12 | 100% | bestanden |
| Clean | `kb_clean` | 6 | frontal | ganzkoerper_stehend / ellbogen / beide | 15 | 15 | 100% | bestanden |
| Beinheben – liegend | `bw_leg_raise_lying` | 5 | seitlich | liegend / huefte / beide | 13 | 12 | 100% | bestanden |
| Seitheben | `db_lateral_raise` | 5 | frontal | oberkoerper / schulter / beide | 13 | 13 | 100% | bestanden |
| Fire Hydrant | `band_fire_hydrant` | 4 | seitlich | stuetz_boden / huefte / beide | 10 | 9 | 100% | bestanden |
| Fersen zum Gesäß im Wechsel | `bw_butt_kicks` | 4 | seitlich | ganzkoerper_stehend / knie / beide | 12 | 12 | 100% | bestanden |
| Donkey Kick | `bw_donkey_kick` | 4 | seitlich | stuetz_boden / huefte / beide | 15 | 15 | 100% | bestanden |
| Ausfallschritt – vorwärts | `bw_forward_lunge` | 4 | schräg | ganzkoerper_stehend / huefte / beide | 11 | 11 | 100% | bestanden (Ersatzsignal) |
| Latzug – Bauchlage | `bw_prone_lat_pull` | 4 | schräg | liegend / schulter / beide | 8 | 7 | 97% | bestanden |
| Rumänisches Kreuzheben – einbeinig | `bw_single_leg_rdl` | 4 | seitlich | ganzkoerper_stehend / huefte / beide | 9 | 9 | 100% | bestanden |
| Knieheben im Stand | `bw_standing_knee_raise` | 4 | frontal | ganzkoerper_stehend / knie / beide | 24 | 23 | 100% | bestanden |
| Zehentippen nach vorn | `bw_toe_tap_forward` | 4 | frontal | ganzkoerper_stehend / huefte / beide | 10 | 10 | 100% | bestanden (Ersatzsignal) |
| Wadenheben – einbeinig | `db_calf_raise_single` | 4 | seitlich | ganzkoerper_stehend / hueft_hoehe / beide | 13 | 13 | 100% | bestanden |
| Floor Press – Neutralgriff | `db_floor_press` | 4 | frontal | liegend / ellbogen / beide | 20 | 19 | 100% | bestanden |
| Rudern – einarmig, abgestützt | `db_row_supported` | 4 | schräg | oberkoerper / ellbogen / beide | 12 | 12 | 100% | bestanden |
| Seitneigen | `db_side_bend` | 4 | frontal | oberkoerper / haende_seitlich / beide | 11 | 11 | 100% | bestanden |
| Step-up | `db_step_up` | 4 | seitlich | ganzkoerper_stehend / knie / beide | 11 | 11 | 100% | bestanden |
| Sumo-Kniebeuge | `db_sumo_squat` | 4 | frontal | ganzkoerper_stehend / knie / beide | 13 | 13 | 100% | bestanden |
| Chop von oben nach unten | `db_wood_chop_high_low` | 4 | frontal | oberkoerper / hand_hoehe / beide | 10 | 10 | 100% | bestanden |
| Floor Press – einarmig | `kb_floor_press_single` | 4 | frontal | liegend / ellbogen / beide | 18 | 18 | 100% | bestanden |
| Halo | `kb_halo` | 4 | frontal | oberkoerper / schulter / beide | 10 | 10 | 100% | bestanden (Ersatzsignal) |
| Rumänisches Kreuzheben – einbeinig | `kb_single_leg_rdl` | 4 | frontal | ganzkoerper_stehend / huefte / beide | 14 | 14 | 100% | bestanden |
| Swing | `kb_swing` | 4 | frontal | ganzkoerper_stehend / huefte / beide | 20 | 19 | 100% | bestanden |
| Windmill | `kb_windmill` | 4 | frontal | ganzkoerper_stehend / huefte / beide | 10 | 10 | 100% | bestanden |
| Kniebeuge | `band_squat` | 3 | frontal | ganzkoerper_stehend / knie / beide | 9 | 9 | 100% | bestanden |
| Kniebeuge mit Bodenberührung | `bw_squat_floor_touch` | 3 | seitlich | ganzkoerper_stehend / knie / beide | 12 | 12 | 100% | bestanden |
| Bankdrücken | `db_bench_press` | 3 | schräg | liegend / ellbogen / beide | 13 | 13 | 100% | bestanden |
| Trizepsstrecken über Kopf | `db_triceps_overhead` | 3 | schräg | oberkoerper / ellbogen / beide | 9 | 9 | 100% | bestanden |
| Glute Bridge | `band_glute_bridge` | 2 | ? | liegend / becken_hoehe / beide | 17 | 16 | 100% | bestanden |
| Knie öffnen in Rückenlage | `band_supine_hip_abduction` | 2 | frontal | liegend / hueft_hoehe / jede | 9 | 8 | 100% | bestanden (Ersatzsignal) |
| Bicycle Crunch | `bw_bicycle_crunch` | 2 | schräg | liegend / hueft_hoehe / jede | 24 | 23 | 100% | bestanden (Ersatzsignal) |
| Glute Bridge – Fersen weit vorn | `bw_glute_bridge_long` | 2 | seitlich | liegend / becken_hoehe / beide | 13 | 12 | 100% | bestanden |
| Brückenmarsch | `bw_glute_bridge_march` | 2 | ? | liegend / becken_hoehe / beide | 12 | 12 | 100% | bestanden |
| Handlauf in den Stütz | `bw_inchworm` | 2 | seitlich | ganzkoerper_stehend / hand_hoehe / beide | 12 | 11 | 100% | bestanden |
| Pike Push-up | `bw_pike_pushup` | 2 | ? | stuetz_boden / ellbogen / beide | 9 | 8 | 100% | bestanden |
| Plank – Schultertippen | `bw_plank_shoulder_tap` | 2 | frontal | stuetz_boden / ellbogen / beide | 20 | 19 | 100% | bestanden |
| Rudern – Bauchlage | `bw_prone_row` | 2 | frontal | liegend / schulter / beide | 14 | 13 | 100% | bestanden |
| Hüftadduktion – Seitlage | `bw_side_adduction` | 2 | frontal | liegend / huefte / beide | 17 | 16 | 100% | bestanden |
| Gerade Boxstöße im Stand | `bw_straight_punch` | 2 | frontal | oberkoerper / ellbogen / beide | 24 | 24 | 100% | bestanden |
| Fersentippen aus Tischposition | `bw_supine_heel_tap` | 2 | schräg | liegend / huefte / beide | 12 | 12 | 100% | bestanden |
| Brustwirbelsäulenrotation im Vierfüßler | `bw_thread_the_needle` | 2 | frontal | stuetz_boden / hand_hoehe / beide | 22 | 20 | 98% | bestanden (Ersatzsignal) |
| Hammercurl – Cross-Body | `db_cross_hammer` | 2 | frontal | oberkoerper / ellbogen / jede | 12 | 12 | 100% | bestanden |
| Floor Fly | `db_floor_fly` | 2 | schräg | liegend / ellbogen / beide | 9 | 9 | 100% | bestanden |
| Marsch – Gewicht vor der Brust | `db_front_hold_march` | 2 | frontal | ganzkoerper_stehend / knie / beide | 24 | 23 | 100% | bestanden |
| Glute Bridge – Zusatzgewicht | `db_glute_bridge` | 2 | ? | liegend / becken_hoehe / beide | 14 | 14 | 100% | bestanden |
| Hammercurl | `db_hammer_curl` | 2 | frontal | oberkoerper / ellbogen / beide | 15 | 15 | 100% | bestanden |
| Reverse Curl | `db_reverse_curl` | 2 | frontal | oberkoerper / ellbogen / beide | 13 | 13 | 100% | bestanden |
| Trizepsstrecken am Boden | `db_triceps_extension_floor` | 2 | schräg | liegend / ellbogen / beide | 9 | 9 | 100% | bestanden |
| Goblet Curl | `kb_goblet_curl` | 2 | frontal | oberkoerper / ellbogen / beide | 13 | 13 | 100% | bestanden |
| Russian Twist | `kb_russian_twist` | 2 | frontal | oberkoerper / haende_seitlich / beide | 18 | 17 | 100% | bestanden |
| Überkopf-Trizepsstrecken | `kb_triceps_extension_overhead` | 2 | schräg | oberkoerper / schulter / jede | 18 | 18 | 100% | bestanden (Ersatzsignal) |
| Seitwärtsschritte | `band_lateral_walk` | 1 | frontal | ganzkoerper_stehend / knie / beide | 14 | 14 | 100% | bestanden |
| Pull-apart | `band_pull_apart` | 1 | frontal | oberkoerper / schulter / beide | 8 | 8 | 100% | bestanden |
| Burpee mit Strecksprung | `bw_burpee_jump` | 1 | schräg | ganzkoerper_stehend / hand_hoehe / beide | 6 | 6 | 100% | bestanden |
| Klappmesser | `bw_v_up` | 1 | seitlich | liegend / huefte / beide | 14 | 13 | 100% | bestanden |
| Crunch – Gewicht vor der Brust | `db_crunch_chest_loaded` | 1 | seitlich | liegend / schulter / beide | 20 | 19 | 100% | bestanden |
| Glute Bridge – einbeinig | `bw_glute_bridge_single` | 16 | seitlich | liegend / becken_hoehe / beide | 14 | 2 | 12% | durchgefallen |
| Reverse Crunch | `bw_reverse_crunch` | 11 | ? | liegend / huefte / beide | 8 | 0 | 8% | durchgefallen |
| Wadenheben – stehend | `db_calf_raise` | 6 | seitlich | ganzkoerper_stehend / knie / beide | 10 | 0 | 100% | durchgefallen |
| Wadenheben – stehend | `bw_calf_raise` | 4 | schräg | ganzkoerper_stehend / knie / beide | 12 | 23 | 100% | durchgefallen |
| Diagonales Knieheben | `bw_standing_cross_knee` | 4 | frontal | ganzkoerper_stehend / huefte / beide | 12 | 24 | 100% | durchgefallen |
| Y-Heben – Bauchlage | `bw_y_raise_prone` | 4 | frontal | liegend / ellbogen / beide | 17 | 0 | 100% | durchgefallen |
| Flutter Kicks | `bw_flutter_kicks` | 3 | seitlich | liegend / hueft_hoehe / beide | 9 | 0 | 51% | durchgefallen |
| Mini Scissor Kicks | `bw_scissor_kicks` | 3 | seitlich | liegend / hueft_hoehe / beide | 9 | 8 | 64% | durchgefallen |
| Reverse Flys – Bauchlage | `bw_reverse_fly_prone` | 2 | ? | liegend / ellbogen / beide | 17 | 0 | 100% | durchgefallen |
| Überzüge | `db_pullover` | 2 | ? | liegend / ellbogen / beide | 11 | 0 | 61% | durchgefallen |
| Trizepsstrecken – liegend | `db_triceps_lying` | 2 | schräg | liegend / ellbogen / beide | 11 | 1 | 10% | durchgefallen |
| Russian Twist | `db_russian_twist` | 1 | frontal | oberkoerper / ellbogen / jede | 14 | 12 | 100% | durchgefallen |
| Rudern – einarmig, ohne Bank | `kb_row_bent_single` | 18 | frontal | – | – | – | – | Video unklar |
| Push Press | `kb_push_press` | 4 | frontal | – | – | – | – | Video unklar |
| Rudern – einarmig, abgestützt | `kb_row_supported` | 4 | schräg | – | – | – | – | Video unklar |
| Plank | `bw_plank` | 25 | schräg | – | – | – | – | Halten |
| Seitstütz – kniend | `bw_side_plank_knee` | 10 | frontal | – | – | – | – | Halten |
| Crunch-Halten | `bw_crunch_hold` | 5 | schräg | – | – | – | – | Halten |
| Farmer’s Walk – einseitig | `kb_suitcase_carry` | 4 | frontal | – | – | – | – | Halten |
| 90/90-Hüftsitz | `bw_hip_90_90_hold` | 2 | frontal | – | – | – | – | Halten |
| Plank – kniend | `bw_plank_knee` | 2 | seitlich | – | – | – | – | Halten |
| Kniebeugen-Halt | `bw_squat_hold` | 2 | schräg | – | – | – | – | Halten |
| Kindhaltung | `bw_child_pose` | 1 | ? | – | – | – | – | Halten |
| Hollow Hold | `bw_hollow_hold` | 1 | seitlich | – | – | – | – | Halten |
