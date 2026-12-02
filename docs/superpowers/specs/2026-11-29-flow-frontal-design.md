# Flow frontal: Kamera-Zählung mit dem Handy vor der Matte – Design

Stand 29.11.2026. Baut auf PR TimtheKingV/gymodo#121 (Kamera-Zählung für alle Bewegungen im HIIT-Flow, gemergt als 45ab9075) und dem Bericht `docs/flows/hiit-20-min-kamera-bericht.md` auf.

## 1. Wozu

Von Tim (29.11.2026):

- Beim Training steht das Handy **an einer festen Stelle vor der Matte**, man schaut zur Kamera. Man dreht sich zwischen den Übungen nicht zur Seite. Trotzdem soll die App die Übungen erkennen und zählen.
- Der Gerätetest von PR #121 hat gezeigt: Das klappt so noch nicht. Die Flow-Zählung ist bisher auf die **Seitenansicht** ausgelegt, weil sie an KI-Videos von der Seite geprüft wurde, und die App sagt bei den meisten Schritten „Stell dich seitlich zur Kamera“.
- Tim hat 5 Übungen selbst frontal aufgenommen (`~/Downloads/Übbungsvideos`, nur auf seinem Mac): Liegestütze, Plank, Russian Twist, High Kicks, Klappmesser.
- Entscheidungen: **Umfang B** = alle Kamera-Schritte des Flows frontal, eine Kameraposition für den ganzen Flow. **Weg 1** = der Flow wird nur noch frontal geprüft und eingerichtet (siehe 4.).

Der Zweck der Zählung bleibt der aus dem Design vom 28.11.: Die Zahl ist ein Messwert für den späteren Fortschritt und für spätere „10 Stück, dann weiter“-Flows. Darum gilt weiter: lieber Uhr als falsche Zahl.

## 2. Ziele, Nicht-Ziele, Anti-Ziele

**Ziele**
1. Jeder Schritt des Flows „HIIT 20 Minuten“, der mit Kamera läuft, zählt bzw. misst richtig, wenn das Handy hochkant vor der Matte steht und man zur Kamera schaut.
2. Belegt wird das an **echten Frontal-Aufnahmen von Tim** (nicht an KI-Videos), mit von Hand gezählter Wahrheit, als wiederholbarer Test am Mac.
3. In dieser Runde: die 5 aufgenommenen Übungen. Die übrigen Flow-Übungen kommen nach demselben Ablauf dazu, sobald Tim sie aufgenommen hat (Aufnahmeanleitung siehe 5.6). Bis dahin laufen sie im Flow mit der Uhr.
4. Im Flow gibt es eine einheitliche Ansage zur Aufstellung statt „seitlich“ je nach Übung.

**Nicht-Ziele**
- Die normale Kamera-Zählung im Training (außerhalb des Flows, `data/koerperbild/zuordnung.json`) bleibt wie sie ist, seitlich.
- Keine automatische Erkennung, ob jemand seitlich oder frontal steht (Weg 3, später).
- Kein Schalter seitlich/frontal im Flow (Weg 2).
- Keine Änderung an der Erkennung selbst (`PoseErkenner`, Vision) und keine Freigabe für Mitglieder: Die Zählung bleibt im Debug-Build über `KameraTestprofile` (bestehende Regel).
- Kein neuer Flow-Typ, keine Fortschrittsanzeige.

**Anti-Ziele (wäre ein Misserfolg, auch wenn es technisch läuft)**
- Ein Schritt zählt frontal sichtbar falsch (doppelt, gar nicht) und steht trotzdem mit Kamera im Flow.
- Ein Schritt behält seine Seitenansicht-Einstellung, während die App „schau zur Kamera“ sagt (dann zählt er garantiert falsch).
- Tims Videos (Gesicht, Wohnung) landen im Repo oder irgendwo außerhalb seines Macs.
- Die Plank-Zeit läuft, obwohl man sitzt, steht oder liegt.

## 3. Ausgangslage

