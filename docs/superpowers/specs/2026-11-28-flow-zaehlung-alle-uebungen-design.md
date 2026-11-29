# Kamera-Zählung für alle Bewegungen im HIIT-Flow – Design

Stand 28.11.2026. Baut auf PR TimtheKingV/gymodo#120 (Flow-Fernsicht, Zweig `claude/flow-fernsicht`) und dem Kamera-Bericht `docs/flows/hiit-20-min-kamera-bericht.md` auf.

## 1. Wozu

Von Tim (28.11.2026):

- Die Wiederholungszahl ist ein **Messwert**. Sie soll später den Fortschritt zeigen: Wie viele Wiederholungen schafft man in derselben Zeit, verglichen mit früheren Läufen?
- Später kommen **Flows ohne Uhr**: „10 Liegestütze, 10 Sit-ups …“, und der nächste Schritt beginnt, sobald die Zahl erreicht ist. Dafür muss die Zählung bei allen Übungen verlässlich sein. Diese Runde bereitet das vor, baut den Flow-Typ aber noch nicht.
- Statische Übungen (Plank, Crunch-Halten) sind Sonderfälle. Die Kamera soll erkennen, **ab wann man in der Haltung ist und wie lange man drin bleibt**.
- Bei abwechselnden Übungen **zählt jede Seite einzeln**: links, rechts, links ergibt 3.
- Weg: **den bestehenden Zähler um neue Signale erweitern** (Weg A, siehe 4.).

## 2. Ziele, Nicht-Ziele, Anti-Ziele

**Ziele**
1. Alle 20 Schritte des Flows „HIIT 20 Minuten“ (`tools/flow-import/flows/hiit-20-min.json`) liefern einen Kamera-Messwert: Wiederholungen oder gehaltene Sekunden.
2. Die 8 heute bestandenen Übungen zählen unverändert weiter (gleiches Ergebnis in `FlowZaehlerAbspielTests`).
3. Die Messwerte werden je Schritt mit dem Flow-Lauf gespeichert, so dass sie später für den Fortschritt abrufbar sind.
4. Die neuen Signale sind so gebaut, dass weitere Körpergewichtsübungen sie über die Zuordnung nutzen können, ohne neuen Zählcode.

**Nicht-Ziele (diese Runde)**
- Flow-Typ „N Wiederholungen, dann weiter“.
- Anzeige von Fortschritt oder Vergleich über mehrere Läufe.
- Freigabe der Zählung für Mitglieder: Sie bleibt wie bisher im Debug-Build über `KameraTestprofile` bzw. `flow-zuordnung.json`. In den Katalog (Spalten aus Migration 0077) kommt ein Profil erst nach bestandenem Studio-Test (bestehende Regel).
- Nachschärfen der Erkennung (`PoseErkenner`, Vision) selbst.

**Anti-Ziele (wäre ein Misserfolg, auch wenn es technisch läuft)**
- Eine der 8 bestandenen Übungen zählt danach anders.
- Eine Übung zählt sichtbar falsch (doppelt, gar nicht) und wird trotzdem als „zählt“ geführt. Lieber eine Übung ehrlich auf der Uhr lassen als eine falsche Zahl speichern: gespeicherte falsche Zahlen verderben den späteren Fortschritt.
- Plank-Zeit läuft weiter, obwohl man abgelegt hat.

## 3. Ausgangslage

- Zähler: `Koerperlage` (Package `apps/ios-member/Packages/Koerperbild`) liest **einen Gelenkwinkel** (`Gelenkwinkel`: ellbogen, schulter, huefte, knie) und zählt eine Wiederholung als Bewegung von der Startlage zum Umkehrpunkt und zurück. Schwellen sind in Grad (`grundSchwelle` 15°, `hubZuKleinUnter` 20°, `mindestMassstab` 40°). Bei `seite: beide` führt eine Seite (`fuehrendeSeite`); die andere zählt nicht mit.
- `FlowZaehler` steuert `Koerperlage` nach der Flow-Uhr; `FlowKameraModell` (App) liest `wiederholungen` je Schritt, der Fertig-Bildschirm zeigt sie (`FlowFertigZeile`).
- Gespeichert wird nur `flow_runs` (Start, Ende, letzter Schritt, Ausgang) über `PUT /me/flow-runs/{id}` (`apps/api`, Migration 0078). **Keine Zahlen je Schritt.**
- Für alle 12 fehlenden Übungen liegen Skelette in `data/koerperbild/skelette/` (aus den KI-Videos, je Video eine Wiederholung). Die App sagt bei den Profilen `ganzkoerper_stehend`, `stuetz_boden` und `liegend` „Stell dich seitlich zur Kamera“, bei `oberkoerper` „Schau zur Kamera“ (`Kameraprofil.blickzeile` in `apps/ios-member/FitnessMember/Flows/FlowUebungen.swift`). Ein Video von der Seite zeigt also bei diesen Profilen, was die Kamera sieht. (Korrektur 28.11.: In der Besprechung hatte Claude angenommen, die Kamera stehe immer vor der Person. Das stimmt nur für `oberkoerper`.)

