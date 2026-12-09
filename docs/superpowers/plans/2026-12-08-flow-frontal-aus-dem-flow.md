# Flow frontal aus dem Flow gelernt – Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Acht weitere Flow-Übungen zählen frontal mit der Kamera, sofern sie an zwei echten Trainings bestehen; dafür schreibt der Debug-Mitschnitt auch bei Uhr-Schritten die Gelenkpunkte mit.

**Architecture:** Teil A (PR A, sofort): `Skelettmitschnitt` kennt Schritte ohne Zählung, `FlowKameraModell` schreibt für Bild-Schritte (`FlowKameraArt.bild`) einen Mitschnitt, App aufs iPhone. Dann trainiert Tim zweimal (Wartepunkt). Teil B (PR B): Mitschnitte und von Hand gezählte Wahrheit ins Repo, neuer Abspieltest `FlowMitschnittAbspielTests`, nötige Signale, Einstellung an Lauf 1, Prüfung an Lauf 2, Zuordnung und Bericht.

**Tech Stack:** Swift 6, Paket `apps/ios-member/Packages/Koerperbild` (XCTest, `swift test`), App `apps/ios-member/FitnessMember` (Swift Testing, `xcodebuild test`), Python `tools/kamera-zuordnung/testprofile.py`, `tools/flow-import`.

**Spec:** `docs/superpowers/specs/2026-12-08-flow-frontal-aus-dem-flow-design.md`

## Global Constraints

- Nur Gelenkpunkte und von Hand gezählte Wahrheiten ins Repo; Videos, Bildschirmaufnahmen und Einzelbilder nie.
- Mitschnitte schreibt nur der Debug-Build (`#if DEBUG`); Schreibfehler stören den Flow nie (nur Log).
- `FlowFrontalAbspielTests` bleibt für die fünf bestehenden Schlüssel unverändert bestanden.
- Bestehen heißt: Abweichung höchstens `max(1, Wahrheit / 10)` in **jedem** vorhandenen Lauf, und es müssen **mindestens zwei Läufe** vorhanden sein.
- Kandidaten: `bw_burpee_slow` (Schritte 2, 6), `bw_burpee_jump` (20), `bw_reverse_lunge` (11), `bw_back_extension_floor` (9), `bw_jumping_jack` (3), `bw_squat_jump` (14), `bw_squat_floor_touch` (15), `bw_skater_jump` (18).
- Das Format von `data/koerperbild/flow-zuordnung.json` bleibt; Tempo dort 1/0/1. Eigene Schwellen nur über neue Signal-Fälle in `Signal.swift`.
- Die fünf bestehenden Kamera-Übungen werden auf den neuen Läufen mitgeprüft und berichtet, aber nie automatisch entfernt.
- Nichts auf Prod ohne Tims ausdrückliche Freigabe im Chat.
- Code und Kommentare Deutsch, Umlaute im Code als ae/oe/ue; Commits enden mit der Co-Authored-By-Zeile.
- iOS-Tests lokal: `cd apps/ios-member && xcodebuild test -project FitnessMember.xcodeproj -scheme FitnessMember -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`. Mac hat wenig Platz: `-derivedDataPath ~/Library/Developer/Xcode/DerivedData/gymtavo-sim` wiederverwenden.

## Review Focus

1. Flow mit „Kurzer Flow“ an: Bild-Schritte schreiben trotzdem je einen Mitschnitt (Task 2, `bildSchrittSchreibtMitschnittOhneZaehlung`).
2. Flow ohne Kamera gestartet („Ohne Kamera starten“): kein Mitschnitt, kein Absturz (Task 2, `ohneKameraSchreibtNichts`).
3. Pause mitten in einem Bild-Schritt: Anhalten/Fortsetzen stehen als Marken im Mitschnitt (Task 2, `bildSchrittHaeltPausenFest`).
4. Alte Mitschnitt-Dateien ohne Feld `zaehlt` lesen sich weiter und zählen wie bisher (Task 1, `alteDateiOhneZaehltGiltAlsZaehlend`).
5. Nur ein Lauf vorhanden: kein neuer Schlüssel wird freigegeben (Task 5, `testEinLaufGibtNichtsFrei`).

---

## Teil A – Mitschnitt für Uhr-Schritte (PR A)

