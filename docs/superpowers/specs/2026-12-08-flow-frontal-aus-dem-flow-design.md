# Flow frontal: weitere Übungen zählen, aus dem Flow gelernt – Design

Stand 8.12.2026. Erstes von vier Vorhaben aus Tims Fahrplan vom 7.12.2026:
1. **frontal so gut wie möglich zählen (dieses Dokument)**
2. Seitenansicht
3. feste Handyposition je Flow
4. App erkennt die Handyposition und wechselt je Übung selbst zwischen Zählen und Uhr

## Warum

Im Flow „HIIT 20 Minuten“ zählen heute fünf Übungen mit der Kamera (`data/koerperbild/flow-zuordnung.json`), die übrigen laufen mit der Uhr. Tim möchte, dass möglichst viele Übungen zählen. Im Flow soll man sich ganz aufs Training konzentrieren und nie das Handy umstellen müssen. Deshalb bleibt die Handyposition frontal (Handy hochkant vor der Matte, wie `docs/flows/frontal-aufnahme.md`).

Tim hat entschieden, die nötigen Prüfdaten **aus dem Flow selbst** zu gewinnen statt aus Einzelaufnahmen je Übung. Ein Training liefert dann Daten für alle Übungen auf einmal, und zwar so, wie die App sie live sieht. Dieselbe Technik trägt später den 45°-Versuch, die Seitenansicht und das pausierte Klappmesser (`docs/superpowers/plans/2026-12-03-flow-geraetetest-nachbesserung.md`, Etappe 1 und 2).

## Ausgangslage (Analyse vom 7.12.2026)

Aus den Bildschirmaufnahmen vom 3.12. und 6.12. (bleiben in `~/Downloads`, nie ins Repo) wurden für alle Uhr-Übungen die Gelenkpunkte gerechnet und mehrere Zählgrößen probiert:

| Übung (Schritt) | Schlüssel | Aussicht | Kandidat für die Zählgröße |
|---|---|---|---|
| Burpee (2, 6) | `bw_burpee_slow` | gut | Kopfhöhe oder Handhöhe; 3.12.: von Hand 8, Zählgröße 8–9 |
| Burpee mit Strecksprung (20) | `bw_burpee_jump` | gut | wie Burpee |
| Ausfallschritt rückwärts (11) | `bw_reverse_lunge` | gut | Hüft- oder Kniehöhe; ~4 von ~4 in 10 s |
| Rückenstrecken (9) | `bw_back_extension_floor` | gut | Kopfhöhe (`kopf_hoehe`, wie Klappmesser) |
| Jumping Jacks (3) | `bw_jumping_jack` | mittel | Fußabstand; Arme verlassen oben oft das Bild |
| Strecksprung (14) | `bw_squat_jump` | mittel | Hüfthöhe |
| Squat zum Boden (15) | `bw_squat_floor_touch` | mittel | Handhöhe oder Hüfthöhe |
| Skater Jumps (18) | `bw_skater_jump` | mittel | Hüfte seitlich, je Seite |

Nicht in diesem Vorhaben: Squat-Pulse (Hub nahe am Rauschen), Mountain Climber (Knie von vorn verdeckt), Beinheben (von vorn kein Skelett), die Sekunden- und Halteübungen (Scissor Kicks, Flutter Kicks, Crunch-Halten).

## Ziele

- Jede der acht Übungen oben zählt im Flow mit der Kamera, **sofern sie die Prüfung besteht**. Es gilt die bestehende Regel: höchstens `max(1, Wahrheit / 10)` daneben. Eine Übung, die nicht besteht, bleibt bei der Uhr; ihr Grund steht im Bericht.
- Der Debug-Mitschnitt schreibt auch bei Uhr-Schritten die Gelenkpunkte mit, damit ein normales Training Prüfdaten für alle Schritte liefert.
- Die Prüfung läuft wie heute als Test am Mac und entscheidet allein über `flow-zuordnung.json`.

## Nicht-Ziele

- Seitenansicht, 45°-Stellung, Handyposition je Flow, automatische Erkennung der Handyposition (spätere Vorhaben).
- Klappmesser-Fix und Scheinskelette (eigener, pausierter Plan; nutzt aber dieselben Mitschnitte).
- Squat-Pulse, Mountain Climber, Beinheben, Halteübungen.
- Änderungen am Release-Verhalten außer der Zuordnung bestandener Übungen.