Blickrichtung und Erkennung der vorhandenen Skelette (nachgerechnet 28.11.: Schulterbreite zu Rumpflänge, Anteil der Bilder mit sicherer Hüfte):

| Übung | Blick im Video | Hüfte sicher erkannt |
|---|---|---|
| Burpee, Burpee mit Sprung, High Kicks, Plank | Seite | fast immer |
| Skater, Mountain Climber | vorn bzw. schräg | fast immer |
| Russian Twist | vorn | nur eine Seite |
| Crunch-Halten | – | etwa die Hälfte |
| Scissor Kicks, Flutter Kicks | – | selten (10–40 %, eine Seite) |
| Klappmesser | Kopfende | nie |

Die 12 fehlenden Schritte nach Art:

| Art | Schritte | Übungen (Schlüssel) |
|---|---|---|
| Burpee (Hüfte beugt zweimal) | 2, 6, 20 | `bw_burpee_slow`, `bw_burpee_jump` |
| Abwechselnd | 1, 5, 16, 17, 18 | `bw_high_kicks`, `bw_scissor_kicks`, `bw_mountain_climber`, `bw_flutter_kicks`, `bw_skater_jump` |
| Drehung | 10 | `bw_russian_twist` |
| Halten | 8, 19 | `bw_plank`, `bw_crunch_hold` |
| Sicht im Video | 4 | `bw_v_up` (Video vom Kopfende, Hüfte nicht erkannt) |

## 4. Wege (betrachtet)

- **A) Bestehenden Zähler um Signale erweitern – gewählt von Tim.** Neben Gelenkwinkeln liefert die Vorgabe weitere Messgrößen; die Zustandsmaschine von `Koerperlage` bleibt. Vorteil: jede Art einzeln verstanden und am Video prüfbar, Bestehendes bleibt unberührt. Nachteil: ein neuer Bewegungstyp kann später ein neues Signal brauchen.
- **B) Bewegungsmuster aus dem Video lernen** (eine Wiederholung je Video als Vorlage, live vergleichen). Verworfen: Vorlagen aus KI-Figuren übertragen sich schlecht auf echte Menschen, und die Blickrichtung wechselt je Profil; Fehlzählungen sind schwer zu erklären.
- **C) Eigenes Erkennungsmodell trainieren** (Create ML Action Classifier). Verworfen: es fehlen Aufnahmen echter Menschen.

## 5. Design

### 5.1 Signale

Die Vorgabe einer Übung bekommt statt nur eines Gelenkwinkels ein **Signal** aus einer erweiterten Menge. Bestehende Werte (`ellbogen`, `schulter`, `huefte`, `knie`) behalten Name und Verhalten.

Neue Signalarten (Vorschlag Claude, die genaue Messgröße je Übung legt der Builder am Skelett fest und hält sie im Bericht fest):

