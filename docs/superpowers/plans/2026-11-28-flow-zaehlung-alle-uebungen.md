# Kamera-Zählung für alle Bewegungen im HIIT-Flow – Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Jeder der 20 Schritte des Flows „HIIT 20 Minuten“ liefert einen Kamera-Messwert (Wiederholungen oder gehaltene Sekunden), und die Messwerte werden je Schritt mit dem Lauf gespeichert.

**Architecture:** Der Zähler `Koerperlage` (Package `Koerperbild`) liest statt nur eines Gelenkwinkels ein `Signal`: Gelenkwinkel wie bisher oder normierte Lagegrößen (Höhe, Abstand, seitlicher Versatz, ×100 auf Rumpflänge bzw. Schulterbreite, damit die Grad-Schwellen gelten). Neue Seitenwahl `jede` zählt linke und rechte Seite getrennt und summiert. Für Halteübungen misst ein neuer `Haltezaehler` die Sekunden in Haltung; `FlowZaehler` liefert einen `FlowMesswert`. Die App reicht ihn bis zum Fertig-Bildschirm und schickt ihn mit `PUT /me/flow-runs/{id}` in eine neue Tabelle `flow_run_steps`.

**Tech Stack:** Swift 6 / SwiftPM (`apps/ios-member/Packages/Koerperbild`), SwiftUI-App `apps/ios-member/FitnessMember`, TypeScript (`packages/domain`, Next.js-Route in `apps/web`), Supabase-Postgres-Migration, Python-Werkzeug `tools/kamera-zuordnung/testprofile.py`, Videoserie außerhalb des Repos (`~/Documents/gymtavo/3D-Animationen/ki-video-serie/`).

**Spec:** `docs/superpowers/specs/2026-11-28-flow-zaehlung-alle-uebungen-design.md`

## Global Constraints

