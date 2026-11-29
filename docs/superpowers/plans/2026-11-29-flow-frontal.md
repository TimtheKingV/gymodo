# Flow frontal – Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Die Kamera-Schritte des Flows „HIIT 20 Minuten“ zählen mit dem Handy vor der Matte (frontal). In dieser Runde sind es die 5 Übungen, die Tim aufgenommen hat; alle anderen Schritte laufen mit der Uhr, bis ihre Frontal-Aufnahme besteht.

**Architecture:** Neue frontale Signale (`kopf_seitlich`, `kopf_hoehe`, `fuss_luecke`) liefern Werte im bestehenden ×100-Schema, so dass `Koerperlage` sie ohne neuen Zählcode zählt. Die Haltung `haltung_plank_frontal` nutzt nur den Oberkörper. Ein neues Profil `frontal_kopf` verlangt nur Nase und Schultern. Ein neuer Test spielt Tims echte Aufnahmen (nur Skelettdateien im Repo) gegen von Hand gezählte Wahrheit ab und koppelt `flow-zuordnung.json` daran. Die App trennt Flow- und Trainingsprofile und sagt im Flow einheitlich „Handy vor die Matte – schau zur Kamera“.

**Tech Stack:** Swift 6 / SwiftPM (`apps/ios-member/Packages/Koerperbild`), SwiftUI-App `apps/ios-member/FitnessMember`, Python `tools/kamera-zuordnung/testprofile.py`.

**Spec:** `docs/superpowers/specs/2026-11-29-flow-frontal-design.md`

## Global Constraints

- Arbeit im Worktree `.claude/worktrees/flow-fernsicht`, Zweig `claude/flow-frontal` (von `origin/master`). Nichts pushen ohne Tims Wort.
- **Tims Videos kommen nie ins Repo**, weder als Video noch als Einzelbild, und gehen an keinen Dritten. Im Repo landen nur Skelettdateien (`*.skelett.json`) und die Wahrheitsdatei. Quelle: `~/Downloads/Übbungsvideos/` auf Tims Mac.
- Die bestehenden Seitenansicht-Ergebnisse in `FlowZaehlerAbspielTests` (Zählungen und Haltezeiten aus `docs/flows/hiit-20-min-kamera-bericht.md`, Tabelle „Ergebnis“) ändern sich nicht. Neue Signale greifen in keinen bestehenden Fall ein.
- Toleranz Zählen: `abs(gezaehlt - wahrheit) <= max(1, wahrheit / 10)`. Halten: `0,9 × wahrheit <= gehalten <= 1,1 × wahrheit`.
- Ein Schlüssel steht genau dann in `data/koerperbild/flow-zuordnung.json`, wenn er in `FlowFrontalAbspielTests` besteht. Seitenansicht-Einträge fliegen alle heraus.
- Zählung nur im Debug-Build (`KameraTestprofile`); das normale Training (Einträge ohne `"flow": true`) bleibt wie es ist.
- Ansage im Flow: exakt `Handy vor die Matte – schau zur Kamera` (Gedankenstrich U+2013).
- Mac hat wenig Platz (≈ 3 GB frei): vor Builds `df -h`; Simulator nach jedem Lauf `xcrun simctl shutdown all`; App-Builds mit `-derivedDataPath` auf den vorhandenen DerivedData-Ordner. iOS-App-Tests laufen nicht in der CI, vor dem PR lokal fahren.
- Package-Tests: `cd apps/ios-member/Packages/Koerperbild && swift test --filter <Klasse>`. App-Tests: `cd apps/ios-member && xcodebuild -scheme FitnessMember -destination "platform=iOS Simulator,name=iPhone 17 Pro" -derivedDataPath <vorhandener DerivedData-Ordner> test -only-testing:FitnessMemberTests/<Suite> 2>&1 | tail -30`.
- Jede Schwelle bekommt im Code einen Kommentar mit den gemessenen Werten aus Tims Aufnahmen und den Gegenproben, wie die bestehenden Konstanten in `Haltezaehler.swift`.

## Wahrheit aus Tims Aufnahmen (von Hand gezählt am 29.11.2026, Kontaktbögen 2–4 Bilder/s)

