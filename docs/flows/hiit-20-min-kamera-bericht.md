# HIIT 20 Minuten: Kamera-Zählung gegen die Übungsvideos

> **Seit 29.11.2026 (Flow frontal) entscheidet dieser Bericht nicht mehr über den Flow.** Der Flow wird nur noch frontal geprüft, an Tims echten Aufnahmen mit dem Handy vor der Matte: `docs/flows/hiit-20-min-frontal-bericht.md`. Die Seitenansicht-Prüfung unten bleibt als Beleg (`FlowZaehlerAbspielTests`, Set `bestehenSeitlich`); ihre Einträge stehen nicht mehr in `flow-zuordnung.json`, sondern in `data/koerperbild/seitlich-geprueft.json` und gelten dort weiter für das Debug-Training außerhalb des Flows.

Stand 29.11.2026 (Zählung für alle Bewegungen, Abschnitt „Nachtrag 29.11.2026“ unten), davor 27.11.2026 und „Flow vereinfacht“. Geprüft am Mac, ohne Simulator: Die Skelette der Übungsvideos laufen durch den `FlowZaehler` des Packages `Koerperbild`, so wie im Flow eine Arbeitsphase von 40 s. Gezählt wird bei Zähl-Übungen, gemessen bei Halte-Übungen (Plank, Crunch-Halten: gehaltene Sekunden). Test: `FlowZaehlerAbspielTests` (`apps/ios-member/Packages/Koerperbild`).

## Ablauf der Prüfung

- Skelette: `skelette-rechnen` (Apples Vision, `VNDetectHumanBodyPoseRequest`) über die Videos aus `catalog/media/videos`, abgelegt in `data/koerperbild/skelette/<key>.skelett.json`.
- Zähler: `FlowZaehler`, Start bei t = 0 ohne Bilder davor, dann das Video in Schleife, bis 40 s erreicht sind (nur ganze Durchläufe). Profil, Signal, Seite und „beginnt mit“ wie in der Tabelle unten (Seite `beide` oder `jede`), Tempo 1 s senken / 0 s halten / 1 s heben.
- Erwartet: Wiederholungen im Loop × Durchläufe. Bei `jede` (abwechselnde Seiten, jede Seite zählt einzeln) enthält „Wiederholungen im Loop“ beide Seiten, also etwa 2 je Loop bei High Kicks. Bei Halte-Übungen: Zeit, in der die Lage im Video gehalten wird (Bilder in Lage), bestanden ab 90 % der 40 s, also ab 36 s. Bestanden, wenn die Abweichung höchstens 1 beträgt, ab 20 erwarteten Wiederholungen höchstens ein Zehntel (siehe „Toleranz“).
- Wiederholungen im Loop: Jedes der geprüften Videos zeigt genau eine Wiederholung. Bestimmt unabhängig vom Zähler aus dem Verlauf des Signalwinkels (Umkehrpunkte, selbst aus den Skelettdateien gerechnet) und aus einem Kontaktbogen je Video (3 bis 4 Bilder je Sekunde), Bild für Bild angesehen.
- Erkannt: Anteil der Bilder ab Start, in denen der Zähler die Person als erkannt führt (kein Hinweis „Kamera sieht dich gerade nicht“). Skelett: Anteil der Videobilder, in denen Vision überhaupt eine Person fand.

## Ergebnis

Alle 20 Schritte, Stand 29.11.2026 (Ausgabe von `FlowZaehlerAbspielTests`). „Seite“ ist die Wahl im Zähler: `beide` = beide Körperseiten, ein Zähler; `jede` = jede Seite zählt einzeln (abwechselnde Bewegungen).