Geprüft am 29.11.2026 mit `skelette-rechnen` (Vision wie in der App) und dem unveränderten `FlowZaehler`, jedes Video einmal von t = 0 (kein Loop). Die Wahrheit ist von Hand an Kontaktbögen (3–4 Bilder/s) gezählt.

| Übung (Schlüssel) | Wahrheit | Heute im Flow (Profil/Signal) | Heute gezählt |
|---|---|---|---|
| Liegestütz `bw_pushup` | 15: 5 frontal aus ~2 m (≈ 4–14 s), 5 schräg (≈ 15–25 s), 5 frontal sehr nah (≈ 26–35 s) | stuetz_boden / ellbogen | 1 |
| Plank `bw_plank` (Unterarmstütz) | ~9 s gehalten (≈ 2,5–11,5 s) | stuetz_boden / haltung_plank | 0 s |
| Russian Twist `bw_russian_twist` | 8 Drehungen, 4 je Seite (≈ 2,5–12,5 s) | oberkoerper / haende_seitlich / jede | 0 |
| High Kicks `bw_high_kicks` | 10 Kicks im Wechsel (≈ 2,5–14,7 s) | ganzkoerper_stehend / fuss_zu_schulter / jede | 17 |
| Klappmesser `bw_v_up` (Kamera an den Füßen) | 6 (Hochpunkte ≈ 4,0 / 6,7 / 9,2 / 12,0 / 14,1 / 16,6 s) | liegend / huefte | 0 |

Warum (Anteil der Bilder mit Sicherheit ≥ 0,3):
- **Verdeckte Beine.** Plank: Schultern, Ellbogen, Hände 94–96 %, Hüften, Knie, Füße 0 %. Liegestütz frontal: Arme und Schultern 60–80 %, Hüften 9 %. Klappmesser: Schultern ~45 %, Hüften 0 %. Die Profile `stuetz_boden` und `liegend` sowie `haltung_plank` und `huefte` verlangen die Hüfte. Deshalb gilt die Person als „nicht erkannt“ und es wird nicht gezählt.
- **Signal sieht frontal nichts.** High Kicks: Das Bein kommt auf die Kamera zu, der Abstand Fuß–Schulter im Bild ändert sich kaum. Die Zählung reagiert auf Rauschen. Russian Twist: Die Hände sind (dunkler Pulli, Gegenlicht) meist unter 0,3, das Signal `haende_seitlich` hat fast nie einen Wert.
- **Aufnahmebedingungen.** Fenster im Rücken (Gegenlicht). Im nahen Teil der Liegestütze (< 1 m) wird die Person nur in 15 % der Bilder erkannt.

Was frontal trägt (gemessen an denselben Skeletten):
- **Liegestütz:** Profil `oberkoerper` + Signal `ellbogen` zählt im fernen Teil 5 von 5 (Zählzeitpunkte 7,0 / 8,5 / 10,2 / 11,9 / 13,8 s). Dazu kommt eine Fehlzählung bei 2,3 s, während Tim sich hinlegt. Im schrägen Teil 2 von 5, im nahen 0.
- **Russian Twist:** Nase gegen Schultermitte, geteilt durch die Schulterbreite: eine saubere Welle mit Ausschlag ±60 bis ±130 (Spitzen 3,0 / 4,1 / 5,6 / 6,7 / 8,0 / 9,2 / 10,6 / 12,0 s), in Ruhe ±5. Das sind 8 von 8. Nase und Schultern sind fast durchgehend sicher.
- **Klappmesser:** Höhe der Nase im Bild. Tiefstwerte von y (Kopf oben) bei 4,0 / 6,7 / 9,2 / 12,0 / 14,1 / 16,6 s = 6 von 6, Ausschlag ≈ 0,19 Bildhöhen. In der Liegephase fehlt die Person oft ganz (Füße verdecken).
- **Plank:** nur der Oberkörper ist sichtbar, der aber sehr stabil.
- **High Kicks:** Der Fuß des Kickbeins wird bei jedem Kick für 0,3–0,7 s unsicher, während Hüften und der andere Fuß sicher bleiben. Das passiert abwechselnd links/rechts, genau 10 Lücken für 10 Kicks. **Das ist eine Hypothese aus einem einzigen Video.**