Zeiten in Sekunden ab Videobeginn, so wie `skelette-rechnen` sie ausgibt. „Abschnitt“ beginnt, sobald Tim in der Startlage ist.

| Schlüssel | Datei | Abschnitt | Wahrheit | Zeitpunkte |
|---|---|---|---|---|
| `bw_pushup` | `Liegestütze.MOV` | 2,6–14,8 | 5 | Tiefpunkte 6,2 / 7,8 / 9,4 / 11,1 / 12,9 |
| `bw_plank` | `Plank.MOV` | 1,5–14,7 | 9,5 s | im Unterarmstütz 1,5–11,0; ab 11,5 flach auf dem Bauch (muss abgelegt zählen) |
| `bw_russian_twist` | `Russian-twist.MOV` | 2,3–13,0 | 8 (4 je Seite) | Spitzen 3,0 / 4,1 / 5,6 / 6,7 / 8,0 / 9,2 / 10,6 / 12,0 |
| `bw_high_kicks` | `high-kicks.MOV` | 1,5–15,0 | 10 (5 je Bein) | 2,9 / 4,1 / 5,4 / 6,6 / 7,9 / 9,1 / 10,3 / 11,6 / 12,9 / 14,1 |
| `bw_v_up` | `kalppmesser.MOV` | 2,3–17,6 | 6 | Hochpunkte 4,0 / 6,7 / 9,2 / 12,0 / 14,1 / 16,6 |

Gegenproben (müssen 0 ergeben):
- `haltung_plank_frontal`: `bw_russian_twist` 2,3–13,0 (Sitzen), `bw_high_kicks` 1,5–15,0 (Stehen), `bw_v_up` 2,3–17,6 (Rücken/Sitzen).
- `fuss_luecke`: `bw_high_kicks` 0,3–1,5 (Gehen zur Startposition) und 14,8–15,8 (Stehen).
- `kopf_seitlich`: `bw_v_up` 2,3–17,6 (kein Drehen); zusätzlich `bw_pushup` 2,6–14,8.

Was am 29.11. mit unverändertem Code schon gemessen wurde (Startwert, kein Muss): `bw_pushup` mit `oberkoerper/ellbogen/beide/senken` zählt ab t = 0 die Zeitpunkte 2,3 (Fehlzählung beim Hinlegen) und 7,0 / 8,5 / 10,2 / 11,9 / 13,8.

## Review Focus

1. **Person verschwindet bei `kopf_hoehe` in der Liegephase** (Füße verdecken den Körper, 1–1,5 s ohne Skelett): Die Zählung darf danach nicht neu bei der Hochlage ansetzen und eine Wiederholung verschlucken oder doppelt zählen. → Task 4, Abspielfall `bw_v_up` muss 6 ± 1 ergeben; zusätzlich `testKopfHoeheUeberstehtLueckeInDerLiegephase` (Kunstbewegung mit 1,2 s `nil` am Tiefpunkt).
2. **Beide Füße kurz unsicher (Gegenlicht, Bildrand)**: `fuss_luecke` darf nicht für beide Seiten zugleich ausschlagen. → Task 5, `testFussLueckeNilWennBeideFuesseFehlen`.
3. **Plank: flach auf dem Bauch nach dem Stütz** (Tims Aufnahme ab 11,5 s): Die Zeit muss stehen bleiben. → Task 6, Abspielfall `bw_plank` (Wahrheit 9,5 s schließt das ein) und `testPlankFrontalFlachLiegendIstAbgelegt`.
4. **Kopf nickt beim Plank oder Twist** (Nase verrutscht, Schultern ruhig): Beim Twist kein Halbausschlag als Drehung. → Task 3, Gegenprobe `bw_pushup` mit `kopf_seitlich` = 0.
5. **Training im Debug-Build bekommt Flow-Profile** (gleicher Name, z. B. „Liegestütze“): Das normale Training muss weiter den Trainingseintrag bzw. keinen Eintrag bekommen. → Task 8, `trainingNimmtKeineFlowEintraege`.

---

### Task 1: Skelette und Wahrheit von Tims Aufnahmen