| Schritt | Übung | Schlüssel | Profil / Signal / Seite / beginnt mit | Video | Durchläufe | Erwartet | Gezählt bzw. gehalten | Erkannt | Skelett | Ergebnis |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | High Kicks | `bw_high_kicks` | ganzkoerper_stehend / fuss_zu_schulter / jede / senken | 5,25 s | 8 | 16 | 15 | 100 % | 100 % | bestanden (Vorbehalt) |
| 2, 6 | Burpee | `bw_burpee_slow` | ganzkoerper_stehend / hand_hoehe / beide / senken | 6,9 s | 6 | 6 | 6 | 100 % | 100 % | bestanden |
| 3 | Jumping Jack | `bw_jumping_jack` | oberkoerper / schulter / beide / heben | 2,4 s | 17 | 17 | 17 | 100 % | 100 % | bestanden |
| 4 | Klappmesser | `bw_v_up` | liegend / huefte / beide / heben | 3,0 s | 14 | 14 | 13 | 100 % | 70,8 % | bestanden (Vorbehalt) |
| 5 | Mini Scissor Kicks | `bw_scissor_kicks` | liegend / fuss_hoehe / jede (Prüfwert, nicht in der Zuordnung) | 4,9 s | 9 | 18 | 16 | 64,2 % | 100 % | durchgefallen, Uhr |
| 7 | Squat-Pulse | `bw_squat_pulse` | ganzkoerper_stehend / knie / beide / senken | 2,75 s | 15 | 15 | 15 | 100 % | 100 % | bestanden (Vorbehalt) |
| 8 | Plank | `bw_plank` | stuetz_boden / haltung_plank / beide | 4,0 s | 10 | 40 s | 39,96 s | – | – | bestanden (Halten) |
| 9 | Rückenstrecken – liegend | `bw_back_extension_floor` | liegend / huefte / beide / heben | 3,2 s | 13 | 13 | 13 | 100 % | 100 % | bestanden (Vorbehalt) |
| 10 | Russian Twist | `bw_russian_twist` | oberkoerper / haende_seitlich / jede / heben | 7,0 s | 6 | 12 | 11 | 100 % | 100 % | bestanden (Vorbehalt) |
| 11 | Ausfallschritt – rückwärts | `bw_reverse_lunge` | ganzkoerper_stehend / knie / beide / senken | 2,9 s | 14 | 14 | 14 | 100 % | 100 % | bestanden (Vorbehalt) |
| 12 | Liegestütz | `bw_pushup` | stuetz_boden / ellbogen / beide / senken | 3,7 s | 11 | 11 | 11 | 100 % | 100 % | bestanden |
| 13 | Beinheben – liegend | `bw_leg_raise_lying` | liegend / huefte / beide / heben | 3,1 s | 13 | 13 | 12 | 100 % | 100 % | bestanden (Vorbehalt) |
| 14 | Strecksprung | `bw_squat_jump` | ganzkoerper_stehend / knie / beide / senken | 2,3 s | 18 | 18 | 17 | 100 % | 100 % | bestanden (Vorbehalt) |
| 15 | Kniebeuge mit Bodenberührung | `bw_squat_floor_touch` | ganzkoerper_stehend / knie / beide / senken | 3,5 s | 12 | 12 | 12 | 100 % | 100 % | bestanden |
| 16 | Plank mit Knie zur Brust | `bw_mountain_climber` | stuetz_boden / knie_zu_schulter / jede / senken | 6,3 s | 7 | 14 | 14 | 100 % | 100 % | bestanden |
| 17 | Flutter Kicks | `bw_flutter_kicks` | liegend / fuss_hoehe / jede (Prüfwert, nicht in der Zuordnung) | 4,8 s | 9 | 27 | 0 | 51,0 % | 100 % | durchgefallen, Uhr |
| 18 | Skater Jumps | `bw_skater_jump` | ganzkoerper_frontal / fuss_hoehe / jede / heben | 3,75 s | 11 | 22 | 22 | 100 % | 100 % | bestanden (Vorbehalt) |
| 19 | Crunch-Halten | `bw_crunch_hold` | liegend / haltung_crunch / beide | 4,0 s | 10 | 40 s | 37,79 s | – | – | bestanden (Halten, Vorbehalt) |
| 20 | Burpee mit Strecksprung | `bw_burpee_jump` | ganzkoerper_stehend / hand_hoehe / beide / senken | 7,7 s | 6 | 6 | 6 | 100 % | 100 % | bestanden |

Plank und Crunch-Halten: Bei Haltezeiten gibt es keine „erkannt“-Spalte; „Bilder in Lage“ im Test: Plank 40,00 s, Crunch-Halten 21,25 s (dazu die Brücke von bis zu 1 s über Lücken, siehe Vorbehalte). Skelett-Anteil beim Klappmesser: Vision fand in 70,8 % der Bilder eine Person (72 Bilder), der Zähler führt sie trotzdem in 100 % der Zeit als erkannt.

Nicht mehr im Flow (seit 27.11.2026, Stand ihrer letzten Prüfung; nicht mehr in `flow-zuordnung.json` und nicht mehr in `FlowZaehlerAbspielTests`):