Code heute:
- `Kameravorgabe.pflichtgelenke` (Package `apps/ios-member/Packages/Koerperbild`): Pflichtgelenke je Profil plus die Gelenke des Signals (`Signal.gelenke`). `Erkennungspruefung` und `Aufstellanweisung` hängen daran.
- `Koerperlage` zählt eine Welle eines Werts (Winkel in Grad oder Lagegröße ×100) von der Startlage zum Umkehrpunkt und zurück. Schwellen: `grundSchwelle` 15, `hubZuKleinUnter` 20, `mindestMassstab` 40. `seite: jede` zählt je Seite.
- `Haltezaehler` misst Haltezeit für `haltung_plank` / `haltung_crunch`. Beide verlangen Schulter und Hüfte (`Skelett.haltungSeite`).
- `data/koerperbild/flow-zuordnung.json` → `tools/kamera-zuordnung/testprofile.py` → `apps/ios-member/FitnessMember/Resources/KameraTestprofile.json` (Debug-Build, Einträge mit `"flow": true`).
- `FlowZaehlerAbspielTests` prüft heute: Ein Eintrag steht genau dann in `flow-zuordnung.json`, wenn er am **KI-Katalogvideo** (Seitenansicht, im Loop über 40 s) besteht.
- `Kameraprofil.blickzeile` (`apps/ios-member/FitnessMember/Flows/FlowUebungen.swift`): „Stell dich seitlich zur Kamera“ bzw. „Schau zur Kamera“ je Profil.
- `skelette-rechnen` liest nur `.mp4` (Tims Aufnahmen sind `.MOV`, Hochformat, gedreht gespeichert; das Werkzeug richtet sie bereits auf).

## 4. Wege und Wahl

1. **Flow nur frontal** (gewählt): `flow-zuordnung.json` bekommt frontale Profile und Signale. Geprüft wird an Tims Frontal-Aufnahmen. Im Flow gibt es eine einheitliche Ansage. `zuordnung.json` (Training) bleibt seitlich. Klein, passt zum heutigen Aufbau, eine Wahrheit je Übung. Nachteil: Wer im Flow doch seitlich steht, wird schlechter gezählt.
2. Beide Ansichten im Flow, Nutzer wählt: doppelte Prüfung je Übung, ein Schalter in der Oberfläche. Lohnt nur, wenn andere seitlich trainieren sollen.
3. Die App erkennt die Ansicht selbst und wählt das Signal: am robustesten, aber viel Aufwand und mit 5 Videos nicht zu belegen. Später.

Tim hat Weg 1 gewählt.

## 5. Design

### 5.1 Neue frontale Signale und Profil

Alle neuen Werte folgen der Art der bestehenden Lagegrößen: ×100, auf eine Körpergröße im Bild bezogen, nil bei unsicheren Punkten oder zu kleinem Bezug (`mindestBezug`). So zählt `Koerperlage` sie ohne neuen Zählcode. Die Namen sind Vorschläge.