**Files:**
- Modify: `apps/ios-member/Packages/Koerperbild/Sources/skelette-rechnen/main.swift` (Dateifilter)
- Create: `data/koerperbild/frontal/<key>.skelett.json` (5 Dateien), `data/koerperbild/frontal/wahrheit.json`

**Interfaces:**
- Produces: `wahrheit.json` = Objekt je Schlüssel:
  `{"quelle": String, "aufgenommen": "2026-11-29", "abschnitt": [von, bis], "art": "zaehlen"|"halten", "wahrheit": Number, "zeitpunkte": [Number], "gezaehlt_mit": String, "gegenproben": [{"signal": String, "abschnitt": [von, bis], "grund": String}]}`. `gegenproben` liegen beim Schlüssel, dessen Aufnahme sie nutzen.

- [ ] **Step 1:** In `main.swift` den Filter auf `["mp4", "mov"].contains($0.pathExtension.lowercased())` ändern, Kopfkommentar anpassen.
- [ ] **Step 2:** In einem Ordner im Scratchpad Symlinks `<key>.mov` → Tims Dateien anlegen (Zuordnung siehe Tabelle oben), dann `swift run -c release skelette-rechnen <ordner> ../../../../data/koerperbild/frontal` aus dem Package-Ordner. Erwartet je Datei eine Zeile `<key> <Bilder> <Anteil>`: `bw_high_kicks 555 85.9`, `bw_plank 433 83.8`, `bw_pushup 1088 65.9`, `bw_russian_twist 463 93.1`, `bw_v_up 729 65.3`.
- [ ] **Step 3:** `wahrheit.json` mit den Werten aus den beiden Tabellen oben schreiben.
- [ ] **Step 4:** `git status` zeigt nur `.json`-Dateien unter `data/koerperbild/frontal/` und `main.swift`, keine Videos. Commit `chore(koerperbild): Frontal-Aufnahmen von Tim als Skelette mit Wahrheit`.

### Task 2: Abspieltest für Frontal-Aufnahmen und Profil `frontal_kopf`

**Files:**
- Modify: `apps/ios-member/Packages/Koerperbild/Sources/Koerperbild/Kameravorgabe.swift`
- Create: `apps/ios-member/Packages/Koerperbild/Tests/KoerperbildTests/FlowFrontalAbspielTests.swift`
- Test: `KameravorgabeTests.swift`

**Interfaces:**
- Consumes: `wahrheit.json`, Skelette aus Task 1.
- Produces:
  - `Kameraprofil.frontalKopf = "frontal_kopf"`, Pflichtgelenke `[.nase, schulter der Seite]` plus Signalgelenke.
  - `FlowFrontalAbspielTests.Fall(key: String, profil: Kameraprofil, signal: Signal, seite: Seitenwahl, beginntMit: Tempophase)` und `static let faelle: [Fall]`. Spätere Tasks hängen dort ihre Fälle an.
  - Helfer `spiele(_ fall: Fall, abschnitt: ClosedRange<Double>) -> (gezaehlt: Int, gehalten: TimeInterval, erkanntAnteil: Double)`: `start` beim ersten Bild im Abschnitt, Bilder bis zum Ende des Abschnitts, ein Durchlauf, Tempo 1/0/1.

- [ ] **Step 1: Failing tests**
  - `KameravorgabeTests.testFrontalKopfVerlangtNurNaseUndSchulter`: `Kameravorgabe(profil: .frontalKopf, signal: .ellbogen, seite: .beide)!.pflichtgelenke(.links) == [.nase, .schulterL, .ellbogenL, .handL]` (die drei Ellbogen-Winkelgelenke sind Schulter, Ellbogen, Hand).
  - `FlowFrontalAbspielTests.testFlowZuordnungEnthaeltGenauDieFrontalBestandenen`: für jeden Fall wird gespielt; es wird je Fall eine Zeile `FlowFrontalAbspiel <key> gezaehlt|gehalten … wahrheit … erkannt …` ausgegeben; Assertion: `Set(flowZuordnung.keys) == Set(bestandene keys)`. Erster Fall: `bw_pushup`, `.oberkoerper`, `.ellbogen`, `.beide`, `.senken`.
  - `testAuskunftAbNull`: gleiche Fälle ab t = 0 über die ganze Aufnahme, nur Ausgabe, keine Assertion.
  - `testGegenproben`: liest `gegenproben` aus `wahrheit.json`; für jeden Signalnamen, den es als `Signal` gibt, wird mit `.frontalKopf` gespielt (Seite `jede` für geteilte Signale, sonst `beide`); Assertion gezählt == 0 bzw. gehalten == 0. Unbekannte Signalnamen werden übersprungen, damit der Test vor Task 3–6 läuft.