| bisher Schritt | Übung | Schlüssel | Profil / Signal / beginnt mit | Video | Durchläufe | Erwartet | Gezählt | Erkannt | Skelett | Ergebnis damals |
|---|---|---|---|---|---|---|---|---|---|---|
| 11 | Ausfallschritt mit Kick | `bw_lunge_kick` | ganzkoerper_stehend / knie / senken | 7,1 s | 6 | 6 | 6 | 100 % | 100 % | bestanden (Vorbehalt) |
| 13 | Leg Drop & Pull | `bw_leg_drop_pull` | liegend / huefte / senken | 8,0 s | 5 | 5 | 0 | 7,6 % | 36,5 % | durchgefallen |

Die Zählung vom 27.11.2026 (acht Übungen, Klappmesser und beide Burpees durchgefallen) ist im Nachtrag vom 29.11.2026 überholt: Alle Tabellenzeilen oben sind der aktuelle Stand. Die Zählung läuft jetzt für 18 von 20 Schritten über die Kamera (16 zählen, 2 messen die Haltezeit); 2 bleiben auf der Uhr.

## Welcher der 20 Schritte zählt mit Kamera

| # | Schritt im Flow | Schlüssel | Arbeitsphase | Grund |
|---|---|---|---|---|
| 1 | High Kicks | `bw_high_kicks` | Kamera | bestanden (15 von 16), jedes Bein einzeln |
| 2 | Burpee | `bw_burpee_slow` | Kamera | bestanden (6 von 6), Signal Handhöhe |
| 3 | Jumping Jacks | `bw_jumping_jack` | Kamera | bestanden |
| 4 | Klappmesser | `bw_v_up` | Kamera | bestanden (13 von 14), neues Video |
| 5 | Mini Scissor Kicks | `bw_scissor_kicks` | Uhr | durchgefallen (16 von 18, Hüfte fehlt in der Mitte des Videos) |
| 6 | Burpee | `bw_burpee_slow` | Kamera | bestanden (6 von 6) |
| 7 | Squat-Pulse | `bw_squat_pulse` | Kamera | bestanden (Vorbehalt) |
| 8 | Plank | `bw_plank` | Kamera (Halten) | bestanden (39,96 von 40 s) |
| 9 | Rückenstrecken | `bw_back_extension_floor` | Kamera | bestanden (Vorbehalt) |
| 10 | Russian Twist | `bw_russian_twist` | Kamera | bestanden (11 von 12), jede Seite einzeln |
| 11 | Ausfallschritt rückwärts | `bw_reverse_lunge` | Kamera | bestanden (Vorbehalt) |
| 12 | Liegestütze | `bw_pushup` | Kamera | bestanden |
| 13 | Beinheben | `bw_leg_raise_lying` | Kamera | bestanden (Vorbehalt) |
| 14 | Strecksprung | `bw_squat_jump` | Kamera | bestanden (Vorbehalt) |
| 15 | Squat mit Händen zum Boden | `bw_squat_floor_touch` | Kamera | bestanden |
| 16 | Plank mit Knie zur Brust | `bw_mountain_climber` | Kamera | bestanden (14 von 14), jedes Knie einzeln |
| 17 | Flutter Kicks | `bw_flutter_kicks` | Uhr | durchgefallen (0 von 27, Hüfte fehlt) |
| 18 | Skater Jumps | `bw_skater_jump` | Kamera | bestanden (22 von 22), jede Seite einzeln |
| 19 | Crunch-Halten | `bw_crunch_hold` | Kamera (Halten) | bestanden (37,79 von 40 s), neues Video |
| 20 | Burpees mit Streckung | `bw_burpee_jump` | Kamera | bestanden (6 von 6) |

18 Schritte mit Kamera (16 zählen Wiederholungen, 2 messen die Haltezeit), 2 auf der Uhr (Schritte 5 und 17). Im Debug-Build; im Release- und TestFlight-Build laufen weiter alle Schritte mit Uhr und Video (siehe `flow-aus-video.md`, 6.6).

## Durchgefallen, mit Grund

Aktuell durchgefallen und deshalb auf der Uhr (Schritte 5 und 17):