- Die 8 heute bestandenen Übungen (`bw_jumping_jack`, `bw_squat_floor_touch`, `bw_squat_pulse`, `bw_pushup`, `bw_back_extension_floor`, `bw_reverse_lunge`, `bw_leg_raise_lying`, `bw_squat_jump`) zählen in `FlowZaehlerAbspielTests` exakt wie vorher (17, 12, 15, 11, 13, 14, 12, 17). Winkel-Signale behalten Verhalten und Rohwerte.
- Toleranz am Video: `abs(gezaehlt - erwartet) <= max(1, erwartet / 10)`, 40 s Arbeitsphase, Video in Schleife (nur ganze Durchläufe), Tempo 1 / 0 / 1.
- Bei abwechselnden Übungen zählt **jede Seite einzeln** (links, rechts, links = 3).
- Eine Übung steht genau dann in `data/koerperbild/flow-zuordnung.json`, wenn sie am Video besteht; sonst Uhr, mit Grund im Bericht.
- Zählung nur im Debug-Build (`KameraTestprofile`); keine Katalogspalten, keine Änderung an `FREIGESCHALTETE_PROFILE`.
- Ein Schritt ohne Kamera-Messwert speichert keine Zahl (keine 0).
- Prod (Migration, Videos in den Katalog) nur mit Tims eigenem Ja; Videos nur „Übungen + Videos“, nie der volle `catalog:import` (würde 69 Produktfotos entfernen).
- Kosten der Videos vor dem Erzeugen nennen; Budget-Halt in `ki-video-serie/api.py` für diese Runde neu setzen. OpenRouter-Schlüssel nie ausgeben.
- Mac hat wenig Platz (≈ 6 GB frei): vor Builds `df -h`; Simulator nach jedem Lauf `xcrun simctl shutdown`; Builds mit `-derivedDataPath` auf den vorhandenen DerivedData-Ordner.
- Arbeit auf Zweig `claude/flow-zaehlung` im Worktree `.claude/worktrees/flow-fernsicht` (abgezweigt von `claude/flow-fernsicht`, PR #120 noch offen). Nichts pushen ohne Tims Wort.

## Review Focus

1. **Person verlässt das Bild mitten in einer Halteübung** – gehaltene Zeit bleibt stehen und läuft nach Rückkehr weiter, nicht ab Null. → Task 6, `testHaltenPausiertBeiVerlustUndLaeuftWeiter`.
2. **Abwechselnde Übung, eine Seite wird verdeckt** – die sichtbare Seite zählt weiter, keine Doppelzählung der anderen. → Task 2, `testJedeSeiteZaehltWeiterWennEineSeiteFehlt`.
3. **Startlage bei `los()` liegt nicht in der Mitte** (Russian Twist beginnt zur Seite gedreht) – erste Wiederholungen werden nicht verschluckt oder doppelt gezählt. → Task 5, `testSeitlichMitStartAmRand`.
4. **Flow angehalten und fortgesetzt während eines Haltens** – angehaltene Zeit zählt nicht als gehalten. → Task 6, `testAngehalteneZeitZaehltNichtAlsGehalten`.
5. **Lauf wird zweimal gesendet (Netz-Wiederholung) oder mit Schritten außerhalb des Flows** – idempotent, keine doppelten Zeilen; Schritt außerhalb → 422/validation_failed. → Task 9, `pruefeFlowRun`-Tests.

---

### Task 1: Neue Videos anstoßen (wartet auf Tim)

Früh, weil Tims Abnahme Zeit braucht. Die übrigen Tasks laufen parallel weiter; Task 7 wartet hierauf.

**Files:** außerhalb des Repos `~/Documents/gymtavo/3D-Animationen/ki-video-serie/` (`uebungen.json`, `api.py`, `stand.json`, `progress.md`); im Repo `catalog/media/videos/`, `data/koerperbild/skelette/`.

- [ ] **Step 1:** In `uebungen.json` für `bw_v_up`, `bw_scissor_kicks`, `bw_flutter_kicks` die Kamera auf die Sicht der Handykamera setzen: **Figur seitlich zur Kamera** (Blickzeile „Stell dich seitlich zur Kamera“ der Profile `liegend`/`stuetz_boden`, `Kameraprofil.blickzeile` in `apps/ios-member/FitnessMember/Flows/FlowUebungen.swift`), **ganzer Körper im Bild, Hüfte deutlich sichtbar**. `bw_plank` und `bw_crunch_hold` kommen nur dazu, wenn Task 6 Step 4 mit den vorhandenen Videos durchfällt. Bewegung groß genug (Abschnitt „Kein winziger Hub“ in `docs/flows/flow-aus-video.md`).
- [ ] **Step 2:** Kosten schätzen (Preise in `docs/flows/flow-aus-video.md` 5.1; Startbild + Video je Übung, höchstens drei Anläufe) und **Tim die Summe nennen, auf sein Ja warten**. Dann den Halt in `api.py` auf aktuellen Kostenbuch-Stand + Freigabe setzen.
- [ ] **Step 3:** Erzeugen, Kontaktbögen selbst sichten, Prüfseite für Tim; **Tim nimmt jedes Video ab**. Nicht abgenommene nach drei Anläufen → Restliste, Schritt bleibt auf der Uhr.
- [ ] **Step 4:** Abgenommene übernehmen: `pnpm catalog:videos` (nur Videos), dann Skelette:
  ```bash
  cd apps/ios-member/Packages/Koerperbild && swift run skelette-rechnen <Ordner mit den mp4> ../../../../data/koerperbild/skelette
  ```
  Erwartet: je Übung `<key>.skelett.json`, Hüfte in deutlich mehr Bildern sicher als vorher (vorher: Klappmesser 0 %, Scissor 10–25 %, Flutter 40 %, Crunch 75 % rechts).
- [ ] **Step 4b:** Auf Prod kommen die neuen Videos nur mit Tims eigenem Ja, wie am 27.11. nur „Übungen + Videos“ über den Importplan (Produkte unverändert), danach nachzählen.
- [ ] **Step 5:** Commit `chore(flows): neue Videos und Skelette fuer schwer pruefbare Flow-Uebungen`.

---

### Task 2: `Signal` und Seitenwahl `jede` im Zähler

**Files:**
- Create: `apps/ios-member/Packages/Koerperbild/Sources/Koerperbild/Signal.swift`
- Modify: `Sources/Koerperbild/Kameravorgabe.swift`, `Sources/Koerperbild/Koerperlage.swift`, `Sources/Koerperbild/Skelett.swift`, `Sources/Koerperbild/Erkennungspruefung.swift` (falls es `signal.gelenke` nutzt)
- Test: `Tests/KoerperbildTests/SignalTests.swift` (neu), `Tests/KoerperbildTests/KoerperlageTests.swift`, `Tests/KoerperbildTests/Kunstbewegung.swift` (Hilfen für künstliche Bewegungen erweitern)

**Interfaces:**
- Produces:
  ```swift
  public enum Signal: String, CaseIterable, Sendable {
      case ellbogen, schulter, huefte, knie                 // Gelenkwinkel, Grad, wie Gelenkwinkel
      case hueftHoehe = "hueft_hoehe"                       // (fussY − hueftY) / Rumpf × 100, je Seite
      case knieZuSchulter = "knie_zu_schulter"              // Abstand Knie–Schulter / Rumpf × 100, je Seite
      case fussZuSchulter = "fuss_zu_schulter"              // Abstand Fuß–Schulter / Rumpf × 100, je Seite
      case fussHoehe = "fuss_hoehe"                         // (hueftY − fussY) / Rumpf × 100, je Seite
      case haendeSeitlich = "haende_seitlich"               // (Handmitte.x − Hüftmitte.x) / Schulterbreite × 100; links = max(0, −v), rechts = max(0, v)
      case hueftSeitlich = "hueft_seitlich"                 // Hüftmitte.x / Schulterbreite × 100; links/rechts wie oben, um die Startlage
      case haltungPlank = "haltung_plank"                   // nur Haltezaehler (Task 6)
      case haltungCrunch = "haltung_crunch"                 // nur Haltezaehler (Task 6)
      public var gelenkwinkel: Gelenkwinkel? { get }        // die vier Winkel-Fälle, sonst nil
      public var istHaltung: Bool { get }
      public var istWinkel: Bool { get }
      public func gelenke(_ seite: Koerperseite) -> Set<Gelenk>   // Pflichtgelenke des Signals
  }
  extension Skelett { public func wert(_ s: Signal, seite: Koerperseite) -> Double? }
  public enum Seitenwahl: String, Sendable { case links, rechts, beide, jede }
  // Kameraprofil: neuer Fall ganzkoerperFrontal = "ganzkoerper_frontal", Pflichtgelenke wie ganzkoerperStehend
  // Kameravorgabe.signal: Signal?  (vorher Gelenkwinkel?)
  public init?(profil: Kameraprofil, signal: Signal?, seite: Seitenwahl)
  ```
  Rumpf = Mittel der verfügbaren Abstände Schulter–Hüfte (beide Seiten, seitenverhältnis-korrigiert wie in `winkel`); Schulterbreite = Abstand Schulter L–R. Fehlt ein Punkt (Sicherheit < 0,3) oder ist Rumpf/Schulterbreite < 0,02 → `nil`. `hueftSeitlich` bezieht sich auf die Bildlage; die Startlage aus `los()` ist der Nullpunkt (in `Koerperlage` über die bestehende `start`-Mechanik, für die Aufteilung links/rechts vorher `v − start` bilden – der Builder legt die Reihenfolge fest, Test aus Task 5 entscheidet).
  Winkel-Signale bleiben bit-gleich (`wert(.knie, …) == winkel(.knie, …)`); nur sie bekommen das Fortführen über ±180° in `Koerperlage.aufnehmen`, Lagegrößen nicht.
  `.jede`: beide Seiten zählen ihre eigenen Wiederholungen, `wiederholungen` ist die zeitlich sortierte Vereinigung; Maßstab (`gemessenerMassstab`) je Seite getrennt; `fuehrendeSeite` bleibt nil. `.beide` unverändert.

- [ ] **Step 1: Failing tests schreiben**
  - `SignalTests.testWinkelSignaleGleichDemGelenkwinkel` – für ein festes Skelett gilt `wert(.huefte, seite: .links) == winkel(.huefte, seite: .links)` für alle vier Winkel und beide Seiten.
  - `SignalTests.testHueftHoeheNormiertAufRumpf` – Skelett mit Schulter y 0,2, Hüfte y 0,5, Fuß y 0,9 (x gleich): `wert(.hueftHoehe, seite: .links) ≈ 133,3` (±0,1); dasselbe Skelett auf halbe Größe skaliert → gleicher Wert.
  - `SignalTests.testHaendeSeitlichTeiltLinksUndRechts` – Hände 0,1 rechts der Hüftmitte bei Schulterbreite 0,2: rechts ≈ 50, links = 0; gespiegelt umgekehrt.
  - `SignalTests.testFehlenderPunktGibtNil`.
  - `KoerperlageTests.testJedeSeiteZaehltBeideSeiten` – Kunstbewegung: Knie links und rechts im Wechsel je 6 Hübe à 60° (Phasenversatz eine halbe Periode) mit `.knie`, `.jede` → 12 Wiederholungen.
  - `KoerperlageTests.testJedeSeiteZaehltWeiterWennEineSeiteFehlt` – wie oben, rechte Seite ab Hub 3 ohne Punkte → 6 + 2 = 8.
  - `KoerperlageTests.testBeideBleibtBeiFuehrenderSeite` – dieselbe Bewegung mit `.beide` → 6 (Regression).
- [ ] **Step 2:** `swift test --filter "SignalTests|KoerperlageTests"` – erwartet: FAIL (Signal unbekannt).
- [ ] **Step 3:** `Signal.swift` anlegen, `Kameravorgabe`/`Koerperlage`/`Skelett` umstellen. `Gelenkwinkel` bleibt als Typ (Winkelberechnung), `Kameravorgabe.signal` wird `Signal?`. `Kameravorgabe.init` lehnt `istHaltung`-Signale nicht ab (Task 6 braucht sie); `Koerperlage.init` verlangt `!signal.istHaltung` (precondition).
- [ ] **Step 4:** `cd apps/ios-member/Packages/Koerperbild && swift test` – erwartet: alle grün, `FlowZaehlerAbspielTests` unverändert (8 bestanden, gleiche Zahlen in der Ausgabe).
- [ ] **Step 5:** Commit `feat(koerperbild): Signal mit Lagegroessen und Seitenwahl jede`.

---

### Task 3: Burpees zählen

**Files:**
- Modify: `Tests/KoerperbildTests/FlowZaehlerAbspielTests.swift`, `data/koerperbild/flow-zuordnung.json`
- Test: `FlowZaehlerAbspielTests`

**Interfaces:**
- Consumes: `Signal`, `Seitenwahl` aus Task 2.
- Produces: `FlowZaehlerAbspielTests.Fall` mit `signal: Signal` und `seite: Seitenwahl` (Default `.beide`); `testEintraegeStimmenMitDerVorgabeUeberein` prüft `seite` gegen `fall.seite.rawValue`.

- [ ] **Step 1:** `Fall` auf `signal: Signal`, `seite: Seitenwahl = .beide` umstellen; `bw_burpee_slow` und `bw_burpee_jump` auf `.hueftHoehe`, `beginntMit: .senken`, `wiederholungenImLoop: 1`.
- [ ] **Step 2:** `swift test --filter FlowZaehlerAbspielTests` – erwartet zunächst FAIL: Burpees bestehen jetzt (Zuordnung fehlt) oder zählen noch falsch. Ausgabezeile lesen.
- [ ] **Step 3:** Bestehen sie (`bw_burpee_slow` 6 ± 1, `bw_burpee_jump` 6 ± 1): Einträge in `flow-zuordnung.json` mit `"signal": "hueft_hoehe"`, `"seite": "beide"`, Profil `ganzkoerper_stehend`, Tempo 1/0/1, `grund` mit Begründung. Bestehen sie nicht: Kandidat `fussZuSchulter` (Stand groß, Hocke/Stütz klein) probieren; Strecksprung darf keine zweite Welle machen. Hält keins, bleiben sie auf der Uhr (Bericht, Task 10).
- [ ] **Step 4:** `swift test --filter FlowZaehlerAbspielTests` – PASS.
- [ ] **Step 5:** Commit `feat(flows): Burpees zaehlen ueber die Hueftlage`.

---

### Task 4: Abwechselnde Übungen (High Kicks, Mountain Climber, Skater)

**Files:** wie Task 3.

- [ ] **Step 1:** Erwartete Wiederholungen je Loop aus dem Video bestimmen, unabhängig vom Zähler (Umkehrpunkte der Messgröße beider Seiten aus der Skelettdatei per kleinem Skript im Scratchpad + Kontaktbogen mit `ffmpeg`, 6 Bilder/s). Jede Seitenbewegung zählt (zeigt ein Video links und rechts → 2). Werte im Test kommentieren.
- [ ] **Step 2:** Fälle anlegen, `seite: .jede`. Kandidaten: High Kicks `fussZuSchulter`; Mountain Climber `knieZuSchulter`; Skater `hueftSeitlich`. Profil: High Kicks `ganzkoerperStehend`, Skater `ganzkoerperFrontal` (Video von vorn, Spec 5.1a), Mountain Climber `stuetzBoden`.
- [ ] **Step 3:** `swift test --filter FlowZaehlerAbspielTests`; Bestandene in `flow-zuordnung.json` mit `"seite": "jede"`, sonst nächsten Kandidaten aus `Signal` probieren; nichts trägt → Uhr.
- [ ] **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(flows): abwechselnde Uebungen zaehlen jede Seite`.

---

### Task 5: Russian Twist

**Files:** wie Task 3, dazu `Tests/KoerperbildTests/KoerperlageTests.swift`.

- [ ] **Step 1: Failing test** `KoerperlageTests.testSeitlichMitStartAmRand` – Kunstbewegung `haendeSeitlich` beginnt bei +40 (rechts gedreht), dann 5 volle Drehungen links–rechts (Amplitude ±50) mit `.jede` → 10 (±1) Wiederholungen, keine in der ersten halben Sekunde.
- [ ] **Step 2:** FAIL bestätigen, dann in `Koerperlage` beheben (Nullpunkt der Seitenaufteilung so legen, dass der Test besteht, ohne Task-2-Tests zu brechen).
- [ ] **Step 3:** Fall `bw_russian_twist`, Profil `oberkoerper` (Video von vorn, Spec 5.1a), `.haendeSeitlich`, `.jede`, erwartete Zahl wie in Task 4 Step 1 bestimmt.
- [ ] **Step 4:** `swift test --filter "FlowZaehlerAbspielTests|KoerperlageTests"` – PASS; bei Bestehen Eintrag in `flow-zuordnung.json`.
- [ ] **Step 5:** Commit `feat(flows): Russian Twist zaehlt die Drehung je Seite`.

---

### Task 6: Halten messen (`Haltezaehler`, `FlowMesswert`)

**Files:**
- Create: `Sources/Koerperbild/Haltezaehler.swift`, `Tests/KoerperbildTests/HaltezaehlerTests.swift`
- Modify: `Sources/Koerperbild/FlowZaehler.swift`, `Tests/KoerperbildTests/FlowZaehlerTests.swift`, `Tests/KoerperbildTests/FlowZaehlerAbspielTests.swift`

**Interfaces:**
- Produces:
  ```swift
  public struct Haltezaehler: Sendable {
      public static let aussetzerToleranz: TimeInterval = 1.0   // kürzere Lücken unterbrechen nicht
      public init(signal: Signal)                               // precondition(signal.istHaltung)
      public mutating func bild(t: TimeInterval, skelett: Skelett?)
      public mutating func anhalten(t: TimeInterval)
      public mutating func fortsetzen(t: TimeInterval)
      public var inHaltung: Bool { get }
      public var gehalten: TimeInterval { get }
  }
  public enum FlowMesswert: Equatable, Sendable {
      case wiederholungen(Int)
      case gehalten(sekunden: Int)                              // abgerundet
  }
  // FlowZaehler: bei vorgabe.signal?.istHaltung == true intern Haltezaehler statt Koerperlage.
  public var messwert: FlowMesswert { get }
  public var istHalten: Bool { get }
  // `wiederholungen` bleibt (0 beim Halten).
  ```
  Haltung Plank: Winkel Schulter–Hüfte–Knie (Betrag) ≥ 150° und Rumpf (Schulter→Hüfte) höchstens 30° gegen die Waagerechte, mindestens eine Seite. Crunch-Halten: Hüftwinkel 60°–130° und Schulter höher als Hüfte (kleineres y) um mindestens 0,1 × Rumpf. Grenzwerte darf der Builder am Skelett nachziehen; dann Werte im Test und im Bericht nennen.

- [ ] **Step 1: Failing tests** in `HaltezaehlerTests`:
  - `testPlankWirdGehalten` – 10 s künstliches Plank-Skelett mit 30 Bildern/s → `gehalten` 10 ± 0,2.
  - `testHaltenPausiertBeiVerlustUndLaeuftWeiter` – 4 s Plank, 3 s `nil`, 4 s Plank → 8 ± 0,2.
  - `testKurzerAussetzerUnterbrichtNicht` – 4 s, 0,5 s `nil`, 4 s → 8,5 ± 0,2.
  - `testAngehalteneZeitZaehltNichtAlsGehalten` – 4 s, `anhalten`, 5 s, `fortsetzen`, 4 s → 8 ± 0,2.
  - `testStehenIstKeinPlank` – stehendes Skelett 10 s → 0.
  - In `FlowZaehlerTests`: `testMesswertBeimHaltenSindSekunden` (`.gehalten(sekunden: 8)`), `testMesswertBeimZaehlenSindWiederholungen`.
- [ ] **Step 2:** `swift test --filter "HaltezaehlerTests|FlowZaehlerTests"` – FAIL.
- [ ] **Step 3:** `Haltezaehler` bauen; `FlowZaehler` verzweigt; `erkannt`, `anhalten`, `fortsetzen` gelten für beide Wege.
- [ ] **Step 4:** In `FlowZaehlerAbspielTests` einen zweiten Prüfweg `testHalteuebungenMessenDieHaltezeit`: `bw_plank` (`.haltungPlank`, Profil `stuetzBoden`) und `bw_crunch_hold` (`.haltungCrunch`, Profil `liegend`) 40 s in Schleife; bestanden, wenn `gehalten` ≥ 0,9 × (Anteil der Videobilder mit sicherer Haltung × 40 s) und ≤ 40 s. Gegenprobe: `bw_jumping_jack`- und `bw_squat_floor_touch`-Skelett als Plank → `gehalten` 0 (der Liegestütz ist keine Gegenprobe, seine Stützlage ist plank-ähnlich). Mit den alten Videos darf es durchfallen; Task 7 prüft mit den neuen.
- [ ] **Step 5:** `swift test` im Package – alle grün außer erwarteten Halte-Durchfällern, die dann **nicht** in `flow-zuordnung.json` stehen.
- [ ] **Step 6:** Commit `feat(koerperbild): Haltezeit fuer Plank und Crunch-Halten`.

---

### Task 7: Neue Videos prüfen (nach Task 1)

**Files:** `Tests/KoerperbildTests/FlowZaehlerAbspielTests.swift`, `data/koerperbild/flow-zuordnung.json`.

- [ ] **Step 1:** Erwartete Wiederholungen je Loop für `bw_v_up` (Hüftwinkel, `liegend`, `heben`), `bw_scissor_kicks` und `bw_flutter_kicks` (`.jede`; Kandidaten `fussHoehe`, `huefte`) wie Task 4 Step 1 bestimmen.
- [ ] **Step 2:** Fälle anpassen bzw. anlegen; Halteprüfung aus Task 6 mit den neuen Plank-/Crunch-Skeletten.
- [ ] **Step 3:** `swift test --filter FlowZaehlerAbspielTests`; Bestandene in `flow-zuordnung.json`, Durchfaller bleiben auf der Uhr.
- [ ] **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(flows): Klappmesser, Kicks und Halten gegen die neuen Videos`.

---

### Task 8: App – Vorgabe lesen, Halten anzeigen, Messwert je Schritt

**Files:**
- Modify: `apps/ios-member/FitnessMember/Workout/Kamera/UebungKamera.swift`, `Workout/Kamera/KameraNaht.swift`, `Workout/Kamera/KameraTestprofile.swift` (nur falls Decoding betroffen), `Flows/FlowUebungen.swift`, `Flows/FlowKameraModell.swift`, `Screens/Flows/FlowKameraSchritt.swift`, `Screens/Flows/FlowFernSchritt.swift`, `Resources/KameraTestprofile.json` (neu erzeugt)
- Test: `FitnessMemberTests/` – vorhandene Suiten zu `UebungKamera`, `FlowKameraModell`, `FlowUebungen`, `KameraTestprofileTests`

**Interfaces:**
- Consumes: `Signal`, `Seitenwahl.jede`, `FlowMesswert`, `FlowZaehler.messwert`, `FlowZaehler.istHalten`.
- Produces:
  ```swift
  // BootstrapResponse.Exercise
  func kameravorgabe(imFlow: Bool) -> Kameravorgabe?   // imFlow: volumeKind .seconds erlaubt; Signal über Signal(rawValue:)
  var kameravorgabe: Kameravorgabe? { kameravorgabe(imFlow: false) }   // normales Training unverändert
  func kameraStart(satzZiel: Int, sollWiederholungen: Int?, imFlow: Bool = false) -> KameraStart?
  // FlowKameraModell
  private(set) var gemessen: [Int: FlowMesswert]        // ersetzt gezaehlt: [Int: Int]
  // FlowFertigZeile
  let messwert: FlowMesswert                           // ersetzt wiederholungen: Int
  ```
  Normales Training: Halte-Signale und `jede` werden außerhalb des Flows wie unbekannt behandelt (`nil`), damit `KameraSatzAblauf` sie nie bekommt.

- [ ] **Step 1: Failing tests**
  - `kameravorgabe(imFlow: true)` liefert für eine Sekunden-Übung mit `signal: "haltung_plank"` eine Vorgabe; `kameravorgabe` (ohne Flow) `nil`.
  - `kameravorgabe(imFlow: true)` mit `"seite": "jede"`, `"signal": "knie_zu_schulter"` → `.jede`, `.knieZuSchulter`.
  - `FlowKameraPlan.fertigZeilen` mit `[3: .gehalten(sekunden: 32), 11: .wiederholungen(14)]` → zwei Zeilen in Schrittfolge.
  - `FlowGezaehltListe`-Text: `.gehalten(sekunden: 32)` → „32 s gehalten“, `.wiederholungen(14)` → „14“.
  - `KameraTestprofileTests`: jede Flow-Zuordnung löst auf ihren eigenen Schlüssel auf (besteht schon; muss mit neuen Einträgen grün bleiben).
- [ ] **Step 2:** Tests laufen lassen (Befehl wie in den bestehenden Flow-Suiten, mit `-derivedDataPath` und `-only-testing` auf die 7 Flow-Suiten plus `UebungKamera`/`KameraTestprofile`) – FAIL.
- [ ] **Step 3:** Umsetzen. `FlowUebungen.ansicht` ruft `kameraStart(…, imFlow: true)`. `Kameraprofil.blickzeile`: `.ganzkoerperFrontal` → „Schau zur Kamera“ (Test dazu in Step 1). Fernsicht-Zählzeile: beim Halten statt Zahl + Wellenband die Sekunden (`"\(n) s"`, gleiche Schrift `fernZahl`, Accessibility „n Sekunden gehalten“) und kein Wellenband; sonst unverändert. `python3 tools/kamera-zuordnung/testprofile.py` neu laufen lassen.
- [ ] **Step 4:** Tests – PASS. Simulator danach herunterfahren.
- [ ] **Step 5:** Commit `feat(flows): Halten und neue Signale in der App`.

---

### Task 9: Messwerte speichern

**Files:**
- Create: `supabase/migrations/0081_flow_run_steps.sql`
- Modify: `packages/domain/src/flows.ts`, `packages/domain/src/flows.test.ts`, `apps/web/app/api/v1/me/flow-runs/[runId]/route.ts`, `apps/ios-member/FitnessMember/Networking/DTOs/Flow.swift`, `apps/ios-member/FitnessMember/Flows/FlowLauf.swift`, `Screens/Flows/FlowLaufView.swift` (Übergabe der Messwerte)
- Test: `packages/domain/src/flows.test.ts`, App-Test zu `FlowLauf`

**Interfaces:**
- Produces (TS):
  ```ts
  export type FlowRunSchritt = {
    position: number;            // 1-basiert, wie flow_steps.position
    exerciseKey: string | null;  // Katalogschlüssel zum Zeitpunkt des Laufs
    workS: number;               // Dauer der Arbeitsphase zum Zeitpunkt des Laufs
    wiederholungen: number | null;
    gehaltenS: number | null;    // genau eins von beiden gesetzt
  };
  export type FlowRunEingabe = { …bisher…; schritte?: FlowRunSchritt[] };
  ```
  Swift: `struct FlowRunSchritt: Codable, Equatable, Sendable` mit denselben Feldern (camelCase), `FlowRunEingabe.schritte: [FlowRunSchritt]?`.
- Migration `0081_flow_run_steps.sql`: Tabelle `flow_run_steps (run_id uuid references flow_runs(id) on delete cascade, position int check (position >= 1), exercise_key text, work_s int not null check (work_s > 0), wiederholungen int check (wiederholungen >= 0), gehalten_s int check (gehalten_s >= 0), primary key (run_id, position), check ((wiederholungen is null) <> (gehalten_s is null)))`; RLS an und `force`; Lesen/Einfügen nur, wenn der zugehörige `flow_runs`-Eintrag `user_id = auth.uid()` hat; `anon`/`public` alles entziehen, `authenticated` nur `select, insert` (Muster aus 0078).
  `recordFlowRun`: nach dem `flow_runs`-Upsert die Schritte mit `onConflict: "run_id,position", ignoreDuplicates: true` einfügen; leere oder fehlende Liste → nichts.
  Der Katalogschlüssel kommt aus der Flow-Zuordnung der App (`KameraStart.katalogKey`), ohne Schlüssel `null`.

- [ ] **Step 1: Failing tests** (`flows.test.ts`): `pruefeFlowRun` lehnt ab – Schritt-Position 0 oder > Schrittzahl, doppelte Position, beide Werte gesetzt, keiner gesetzt, negative Zahl, nicht ganzzahlig; akzeptiert eine Liste mit einem Wiederholungs- und einem Halte-Schritt und eine fehlende Liste.
- [ ] **Step 2:** `pnpm --filter @fitretro/domain test -- flows` – FAIL.
- [ ] **Step 3:** Typ, Prüfung, `recordFlowRun`, Route (`schritte` optional durchreichen; kein Array → `validation_failed`), Migration schreiben. App: `FlowLauf.abgeschlossenerRun()`/`abbrechen()` bekommen die Messwerte (`[Int: FlowMesswert]` + Schritte) und bauen `schritte`; Schritte ohne Messwert fehlen in der Liste.
- [ ] **Step 4:** `pnpm --filter @fitretro/domain test` und `pnpm --filter @fitretro/web typecheck` – PASS; App-Test zu `FlowLauf`: abgeschlossener Lauf mit `[2: .wiederholungen(14), 7: .gehalten(sekunden: 32)]` → `schritte` mit Position 3 und 8, je Feld gesetzt. Integrationstest der Policies läuft in der CI (lokales Supabase fehlt; nur aufsetzen, wenn Platz reicht).
- [ ] **Step 5:** Commit `feat(flows): Messwerte je Schritt mit dem Lauf speichern`.
- [ ] **Step 6 (Prod, nur mit Tims Ja):** Migration 0081 erst nach Tims ausdrücklichem Ja auf Prod (Projekt `hverawzrwjgztolxuose`) anwenden und mit `list_tables` nachprüfen; API-Deploy über Vercel nach Merge.

---

### Task 10: Bericht und Schlussprüfung

**Files:** `docs/flows/hiit-20-min-kamera-bericht.md`, `docs/flows/flow-aus-video.md` (Abschnitt Kamera-Prüfung: neue Signale, `jede`, Halten).

- [ ] **Step 1:** Bericht nachziehen: Ergebnistabelle für alle 20 Schritte mit Signal, Seite, erwartet, gezählt bzw. gehalten, Ergebnis; Durchfaller mit Grund; neue Vorbehalte (Blickrichtung je Profil gegen das Video, KI-Figur gegen echten Menschen).
- [ ] **Step 2:** Volle Läufe: Package `swift test`; App-Flow-Suiten; `pnpm --filter @fitretro/domain test`; `python3 tools/kamera-zuordnung/testprofile.py` ohne Diff. Ergebnisse (Anzahl Tests, grün) notieren.
- [ ] **Step 3:** Commit `docs(flows): Kamera-Bericht fuer alle 20 Schritte`.
- [ ] **Step 4:** Tim berichten: wie viele Schritte jetzt zählen bzw. Halten messen, welche auf der Uhr bleiben, was nur am iPhone prüfbar ist. Push, PR und Prod-Schritte nur auf sein Wort.