- [ ] **Step 2:** `swift test --filter "KameravorgabeTests|FlowFrontalAbspielTests"` → FAIL (Profil fehlt; Zuordnung enthält noch 17 Seiteneinträge).
- [ ] **Step 3:** Profil ergänzen. `flow-zuordnung.json` noch **nicht** ändern. Stattdessen nimmt der Kopplungstest bis Task 7 nur die Fälle in `faelle` als Grundmenge: `Set(flowZuordnung.keys).intersection(faelle.map(\.key)) == bestandene`. Task 7 macht daraus Gleichheit.
- [ ] **Step 4:** Tests grün; `bw_pushup` gezählt 5 im Abschnitt 2,6–14,8. Wenn nicht: Ausgabe ansehen, nicht an Schwellen drehen, sondern in die Wahrheit schauen und Tim fragen.
- [ ] **Step 5:** `swift test` (ganzes Package) grün. Commit `test(koerperbild): Abspieltest fuer Frontal-Aufnahmen, Profil frontal_kopf`.

### Task 3: Signal `kopf_seitlich` (Russian Twist)

**Files:**
- Modify: `Sources/Koerperbild/Signal.swift`
- Test: `SignalTests.swift`, `FlowFrontalAbspielTests.swift`

**Interfaces:**
- Produces: `Signal.kopfSeitlich = "kopf_seitlich"`, `istGeteilt == true`, `gelenke(_:) == [.nase, .schulterL, .schulterR]`. Wert: `v = (nase.x − schultermitte.x) × seitenverhaeltnis / schulterbreite × 100`; links `max(0, −v)`, rechts `max(0, v)`; nil bei unsicherer Nase/Schulter oder Schulterbreite < `mindestBezug`.

- [ ] **Step 1: Failing tests**
  - `SignalTests.testKopfSeitlichTeiltNachSeite`: Skelett mit Schultern bei x 0,4/0,6, y 0,5, Nase x 0,6, Seitenverhältnis 1 → rechts 100, links 0. Nase bei 0,5 → beide 0.
  - `testKopfSeitlichNilOhneNase`.
  - Abspielfall `bw_russian_twist`, `.frontalKopf`, `.kopfSeitlich`, `.jede`, `.heben`; Gegenprobe aus `wahrheit.json` greift jetzt.
- [ ] **Step 2:** FAIL (Fall unbekannt).
- [ ] **Step 3:** Signal ergänzen, alle `switch`-Stellen nachziehen.
- [ ] **Step 4:** Abspielfall 8 ± 1, Gegenproben 0, `FlowZaehlerAbspielTests` unverändert. Commit `feat(koerperbild): Signal kopf_seitlich fuer Drehungen von vorn`.

### Task 4: Signal `kopf_hoehe` (Klappmesser)

**Files:** wie Task 3.

**Interfaces:**
- Produces: `Signal.kopfHoehe = "kopf_hoehe"`, nicht geteilt, `gelenke(_:) == [.nase, .schulterL, .schulterR]`. Wert: `−nase.y / schulterbreite × 100` (größer = Kopf höher). Beide Seiten liefern denselben Wert.