- **Mini Scissor Kicks (`bw_scissor_kicks`, Schritt 5): 16 statt 18 gezählt.** Neues Video (Seitenansicht, 29.11.2026). Hüfte sicher (Sicherheit ab 0,3) in 64 % der Bilder, in der Mitte des Clips (von etwa 1,75 bis 3,4 s) auf keiner Seite. Dort verliert die Erkennung die Person (erkannt 64,2 %) und setzt die Startlage nach der Rückkehr neu. Jeder Kick zählt dadurch erst rund 0,9 s nach dem nächsten Loopbeginn; die Kicks des ersten Loops fehlen, die des letzten fallen hinter die Arbeitsphase. Mit Rückgriff auf die Hüfte der Gegenseite (`fuss_hoehe`) zählt jede Seite 8 (vorher rechts 8, links 0). Die Abweichung 2 liegt über der Toleranz 1. Die Mindestsicherheit 0,3 wird nicht gesenkt. Abhilfe wäre ein schräger Blickwinkel im Video.
- **Flutter Kicks (`bw_flutter_kicks`, Schritt 17): 0 statt 27 gezählt.** Neues Video; erwartet 3 Kicks je Loop. Hüfte sicher in 52 % der Bilder (rechts), von 0,75 bis 3,4 s auf keiner Seite (Sicherheit 0,15 bis 0,3, auch der Rumpf fehlt). Das ferne Bein ist oben, das nahe kommt nur bis zur Mitte; ohne Ausschlag gibt es keine Zählung. Im alten Video (Hüfte rechts in 100 % der Bilder) war es besser erkennbar, es zählte aber auch nichts. Scissor und Flutter sehen sich in der Seitenansicht ähnlich (Task 1 bemerkte das); Tim hat beide Videos am 29.11.2026 abgenommen.

Beim Prüfen vorübergehend durchgefallen und inzwischen bestanden, mit dem Grund:

- **Burpee (`bw_burpee_slow`, Schritte 2 und 6) und Burpee mit Strecksprung (`bw_burpee_jump`, Schritt 20): zuerst doppelt gezählt (12 bis 18 statt 6).** Mit Hüftwinkel und mit `hueft_hoehe`, `fuss_zu_schulter`, `knie_zu_schulter` und `fuss_hoehe` fielen beide Burpees durch: In einem Burpee beugt die Hüfte zweimal tief (beim Absetzen in die Hocke und beim Zurückkommen aus der Stütze), die Füße und Knie machen zwei Hübe, dazwischen ist die Stütze gestreckt wie der Stand. Das liegt an der Übung, nicht an der Erkennung (Skelett in 100 % der Bilder). **Das Signal `hand_hoehe` (Höhe der Hände über der Fußlinie, auf die Rumpflänge bezogen; in einem Burpee einmal am Boden) zählt 6 von 6, je Burpee.** Deshalb stehen beide Burpees mit diesem Signal in `flow-zuordnung.json`.
- **Klappmesser (`bw_v_up`, Schritt 4): zuerst nichts gezählt (0 von 15, alte Blickrichtung vom Kopfende).** Vision fand die Hüften im alten Video in keinem der 67 Bilder sicher genug. Das neue Video (29.11.2026, Seitenansicht, echtes V-up) zeigt die Hüfte in 65 % der Bilder sicher (vorher 0 %). Gezählt 13 von 14, bestanden.
- **Crunch-Halten (`bw_crunch_hold`, Schritt 19): am alten Video 2,0 von 10,5 s.** Das neue Video (Startbild schon in der Haltelage, nur Atmen) wurde in zwei Runden kalibriert: Schultermarge 0,1 auf 0,05, Ruhe verlangt jetzt, dass mindestens 80 % der Hüftwinkel im Fenster in einem Band von 8° um den Median liegen, ein kurzer Aussetzer (bis 1 s) leert den Verlauf nicht. Ergebnis 37,79 von 40 s. Dazu müssen beide sicheren Seiten übereinstimmen (Einigkeit, siehe Vorbehalte).
- **Leg Drop & Pull (`bw_leg_drop_pull`, bis 27.11.2026 Schritt 13, nicht mehr im Flow): nichts gezählt.** Vision findet die liegende Figur nur in 36,5 % der Bilder, und in keinem Bild sind Schulter, Hüfte und Knie zugleich sicher genug (Sicherheit ab 0,3). Der Zähler führt die Person nur 7,6 % der Zeit als erkannt.

## Neue Videos vom 29.11.2026