- **`kopf_seitlich`** (Russian Twist): (Nase.x − Schultermitte.x) × Seitenverhältnis / Schulterbreite × 100. Wie `haende_seitlich` geteilt: links = max(0, −v), rechts = max(0, v), damit `seite: jede` je Drehrichtung zählt. Gelenke: Nase, beide Schultern.
- **`kopf_hoehe`** (Klappmesser): −Nase.y / Schulterbreite × 100, wobei größer = Kopf höher. Der Bezug auf die Schulterbreite macht den Wert unabhängig vom Abstand zur Kamera; der Nullpunkt ist egal, weil `Koerperlage` relativ zur Startlage zählt. Gelenke: Nase, beide Schultern. Der Builder prüft, dass der Ausschlag in Tims Video deutlich über `hubZuKleinUnter` liegt. Sonst wählt er einen anderen Maßstab (z. B. Bildhöhe ×100 · Faktor) und schreibt die Begründung dazu.
- **`fuss_luecke`** (High Kicks, Hypothese): je Seite 100, wenn der eigene Fuß unsicher ist, während beide Hüften und der andere Fuß sicher sind, sonst 0. nil, wenn die Hüften unsicher sind. Eine Wiederholung ist dann die Welle 0 → 100 → 0. Gelenke für die Pflicht: beide Hüften (der Fuß darf ja gerade fehlen).
- **`haltung_plank_frontal`** (Plank): Haltung erkannt, wenn Schultern, Ellbogen und Hände sicher sind, die Hände (bzw. Unterarme) deutlich unter den Schultern liegen und die Lage nicht nach Sitzen oder Stehen aussieht. Der Kopf darf nicht weit über der Schulterlinie stehen, Maß und Grenze bestimmt der Builder an den Gegenproben (5.4). **Keine Ruheregel** wie beim Crunch-Halten (Entscheidung Claude nach Builder-Check): Sie kostet 1,5 s je Haltung, und bei Tims Aufnahme (~9 s) läge das Ergebnis dann unter 0,9 × Wahrheit. Der heutige Plank hat auch keine. Ob Liegestütze als Plank-Zeit durchgehen, ist wie bisher nur Auskunft, keine Pflicht. Hüften, Knie und Füße werden nicht verlangt. **Frontal ist nicht zu unterscheiden, ob jemand auf den Füßen oder auf den Knien stützt.** Das ist bewusst hingenommen.
- **Liegestütz** braucht kein neues Signal: `oberkoerper` + `ellbogen`.

**Profil `frontal_boden`** (Vorschlag): Pflichtgelenke Schultern + Nase, keine Hüfte. Für Boden- und Liegeübungen von vorn, bei denen die Arme nicht immer sicher sind (Klappmesser: Hände ~37 %). Bei Plank und Liegestütz kann `oberkoerper` (Schulter, Ellbogen, Hand) reichen. Welches Profil welche Übung bekommt, entscheidet der Test. Ein eigenes Profil ist nur nötig, wenn `oberkoerper` oder `liegend` (ohne Pflichtgelenke außer denen des Signals) nicht passen. Der Builder darf ganz ohne neues Profil auskommen.

### 5.2 Flow-Zuordnung frontal

- `data/koerperbild/flow-zuordnung.json` beschreibt nur noch die Frontal-Einrichtung.
- **Regel (ersetzt die bisherige):** Ein Schritt steht genau dann drin, wenn er an Tims Frontal-Aufnahme besteht (5.4).
- Nach dieser Runde stehen dort höchstens die 5 aufgenommenen Übungen. **Die übrigen 12 Einträge (heute an Seitenansicht-Videos bestanden) fliegen heraus und laufen im Flow mit der Uhr, bis ihre Frontal-Aufnahme besteht** (Anti-Ziel: seitliche Einstellung bei frontaler Ansage). Ihre Seiten-Einstellungen bleiben dokumentiert (Bericht, git), damit man sie für Weg 2/3 wiederfindet.
- Eine Übung, die frontal nicht besteht (etwa die High Kicks, wenn die Hypothese nicht trägt), läuft ehrlich mit der Uhr.
- `KameraTestprofile.json` wird wie bisher mit `testprofile.py` neu erzeugt.
- **Flow-Einträge wirken nur im Flow** (Entscheidung Claude nach Builder-Check): Heute ersetzt `testprofile.py` Trainingseinträge mit gleichem Schlüssel durch Flow-Einträge, und das Debug-Training liest sie über den Namen mit. Frontal würde das das Training verändern (z. B. Liegestütz `oberkoerper`, Russian Twist und Klappmesser bekämen eine Kamera), das widerspricht dem Nicht-Ziel. Generator und Nachschlagen werden getrennt: Das Training nimmt keine Einträge mit `"flow": true`, der Flow nur solche.

### 5.3 Ansage im Flow