- [ ] **Step 1: Failing tests**
  - `SignalTests.testKopfHoeheSteigtWennKopfHoeher`: Nase y 0,4 ergibt einen größeren Wert als Nase y 0,6 bei gleicher Schulterbreite. Doppelte Schulterbreite halbiert den Betrag.
  - `testKopfHoeheUeberstehtLueckeInDerLiegephase` (FlowZaehler, Kunstbewegung aus `Kunstbewegung.swift`): 4 Wellen, am Tiefpunkt jeder Welle 1,2 s `nil` → 4 gezählt.
  - Abspielfall `bw_v_up`, `.frontalKopf`, `.kopfHoehe`, `.beide`, `.heben`.
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** Signal ergänzen. In Tims Aufnahme schwankt die Nase um ~0,19 Bildhöhen. Ist der Ausschlag nach Normierung unter `Koerperlage.hubZuKleinUnter` (20), wird der Maßstab angepasst (Faktor im Kommentar begründen) und der Unit-Test entsprechend.
- [ ] **Step 4:** Abspielfall 6 ± 1. Fällt er durch, weil die Liegephase zu lange ohne Skelett ist: in der Ausgabe festhalten; die Übung bleibt aus der Zuordnung (Uhr), Grund für den Bericht notieren. Commit `feat(koerperbild): Signal kopf_hoehe fuer Klappmesser von vorn`.

### Task 5: Signal `fuss_luecke` (High Kicks, Hypothese)

**Files:** wie Task 3.

**Interfaces:**
- Produces: `Signal.fussLuecke = "fuss_luecke"`, `istGeteilt == true`, `gelenke(_:) == [.hueftL, .hueftR]`. Wert je Seite: nil, wenn eine Hüfte unsicher ist oder beide Füße unsicher sind; 100, wenn der eigene Fuß unsicher und der andere sicher ist; sonst 0.

- [ ] **Step 1: Failing tests**
  - `SignalTests.testFussLueckeSchlaegtAufDerFehlendenSeiteAus`: Hüften sicher, `fussL` Sicherheit 0,1, `fussR` 0,8 → links 100, rechts 0.
  - `testFussLueckeNilWennBeideFuesseFehlen`.
  - Abspielfall `bw_high_kicks`, `.frontalKopf`, `.fussLuecke`, `.jede`, `.heben`; Gegenproben (Gehen, Stehen).
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** Signal ergänzen.
- [ ] **Step 4:** Abspielfall 10 ± 1 **und** Gegenproben 0 → besteht. Sonst bleibt `bw_high_kicks` aus der Zuordnung (Uhr), mit Grund. Das Signal bleibt im Code, weil die Unit-Tests es tragen. Commit `feat(koerperbild): Signal fuss_luecke fuer Kicks zur Kamera (Hypothese)`.

### Task 6: Haltung `haltung_plank_frontal`

**Files:**
- Modify: `Sources/Koerperbild/Signal.swift`, `Sources/Koerperbild/Haltezaehler.swift`
- Test: `HaltezaehlerTests.swift`, `FlowFrontalAbspielTests.swift`

**Interfaces:**
- Produces:
  - `Signal.haltungPlankFrontal = "haltung_plank_frontal"`, `istHaltung == true`, `gelenke(seite) == [schulter, ellbogen, hand]` der Seite.
  - `Skelett.haltungSeite` liefert für dieses Signal `(inLage, huefte: 0)` ohne Hüfte. Ruhe gilt nicht (wie `haltungPlank`).
  - Lage erfüllt, wenn (a) die Hand mindestens `plankFrontalHandUnterSchulter × schulterbreite` unter der Schulter liegt und (b) die Nase höchstens `plankFrontalKopfUeberSchulter × schulterbreite` über der Schultermitte steht. Beide Werte bestimmt der Implementierer an Plank-Abschnitt und Gegenproben, mit Kommentar.

- [ ] **Step 1: Failing tests**
  - `HaltezaehlerTests.testPlankFrontalOhneHuefteGehalten`: 5 s Bilder mit Schultern, Ellbogen, Händen, Nase in Stützlage, keine Hüfte → gehalten ≈ 5 s.
  - `testPlankFrontalSitzenIstAbgelegt`: Nase weit über den Schultern → 0.
  - `testPlankFrontalFlachLiegendIstAbgelegt`: Hände auf Schulterhöhe nach vorn → 0.
  - Abspielfall `bw_plank`, `.frontalKopf`, `.haltungPlankFrontal`, `.beide`, `.senken`, Halten: 9,5 s ± 10 %. Gegenproben Sitzen, Stehen, Rücken.
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** Umsetzen, Grenzen aus den Abspielwerten ablesen und begründen.
- [ ] **Step 4:** Abspielfall besteht, Gegenproben 0, bestehende Plank- und Crunch-Fälle in `FlowZaehlerAbspielTests` und `HaltezaehlerTests` unverändert. Commit `feat(koerperbild): Plank von vorn ohne Huefte`.