Vier Videos neu erzeugt (4 Startbilder je etwa 0,042 $, 4 Videos je 0,05 $, zusammen 0,37 $, je Übung ein Anlauf), von Tim am 29.11.2026 alle vier abgenommen. Gemeinsame Kamera: reine Seitenansicht auf Hüfthöhe, ganze Figur im Bild. Die alten Videos liegen in `ki-video-serie/alt-zaehlung/`. Anteil der Bilder mit sicherer Hüfte (Sicherheit ab 0,3), links / rechts / eine der beiden, vorher → jetzt:

| Übung | vorher | jetzt |
|---|---|---|
| Klappmesser `bw_v_up` | 0 / 0 / 0 % | 65 / 65 / 65 % |
| Scissor `bw_scissor_kicks` | 24 / 10 / 26 % | 5 / 64 / 64 % |
| Flutter `bw_flutter_kicks` | 40 / 100 / 100 % | 3 / 52 / 52 % |
| Crunch-Halten `bw_crunch_hold` | 41 / 75 / 75 % | 1 / 53 / 53 % |

Klappmesser und Scissor sind besser geworden; Flutter und Crunch-Halten haben jetzt weniger sichere Hüftbilder als vorher, das Crunch-Halten zählt trotzdem (Ruhefenster und Brücke über Lücken), Flutter nicht.

## Vorbehalte bei den bestandenen

- **Squat-Pulse:** Im Video richtet sich die Figur halb auf (Kniewinkel 96° bis 153°) statt klein zu federn. Am Video zählt es deshalb richtig. Federt jemand in Wirklichkeit nur wenige Grad, liegt der Hub unter der Untergrenze von 20° und es wird nichts gezählt. Im Studio prüfen.
- **Rückenstrecken – liegend:** Der Hüftwinkel ändert sich im Video nur um etwa 22° (von etwa 175° auf 153° und zurück), knapp über der Untergrenze von 20°. Hebt jemand den Oberkörper flacher an, wird nichts gezählt. Vision sieht nur die rechte, der Kamera zugewandte Körperseite. Im Studio prüfen.
- **Ausfallschritt – rückwärts:** Das Video zeigt nur eine Seite (ein Bein geht nach hinten), von der Seite gefilmt; beide Knie beugen bis etwa 90°. Wechselt jemand die Seiten, ist das am Video nicht geprüft.
- **Strecksprung:** Eine Wiederholung zu wenig (17 statt 18), innerhalb der Toleranz. Der Loop beginnt und endet in der Hocke (Kniewinkel etwa 80°, im Sprung 178°); warum genau eine fehlt, ist nicht weiter untersucht. Im Studio prüfen, auch weil man beim Sprung oben aus dem Bild kommen kann.
- **Beinheben – liegend:** Eine Wiederholung zu wenig (12 statt 13), innerhalb der Toleranz. Am Anfang jedes Durchlaufs (etwa 0,5 s, Beine flach am Boden) findet Vision Schulter, Hüfte und Knie nicht sicher genug; der Hüftwinkel geht von etwa 160° auf etwa 111°, obwohl die Beine im Bild fast senkrecht stehen. Warum genau eine fehlt, ist nicht weiter untersucht. Im Studio prüfen.
- **Ausfallschritt mit Kick (nicht mehr im Flow):** Im Video dreht der Oberkörper zur Kamera, und es ist nur eine Seite zu sehen (ein Ausfallschritt, ein Kick). Gezählt wird der Ausfallschritt; der Kick beugt das Knie nur um etwa 30° und zählte hier nicht mit. Wechselt jemand die Seiten, ist das am Video nicht geprüft.
- **Liegestütz:** Die linke Körperseite ist in der tiefen Position verdeckt (Ellbogenwinkel nur in 61 von 89 Bildern), die rechte Seite trägt die Zählung. Die Kamera steht im Flow vorn, das Video zeigt die Figur von der Seite.

### Neue Vorbehalte (29.11.2026), alle nur am Gerät prüfbar