## Anti-Ziele

- Eine Zählung, die im Training sichtbar danebenliegt, ist schlechter als die Uhr. Lieber weniger Übungen freigeben.
- Schwellen, die nur auf genau dem einen Training passen, mit dem sie eingestellt wurden.
- Mehr Aufwand für Tim beim Training: kein Umstellen des Handys, keine Extra-Aufnahmen, keine Knöpfe im Flow.

## Rahmen

- Nur Gelenkpunkte und von Hand gezählte Wahrheiten kommen ins Repo; Videos und Bildschirmaufnahmen nie, auch keine Einzelbilder.
- Mitschnitte schreibt nur der Debug-Build (`#if DEBUG`, wie `FlowMitschnittDateien`); Schreibfehler stören den Flow nie.
- Bestehende fünf Kamera-Übungen und ihre Tests (`FlowFrontalAbspielTests`) bleiben unverändert bestanden.
- iOS-Tests laufen nicht in CI, sondern lokal; das Paket `Koerperbild` läuft mit `swift test`.
- Eine Person, eine Wohnung: Vorbehalt bleibt wie im Frontal-Bericht, vor einer Freigabe an Mitglieder braucht es weitere Personen.

## Ansätze

| Ansatz | Was | Abwägung |
|---|---|---|
| **A – Aus dem Flow lernen (gewählt)** | Mitschnitt auch für Uhr-Schritte; Tim macht den Flow in voller Länge mit Bildschirmaufnahme; die Wahrheit wird an der Bildschirmaufnahme von Hand gezählt | Ein Training liefert alles, Daten genau wie live in der App, trägt auch die späteren Vorhaben. Dafür erst eine kleine App-Änderung, und Mitschnitt und Bildschirmaufnahme müssen je Schritt zusammengelegt werden. |
| B – Einzelaufnahmen | Je Übung 30–40 s mit der normalen Kamera-App, Skelette mit `skelette-rechnen` | Bewährt und saubere Bilder, aber acht Extra-Aufnahmen und dasselbe für jede weitere Handyposition. |
| C – Nur die vorhandenen Bildschirmaufnahmen | – | Verworfen: beschnittenes Bild mit gezeichnetem Skelett, zu wenige Wiederholungen. |

Tim hat A gewählt (8.12.2026).

## Entscheidungen zum Wie

### 1. Mitschnitt für Uhr-Schritte (App)

- Schritte, in denen die Kamera nur das Bild zeigt (`FlowKameraArt.bild`), bekommen ebenfalls eine Mitschnitt-Datei, gleicher Ordner und gleiches Namensschema (`<NN>-<key>.mitschnitt.json`).
- Diese Datei hat **keine Zählvorgabe** (`vorgabe` fehlt bzw. ist `nil`), kein `ergebnis`, aber eine Start-Marke zu Beginn der Arbeitsphase und Anhalten/Fortsetzen wie bei Kamera-Schritten. Die Bilder umfassen die Arbeitsphase; Vorlauf ist willkommen, aber nicht nötig.
- `Skelettmitschnitt` bekommt dafür eine optionale Vorgabe und eine Abspielvariante `nachzaehlen(vorgabe:tempo:)`, die mit einer frei gewählten Vorgabe nachzählt. Ältere Dateien mit Vorgabe lesen sich weiter.

### 2. Datensammlung durch Tim

- Debug-Build mit der Änderung aus 1 aufs iPhone, „Kurzer Flow“ **aus**, Handy frontal wie gewohnt, Flow „HIIT 20 Minuten“ ganz durch, dazu eine Bildschirmaufnahme.
- **Zwei Trainings an verschiedenen Tagen** (meine Entscheidung): Mit dem ersten werden Zählgrößen und Schwellen eingestellt, das zweite prüft nur. Eine Übung wird nur freigegeben, wenn sie **beide** Trainings besteht. Burpee kommt pro Training dreimal vor (Schritte 2, 6, 20 mit zwei Schlüsseln).
- Tim schickt je Training den Ordner `Flowaufnahmen/<Lauf>` und die Bildschirmaufnahme.

### 3. Wahrheit