1. **Höhe eines Körperpunkts** (z. B. Hüftmitte), normiert auf eine Körperlänge (z. B. Schulter–Hüfte), damit Abstand zur Kamera keine Rolle spielt. Für die Burpees: Stand hoch, Stütz tief, wieder hoch ergibt eine Welle je Burpee; der Strecksprung oben darf keine zweite zählen.
2. **Seitenweise zählen**: dieselbe Messgröße für linke und rechte Seite getrennt; jede Seite zählt ihre eigenen Wiederholungen, die Summe ist die Zahl. Für High Kicks, Mountain Climber, Skater, Scissor und Flutter Kicks. Der Builder wählt Winkel oder Lagegrößen (z. B. Knie- oder Fußabstand zur Schulter, normiert), je nachdem, was am Skelett trägt.
3. **Seitliche Lage**: waagerechter Versatz der Hände (Mitte der Handgelenke) gegen die Hüft- oder Schultermitte, normiert auf die Schulterbreite. Für den Russian Twist; jede Seite (Hände links, Hände rechts) zählt einzeln, passend zu „jede Seite zählt“.
4. **Haltung**: kein Zählen, sondern ein Zustand „in Haltung“ mit Zeit. Siehe 5.3.

Schwellen von `Koerperlage` sind in Grad. Wie normierte Lagegrößen darauf abgebildet werden (eigene Schwellen je Signalart oder Umrechnung in eine gemeinsame Skala), entscheidet der Builder; Bedingung ist nur, dass die 8 bestandenen Übungen bit-gleich weiterzählen.

### 5.1a Blickrichtung

Entscheidung Claude: Übungen, deren Bewegung nur von vorn zu sehen ist, bekommen ein Profil mit „Schau zur Kamera“. Russian Twist (Video von vorn, sitzend) nutzt das vorhandene Profil `oberkoerper`. Für den Skater (seitlicher Sprung, ganzer Körper, Video von vorn) kommt ein neues Profil `ganzkoerper_frontal` dazu: Pflichtgelenke wie `ganzkoerper_stehend`, Blickzeile „Schau zur Kamera“. Es gilt nur im Debug-Build (keine Katalogspalte).

### 5.2 Zuordnung

`data/koerperbild/flow-zuordnung.json` und `KameraTestprofile` tragen das neue Signal je Übung. Seitenweise Übungen werden mit `seite: beide` und einem Kennzeichen „jede Seite zählt“ geführt (Name dem Builder überlassen); das bisherige `beide` (eine führende Seite) bleibt, wie es ist.

### 5.3 Halten (Plank, Crunch-Halten)

- Die Kamera erkennt „in Haltung“ aus Gelenkwinkeln bzw. Lage (Plank: Körperlinie Schulter–Hüfte–Knie nahezu gerade und Rumpf nahezu waagerecht; Crunch-Halten: Schultern vom Boden, Hüfte gebeugt). Grenzwerte legt der Builder am Skelett fest.
- Messwert: **gehaltene Sekunden** innerhalb der Arbeitsphase. Die Zeit läuft nur, solange die Haltung erkannt ist; kurze Aussetzer der Erkennung (unter etwa 1 s, Builder legt fest) unterbrechen nicht, echtes Ablegen schon.
- Anzeige im Lauf: statt „17 Wdh.“ die gehaltenen Sekunden in derselben Stelle und Größe wie die Wiederholungszahl im Fernsicht-Aufbau aus PR #120. Fertig-Bildschirm: „32 s gehalten“ in der Zeile des Schritts.
- Die Flow-Uhr bestimmt weiter das Ende des Schritts.

### 5.4 Neue Videos für schwer prüfbare Übungen

Von Tim am 28.11.2026 entschieden: Für Übungen, deren Video nicht zeigt, was die Handykamera sieht, werden **neue Videos aus der Blickrichtung der Handykamera** erzeugt. Betroffen: Klappmesser (`bw_v_up`), Scissor Kicks (`bw_scissor_kicks`), Flutter Kicks (`bw_flutter_kicks`). Plank (`bw_plank`) und Crunch-Halten (`bw_crunch_hold`) werden zuerst mit den vorhandenen Videos geprüft (das Plank-Video ist von der Seite und passt damit zur Blickzeile); ein neues Video gibt es nur, wenn die Prüfung durchfällt. Blickrichtung der neuen Videos: wie die Blickzeile des Profils, also seitlich.