- **KI-Figur gegen echten Menschen.** Alle Zahlen oben kommen von KI-Videos mit einer Figur, die genau eine saubere Wiederholung zeigt. Eine echte Person bewegt sich unregelmäßiger, trägt andere Kleidung und hat eine andere Haltung; der Gerätetest zeigt, ob die Schwellen tragen.
- **Blickrichtung je Profil gegen das Video.** Jedes Video hat seinen eigenen passenden Winkel; die Prüfung beweist nicht, dass die Zählung mit einem festen Aufstellort des Handys klappt. Im Flow sagt die App es an: Profile `ganzkoerper_stehend`, `stuetz_boden` und `liegend` (Seitenansicht) bekommen „Stell dich seitlich zur Kamera“; `oberkoerper` und `ganzkoerper_frontal` (Russian Twist, Jumping Jack, Skater Jumps) „Schau zur Kamera“. Ob diese Haltung am Gerät reicht, ist offen.
- **High Kicks (15 von 16, ohne Reserve).** Am Video ist ein Kick zu wenig gezählt; mehr Spielraum ist nicht da. Ohne Platz über dem Kopf kann der Fuß oben aus dem Bild kommen.
- **Russian Twist (11 von 12).** `haende_seitlich` misst die Hände gegen die Schultermitte (nicht Hüftmitte). In der tiefen Drehung schrumpft die Schulterbreite (im Video von 0,18 auf 0,036), die Werte steigen auf über 400; am Gerät könnte die tiefste Lage über die Untergrenze des Bezugs (`mindestBezug` 0,02) wegfallen.
- **Skater Jumps.** Signal `fuss_hoehe` statt `hueft_seitlich`; Profil `ganzkoerper_frontal` (von vorn). Im Video beginnt die Figur in der Landung am Bildrand.
- **Klappmesser (13 von 14, Person nur in 70,8 % der Bilder).** Der Zähler verpasst die erste Wiederholung; die Beine heben im Video nur wenig (etwa 20 bis 30°), der Hüftwinkel kommt vor allem vom Oberkörper.
- **Halten: Ruheregel (80 %).** Crunch-Halten verlangt, dass mindestens 80 % der Hüftwinkel im Fenster in einem 8°-Band um den Median liegen. Das ist knapp: mit 70 % ließe die Gegenprobe (Crunch-Wiederholungen) die ersten Sekunden als gehalten durch, mit 75 % hält das Video noch.
- **Plank strenger.** Seit der Einigkeitsregel (beide sicheren Seiten müssen übereinstimmen; ist nur eine Seite sicher, gibt es keine zweite Stimme) gilt sie auch für den Plank; am Gerät kann der Plank dadurch öfter aussetzen.
- **Liegestütz zählt als Plank-Zeit.** Wer im Plank-Schritt Liegestütz macht, bleibt in der Lage: `bw_pushup` als Plank gehalten 40,75 s (Bilder in Lage 38,20 s), Knie-Liegestütz 27,00 s. Ein Deckel bei 40 s ist nicht eingebaut.
- **Crunch-Halten verliert die ersten 1,5 s** jedes Haltens (Ruhefenster); das Video selbst trägt trotzdem 37,79 von 40 s. Die Haltezeit hängt stark an der 1-s-Brücke über Lücken: 47 % der Bilder haben keine sichere Seite.
- **Kameraneigung gegen Crunch-Schultermarge.** Die Marge 0,05 Rumpflängen entspricht etwa 3° Kameraneigung; ein schief aufgestelltes Handy kann deshalb die Unterscheidung zwischen Halten und flachem Liegen verschieben. Am Gerät prüfen.
- **Plank: Handabstand.** Der Wert des Liegestütz-Videos (0,45) liegt nahe bei dem von `bw_plank` links (0,54); die Grenze trennt beide am Video, am Gerät ist das knapp.

## Toleranz

Die Planvorgabe ist „± 1 je Durchlauf“. Jedes Video zeigt genau eine Wiederholung; mit eingeschlossener Grenze ginge dann sowohl „nichts gezählt“ (Leg Drop & Pull: 0 statt 5) als auch „doppelt gezählt“ (Burpee: 12 statt 6) als bestanden durch. Der Test nahm deshalb zuerst die Grenze selbst aus (Abweichung unter 1 je Durchlauf). Auch das blieb zu locker: bei 13 Durchläufen ging noch 1 statt 13 durch.