- Je Schritt von Hand gezählt an Kontaktbögen der Bildschirmaufnahme (3–4 Bilder je Sekunde), gezählt wird nur in der Arbeitsphase (Uhr 0:40 bis 0:00).
- Zuordnung zur Mitschnitt-Datei über die Schrittnummer; ein Abgleich auf Zehntelsekunden ist nicht nötig, weil nur die Summe je Schritt zählt.
- Ablage: `data/koerperbild/flow-mitschnitte/<Lauf>/` mit den Mitschnitt-Dateien und einer `wahrheit.json` (Schema wie `data/koerperbild/frontal/wahrheit.json`, je Schlüssel und Schritt: Wiederholungen, Zeitpunkte, wie gezählt).

### 4. Prüfung (Paket `Koerperbild`)

- Neuer Abspieltest, der jede Mitschnitt-Datei der acht Übungen mit ihrer Kandidaten-Vorgabe nachzählt (ab Start-Marke bis Ende, Vorlauf wie in der App) und mit der Wahrheit vergleicht.
- Ein Schlüssel steht genau dann in `flow-zuordnung.json`, wenn er in `FlowFrontalAbspielTests` oder im neuen Test in **allen** vorhandenen Läufen besteht. Der bestehende Gleichheitstest wird entsprechend erweitert.
- Bericht `docs/flows/hiit-20-min-frontal-bericht.md` bekommt je Übung Wahrheit, Zählung je Lauf und Ergebnis.

### 5. Zählgrößen

- Wo es geht, die vorhandenen Signale (`kopf_hoehe`, Gelenkwinkel, Lagegrößen). Neue Signale nur, wo keins passt; voraussichtlich Fußabstand (Jumping Jacks) und Hüfte seitlich je Seite (Skater). Jede neue Größe mit Kommentar zur Messung wie die bestehenden in `Signal.swift`.
- Profil je Übung: stehend `ganzkoerper_frontal` oder `oberkoerper`, am Boden `frontal_kopf`, wie es die Daten tragen.
- Gegenproben wie im Frontal-Bericht: Abschnitte anderer Übungen, in denen eine neue Zählgröße nichts zählen darf (z. B. Fußabstand während Burpee).

### 6. Ablauf und Grenzfälle (Entscheidungen von Claude, von Tim zu prüfen)

- **Reihenfolge:** Die Mitschnitt-Änderung (1) wird als eigener PR gemergt und aufs iPhone gebracht, bevor Training 1 stattfindet. Zählgrößen und Freigaben folgen in einem späteren PR.
- **Zwischen den Trainings** bleibt der Flow unverändert: Training 2 läuft für die acht Übungen noch mit der Uhr. Der Mitschnitt nimmt die Gelenkpunkte trotzdem auf, so bleibt Training 2 eine echte Prüfung auf Daten, die die Einstellung nie gesehen hat.
- **Der Test verlangt mindestens zwei Läufe**, bevor er einen neuen Schlüssel freigibt. Mit nur einem Lauf gibt er nichts frei.
- **Fällt eine Übung in Training 2 durch,** darf sie an beiden Läufen nachgestellt werden, muss dann aber ein drittes Training bestehen, das sie nicht gesehen hat. Ohne drittes Training bleibt sie bei der Uhr.
- **Die Wahrheit zählt Claude** an den Kontaktbögen und hält Zeitpunkte je Wiederholung fest, wie bisher. Tim kann stichprobenhaft nachsehen, muss aber nicht.
- **Die fünf bereits zählenden Übungen** werden auf den neuen Läufen mitgeprüft und im Bericht gezeigt. Fällt eine davon in beiden Läufen durch, wird sie **nicht** automatisch entfernt; Claude meldet es Tim, und Tim entscheidet.
- **Eigene Schwellen je Übung:** Braucht eine Übung andere Werte als ein vorhandenes Signal, entsteht ein neuer Signal-Fall in `Signal.swift` (wie `haltung_plank_frontal` neben `haltung_plank`). Das Format von `flow-zuordnung.json` bleibt, wie es ist.

## Dem Builder überlassen

- Genaue Form der optionalen Vorgabe in `Skelettmitschnitt` und im JSON, solange alte Dateien lesbar bleiben.
- Wahl der Zählgröße, des Profils, von `seite` und `beginnt_mit` je Übung anhand der Daten.
- Aufbau der Kontaktbögen und Werkzeuge zum Zählen.

## Offene Punkte

- Ob ein Training je Übung genug Wiederholungen bringt, zeigt erst das erste Training. Reicht es nicht, kommt ein drittes dazu.
