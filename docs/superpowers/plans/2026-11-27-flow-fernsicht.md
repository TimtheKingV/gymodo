# Flow-Fernsicht Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Der Flow-Lauf der Member-App ist aus zwei bis drei Metern lesbar, zeigt in jeder Arbeitsphase das eigene Kamerabild mit Strichfigur und kommt ohne Knöpfe aus; die Uhr ist der einzige Bedienpunkt.

**Architecture:** Die Entscheidung „was zeigt diese Phase“ wandert in einen reinen Plan (`FlowSeitenPlan`), der die bisherige `FlowVideoSeite` ersetzt. `FlowKameraModell` bekommt neben „zählen“ den Betrieb „nur Bild“. Die Ansichten werden auf einen gemeinsamen Vollbild-Aufbau (`FlowFernSchritt`) umgestellt: Hintergrund, Kopfzeile mit Uhr, dunkles Feld unten.

**Tech Stack:** Swift 6, SwiftUI, Swift Testing, Package `Koerperbild`, xcodegen.

**Spec:** `docs/superpowers/specs/2026-11-27-flow-fernsicht-design.md`. Entwürfe: https://claude.ai/artifact/3355NFDL1X8V78rT5paz9W (Artboards „Übung A – Bild voll“, „Übung ohne Zählung“, „Pause A – Video voll“, „Uhr angetippt“).

## Global Constraints