### Task 1: `Skelettmitschnitt` ohne Zählung und mit freier Vorgabe nachzählen

**Files:**
- Modify: `apps/ios-member/Packages/Koerperbild/Sources/Koerperbild/Skelettmitschnitt.swift`
- Test: `apps/ios-member/Packages/Koerperbild/Tests/KoerperbildTests/SkelettmitschnittTests.swift`

**Interfaces:**
- Produces:
  - `public let zaehlt: Bool` (false = Schritt lief mit der Uhr, `vorgabe` ist nur die Aufstell-Vorgabe der Kamera); neuer Init-Parameter `zaehlt: Bool = true` am Ende der Liste.
  - JSON-Feld `"zaehlt"`: wird nur geschrieben, wenn false; fehlt es, gilt true.
  - `public func nachzaehlen(vorgabe: Kameravorgabe, tempo: Uebungstempo) -> FlowMesswert` – wie `nachzaehlen()`, aber mit dem übergebenen Zähler. `nachzaehlen()` ruft es mit den eigenen Werten.

- [ ] **Step 1: Failing Tests**
  - `testOhneZaehlungHinUndZurueckGleich`: Mitschnitt mit `zaehlt: false`, zwei Bildern, Start → `daten()` → `init(daten:)` ergibt Gleichheit; JSON enthält `"zaehlt":false`.
  - `alteDateiOhneZaehltGiltAlsZaehlend`: JSON ohne Feld `zaehlt` lesen → `zaehlt == true`; Datei mit `zaehlt: true` enthält das Feld nicht.
  - `testNachzaehlenMitFremderVorgabe`: Kniebeugen-Bilder aus `FlowZaehlerTests.testZehnSauberKniebeugenAbStartOhneRuheDavor`, gespeichert mit `zaehlt: false` und der Aufstell-Vorgabe `ganzkoerper_stehend/knie/beide`, Tempo `.standard(beginntMit: .senken)`; `nachzaehlen(vorgabe: <Knie-Vorgabe der Kniebeugen>, tempo: Uebungstempo(senken: 1, halten: 0, heben: 1, beginntMit: .senken)) == .wiederholungen(10)`.
- [ ] **Step 2:** `cd apps/ios-member/Packages/Koerperbild && swift test --filter SkelettmitschnittTests` – erwartet: Kompilierfehler/FAIL.
- [ ] **Step 3:** Umsetzen wie in Interfaces.
- [ ] **Step 4:** `swift test` im Paket – alles grün.
- [ ] **Step 5:** Commit `feat(koerperbild): Mitschnitt kennt Schritte ohne Zaehlung`.

### Task 2: Bild-Schritte im Flow mitschreiben

**Files:**
- Modify: `apps/ios-member/FitnessMember/Flows/FlowMitschnitt.swift` (Protokoll und `FlowMitschnittDateien`)
- Modify: `apps/ios-member/FitnessMember/Flows/FlowKameraModell.swift` (`folge` Fall `.bild`, `.vorlauf`, `bildEmpfangen`, `anhaltenAnwenden`, `mitschnittSichern`)
- Test: `apps/ios-member/FitnessMemberTests/FlowMitschnittTests.swift`

**Interfaces:**
- Consumes: Task 1 (`zaehlt`).
- Produces: Protokoll `FlowMitschnitt` bekommt an `vorlaufBild(schritt:start:t:skelett:)` und `schrittBegonnen(schritt:start:t:)` einen letzten Parameter `zaehlt: Bool`; `FlowMitschnittDateien` legt den Mitschnitt mit diesem Wert an. Dateiname unverändert `<NN>-<key>.mitschnitt.json`.

- [ ] **Step 1: Failing Tests** (in `FlowMitschnittTests`, mit vorhandenen Hilfen für Modell, Testquelle und Uhr):
  - `bildSchrittSchreibtMitschnittOhneZaehlung`: Flow mit einem Bild-Schritt; Vorlauf-Bilder, Arbeitsphase mit 5 Bildern, dann Pause → genau eine Datei `01-<key>.mitschnitt.json`, `zaehlt == false`, Start-Marke nach den Vorlauf-Bildern, `ergebnis == nil`, alle Bilder enthalten.
  - `bildSchrittHaeltPausenFest`: Anhalten und Fortsetzen im Bild-Schritt → Marken `anhalten`, `fortsetzen` im Mitschnitt; Bilder während der Pause fehlen (wie bei Zählschritten).
  - `bildUndZaehlSchrittNacheinander`: Bild-Schritt 1, Zählschritt 2 → zwei Dateien, `zaehlt` false bzw. true, Bilder nicht vermischt.
  - `ohneKameraSchreibtNichts`: `ohneKameraStarten()`, Flow durchlaufen → kein Ordner unter der Wurzel.