- In Flow-Schritten mit Kamera steht einheitlich (Vorschlag): **„Handy vor die Matte – schau zur Kamera“**, unabhängig vom Profil.
- **Lage auf der Matte (Tim, 29.11.2026):** so, dass man die Kamera sieht. Bauch und Stütz (Liegestütz, Plank, Mountain Climber): **Kopf zur Kamera**. Rücken (Sit-ups, Klappmesser, Beinheben, Crunch-Halten): **Füße zur Kamera**. Sitzend (Russian Twist): Gesicht zur Kamera. Weil das die natürliche Lage ist, wenn man zur Kamera schaut, reicht die eine Ansage; einen eigenen Hinweis je Schritt gibt es nicht. Signale für die übrigen Bodenübungen werden für diese Lage gewählt, und die Aufnahmeanleitung (5.6) nennt sie.
- Außerhalb des Flows bleibt `Kameraprofil.blickzeile` wie heute.
- Die Aufstellhilfe (`Aufstellanweisung`: Schritt zurück, mehr Licht, nach links/rechts) bleibt. Sie richtet sich nach den neuen Pflichtgelenken.

### 5.4 Prüfung an echten Frontal-Aufnahmen

- **Daten im Repo:** nur Skelettdateien, z. B. `data/koerperbild/frontal/<key>.skelett.json` (Gelenkpunkte, keine Bilder), dazu eine Wahrheitsdatei je Aufnahme (z. B. `data/koerperbild/frontal/wahrheit.json`) mit:
  - Schlüssel und Quelle (Dateiname auf Tims Mac, Aufnahmedatum)
  - **Prüfabschnitt** (von–bis in s): nur der Teil, der der Aufstellregel entspricht. Beim Liegestütz z. B. nur der ferne frontale Teil, nicht der schräge und der nahe.
  - Wiederholungen bzw. gehaltene Sekunden, bei Zählübungen auch die Zeitpunkte der Hochpunkte. So bleibt die Wahrheit unabhängig vom Zähler nachprüfbar.
  - wie gezählt wurde (Kontaktbogen, Bilder/s)
- **Videos bleiben auf Tims Mac.** Die Skelette rechnet `skelette-rechnen` lokal. Weder Videos noch Einzelbilder kommen ins Repo, und es geht nichts an Dritte.
- **Test** (neu, z. B. `FlowFrontalAbspielTests` im Package Koerperbild): Jede Aufnahme läuft **einmal** (kein Loop, echte Aufnahmen sind lang genug) über ihren Prüfabschnitt durch `FlowZaehler`, mit Start zu Beginn des Abschnitts.
  - Zählübungen: bestanden bei Abweichung höchstens max(1, Wahrheit/10), wie bisher.
  - Halten: gehalten 0,9–1,1 × Wahrheit, wie bisher.
  - Gleiche Kopplung wie heute: Ein Schlüssel steht genau dann in `flow-zuordnung.json`, wenn er besteht.
  - **Start des Prüfabschnitts = Tim ist in der Startlage** (Entscheidung Claude nach Builder-Check). Im Flow nimmt man die Startlage in der Pause davor ein, die Arbeitsphase beginnt dann schon in Position. Zusätzlich läuft jede Aufnahme einmal **ab t = 0** (mit Hinlegen bzw. Aufstellen) als Auskunft. Die Fehlzählungen dort (z. B. Liegestütz bei 2,3 s) stehen im Bericht, entscheiden aber nicht über Bestehen. Eine Sperre fürs Einnehmen der Position im `FlowZaehler` ist nicht Teil dieser Runde.
- **Gegenproben** (müssen 0 ergeben), aus denselben Aufnahmen:
  - `haltung_plank_frontal`: Russian Twist (Sitzen), High Kicks (Stehen), Klappmesser (Liegen/Sitzen).
  - `fuss_luecke`: das Stillstehen am Anfang und Ende der High-Kick-Aufnahme, dazu ein Abschnitt mit Gehen/Umstellen, falls vorhanden. Zählt Gehen mit, gilt die Hypothese als nicht bestanden.
  - `kopf_seitlich`: die Ruhephasen der Twist-Aufnahme.
  - Weitere Gegenproben wählt der Builder nach Bedarf.