- Weg wie in der Serie vom 23.11. (`docs/superpowers/specs/2026-11-23-ki-uebungsvideos-serie-design.md`): erzeugen, Tim nimmt jedes Video ab, Übernahme mit `pnpm catalog:videos`, Skelette mit `skelette-rechnen`.
- Kosten vorher nennen (Schätzung rund 0,21 $ je Video; OpenRouter-Guthaben am 27.11. etwa 1,89 $).
- Ein neues Video ersetzt das Katalogvideo der Übung (also auch das Video, das der Flow zeigt). Tim entscheidet bei der Abnahme mit.
- Auf Prod kommen die Videos nur mit Tims eigenem Ja, wie bisher nur „Übungen + Videos“ (der volle `catalog:import` würde 69 Produktfotos entfernen).
- Erkennt Vision die Figur auch im neuen Video nicht sicher genug, oder fällt die Zählung durch, bleibt der Schritt auf der Uhr und steht mit Grund im Bericht.

### 5.5 Speichern

- Neue Tabelle für Messwerte je Schritt eines Laufs (Vorschlag: `flow_run_steps` mit Lauf, Schrittnummer, Wiederholungen oder gehaltene Sekunden, Kennzeichen ob per Kamera gemessen). Nur eigene Zeilen lesbar und schreibbar, wie `flow_runs`.
- Entscheidung Claude: Jede Zeile hält zusätzlich den **Übungsschlüssel** und die **Dauer der Arbeitsphase** zum Zeitpunkt des Laufs fest. Flows werden neu eingespielt (27.11. geschah das schon, Übungen wechselten), und `flow_steps` ist nur nach Position geschlüsselt. Ohne diese Kopie würde ein späterer Vergleich „wie viele in derselben Zeit“ still verschiedene Übungen oder Zeiten vergleichen.
- Die App schickt die Werte mit dem Lauf (`FlowRunEingabe` erweitert, `PUT /me/flow-runs/{id}` nimmt sie an). Läufe ohne Werte (Release-Build, Schritte auf der Uhr) bleiben gültig.
- Ein Schritt ohne Kamera-Messwert speichert keine Zahl (nicht 0), damit „nicht gemessen“ und „nichts geschafft“ unterscheidbar bleiben.
- Migration auf Prod nur mit Tims ausdrücklichem Ja; API-Deploy über Vercel nach Merge.

### 5.6 Prüfung

- Am Mac wie im Kamera-Bericht: Skelett des Videos in Schleife durch `FlowZaehler`, 40 s, Toleranz `max(1, erwartet / 10)`. Erwartete Zahl je Video unabhängig vom Zähler bestimmt (Umkehrpunkte aus der Skelettdatei, Kontaktbogen). Bei seitenweisen Übungen zählt jede Seitenbewegung im Video.
- Halten: Videos der Haltung in Schleife; gehaltene Zeit muss nahe der Videozeit mit erkannter Haltung liegen (Toleranz legt der Builder fest und schreibt sie in den Bericht). Gegenprobe: ein Video einer stehenden Übung (z. B. Jumping Jack, Kniebeuge) darf beim Plank nicht als „gehalten“ gelten. Der Liegestütz taugt nicht als Gegenprobe, seine Stützlage gleicht dem Plank.
- Eine Übung, die durchfällt, bleibt auf der Uhr und wird im Bericht mit Grund geführt (Anti-Ziel 2).
- `docs/flows/hiit-20-min-kamera-bericht.md` wird nachgezogen.
- Gerätetest am iPhone durch Tim. Die Videos sind KI-Figuren, meist von der Seite; ob die Zählung bei einem echten Menschen stimmt, zeigt erst dieser Test.

## 6. Grenzen und Rahmen

- Mac hat wenig Platz: Simulator nach jedem Lauf herunterfahren, Builds mit `-derivedDataPath` auf den vorhandenen Ordner.
- Integrationstests der API brauchen lokales Supabase (Colima wurde am 27.11. gelöscht, muss neu aufgesetzt werden) oder laufen in der CI.
- Zweig: neu ab `claude/flow-fernsicht` (PR #120 noch offen) oder ab master nach dessen Merge.

## 7. Dem Builder überlassen

- Genaue Messgröße je Übung innerhalb der Signalarten aus 5.1, Grenzwerte, Glättung.
- Wie normierte Signale auf die Schwellen von `Koerperlage` abgebildet werden.
- Namen von Feldern, Kennzeichen und Tabelle.
- Reihenfolge der Arbeit; Vorschlag Claude: Burpees zuerst (drei Schritte), dann abwechselnd, Drehung, Halten, Speichern. Die neuen Videos (5.4) früh anstoßen, weil sie auf Tims Abnahme warten.