- [ ] **Step 2:** Nur diese Tests laufen lassen (`-only-testing:FitnessMemberTests/FlowMitschnittTests`) – erwartet FAIL.
- [ ] **Step 3: Umsetzen.** In `FlowKameraModell` ein `private var bildSchritt: Int?`. Beim Eintritt in `.bild(k)` (noch nicht `bildSchritt == k`): `mitschnitt?.schrittBegonnen(schritt: k, start: kameraStarts[k]!, t: uhr(), zaehlt: false)`, `bildSchritt = k`. Verlässt der Zustand `.bild(k)`: `mitschnitt?.schrittBeendet(messwert: nil)`, `bildSchritt = nil`. In `bildEmpfangen` Fall `.schritt(i)`: ist `i == bildSchritt`, Bild an `mitschnitt?.bild`; im Vorlauf eines Bild-Schritts (`arten[i] == .bild`) an `vorlaufBild(…, zaehlt: false)`. Pausen-Marken für den Bild-Schritt dort, wo `anhaltenAnwenden` sie für Zählschritte setzt. Zählschritte übergeben `zaehlt: true`; ihr Verhalten bleibt sonst gleich.
- [ ] **Step 4:** Neue Tests, dann alle `FlowMitschnittTests`, `FlowKameraModellTests`, `FlowLaufTests` – grün. Paket `swift test` grün.
- [ ] **Step 5:** `data/koerperbild/LIESMICH.md`, Abschnitt Mitschnitte: Uhr-Schritte haben `zaehlt: false`; mit `nachzaehlen(vorgabe:tempo:)` probeweise zählen.
- [ ] **Step 6:** Commit `feat(flows): Mitschnitt auch fuer Uhr-Schritte`, Push, PR A gegen `master` (Spec und Plan mit im PR). Nicht mergen.

### Task 3: Auf das iPhone und Anleitung für Tim

- [ ] **Step 1:** Nach Tims Merge von PR A: Debug-Build von `origin/master` auf „Just4Us“ (Ziel-ID per `xcodebuild -showdestinations`, `-allowProvisioningUpdates`, Installation mit `xcrun devicectl device install app`).
- [ ] **Step 2:** Tim die Anleitung geben (Chat, keine Datei): „Kurzer Flow“ aus, Handy frontal wie gewohnt, Flow „HIIT 20 Minuten“ ganz durch, Bildschirmaufnahme dazu; danach Ordner `Flowaufnahmen/<Lauf>` per AirDrop und Pfad der Bildschirmaufnahme nennen. Zwei Trainings an verschiedenen Tagen.

**Wartepunkt:** Teil B beginnt mit Lauf 1; Task 7 Step 3 braucht Lauf 2.

## Teil B – Zählung einstellen und prüfen (PR B)

### Task 4: Lauf einspielen und Wahrheit zählen (je Lauf einmal)

**Files:**
- Create: `data/koerperbild/flow-mitschnitte/<yyyy-MM-dd-HHmmss>/*.mitschnitt.json` (Kopie aus Tims Ordner)
- Create: `data/koerperbild/flow-mitschnitte/<Lauf>/wahrheit.json`

**Interfaces:**
- Produces: `wahrheit.json` =
  ```json
  { "quelle": "<Name der Bildschirmaufnahme>", "aufgenommen": "YYYY-MM-DD",
    "schritte": { "02": { "key": "bw_burpee_slow", "wahrheit": 9, "zeitpunkte": [3.1, 7.4],
                          "gezaehlt_mit": "Kontaktbogen 4 Bilder/s, Uhr 0:40-0:00" } } }
  ```
  Schlüssel ist die zweistellige Schrittnummer wie im Dateinamen; `zeitpunkte` in Sekunden ab Beginn der Arbeitsphase. Einträge für alle acht Kandidaten-Schritte und die fünf bestehenden Kamera-Schritte.