### Task 7: Flow-Zuordnung frontal, Seitenprüfung als Auskunft

**Files:**
- Modify: `data/koerperbild/flow-zuordnung.json`, `Tests/KoerperbildTests/FlowZaehlerAbspielTests.swift`, `Tests/KoerperbildTests/FlowFrontalAbspielTests.swift`

**Interfaces:**
- Consumes: bestandene Fälle aus Task 2–6.
- Produces: `flow-zuordnung.json` enthält genau die bestandenen Schlüssel, je `kamera` = Profil/Signal/Seite/Beginn des Falls, `tempo` 1/0/1. Alle anderen Einträge sind entfernt.

- [ ] **Step 1:** Kopplung in `FlowFrontalAbspielTests` auf Gleichheit stellen (`Set(flowZuordnung.keys) == bestandene`), dazu `testEintraegeStimmenMitDemFallUeberein` (Profil, Signal, Seite, Beginn, Tempo wie in `FlowZaehlerAbspielTests.testEintraegeStimmenMitDerVorgabeUeberein`).
- [ ] **Step 2:** FAIL (17 Seiteneinträge).
- [ ] **Step 3:** `flow-zuordnung.json` neu schreiben.
  - `FlowZaehlerAbspielTests`: Die Kopplung an `flow-zuordnung.json` entfällt. Die Seitenfälle prüfen jetzt nur noch ihr eigenes Ergebnis gegen ihren Erwartungswert: bestanden bzw. durchgefallen wie in der Bericht-Tabelle. Dafür bekommt `Fall` ein Feld `bestehtSeitlich: Bool`.
  - `testEintraegeStimmenMitDerVorgabeUeberein` dort entfernen.
- [ ] **Step 4:** `swift test` (ganzes Package) grün. Ausgabe der Seitenfälle identisch zu vorher (Zahlen vergleichen). Commit `feat(flows): Flow-Zuordnung nur noch frontal geprueft`.

### Task 8: App – Profile trennen, Ansage, neues Profil nur im Flow

**Files:**
- Modify: `tools/kamera-zuordnung/testprofile.py`, `apps/ios-member/FitnessMember/Resources/KameraTestprofile.json` (erzeugt), `apps/ios-member/FitnessMember/Workout/Kamera/KameraTestprofile.swift`, `apps/ios-member/FitnessMember/Flows/FlowUebungen.swift` (`blickzeile`), `apps/ios-member/FitnessMember/Workout/Kamera/UebungKamera.swift`, `apps/ios-member/FitnessMember/Workout/Kamera/KameraDemo.swift`, Vorschau-Texte in `apps/ios-member/FitnessMember/Screens/Flows/FlowFernSchritt.swift`
- Test: `FitnessMemberTests/KameraTestprofileTests.swift`, `FlowSeiteTests.swift`, `UebungKameraTests.swift`

**Interfaces:**
- Consumes: `flow-zuordnung.json` aus Task 7, `Kameraprofil.frontalKopf`.
- Produces:
  - `testprofile.py` schreibt Trainingseinträge (aus `zuordnung.json`, Profil-Filter wie bisher) und Flow-Einträge (`"flow": true`) **nebeneinander**, auch bei gleichem Schlüssel. Sortierung: nach Schlüssel, bei gleichem Schlüssel der Trainingseintrag zuerst.
  - `KameraTestprofile.eintraege` nimmt nur Einträge ohne `flow == true`.
  - `Kameraprofil.blickzeile` liefert für jedes Profil außer `ohneKamera` `"Handy vor die Matte – schau zur Kamera"`.
  - `kameravorgabe(imFlow: false)` lehnt `.frontalKopf` ab, wie `.ganzkoerperFrontal`. `KameraDemo` schließt es ebenfalls aus.