Seit der Schlussprüfung am 27.11.2026 gilt: **Abweichung höchstens `max(1, erwartet / 10)`**, also höchstens 1, ab 20 erwarteten Wiederholungen höchstens ein Zehntel (ganzzahlig abgerundet). Ergebnis am 27.11.2026 unverändert: Die acht bestandenen lagen alle innerhalb 1 (17/17, 15/15, 13/13, 14/14, 11/11, 12/13, 17/18, 12/12); beide Burpees (12 statt 6, 13 statt 6) und das Klappmesser (0 statt 15) fielen durch. Stand 29.11.2026 liegen alle 16 zählenden Schritte innerhalb der Toleranz (am weitesten weg: High Kicks 15/16, Russian Twist 11/12, Klappmesser 13/14, Beinheben 12/13, Strecksprung 17/18); Scissor Kicks (16/18) und Flutter Kicks (0/27) fallen durch. Halteschritte bestehen ab 90 % der 40 s (ab 36 s): Plank 39,96 s, Crunch-Halten 37,79 s. Ein eigener Test (`testToleranzLaesstNurKleineAbweichungenDurch`) hält die Grenze fest.

## Wiederholen

    cd apps/ios-member/Packages/Koerperbild
    swift run skelette-rechnen <Ordner mit den mp4> ../../../../data/koerperbild/skelette
    swift test --filter FlowZaehlerAbspielTests

Die Testausgabe enthält je Übung eine Zeile `FlowZaehlerAbspiel <key> gezaehlt … erwartet … erkannt … Skelett …`.

## Nachtrag 27.11.2026: Flow vereinfacht

Von Tim am 27.11.2026 entschieden: eine Bewegung je Schritt (`docs/flows/hiit-20-min-uebungen.md`, „Änderung vom 27.11.2026 (Flow vereinfacht)“). Neu gegen ihre Videos geprüft, mit den Ausgangswerten aus `data/koerperbild/zuordnung.json` und Tempo 1 / 0 / 1: `bw_back_extension_floor`, `bw_reverse_lunge`, `bw_leg_raise_lying`. Alle drei bestanden und stehen in `flow-zuordnung.json`. `bw_lunge_kick` ist aus dem Flow und aus `flow-zuordnung.json` genommen; `bw_leg_drop_pull` ist ebenfalls nicht mehr im Flow. `bw_v_up` und `bw_squat_jump` haben noch kein Video und sind nicht in `flow-zuordnung.json`; sie werden geprüft, sobald Video und Skelett da sind.

Korrektur 27.11.2026 (Fix-Runde): Hier stand zuerst, `bw_reverse_lunge` bekomme im Debug-Build auch außerhalb des Flows das Flow-Tempo. Das war falsch. `KameraTestprofile` schlüsselt nach dem Übungsnamen und nimmt den ersten Eintrag; „Ausfallschritt – rückwärts“ heißt im Katalog viermal, davon stehen `bb_reverse_lunge`, `bw_reverse_lunge` und `db_reverse_lunge` in der Datei, `bb_reverse_lunge` (3 / 1 / 2) zuerst. Dadurch bekam auch Flow-Schritt 11 den Langhantel-Eintrag (falsches Tempo, im Simulator das falsche Video und Skelett).

Behoben: Einträge aus `flow-zuordnung.json` tragen in `KameraTestprofile.json` `"flow": true`; im Flow gewinnen sie bei gleichem Namen, und der Flow gibt der Abspielquelle ihren Katalogschlüssel mit. Das normale Debug-Training bleibt, wie es war: alle Übungen namens „Ausfallschritt – rückwärts“ bekommen dort weiter den Eintrag von `bb_reverse_lunge` (3 / 1 / 2, Video und Skelett `bb_reverse_lunge`). Die übrigen sieben Flow-Übungen haben im Katalog einen eindeutigen Namen; ein App-Test prüft, dass jede Flow-Zuordnung auf ihren eigenen Schlüssel auflöst.

## Nachtrag 27.11.2026: Klappmesser und Strecksprung

Videos von Tim am 27.11.2026 abgenommen, mit `pnpm catalog:videos` übernommen, Skelette mit `skelette-rechnen` gerechnet (Strecksprung 55 Bilder, 100 % erkannt; Klappmesser 67 Bilder, 61,2 %). Wiederholungen im Loop je 1, bestimmt wie oben (Winkelverlauf aus den Skelettdateien, Kontaktbogen mit 6 Bildern je Sekunde). Strecksprung bestanden und in `flow-zuordnung.json` (Werte wie `bw_squat_floor_touch`); Klappmesser durchgefallen, läuft auf der Uhr.

## Nachtrag 29.11.2026: Zählung für alle Bewegungen