- [ ] **Step 1:** Prüfen, dass der Ordner 20 Dateien hat (bzw. so viele, wie Schritte mit Kamera liefen) und jede Kandidaten-Datei `zaehlt == false` und eine Start-Marke hat; fehlt etwas, Tim melden und anhalten.
- [ ] **Step 2:** Je Schritt die Arbeitsphase in der Bildschirmaufnahme finden (Uhr 0:40), Kontaktbogen mit 4 Bildern/s ins Scratchpad, Wiederholungen von Hand zählen, Zeitpunkte notieren. Burpee: Wiederholung = vom Stehen zum Boden und zurück; Skater: jeder Sprung zählt einzeln.
- [ ] **Step 3:** Kontaktbögen löschen. Commit `chore(koerperbild): Flow-Mitschnitt <Lauf> mit Wahrheit`.

### Task 5: Abspieltest für Flow-Mitschnitte und gemeinsame Zuordnungsprüfung

**Files:**
- Create: `apps/ios-member/Packages/Koerperbild/Tests/KoerperbildTests/FlowMitschnittAbspielTests.swift`
- Modify: `apps/ios-member/Packages/Koerperbild/Tests/KoerperbildTests/FlowFrontalAbspielTests.swift` (`testFlowZuordnungEnthaeltGenauDieFrontalBestandenen`)

**Interfaces:**
- Consumes: Task 1 `nachzaehlen(vorgabe:tempo:)`, Task 4 Ordner und `wahrheit.json`.
- Produces:
  - `FlowMitschnittAbspielTests.faelle: [FlowFrontalAbspielTests.Fall]` (gleiche Struktur; anfangs leer, Task 7 füllt sie).
  - `static func laeufe() throws -> [String]` (Ordnernamen unter `data/koerperbild/flow-mitschnitte`, sortiert).
  - `static func ergebnis(_ fall: Fall, lauf: String) throws -> [(schritt: String, gezaehlt: Int, wahrheit: Int, bestanden: Bool)]` – je Schritt dieses Schlüssels im Lauf; nachgezählt mit `nachzaehlen(vorgabe:tempo:)`, Tempo 1/0/1.
  - `static func bestandene() throws -> Set<String>`: Schlüssel aus `faelle`, die in **jedem** Lauf in **jedem** ihrer Schritte bestehen, und nur, wenn `laeufe().count >= 2`.

- [ ] **Step 1: Failing Tests**
  - `testEinLaufGibtNichtsFrei`: `bestandene(laeufe: ["<nur einer>"])` (interne Variante mit Laufliste) ist leer, auch wenn der Fall dort besteht.
  - `testBerichtDerBestehendenKameraUebungen`: spielt die fünf Fälle aus `FlowFrontalAbspielTests.faelle` auf allen Läufen und gibt je Schritt `print("FlowMitschnittAbspiel <lauf> <schritt> <key> gezaehlt X wahrheit Y bestanden|durchgefallen")` aus; keine Assertion auf Bestehen (nur, dass die Wahrheit vorhanden ist).
  - Gemeinsame Prüfung: `testFlowZuordnungEnthaeltGenauDieFrontalBestandenen` umbenennen in `testFlowZuordnungEnthaeltGenauDieBestandenen` und vergleichen mit Frontal-Bestandenen ∪ `FlowMitschnittAbspielTests.bestandene()`.
- [ ] **Step 2:** `swift test --filter FlowMitschnittAbspielTests` – FAIL (fehlt).
- [ ] **Step 3:** Umsetzen.
- [ ] **Step 4:** `swift test` im Paket grün (mit leeren `faelle` ändert sich die Zuordnung nicht).
- [ ] **Step 5:** Commit `test(koerperbild): Flow-Mitschnitte gegen Wahrheit abspielen`.

### Task 6: Neue Signale (nur die, die Task 7 braucht)

**Files:**
- Modify: `apps/ios-member/Packages/Koerperbild/Sources/Koerperbild/Signal.swift`
- Test: `apps/ios-member/Packages/Koerperbild/Tests/KoerperbildTests/SignalTests.swift`