- [ ] **Step 1: Failing tests**
  - `KameraTestprofileTests.trainingNimmtKeineFlowEintraege`: Für jeden Namen in `eintraege` gilt `flow != true`. „Liegestütze“ hat im Training nicht `oberkoerper` aus dem Flow.
  - `jedeFlowZuordnungLoestAufIhrenSchluesselAuf` passt sich automatisch an die neue Datei an.
  - `flowUebungenHabenEinTestprofil` auf die frontalen Schlüssel umstellen.
  - `FlowSeiteTests.pauseZeigtKommendesVideoMitBlickzeile`: erwartet `"Handy vor die Matte – schau zur Kamera"`.
  - `UebungKameraTests.frontalKopfNurImFlow`: `frontal_kopf` mit `imFlow: false` → nil, mit `imFlow: true` → Vorgabe.
- [ ] **Step 2:** `df -h`, dann App-Tests der drei Suiten → FAIL. Danach `xcrun simctl shutdown all`.
- [ ] **Step 3:** Umsetzen, `python3 tools/kamera-zuordnung/testprofile.py` laufen lassen. Vorschautexte in `FlowFernSchritt.swift` angleichen.
- [ ] **Step 4:** Die drei Suiten grün, danach alle Flow-Suiten (`FlowKameraModellTests`, `FlowLaufTests`, `FlowUebungenTests`, `FlowSeiteTests`, `FlowDTOTests`, `UebungKameraTests`, `KameraTestprofileTests`) grün, Simulator aus. Commit `feat(flows): Frontal-Profile nur im Flow, einheitliche Ansage`.

### Task 9: Bericht, Regeln, Aufnahmeanleitung

**Files:**
- Create: `docs/flows/hiit-20-min-frontal-bericht.md`, `docs/flows/frontal-aufnahme.md`
- Modify: `docs/flows/hiit-20-min-kamera-bericht.md` (Hinweis oben), `docs/flows/flow-aus-video.md` (Regel Schritt 5/6: Prüfung an Frontal-Aufnahmen)

- [ ] **Step 1:** Bericht schreiben: Tabelle je Übung aus der Testausgabe (Abschnitt, Wahrheit, gezählt/gehalten, erkannt, Profil/Signal/Seite, Ergebnis), Auskunft ab t = 0 (z. B. Fehlzählung beim Hinlegen), Gegenproben, Gründe fürs Durchfallen, Vorbehalte aus Spec 6. Dazu die Liste der Schritte, die jetzt mit Uhr laufen.
- [ ] **Step 2:** Aufnahmeanleitung nach Spec 5.6, inklusive Lage auf der Matte (5.3), der fehlenden Schlüssel (alle Flow-Schritte ohne Eintrag) und des Ablaufs: Symlink `<key>.mov`, `skelette-rechnen`, Wahrheit in `wahrheit.json`, Fall in `FlowFrontalAbspielTests`, Test, Zuordnung, `testprofile.py`.
- [ ] **Step 3:** Kontrolle: Jeder Schlüssel in `flow-zuordnung.json` steht im Bericht als bestanden, jeder Flow-Schritt ohne Eintrag steht dort mit Grund. Commit `docs(flows): Frontal-Bericht und Aufnahmeanleitung`.

### Task 10: Gesamtprüfung

- [ ] **Step 1:** `swift test` im Package Koerperbild grün. Die Seitenzahlen in `FlowZaehlerAbspielTests` sind identisch zum Bericht vom 29.11.
- [ ] **Step 2:** App: alle Flow-Suiten plus `UebungKameraTests`, `KameraTestprofileTests` grün. Simulator aus.
- [ ] **Step 3:** `pnpm vitest run tools/flow-import` grün. Der Test prüft, dass `flow-zuordnung.json` nur Flow-Übungen nennt.
- [ ] **Step 4:** `git log origin/master..HEAD --stat`: keine Video- oder Bilddateien. Tim um Freigabe für Push und PR bitten. Dazu der Hinweis, dass der Gerätetest frontal (Debug-Build aufs iPhone) bei ihm liegt.