- Arbeitsbereich: eigener Worktree `.claude/worktrees/flow-fernsicht`, Zweig `claude/flow-fernsicht`, von `origin/master` (enthält PR #119). Nie im Hauptordner bauen.
- `Config.xcconfig` fehlt im Worktree: einmalig aus dem Hauptordner `apps/ios-member/Config.xcconfig` kopieren, nicht committen. Nach jeder neuen Datei: `cd apps/ios-member && xcodegen generate`.
- Tests: App `cd apps/ios-member && xcodebuild -scheme FitnessMember -destination "platform=iOS Simulator,name=iPhone 17 Pro" test -only-testing:FitnessMemberTests/<Suite> 2>&1 | tail -30`.
- Die Platte ist knapp: vor jedem Build und vollem Testlauf `df -h /` prüfen; unter 5 GB frei erst Tim fragen.
- Keine Prod-Schritte, keine Migration, keine API-Änderung. Nur `apps/ios-member`.
- Die Flow-Uhr (`FlowLauf`) wartet nie auf die Kamera. Kein Kamerafehler hält den Lauf an.
- Kein Text unter 20 pt trägt eine Information, die man während der Übung braucht.
- Farben, Abstände, Radien nur aus `DesignSystem`; neue Schriftgrößen nur als benannte Rollen in `DesignSystem.Typography`.
- Feste Texte, wörtlich: `PAUSE`, `START`, `ALS NÄCHSTES`, `ANGEHALTEN`, `Weiter`, `Flow beenden`, Schrittzähler `3 / 20`, Hinweis `Kamera sieht dich gerade nicht`, Ansage der Uhr `Restzeit 0:27, anhalten`.
- Kamera im Flow nur, wenn der Flow mindestens einen Zählschritt hat und das Aufstellen bestanden ist (wie bisher). Zählung bleibt Debug (Testprofile).
- Commits deutsch im Stil des Repos (`feat(flows): …`), mit `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Review Focus

1. **Kamera fällt in einem Nur-Bild-Schritt aus:** Die Uhr läuft weiter, es erscheint kein Hinweis, der nächste Schritt versucht es neu. → Test in Task 2.
2. **Schritt ohne Übung mitten im Kamera-Flow:** keine Kamera, Ring mit neuer Uhr, kein Absturz bei `exerciseId == nil`. → Tests in Task 1 und 2.
3. **Dauer 0 oder Rest über Dauer:** Der Zeitbalken bleibt in 0…1, keine Division durch null (`workS == 0`, `restS == 0`). → Test in Task 1.
4. **Lange Namen** („Kniebeuge mit Bodenberührung“, „Rückenstrecken – liegend“): höchstens zwei Zeilen, dann verkleinern, nie abschneiden. → Vorschau und Bildschirmfoto in Task 4 und 6.
5. **App geht in den Hintergrund, während das Blatt offen ist:** Der Lauf bleibt angehalten, nach der Rückkehr steht das Blatt noch, „Weiter“ setzt fort. → Handprüfung in Task 6.

---

### Task 0: Arbeitsbereich

**Files:**
- Create: `docs/superpowers/specs/2026-11-27-flow-fernsicht-design.md`, `docs/superpowers/plans/2026-11-27-flow-fernsicht.md` (aus dem Hauptordner kopieren)

- [ ] **Step 1:** Worktree und Zweig anlegen (superpowers:using-git-worktrees), Basis `origin/master`.
- [ ] **Step 2:** Spec und Plan aus dem Hauptordner in den Worktree kopieren, `Config.xcconfig` kopieren (nicht stagen), `xcodegen generate`.
- [ ] **Step 3:** Ausgangslage prüfen: `-only-testing:FitnessMemberTests/FlowKameraModellTests` und `FlowAnzeigeTests` → grün.
- [ ] **Step 4:** Commit `docs(flows): Design und Plan Fernsicht`.

### Task 1: Reiner Seitenplan

**Files:**
- Create: `apps/ios-member/FitnessMember/Flows/FlowSeite.swift`
- Modify: `apps/ios-member/FitnessMember/Flows/FlowVideoPlan.swift` (`FlowVideoSeite` und `FlowVideoPlan.seite` entfernen; `FlowPhase`, `benoetigteSchritte`, `FlowVideoStand` bleiben)
- Test: `apps/ios-member/FitnessMemberTests/FlowSeiteTests.swift`; die Tests der alten `seite` (in `FlowAnzeigeTests.swift` suchen) dorthin umziehen oder löschen

**Interfaces:**
- Consumes: `FlowZustand`, `FlowSchritt`, `FlowSchrittAnsicht`, `KameraStart`, `Kameraprofil.blickzeile`, `FlowAblauf.countdownS`.
- Produces:

```swift
/// Was der Hauptbereich der Phase zeigt.
enum FlowFlaeche: Equatable {
    case kameraZaehlt(KameraStart)   // Livebild, Zahl und Welle
    case kameraBild(exerciseId: String) // Livebild, kleines Video
    case video(exerciseId: String)   // Video ueber den ganzen Bildschirm
    case ring
}

struct FlowSeite: Equatable {
    let schrittIndex: Int
    let flaeche: FlowFlaeche
    /// "PAUSE" oder "START"; nil in der Arbeitsphase.
    let pille: String?
    /// "3 / 20"; nur in der Arbeitsphase.
    let zaehler: String?
    let restS: Int
    /// 0...1, Anteil der Restzeit an der Phasendauer.
    let anteil: Double
    let name: String
    /// Pause und Countdown: "ALS NÄCHSTES" ueber dem Namen.
    let alsNaechstes: Bool
    /// Nur Pause/Countdown vor einem Zaehlschritt mit Kamera.
    let blickzeile: String?
}

enum FlowSeitenPlan {
    /// nil im Zustand `fertig` oder ohne Schritte.
    static func seite(zustand: FlowZustand, schritte: [FlowSchritt],
                      ansichten: [FlowSchrittAnsicht], mitKamera: Bool) -> FlowSeite?
}
```

Regeln, die die Tests festlegen (`ansichten` sind die Ansichten **mit** Kamera, also `uebungen.ansicht($0, mitKamera: true)`):

| Zustand | Ansicht des Schritts | `mitKamera` | `flaeche` |
|---|---|---|---|
| arbeit | `.kamera(start)` | true | `.kameraZaehlt(start)` |
| arbeit | `.video(id)` | true | `.kameraBild(exerciseId: id)` |
| arbeit | `.kamera(start)` / `.video(id)` | false | `.video(exerciseId:)` (bei `.kamera` die `start.exerciseId`) |
| pause, countdown | `.kamera` / `.video` | egal | `.video(exerciseId:)` des kommenden Schritts |
| jeder | `.ring` | egal | `.ring` |

- `pille`: Countdown `START`, Pause `PAUSE`, Arbeit nil. `zaehler`: nur Arbeit, `"\(i + 1) / \(schritte.count)"`.
- `anteil`: Countdown `rest / FlowAblauf.countdownS`, Arbeit `rest / workS`, Pause `rest / restS` des Schritts davor; auf 0…1 begrenzt, Nenner 0 → 0.
- `name`: Arbeit der laufende, Pause/Countdown der kommende Schritt. `alsNaechstes`: Pause und Countdown.
- `blickzeile`: nur Pause/Countdown, nur `mitKamera == true` und Ansicht `.kamera(start)` → `start.vorgabe.profil.blickzeile`.
- Index über dem letzten Schritt wird wie bisher auf den letzten geklemmt.

- [ ] **Step 1: Tests schreiben** (`FlowSeiteTests`, Swift Testing), Testflow wie in `FlowKameraModellTests` (0 Kniebeuge mit Kamera, 1 Plank Video, 4 ohne Verweis), je ein Test:
  - `arbeitZaehlschrittMitKamera`: `.arbeit(0, 27)` → `flaeche == .kameraZaehlt(start)`, `zaehler == "1 / 5"`, `pille == nil`, `anteil == 27.0 / 40`, `blickzeile == nil`.
  - `arbeitVideoschrittMitKameraZeigtBild`: `.arbeit(1, 10)` → `.kameraBild(exerciseId: "video")`.
  - `arbeitOhneKameraZeigtVideo`: `mitKamera: false`, `.arbeit(0, 27)` → `.video(exerciseId: "knie")`.
  - `pauseZeigtKommendesVideoMitBlickzeile`: `.pause(2, 14)` → `.video(exerciseId: "knie")`, `pille == "PAUSE"`, `alsNaechstes`, `name == "Kniebeuge"`, `anteil == 14.0 / 20`, `blickzeile == "Stell dich seitlich zur Kamera"`.
  - `pauseOhneKameraOhneBlickzeile`: wie eben mit `mitKamera: false` → `blickzeile == nil`.
  - `countdownHeisstStart`: `.countdown(3)` → `pille == "START"`, `schrittIndex == 0`, `anteil == 3.0 / Double(FlowAblauf.countdownS)`.
  - `schrittOhneUebungBleibtRing`: `.arbeit(4, 5)` → `.ring`.
  - `anteilBleibtImBereich`: Schritt mit `workS: 0` → `anteil == 0`; `rest` größer als Dauer → `anteil == 1`.
  - `fertigUndLeerSindNil`.
- [ ] **Step 2:** `-only-testing:FitnessMemberTests/FlowSeiteTests` → rot (Typ fehlt).
- [ ] **Step 3:** `FlowSeite.swift` umsetzen; alte `FlowVideoSeite`/`FlowVideoPlan.seite` samt ihrer Tests entfernen. `FlowLaufView` und `FlowKameraSchrittLive` brechen dadurch; bis Task 5 mit dem kleinsten Eingriff am Bauen halten (alte Aufrufe auf `FlowSeitenPlan.seite` umbiegen, Aussehen egal).
- [ ] **Step 4:** `FlowSeiteTests`, `FlowAnzeigeTests` → grün.
- [ ] **Step 5:** Commit `feat(flows): Seitenplan fuer die Fernsicht`.

### Task 2: Kamera läuft auch ohne Zählung

**Files:**
- Modify: `apps/ios-member/FitnessMember/Flows/FlowKameraModell.swift`
- Test: `apps/ios-member/FitnessMemberTests/FlowKameraModellTests.swift`

**Interfaces:**
- Produces:

```swift
enum FlowKameraArt: Equatable { case keine, bild, zaehlen }

enum FlowKameraSoll: Equatable { case aus, vorlauf(Int), bild(Int), zaehlen(Int) } // bild ist neu

extension FlowKameraPlan {
    /// .kamera -> .zaehlen, .video -> .bild, .ring -> .keine
    static func art(_ ansicht: FlowSchrittAnsicht) -> FlowKameraArt
    static func soll(_ zustand: FlowZustand, art: (Int) -> FlowKameraArt) -> FlowKameraSoll // ersetzt kameraSchritt:
}
```

- `FlowKameraModell`: öffentliche Fläche unverändert (`mitKamera`, `zaehler`, `letztesSkelett`, `ziel`, `hinweis`, `gezaehlt`, `folge`, …). `hatKameraSchritt` heißt weiter „mindestens ein Zählschritt“.

Verhalten:
- `soll`: Vorlauf (Countdown/Pause, Rest ≤ `vorlaufS`) vor jedem Schritt mit Art `.bild` oder `.zaehlen`; Arbeit → `.zaehlen(i)`, `.bild(i)` oder `.aus`.
- Nur-Bild-Schritt: Kamera an, `letztesSkelett` folgt den Bildern, **kein** `FlowZaehler`, kein Leerlauf-Takt, kein Eintrag in `gezaehlt`, `hinweis` bleibt nil, auch wenn die Kamera scheitert.
- Der `KameraStart` eines Nur-Bild-Schritts: wie `aufstellStart()` gebaut, aber mit `exerciseId` und `name` des Schritts und `vorgabe: aufstellVorgabe` (Ganzkörper stehend). So bekommt jede Übung ihre eigene Quelle wie bisher.
- Wechsel Zählschritt → Nur-Bild-Schritt schließt die Zählung ab (`schrittAbschliessen`), wie heute beim Wechsel auf `.aus`.

- [ ] **Step 1: Tests schreiben** in `FlowKameraModellTests` (Aufbau und `TestBildquelle` wie die bestehenden Tests):
  - `planArtAusAnsicht`: die drei Zuordnungen.
  - `sollBildInDerArbeitsphase`: Art `.bild` für Schritt 1 → `.arbeit(1, 30)` ergibt `.bild(1)`, `.pause(1, 5)` ergibt `.vorlauf(1)`, `.pause(1, 6)` ergibt `.aus`; Art `.keine` → `.aus`.
  - `nurBildSchrittLaeuftOhneZaehler`: nach bestandenem Aufstellen `folge(.arbeit(1, 40))`, Bild einspeisen → Quelle läuft, `letztesSkelett != nil`, `zaehler == nil`, `leerlaufLaeuft == false`; danach `folge(.pause(2, 20))` → `gezaehlt[1] == nil`.
  - `nurBildSchrittOhneHinweisBeiAusfall`: Quelle wirft beim Start in Schritt 1 → `hinweis == nil`; in Schritt 2 (Zählschritt) startet die Kamera wieder.
  - `schrittOhneUebungBleibtAus`: `folge(.arbeit(4, 10))` → Quelle gestoppt.
  - `ohneKameraBleibtAllesAus`: nach `ohneKameraStarten()` startet auch in Schritt 1 keine Quelle.
  - Bestehende Tests, die `kameraSchritt:` nutzen, auf `art:` umstellen; ihr Verhalten bleibt.
- [ ] **Step 2:** `-only-testing:FitnessMemberTests/FlowKameraModellTests` → rot.
- [ ] **Step 3:** Umsetzen.
- [ ] **Step 4:** `FlowKameraModellTests` → grün.
- [ ] **Step 5:** Commit `feat(kamera): Flow-Kamera laeuft in Schritten ohne Zaehlung als Bild`.

### Task 3: Bausteine und Schriftrollen

**Files:**
- Modify: `apps/ios-member/FitnessMember/DesignSystem/DesignSystem.swift`, `docs/superpowers/specs/2026-08-30-designsystem.md` (Rollen nachtragen)
- Create: `apps/ios-member/FitnessMember/Screens/Flows/FlowUhrKnopf.swift`, `.../FlowZeitbalken.swift`, `.../FlowAngehaltenBlatt.swift`
- Delete: `apps/ios-member/FitnessMember/Screens/Flows/FlowZeitPille.swift` (nach Task 5 ohne Aufrufer; hier schon entfernen, wenn es baut, sonst in Task 5)

**Interfaces:**
- Produces:

```swift
extension DesignSystem.Typography {
    static let fernZahl       // 136 Black, monospacedDigit  (Wiederholungen)
    static let fernUhrGross   // 96 Black, monospacedDigit   (Blatt)
    static let fernNameGross  // 44 Black                    (Pause)
    static let fernName       // 34 Black                    (Uebung)
    static let fernKnopf      // 30 Black                    (Weiter)
    static let fernZaehler    // 26 Heavy, monospacedDigit   ("3 / 20", "PAUSE"-Pille 28 -> dieselbe Rolle)
    static let fernHinweis    // 24 Heavy                    (Blickzeile, Hinweis, "Flow beenden")
    static let fernLabel      // 20 Heavy, Tracking 2 am Aufrufer ("ALS NÄCHSTES", "ANGEHALTEN")
}
// Die Uhr nutzt die bestehende Rolle `wertHeld` (64 Black, monospacedDigit).

struct FlowUhrKnopf: View { let restS: Int; let aktion: () -> Void }
struct FlowZeitbalken: View { let anteil: Double }   // 16 pt hoch, Spur `line`, Fuellung `accent`, Kapselform
struct FlowAngehaltenBlatt: View {
    let restS: Int
    /// "Jumping Jacks · 3 / 20"; in Pause und Countdown nur der Name.
    let zeile: String
    let beiWeiter: () -> Void
    let beiBeenden: () -> Void
}
```

- `FlowUhrKnopf`: Kapsel `bg` mit 82 % Deckkraft, `pause.fill` in `accent`, daneben `FlowAnzeige.uhrKurz(restS)` in `wertHeld`; ein einziger `Button`, `accessibilityLabel("Restzeit \(uhr), anhalten")`.
- `FlowZeitbalken`: Breite folgt `anteil` mit `.animation(.linear(duration: 0.25), value: anteil)`; `accessibilityHidden(true)` (die Uhr sagt die Zeit an).
- `FlowAngehaltenBlatt`: Inhalt und Maße wie Artboard „Uhr angetippt“: `ANGEHALTEN` (`fernLabel`, `accent`), Uhr (`fernUhrGross`), Zeile (`fernHinweis`, `textMuted`), Knopf `Weiter` mit `play.fill` (Fläche `accent`, Schrift `onAccent`, 84 pt hoch, Radius 20), Knopf `Flow beenden` (2 pt Umriss `danger`, 68 pt hoch).

- [ ] **Step 1:** Rollen und die drei Ansichten schreiben, je mit `#Preview` (Blatt zusätzlich mit dem langen Namen „Kniebeuge mit Bodenberührung · 15 / 20“).
- [ ] **Step 2:** `xcodegen generate`, Bauen: `xcodebuild -scheme FitnessMember -destination "platform=iOS Simulator,name=iPhone 17 Pro" build 2>&1 | tail -15` → `BUILD SUCCEEDED`.
- [ ] **Step 3:** Rollen im Designsystem-Dokument nachtragen (Abschnitt Typografie, eine Zeile je Rolle, Verweis auf dieses Design).
- [ ] **Step 4:** Commit `feat(design): Fernsicht-Rollen, Uhrknopf, Zeitbalken, Angehalten-Blatt`.

### Task 4: Der Vollbild-Aufbau

**Files:**
- Create: `apps/ios-member/FitnessMember/Screens/Flows/FlowFernSchritt.swift`
- Modify: `apps/ios-member/FitnessMember/Screens/Flows/FlowKameraSchritt.swift` (`FlowKameraAnzeige` bleibt; `FlowKameraSchritt` und `FlowKameraSchrittLive` entfallen)
- Delete: `apps/ios-member/FitnessMember/Screens/Flows/FlowVideoSchritt.swift`

**Interfaces:**
- Consumes: `FlowSeite`, `FlowFlaeche` (Task 1); `FlowUhrKnopf`, `FlowZeitbalken`, Rollen (Task 3); `FlowKameraModell` (`ziel`, `letztesSkelett`, `zaehler`, `hinweis`); `KameraBildflaeche`, `Wellenband`, `Schleifenvideo(asset:ganz:)`, `FlowRing`.
- Produces:

```swift
/// Eine Phase des Flow-Laufs im Fernsicht-Aufbau. Reine Ansicht.
struct FlowFernSchritt: View {
    let seite: FlowSeite
    /// Livebild; nil ohne Kamera.
    let kamera: FlowKameraModell?
    /// Das Video der Flaeche (gross) bzw. das kleine Video im Nur-Bild-Schritt; nil: fehlt (noch).
    let video: AVAsset?
    /// Ersatz, wenn `flaeche == .ring` oder das grosse Video fehlt.
    let ring: FlowRing
    let beiUhr: () -> Void
}
```

Aufbau (ein `ZStack`, randlos; Kopf und Feld halten die Safe Area ein):

- **Hintergrund** nach `seite.flaeche`: `.kameraZaehlt` / `.kameraBild` → `KameraBildflaeche(ziel:skelett:profil:dezent: false, mitRahmen: false)`, Profil bei `.kameraZaehlt` aus dem Start, sonst `.ganzkoerperStehend`. `.video` → `Schleifenvideo(asset:, ganz: true)` auf `surfaceRaised` über die ganze Fläche; ohne Asset der `ring` mittig. `.ring` → `ring` mittig auf `bg`.
- **Kopf:** links `seite.pille` als Kapsel in `accent` mit Schrift `onAccent`, sonst `seite.zaehler` als Kapsel `bg` 78 %, beide in `fernZaehler`; rechts `FlowUhrKnopf`.
- **Feld unten** (`bg` mit 86 % Deckkraft, Innenabstand 20/18, unten Safe Area): zuerst `FlowZeitbalken(anteil: seite.anteil)`, dann je Fläche:
  - `.kameraZaehlt`: Name (`fernName`, Versalien), darunter `HStack`: Wiederholungen (`fernZahl`, `accent`, Ansage „n Wiederholungen“) und `Wellenband` (Höhe 100, Parameter wie bisher in `FlowKameraSchritt`).
  - `.kameraBild`: `HStack`: kleines Video 104 × 138 (Radius `haupt`, `surfaceRaised`; ohne Asset entfällt es) und Name (`fernNameGross`).
  - Pause/Countdown (`seite.alsNaechstes`): `ALS NÄCHSTES` (`fernLabel`, `accent`), Name (`fernNameGross`), bei `seite.blickzeile != nil` eine Zeile mit `camera` (SF Symbol, `accent`) und dem Text in `fernHinweis`.
  - sonst (Video oder Ring in der Arbeitsphase): Name (`fernName`).
- Namen: `.lineLimit(2)`, `.minimumScaleFactor(0.6)`, linksbündig, Versalien über `.textCase(.uppercase)`.
- Hinweis `kamera?.hinweis` (nur bei `.kameraZaehlt`): direkt über dem Feld, `fernHinweis`, `warn`, auf Kapsel `bg` 82 %.
- Kein Beschreibungstext, kein „Als Nächstes: …“ in der Arbeitsphase.
- Wechselt nur die Phase und nicht das Video (Pause → Arbeit ohne Kamera), darf sich das Video nicht neu aufbauen: der Hintergrund behält dieselbe View-Identität (`.id(exerciseId)` am Video).

- [ ] **Step 1:** `FlowFernSchritt` schreiben, alte Schritt-Ansichten entfernen; `FlowLaufView` vorläufig auf `FlowFernSchritt` umbiegen, damit es baut (endgültig in Task 5).
- [ ] **Step 2:** `#Preview` je Fall mit `kamera: nil` und `KameraVorschau.skelett()` als Ersatzfläche, wo nötig: Zählschritt, Nur-Bild, Pause mit Blickzeile, Pause ohne, Video-Arbeit, Ring; dazu je eine mit „Kniebeuge mit Bodenberührung“ und eine auf iPhone SE (`.previewDevice` bzw. feste Rahmenhöhe 667).
- [ ] **Step 3:** `xcodegen generate`, Bauen → `BUILD SUCCEEDED`; Flow-Suiten (`FlowSeiteTests`, `FlowKameraModellTests`, `FlowAnzeigeTests`) → grün.
- [ ] **Step 4:** Commit `feat(flows): Vollbild-Aufbau fuer Uebung und Pause`.

### Task 5: Lauf verdrahten, Knöpfe weg, Blatt hinter der Uhr

**Files:**
- Modify: `apps/ios-member/FitnessMember/Screens/Flows/FlowLaufView.swift`
- Modify: `apps/ios-member/FitnessMember/Screens/Flows/FlowListeView.swift` (`FlowAnzeige`: neue reine Funktion, `pausenzeile` entfernen, wenn ohne Aufrufer)
- Test: `apps/ios-member/FitnessMemberTests/FlowAnzeigeTests.swift`

**Interfaces:**
- Consumes: alles aus Task 1–4.
- Produces: `FlowAnzeige.angehaltenZeile(seite: FlowSeite) -> String` – Arbeit: `"\(name) · \(zaehler)"`, sonst nur `name`.

Verhalten in `FlowLaufView`:
- `laufInhalt`: für jeden Zustand außer `.fertig` genau ein `FlowFernSchritt` aus `FlowSeitenPlan.seite(zustand:schritte:ansichten: ansichtenMitKamera, mitKamera: kamera.mitKamera)`. `kamera:` nur bei Kamera-Flächen, sonst nil. `video:` aus `videoStand.asset(fuer:in:)` für die `exerciseId` der Fläche. `ring:` wie bisher `phasenRing`.
- `ansichtenOhneKamera`, `videoSeite`, `kameraSeite`, `videoInhalt`, `inhalt` (bis auf `.fertig`) und `knoepfe` (bis auf „Fertig“) entfallen. Der Fertig-Bildschirm bleibt unverändert.
- `videosLaden`: lädt weiter den gezeigten und den folgenden Schritt; jetzt auch für Kamera-Schritte (kleines Video, Pausenvideo). `FlowVideoStand.fehlende` bekommt `ansichtenMitKamera`.
- Uhr angetippt: `lauf.pausieren()`, `angehalten = true`. `@State angehalten` ersetzt `rueckfrage` und `warPausiert`; der `confirmationDialog` entfällt.
- `.sheet(isPresented: $angehalten)` mit `FlowAngehaltenBlatt`, `.presentationDetents([.height(…)])` passend zum Inhalt, `presentationDragIndicator(.visible)`, Hintergrund `surface`.
  - `beiWeiter`: `angehalten = false`.
  - `beiBeenden`: `kamera.schliessen()`, `abschliessen(lauf.abbrechen())`, `dismiss()` – ohne weitere Rückfrage.
  - `.onChange(of: angehalten)`: wird es `false` und ist `beendet == false` → `lauf.fortsetzen()`. Damit heißt auch Herunterziehen „Weiter“.
- Kamera und Szene: `folge(_:pausiert:)` und `szeneGewechselt` bleiben, wie sie sind.

- [ ] **Step 1: Test** `angehaltenZeileArbeitUndPause` in `FlowAnzeigeTests`: Arbeit → `"Jumping Jacks · 3 / 20"`, Pause → `"Jumping Jacks"`.
- [ ] **Step 2:** `FlowAnzeigeTests` → rot.
- [ ] **Step 3:** `angehaltenZeile` und die Verdrahtung umsetzen; toten Code entfernen (`FlowZeitPille`, `FlowAnzeige.pausenzeile`, `FlowVideoSchritt`-Reste), `xcodegen generate`.
- [ ] **Step 4:** Alle Flow-Suiten: `FlowAblaufTests`, `FlowLaufTests`, `FlowSeiteTests`, `FlowKameraModellTests`, `FlowAnzeigeTests`, `FlowUebungenTests`, `FlowStoreTests` → grün.
- [ ] **Step 5:** Commit `feat(flows): Lauf im Fernsicht-Aufbau, Uhr oeffnet das Angehalten-Blatt`.

### Task 6: Sichtprüfung und Abschluss

**Files:** keine neuen; Korrekturen in den Dateien aus Task 3–5.

- [ ] **Step 1:** `df -h /` prüfen. Ganze Testläufe: App-Tests komplett (`xcodebuild … test`), `swift test` in `Packages/Koerperbild`. Ausgabe im Bericht an Tim zitieren.
- [ ] **Step 2:** Debug-Build im Simulator (iPhone 17 Pro) mit `-kameraAbspielen <Repo-Wurzel>` und eingeschalteten Kamera-Testprofilen, Anmeldung mit dem Testaccount (Memory `reference_testaccount-member-app`). HIIT-Flow starten und je ein Bildschirmfoto machen: Countdown, Schritt 1 (ohne Zählung), Pause vor Schritt 3, Schritt 3 (Zählung), Blatt hinter der Uhr, Schritt 15 („Squat mit Händen zum Boden“, langer Name). Jedes Foto gegen sein Artboard halten; Abweichungen beheben.
- [ ] **Step 3:** Dasselbe für Schritt 3 und die Pause auf dem kleinsten unterstützten iPhone im Simulator: nichts abgeschnitten, Uhr und Zahl vollständig.
- [ ] **Step 4:** Von Hand: Uhr antippen → Zeit steht; Blatt herunterziehen → Zeit läuft; Uhr antippen, App in den Hintergrund und zurück → Blatt steht, Zeit steht, „Weiter“ läuft; „Flow beenden“ → zurück in der Detailansicht, kein zweiter Dialog. „Ohne Kamera starten“ → Arbeitsphase zeigt das Video groß mit Uhr und Balken.
- [ ] **Step 5:** Korrekturen committen (`fix(flows): …`). Bericht an Tim: was die Fotos zeigen, was nicht prüfbar war (echte Frontkamera, Lesbarkeit aus drei Metern). PR, signierter Build aufs iPhone und Merge erst auf Tims Wort.