Spec `docs/superpowers/specs/2026-11-28-flow-zaehlung-alle-uebungen-design.md`, Plan `docs/superpowers/plans/2026-11-28-flow-zaehlung-alle-uebungen.md`, Branch `claude/flow-zaehlung`. Gerechnet am Mac mit `swift test --filter FlowZaehlerAbspielTests` (4 Tests grün; Zeilen oben im Ergebnis).

**Was jetzt am Video zählt.** Die acht alten Schritte unverändert (Jumping Jack 17/17, Kniebeuge mit Bodenberührung 12/12, Squat-Pulse 15/15, Liegestütz 11/11, Rückenstrecken 13/13, Ausfallschritt rückwärts 14/14, Beinheben 12/13, Strecksprung 17/18). Neu: Burpees mit `hand_hoehe` je 6/6 (`bw_burpee_slow`, `bw_burpee_jump`); High Kicks 15/16, Mountain Climber 14/14, Skater 22/22 (alle `jede`; Signale `fuss_zu_schulter`, `knie_zu_schulter`, `fuss_hoehe`; Skater `ganzkoerper_frontal`); Russian Twist 11/12 (`haende_seitlich` gegen die Schultermitte, Profil `oberkoerper`); Klappmesser 13/14 (neues Video, `huefte`); Halten: Plank 39,96 von 40 s, Crunch-Halten 37,79 von 40 s (neues stilles Video, beide sicheren Seiten müssen übereinstimmen). Auf der Uhr bleiben Mini Scissor Kicks (16 von 18) und Flutter Kicks (0 von 27): In der Seitenansicht verliert Vision beide Hüften mitten in der Bewegung.

**Burpees.** Die Signale `hueft_hoehe` und `fuss_zu_schulter` (ebenso `knie_zu_schulter` und `fuss_hoehe`) fielen zuerst durch (12 bis 18 statt 6), weil Hüfte und Beine in einem Burpee zweimal beugen. `hand_hoehe` schlägt nur einmal aus, wenn die Hände am Boden sind, und zählt je Burpee 6 von 6.

**Neue Videos.** Am 29.11.2026 für Klappmesser, Mini Scissor Kicks, Flutter Kicks und Crunch-Halten erzeugt (Seitenansicht auf Hüfthöhe), Kosten 0,37 $, von Tim alle vier abgenommen. Sichere Hüfte (eine der beiden Seiten) vorher → jetzt: Klappmesser 0 → 65 %, Scissor 26 → 64 %, Flutter 100 → 52 %, Crunch-Halten 75 → 53 %.

**Speichern.** Neue Tabelle `flow_run_steps` (Migration `0081_flow_run_steps.sql`): je Lauf und Schritt Position und Wert (Wiederholungen oder gehaltene Sekunden). Den Schnappschuss (`exercise_id`, `exercise_key`, `work_s`) bildet der Server beim Speichern aus `flow_steps`; der Client sendet nur Position und Wert. Nicht auf Prod: 0081 muss vor dem API-Deploy eingespielt werden (erst auf Tims Wort).

**Vorbehalte für den Gerätetest** (Einzelheiten unter „Neue Vorbehalte“): KI-Figur gegen echten Menschen; High Kicks ohne Platz nach oben (15 von 16, ohne Reserve); Ruheregel 80 % beim Crunch-Halten; Plank mit der Einigkeitsregel strenger; Liegestütz zählt als Plank-Zeit; Crunch verliert die ersten 1,5 s; Kameraneigung gegen Schultermarge 0,05; tiefe Drehung verkleinert die Schulterbreite (Russian Twist). Weitere offene Punkte: nach Abbruch oder Hintergrund-Ende wird der Teilwert des laufenden Schritts mit der vollen Soll-Dauer (`work_s`) des Schritts gespeichert; bei einem Abbruch ist er später erkennbar (Position = letzter Schritt, Ergebnis = abgebrochen), nach einem Hintergrund-Ende nicht (Frage an Tim, ob das so bleibt, offen), und ein ungültiger Schritt verwirft beim Speichern den ganzen Lauf (422).

**Schlussprüfung (Stand dieses Nachtrags).** `swift test` im Package: 153 Tests, 0 Fehler. `pnpm --filter @fitretro/domain test`: 53 Dateien, 816 Tests grün. `python3 tools/kamera-zuordnung/testprofile.py`: 112 Testprofile, kein Diff in git. App-Suiten (Simulator iPhone 17 Pro, Flow- und Kamera-Suiten): 138 Tests in 10 Suiten grün.