**Interfaces:**
- Produces (je nach Bedarf aus Task 7, keine Vorrats-Signale):
  - `Signal.fussAbstand = "fuss_abstand"`: `|fussL.x − fussR.x| × seitenverhaeltnis / hueftbreite × 100`; nicht geteilt; Pflichtgelenke `[.fussL, .fussR, .hueftL, .hueftR]`; nil bei unsicherem Punkt oder Hüftbreite unter `mindestBezug`. Für Jumping Jacks.
  - `Signal.hueftX = "hueft_x"`: `hueftmitte.x × kopfHoeheMassstab` (500); nicht geteilt; Pflichtgelenke `[.hueftL, .hueftR]`. Für Skater (eine Wiederholung = Sprung nach links und zurück; die Wahrheit in Task 4 zählt Sprünge, der Fall rechnet daher `gezaehlt × 2` gegen die Wahrheit – im Test als Faktor am Fall vermerken).
  - Weitere Signal-Fälle mit eigenen Schwellen nur nach dem Muster in Global Constraints, jeweils mit Kommentar: Messung, Datum, Lauf.
- [ ] **Step 1:** Je neuem Signal Tests für Wert, nil-Fälle und Pflichtgelenke in `SignalTests`.
- [ ] **Step 2:** FAIL prüfen, umsetzen, `swift test` grün, Commit `feat(koerperbild): Signal <name> fuer <Uebung>`.

### Task 7: Einstellen an Lauf 1, prüfen an Lauf 2, freigeben

**Files:**
- Modify: `FlowMitschnittAbspielTests.faelle`, `data/koerperbild/flow-zuordnung.json`, `apps/ios-member/FitnessMember/Resources/KameraTestprofile.json` (erzeugt), `docs/flows/hiit-20-min-frontal-bericht.md`

- [ ] **Step 1: Einstellen (nur Lauf 1).** Je Kandidat Profil, Signal, Seite und Beginn wählen, beginnend mit den Vorschlägen aus der Spec (Burpee: `kopf_hoehe` oder `hand_hoehe`; Ausfallschritt: `hueft_hoehe` oder `knie`; Rückenstrecken: `frontal_kopf/kopf_hoehe`; Jumping Jacks: `fuss_abstand`; Strecksprung: `hueft_hoehe`; Squat zum Boden: `hand_hoehe` oder `hueft_hoehe`; Skater: `hueft_x`). Ein Kandidat kommt in `faelle`, wenn er Lauf 1 besteht. Gegenproben: jedes neue Signal auf zwei fremden Schritten desselben Laufs (z. B. `fuss_abstand` auf Burpee und Ausfallschritt) – darf dort höchstens 1 zählen; sonst Kandidat verwerfen.
- [ ] **Step 2: Wartepunkt Lauf 2.** Lauf 2 nach Task 4 einspielen. **An `faelle` nichts ändern**, bevor Lauf 2 gelaufen ist.
- [ ] **Step 3: Prüfen.** `swift test --filter FlowMitschnittAbspielTests`. Bestandene Schlüssel kommen in `flow-zuordnung.json` (Profil, Signal, Seite, Beginn, Tempo 1/0/1, Grund „Flow HIIT 20 Minuten, frontal, aus dem Flow: Lauf 1 x von y, Lauf 2 x von y“). Durchgefallene bleiben bei der Uhr; nachstellen nur mit drittem Lauf (Spec 6) – dann Tim fragen.
- [ ] **Step 4:** Aus der Repo-Wurzel `python3 tools/kamera-zuordnung/testprofile.py`; `swift test` im Paket und die App-Tests `FlowUebungenTests`, `FlowKameraModellTests` grün.
- [ ] **Step 5: Bericht.** In `docs/flows/hiit-20-min-frontal-bericht.md` Abschnitt „Aus dem Flow gelernt“: je Kandidat Signal, Wahrheit und Zählung je Lauf, Ergebnis; Tabelle der fünf bestehenden Übungen auf den neuen Läufen; Uhr-Liste nachführen. Fällt eine bestehende Übung in beiden Läufen durch: im Bericht markieren und Tim im PR-Text darauf hinweisen.
- [ ] **Step 6:** Commit, Push, PR B gegen `master`. Im PR-Text: welche Übungen neu zählen und dass Prod (Flow-Import) erst nach Tims Freigabe folgt. Nicht mergen.