- **Bestehende Tests:** `FlowZaehlerAbspielTests` prüft heute die Kopplung an die KI-Seitenvideos. Er darf `flow-zuordnung.json` nicht mehr verlangen. Die Seitenprüfung bleibt als Auskunft für `zuordnung.json` bzw. als Beleg der Seitenwerte erhalten, wie genau entscheidet der Builder. Die Ergebnisse der bisher bestandenen Seitenfälle dürfen sich durch neue Signale nicht ändern.
- `skelette-rechnen` nimmt zusätzlich `.mov`/`.MOV` an.

### 5.5 Bericht

- Neuer Bericht `docs/flows/hiit-20-min-frontal-bericht.md`, im Stil des bestehenden Kamera-Berichts: Tabelle je Übung (Wahrheit, gezählt, erkannt, Profil/Signal, Ergebnis), Gründe fürs Durchfallen, Vorbehalte.
- Im alten Bericht ein Hinweis, dass der Flow seit diesem Stand frontal geprüft wird.
- `docs/flows/flow-aus-video.md` (Regel in Schritt 5/6) entsprechend anpassen.

### 5.6 Aufnahmeanleitung für die übrigen Übungen

Kurzes Dokument (z. B. `docs/flows/frontal-aufnahme.md`), damit Tim die restlichen Übungen gleich aufnehmen kann:
- Handy hochkant, auf dem Boden oder knapp darüber, vor der Matte, Abstand so, dass der ganze Körper im Bild ist (≈ 2 m)
- kein Fenster im Rücken
- Lage wie in 5.3: Bauch/Stütz Kopf zur Kamera, Rücken Füße zur Kamera
- je Übung 30–40 s in normalem Tempo, mit ein paar Sekunden Stillstand vorher und nachher
- Dateiname = Katalogschlüssel
- Liste der fehlenden Schlüssel aus dem Flow

Für jede neue Aufnahme gilt derselbe Ablauf: Skelett rechnen, Wahrheit von Hand zählen, Signal wählen (bestehende oder die neuen frontalen), Test, Eintrag.

## 6. Folgen und Vorbehalte

- **Der Flow verliert vorübergehend Kamera-Schritte:** von heute 18 auf höchstens 5, bis die übrigen Aufnahmen da sind. Das ist die ehrliche Folge von Anti-Ziel 2.
- **Simulator:** Die Debug-Abspielquelle zeigt im Simulator das KI-Katalogvideo von der Seite. Mit frontalen Profilen zählt der Simulator dort nicht mehr sinnvoll. Die Prüfung läuft am Mac per Test und am Gerät.
- **Eine Person, ein Raum, eine Kleidung.** Die Schwellen sind an Tim gemessen. Vor einer Freigabe braucht es weitere Personen.
- **Plank frontal** unterscheidet nicht zwischen Füßen und Knien.
- **High Kicks** beruhen auf einer Erkennungslücke, nicht auf einer Messung. Das kann mit anderer Kleidung oder anderem Licht kippen.
- **Liegestütz:** nur aus ~2 m frontal belegt. Ganz nah zählt nichts. Die Ansage sollte den Abstand nennen, falls die Aufstellhilfe das nicht abfängt.

## 7. Dem Builder überlassen

- endgültige Namen der Signale, des Profils und der Dateien
- Maße und Grenzen in `haltung_plank_frontal` und `kopf_hoehe`, gemessen an Tims Aufnahmen und den Gegenproben, je mit Begründung im Code wie bisher
- ob ein eigenes Profil `frontal_boden` nötig ist
- wie `FlowZaehlerAbspielTests` künftig die Seitenwerte als Auskunft weiterführt
- der genaue Wortlaut der Ansage, solange sie „vor der Matte“ und „zur Kamera“ sagt
