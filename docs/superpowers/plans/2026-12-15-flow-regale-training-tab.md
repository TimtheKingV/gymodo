# Flow-Regale und einheitlicher Training-Tab – Umsetzungsplan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Die Flow-Übersicht zeigt Regale je Kategorie mit Bildkarten und einer Filterzeile; der Training-Tab benutzt eine Zeilenform und zeigt Flows als Regal; jeder Flow bekommt ein Vorschaubild.

**Architecture:** Kategorien, Regale und Filter sind reine Logik in `Flows/` (testbar ohne Oberfläche). Eine Karte (`FlowKarte`) und ein Regal (`FlowRegalView`) werden von Übersicht und Training-Tab geteilt. Bilder entstehen einmalig per Werkzeug aus den Katalogvideos, liegen in der Medienablage und kommen als Pfad plus signierte Adresse am Flow.

**Tech Stack:** SwiftUI, Swift Testing (`@Test`, `#expect`), TypeScript, vitest, Supabase (Postgres, Storage), ffmpeg.

**Spec:** `docs/superpowers/specs/2026-12-15-flow-regale-training-tab-design.md`

## Global Constraints

- Basis ist `origin/master`, nicht der Hauptordner (alter Branch). Arbeit in einem Worktree; je Etappe ein Branch `claude/flow-regale-<n>` und ein PR.
- Nur Tokens aus `DesignSystem` (Farben, Abstände, Radien, Schriften); keine neuen Hex-Werte.
- „Training starten“ bleibt die einzige Akzentfläche im Training-Tab. Akzentton sonst nur an Level-Balken und am aktiven Chip „Mein Equipment“.
- Kategorien und Reihenfolge der Regale: Ganzkörper, Beine und Po, Bauch und Core, Oberkörper, Cardio und HIIT. Texte ohne „&“.
- Level-Balken: 1 Einsteiger, 2 Mittel, 3 Fortgeschritten. VoiceOver liest das Wort.
- Bildformat: quadratisch 640 px, JPEG, nicht vergrößert.
- Flow-Detail, Flow-Lauf, Kamera, Plan-Tab und Home bleiben unberührt.
- Migration und Upload auf Prod nur nach Tims ausdrücklicher Freigabe (Task 9).
- iOS-Tests laufen nicht in CI: jede Task lässt sie lokal laufen.
- iOS-Testbefehl (im Folgenden „iOS-Test `<Suite>`“):
  `xcodebuild test -project apps/ios-member/FitnessMember.xcodeproj -scheme FitnessMember -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:FitnessMemberTests/<Suite>`
  (neue Dateien vorher mit `xcodegen generate` in `apps/ios-member` ins Projekt holen).
- Commits auf Deutsch im Stil des Repos (`feat(flows): …`), mit der Zeile `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Review Focus

1. Flow ohne `art` (alte API): steht im Regal „Weitere“, verschwindet bei jedem gesetzten Filter, bricht nichts. → Test in Task 1 und 2.
2. Filter leert alle Regale: Text „Kein Flow passt zu deinem Filter.“ und „Filter zurücksetzen“ setzt auch das gemerkte Equipment zurück. → Speichertest in Task 2, Sichtprüfung in Task 4.
3. Gemerktes Equipment enthält einen unbekannten oder veralteten Wert: wird beim Lesen verworfen, kein Absturz, kein leerer Screen. → Test in Task 2.
4. Flows im Training-Tab nicht geladen (kein Netz, erster Start): der Abschnitt zeigt die Einstiegszeile statt eines leeren Regals. → Test in Task 5.
5. Bild fehlt, Adresse abgelaufen oder kein Netz: Platzhalter mit Kategoriesymbol; ein einmal geladenes Bild erscheint auch ohne Netz. → Test in Task 8.

---

## Etappe 1 – Übersicht ohne Bilder

### Task 1: Kategorien und Regale

**Files:**
- Create: `apps/ios-member/FitnessMember/Flows/FlowKategorie.swift`
- Test: `apps/ios-member/FitnessMemberTests/FlowKategorieTests.swift`

**Interfaces:**
- Produces:
  ```swift
  enum FlowKategorie: String, CaseIterable, Hashable {
      case ganzkoerper, beinePo, bauchCore, oberkoerper, cardioHiit, mobility
      var titel: String      // "Ganzkörper", "Beine und Po", "Bauch und Core", "Oberkörper", "Cardio und HIIT", "Mobility"
      var symbol: String     // SF-Symbol-Name für den Platzhalter
      static func von(art: String?, fokus: [String]) -> FlowKategorie?   // nil ohne oder mit unbekannter Art
      static func von(_ flow: Flow) -> FlowKategorie?
  }
  struct FlowRegal: Equatable, Identifiable {
      let kategorie: FlowKategorie?   // nil = "Weitere"
      var titel: String
      let flows: [Flow]
      var id: String
  }
  enum FlowRegale {
      static let mindestgroesse = 3
      /// Kategorien, die ein eigenes Regal bekommen; gezählt über ALLE Flows, nicht die gefilterten.
      static func eigene(_ flows: [Flow]) -> [FlowKategorie]
      /// Regale in Screen-Reihenfolge, leere weggelassen, "Weitere" zuletzt.
      static func bauen(_ flows: [Flow], gefiltert: [Flow]) -> [FlowRegal]
      /// Level (Einsteiger, Mittel, Fortgeschritten, ohne), dann Dauer, dann Titel.
      static func sortiert(_ flows: [Flow]) -> [Flow]
  }
  ```
- Zuordnung in dieser Reihenfolge: `cardio`/`hiit` → `cardioHiit`; `mobility` → `mobility`; `core` oder erster Fokus `bauch` → `bauchCore`; erster Fokus `po`/`beine` → `beinePo`; erster Fokus `brust`/`ruecken`/`schultern`/`arme` → `oberkoerper`; sonst mit Art → `ganzkoerper`.
- Eine Kategorie unter `mindestgroesse` wandert nach `ganzkoerper`.

- [ ] **Step 1: Tests schreiben**

  ```swift
  @Test func zuordnungNachRegel() {
      #expect(FlowKategorie.von(art: "hiit", fokus: ["beine"]) == .cardioHiit)
      #expect(FlowKategorie.von(art: "kraft", fokus: ["bauch", "ruecken"]) == .bauchCore)
      #expect(FlowKategorie.von(art: "core", fokus: ["brust", "bauch"]) == .bauchCore)
      #expect(FlowKategorie.von(art: "kraft", fokus: ["po", "ruecken"]) == .beinePo)
      #expect(FlowKategorie.von(art: "kraft", fokus: ["schultern"]) == .oberkoerper)
      #expect(FlowKategorie.von(art: "kraft", fokus: []) == .ganzkoerper)
      #expect(FlowKategorie.von(art: nil, fokus: ["beine"]) == nil)
      #expect(FlowKategorie.von(art: "yoga", fokus: []) == nil)
  }
  @Test func alleFlowDateienLandenInGenauEinerKategorie()   // liest tools/flow-import/flows/*.json über #filePath;
      // erwartet 59 Dateien und die Zählung cardioHiit 9, mobility 1, bauchCore 13, beinePo 16, oberkoerper 11, ganzkoerper 9
  @Test func kleineKategorieWandertNachGanzkoerper()        // 1 Mobility-Flow + 3 Ganzkörper → ein Regal "Ganzkörper" mit 4
  @Test func regaleInScreenReihenfolgeUndLeereFehlen()      // Reihenfolge laut Global Constraints; gefiltert leer → Regal fehlt
  @Test func eigeneKategorienZaehlenUngefiltert()           // 3 Mobility gesamt, 1 gefiltert → Regal "Mobility" mit 1
  @Test func flowsOhneArtStehenInWeitere()                  // kategorie == nil, titel "Weitere", letztes Regal
  @Test func sortierungLevelDauerTitel()
  ```

- [ ] **Step 2:** iOS-Test `FlowKategorieTests` → FAIL (Typ fehlt).
- [ ] **Step 3:** `FlowKategorie.swift` nach den Signaturen oben schreiben.
- [ ] **Step 4:** iOS-Test `FlowKategorieTests` → PASS.
- [ ] **Step 5:** Commit `feat(flows): Kategorien und Regale`.

### Task 2: Filter mit Equipment-Mehrfachauswahl und Level

**Files:**
- Modify: `apps/ios-member/FitnessMember/Flows/FlowFilter.swift`
- Modify: `apps/ios-member/FitnessMemberTests/FlowFilterTests.swift`

**Interfaces:**
- Produces:
  ```swift
  enum EquipmentAuswahl: Equatable {
      case alle
      case nurOhne
      case geraete(Set<String>)                 // nie leer; leer wird zu .alle
      static let waehlbar = ["kurzhantel", "kettlebell", "miniband", "bank"]
      func passt(_ flow: Flow) -> Bool          // .geraete: flow.equipment ⊆ Auswahl; Flows ohne Art nur bei .alle
      var gespeichert: [String]                 // [] | ["ohne"] | Geräte sortiert
      init(gespeichert: [String])               // unbekannte Werte verwerfen; nur Unbekanntes → .alle
  }
  struct FlowFilter: Equatable {
      var equipment: EquipmentAuswahl = .alle
      var level: String? = nil                  // "einsteiger" | "mittel" | "fortgeschritten"
      var dauer: DauerWahl = .alle
      static let levelOptionen: [String?] = [nil, "einsteiger", "mittel", "fortgeschritten"]
      var istAktiv: Bool
      func passt(_ flow: Flow) -> Bool
      func filtern(_ flows: [Flow]) -> [Flow]
  }
  enum FlowEquipmentSpeicher {
      static let schluessel = "flows.equipment"
      static func lesen(_ defaults: UserDefaults = .standard) -> EquipmentAuswahl
      static func schreiben(_ wahl: EquipmentAuswahl, _ defaults: UserDefaults = .standard)
  }
  ```
- Entfällt: `EquipmentWahl`, `FlowFilter.art`, `FlowFilter.artOptionen`. `DauerWahl` und `zeigtLeiste` bleiben.

- [ ] **Step 1: Tests anpassen und ergänzen**

  ```swift
  @Test func geraeteAuswahlVerlangtTeilmenge() {
      let wahl = EquipmentAuswahl.geraete(["kurzhantel", "bank"])
      #expect(wahl.passt(flow(art: "kraft", equipment: ["kurzhantel", "bank"])))
      #expect(wahl.passt(flow(art: "kraft", equipment: [])))
      #expect(!wahl.passt(flow(art: "kraft", equipment: ["kurzhantel", "kettlebell"])))
      #expect(!wahl.passt(flow(art: nil, equipment: [])))
  }
  @Test func nurOhneTrifftNurEingeordneteFlowsOhneGeraet()
  @Test func levelFilterSchliesstFlowsOhneLevelAus()
  @Test func gespeichertHinUndZurueck()            // .alle ↔ [], .nurOhne ↔ ["ohne"], .geraete(["bank","kurzhantel"]) ↔ ["bank","kurzhantel"]
  @Test func unbekannteGespeicherteWerteWerdenVerworfen() {
      #expect(EquipmentAuswahl(gespeichert: ["langhantel"]) == .alle)
      #expect(EquipmentAuswahl(gespeichert: ["langhantel", "bank"]) == .geraete(["bank"]))
      #expect(EquipmentAuswahl(gespeichert: ["ohne", "bank"]) == .nurOhne)
  }
  @Test func speicherLiestUndSchreibt()            // eigene UserDefaults(suiteName:), danach entfernen
  @Test func jederFilterSchliesstFlowsOhneArtAus() // Equipment, Level und Dauer je einzeln gesetzt
  ```
  Die bestehenden Tests zu `art` und `EquipmentWahl` entfallen; die zu `DauerWahl` bleiben.

- [ ] **Step 2:** iOS-Test `FlowFilterTests` → FAIL.
- [ ] **Step 3:** `FlowFilter.swift` umbauen. Ein aktiver Filter schließt Flows ohne Art aus (Review Focus 1). Damit der Build grün bleibt, in `FlowListeView` die Chip-Reihen für Art und Equipment entfernen (die Dauer-Reihe bleibt bis Task 4); das ist ein Zwischenstand auf dem Branch, kein Auslieferungsstand.
- [ ] **Step 4:** iOS-Test `FlowFilterTests` → PASS; `xcodebuild build` → grün.
- [ ] **Step 5:** Commit `feat(flows): Filter mit Equipment-Auswahl und Level`.

### Task 3: Flow-Karte, Level-Balken, Regal

**Files:**
- Create: `apps/ios-member/FitnessMember/Screens/Flows/FlowKarte.swift`
- Create: `apps/ios-member/FitnessMember/Screens/Flows/FlowRegalView.swift`
- Modify: `apps/ios-member/FitnessMember/Screens/Flows/FlowListeView.swift` (nur `enum FlowAnzeige`)
- Modify: `apps/ios-member/FitnessMemberTests/FlowAnzeigeTests.swift`

**Interfaces:**
- Consumes: `FlowKategorie.von(_:)`, `FlowRegal` (Task 1).
- Produces:
  ```swift
  extension FlowAnzeige {
      static func levelStufe(_ level: String?) -> Int?        // 1, 2, 3; nil ohne Level
      static func kartenMeta(_ flow: Flow) -> String          // "Kraft · Kettlebell", "HIIT · ohne Gerät"; ohne Art ""
      static func gesprochen(_ flow: Flow) -> String          // "Titel, 12 min, Mittel, Kraft, Kettlebell"
  }
  struct FlowLevelBalken: View { let stufe: Int }
  struct FlowKarte: View {
      enum Form { case regal, liste }                         // regal: 150 pt breit, Bild oben; liste: volle Breite, Bild 96 pt links
      let flow: Flow
      var form: Form = .regal
  }
  struct FlowRegalView: View {
      let regal: FlowRegal
      let anzahlGesamt: Int                                   // für "Alle 16"
      let beiAlle: () -> Void
      let ziel: (Flow) -> FlowDetailView                      // NavigationLink-Ziel
  }
  ```
- `FlowKarte`: Bildfläche quadratisch in `surfaceRaised` mit `FlowKategorie.symbol` in `textFaint` (ohne Kategorie `play.fill`); Dauer (`FlowAnzeige.minuten`) als Pille in `bg` unten rechts auf dem Bild; Titel `uebungsname`, höchstens zwei Zeilen; Meta-Zeile 13 pt `textMuted` mit `FlowLevelBalken` davor. Fläche `surface`, Radius `card`. `.accessibilityElement(children: .ignore)` mit `gesprochen`.
- `FlowLevelBalken`: drei Kapseln 3 × 10 pt, gefüllt `accent`, leer `line`, `.accessibilityHidden(true)`.
- `FlowRegalView`: Überschrift `label` mit Tracking 1,5 (`titel.uppercased()`), rechts Knopf „Alle \(anzahlGesamt)“ 13 pt `textMuted` mit 44 pt Trefferfläche; darunter waagerechte `ScrollView` ohne Anzeiger, Abstand `s8`, Karten in `NavigationLink` mit `PressButtonStyle`. Das Regal ragt bis an den Bildschirmrand (Innenabstand 20 pt als `contentMargins`), damit die dritte Karte angeschnitten ist.

- [ ] **Step 1: Tests schreiben**

  ```swift
  @Test func levelStufen() {
      #expect(FlowAnzeige.levelStufe("einsteiger") == 1)
      #expect(FlowAnzeige.levelStufe("mittel") == 2)
      #expect(FlowAnzeige.levelStufe("fortgeschritten") == 3)
      #expect(FlowAnzeige.levelStufe(nil) == nil)
  }
  @Test func kartenMetaNenntArtUndGeraet()   // "Kraft · Kettlebell + Bank", "HIIT · ohne Gerät", ohne Art ""
  @Test func gesprochenNenntLevelAlsWort()   // enthält "Mittel", keine Balken
  ```

- [ ] **Step 2:** iOS-Test `FlowAnzeigeTests` → FAIL.
- [ ] **Step 3:** `FlowAnzeige` erweitern, `FlowKarte.swift` und `FlowRegalView.swift` schreiben; je eine `#Preview` mit drei Karten (Einsteiger, ohne Level, langer zweizeiliger Titel).
- [ ] **Step 4:** iOS-Test `FlowAnzeigeTests` → PASS.
- [ ] **Step 5:** Commit `feat(flows): Flow-Karte mit Level-Balken und Regal`.

### Task 4: Übersicht umbauen

**Files:**
- Modify: `apps/ios-member/FitnessMember/Screens/Flows/FlowListeView.swift` (`struct FlowListeView`)
- Create: `apps/ios-member/FitnessMember/Screens/Flows/FlowEquipmentBlatt.swift`

**Interfaces:**
- Consumes: Task 1 bis 3.
- Produces: `FlowListeView(start: FlowKategorie? = nil)` – `start` öffnet direkt die Liste einer Kategorie (für „Alle“ aus dem Training-Tab nicht nötig, dort `nil`).
  `struct FlowEquipmentBlatt: View { @Binding var wahl: EquipmentAuswahl }`

Aufbau von oben nach unten (Spec Abschnitt 6):
1. Großer Titel „FLOWS“ im Inhalt (`screentitel`, Tracking −1), Navigationsleiste ohne Titeltext.
2. Kategorie-Chips: „Alle“ plus `FlowRegale.eigene(store.flows)` in Screen-Reihenfolge; Zustand `@State var kategorie: FlowKategorie?`.
3. Filterzeile: Chip „Mein Equipment“ (öffnet `FlowEquipmentBlatt` als Sheet mit `.presentationDetents([.medium])`; aktiv, wenn `!= .alle`), `Menu`-Chips „Level“ und „Dauer“, die bei gesetztem Wert dessen Namen zeigen.
4. `kategorie == nil`: `FlowRegale.bauen(store.flows, gefiltert:)` als `FlowRegalView`; „Alle“ setzt `kategorie`.
   `kategorie != nil`: `FlowKarte(form: .liste)` für die sortierten Flows der Kategorie.
5. Leerzustände wie heute über `FlowListeInhalt`; „Filter zurücksetzen“ setzt `FlowFilter()` und schreibt `.alle` in den Speicher.

`FlowEquipmentBlatt`: oben Schalter „Nur ohne Gerät“, darunter vier Zeilen mit Haken (Kurzhantel, Kettlebell, Miniband, Bank), bei eingeschaltetem Schalter gedimmt und aus. Jede Änderung schreibt über `FlowEquipmentSpeicher`. Die Equipment-Wahl wird beim Erscheinen der Liste gelesen.

Ohne eingeordnete Flows (`!FlowFilter.zeigtLeiste`) entfallen Chips und Filterzeile; alle Flows stehen in „Weitere“.

- [ ] **Step 1:** `FlowListeView` und `FlowEquipmentBlatt` nach dem Aufbau schreiben; `xcodebuild build` → grün.
- [ ] **Step 2:** iOS-Tests `FlowKategorieTests`, `FlowFilterTests`, `FlowAnzeigeTests` → PASS.
- [ ] **Step 3:** Ganze iOS-Testsuite laufen lassen → PASS (kein anderer Test hing an `EquipmentWahl` oder `FlowFilter.art`).
- [ ] **Step 4: Sichtprüfung im Simulator** (Testaccount laut Memory `reference_testaccount-member-app`): Training → Flows. Prüfen und je einen Screenshot ablegen: Regale mit angeschnittener dritter Karte; Kategorie-Chip öffnet Liste; „Mein Equipment“ nur Kettlebell → Kurzhantel-Flows weg, Flows ohne Gerät da; „Nur ohne Gerät“; Level + Dauer so, dass nichts bleibt → Text und Zurücksetzen; App neu starten → Equipment-Wahl noch gesetzt; größte Schriftgröße (Dynamic Type XXXL) → Titel bricht um, nichts abgeschnitten.
- [ ] **Step 5:** Commit `feat(flows): Übersicht als Regale mit Filterzeile`; PR Etappe 1 öffnen.

---

## Etappe 2 – Training-Tab

### Task 5: Zeilenform und Flow-Regal im Training-Tab

**Files:**
- Create: `apps/ios-member/FitnessMember/Screens/Training/TrainingZeile.swift`
- Create: `apps/ios-member/FitnessMember/Screens/Flows/FlowsRegalBereich.swift`
- Create: `apps/ios-member/FitnessMember/Flows/FlowRegalAuswahl.swift`
- Delete: `apps/ios-member/FitnessMember/Screens/Flows/FlowsEinstiegZeile.swift`
- Modify: `apps/ios-member/FitnessMember/Screens/Training/TrainingAuswahlView.swift`
- Modify: `apps/ios-member/FitnessMember/Screens/Training/TrainingRootView.swift` (Stelle mit `FlowsEinstiegZeile()` über der Geräteliste)
- Test: `apps/ios-member/FitnessMemberTests/FlowRegalAuswahlTests.swift`

**Interfaces:**
- Consumes: `FlowKarte`, `FlowRegalView`, `FlowRegale`, `EquipmentAuswahl`, `FlowEquipmentSpeicher`.
- Produces:
  ```swift
  struct TrainingZeile: View {
      let symbol: String          // SF Symbol
      let titel: String
      let meta: String            // leer = keine zweite Zeile
  }
  enum FlowRegalAuswahl {
      static let hoechstens = 8
      /// Zum Equipment passende Flows, je Kategorie in Screen-Reihenfolge reihum eine Karte,
      /// innerhalb der Kategorie nach FlowRegale.sortiert.
      static func fuerTrainingTab(_ flows: [Flow], equipment: EquipmentAuswahl) -> [Flow]
  }
  enum FlowsBereichInhalt: Equatable {
      case regal, zeile
      static func von(auswahlLeer: Bool) -> FlowsBereichInhalt   // leer → .zeile
  }
  struct FlowsRegalBereich: View { }   // liest FlowStore aus der Umgebung, lädt in .task
  ```
- `TrainingZeile`: Fläche `surface`, Radius `card`, Innenabstand `s12`; links 48 pt Feld in `surfaceRaised` (Radius 8) mit Symbol 20 pt `textMuted`; Titel `uebungsname`, Meta 13 pt `textMuted`; rechts `chevron.right` 13 pt bold `textFaint`. Reine Anzeige – der Aufrufer legt `Button` oder `NavigationLink` darum.
- Symbole: Einheit `dumbbell.fill`, Cardio `figure.run`, Freies Training `qrcode.viewfinder`, Flows `play.rectangle.fill`.
- `FlowsRegalBereich`: Überschrift „FLOWS“, „Alle \(store.flows.count)“ führt zu `FlowListeView()`; bei `.zeile` eine `TrainingZeile(symbol:titel: "Flows", meta: "Angeleitete Workouts zum Mitmachen")` als `NavigationLink`.

Umbau `TrainingAuswahlView`:
- „AUCH IM PLAN“: je Option ein `Button` mit `TrainingZeile`, untereinander mit `s8`, ohne gemeinsame Fläche und ohne Trennlinien. Die Aktion ist die der bisherigen „Starten“-Pille. `accessibilityLabel` „\(titel) starten“ und `testnotizElement("training.auswahl.option", typ: "Button")` bleiben.
- Abschnitt `FlowsRegalBereich()` vor dem freien Training.
- Abschnitt „OHNE PLAN“ mit `TrainingZeile` für das freie Training; `testnotizElement("training.auswahl.frei", …)` und der VoiceOver-Hinweis bleiben.
- `optionZeile` und `freiesTraining` als eigene Bauformen entfallen.

`TrainingRootView`: `FlowsEinstiegZeile()` durch `FlowsRegalBereich()` ersetzen; die Bedingung `TrainingTab.zeigtFlowsZeile` bleibt.

- [ ] **Step 1: Tests schreiben**

  ```swift
  @Test func reihumJeKategorieUndHoechstensAcht()   // 4 Kategorien × 5 Flows → 8 Karten, Kategorien im Wechsel in Screen-Reihenfolge
  @Test func equipmentAuswahlGilt()                 // .geraete(["kettlebell"]) → kein Kurzhantel-Flow
  @Test func einsteigerZuerstJeKategorie()
  @Test func flowsOhneArtFehlenImRegal()
  @Test func ohneFlowsZeileStattRegal() {
      #expect(FlowRegalAuswahl.fuerTrainingTab([], equipment: .alle).isEmpty)
      #expect(FlowsBereichInhalt.von(auswahlLeer: true) == .zeile)
      #expect(FlowsBereichInhalt.von(auswahlLeer: false) == .regal)
  }
  ```

- [ ] **Step 2:** iOS-Test `FlowRegalAuswahlTests` → FAIL.
- [ ] **Step 3:** Die drei neuen Dateien schreiben, `TrainingAuswahlView` und `TrainingRootView` umbauen, `FlowsEinstiegZeile.swift` löschen.
- [ ] **Step 4:** iOS-Test `FlowRegalAuswahlTests` → PASS; ganze iOS-Testsuite → PASS.
- [ ] **Step 5:** `pnpm exec playwright test` für die e2e-Tests, die den Training-Tab berühren (`grep -rl "training.auswahl" e2e tests`), falls welche existieren → PASS.
- [ ] **Step 6: Sichtprüfung im Simulator:** Training-Tab mit Plan: eine Akzentfläche; Tipp auf eine Zeile unter „Auch im Plan“ öffnet das Vorziehen-Blatt; Cardio-Zeile öffnet die Cardio-Kategorie; Flow-Regal wischt, „Alle“ öffnet die Übersicht; Freies Training öffnet die Geräteliste, dort steht dasselbe Regal. Flugmodus + App-Neustart: Einstiegszeile statt Regal (oder Regal aus dem Cache), kein leerer Abschnitt.
- [ ] **Step 7:** Commit `feat(training): eine Zeilenform und Flow-Regal im Training-Tab`; PR Etappe 2 öffnen.

---

## Etappe 3 – Vorschaubilder

### Task 6: Werkzeug für die Titelbilder

**Files:**
- Create: `tools/flow-import/titelbild.ts`
- Test: `tools/flow-import/titelbild.test.ts`
- Modify: `tools/flow-import/entwurf.ts` (optionales Feld `titelUebung?: string` am Entwurf, validiert gegen die Schritte des Flows)
- Modify: `package.json` (Script `"flow:bilder": "tsx tools/flow-import/titelbild.ts"`)

**Interfaces:**
- Produces:
  ```ts
  type FlowKurz = { key: string; art: string | null; fokus: string[]; titelUebung?: string;
                    schritte: { uebung?: string; istWarmup: boolean }[] };
  /** Dieselbe Regel wie FlowKategorie.von in der App. */
  export function kategorie(f: Pick<FlowKurz, "art" | "fokus">): string | null;
  /** Flow-Schlüssel → Übungsschlüssel; nur Übungen aus `mitVideo`. Flows ohne passende Übung fehlen. */
  export function waehleTitelUebungen(flows: FlowKurz[], mitVideo: Set<string>): Map<string, string>;
  ```
- Regel: `titelUebung` gewinnt. Sonst Flows nach `key` sortiert je Kategorie durchgehen: erste Hauptübung (nicht `istWarmup`) mit Video, die in dieser Kategorie noch kein anderer Flow hat; ist keine frei, die in der Kategorie am seltensten benutzte (bei Gleichstand die frühere im Flow).
- CLI `pnpm flow:bilder`: liest `tools/flow-import/flows/*.json` und `catalog/media/videos/<uebung>.mp4`, schreibt `catalog/media/flow-bilder/<flow-key>.jpg` mit ffmpeg (Bild aus der zeitlichen Mitte, 640 × 640, `-q:v 3`, kein Hochskalieren) und gibt eine Tabelle Flow → Übung aus. Fehlt ffmpeg: klare Meldung, Abbruch.

- [ ] **Step 1: Tests schreiben**

  ```ts
  it("nimmt je Kategorie eine noch freie Hauptübung")        // zwei Bein-Flows, beide beginnen mit bw_squat → der zweite bekommt seine zweite Hauptübung
  it("überspringt Aufwärmen und Übungen ohne Video")
  it("fällt auf die seltenste zurück, wenn nichts frei ist")
  it("titelUebung übersteuert die Wahl")
  it("gleiche Übung in verschiedenen Kategorien ist erlaubt")
  it("ergibt für die 59 Flow-Dateien 59 Einträge und je Kategorie höchstens zwei gleiche Bilder")
  it("kategorie zählt die 59 Dateien wie die App")           // 9, 1, 13, 16, 11, 9
  ```

- [ ] **Step 2:** `pnpm vitest run tools/flow-import/titelbild.test.ts` → FAIL.
- [ ] **Step 3:** `titelbild.ts` schreiben, Entwurf erweitern, Script eintragen. Schlägt der vorletzte Test fehl, in den betroffenen Flow-Dateien `titelUebung` setzen, bis er besteht.
- [ ] **Step 4:** Test → PASS; `pnpm vitest run tools/flow-import` → PASS; `pnpm typecheck`.
- [ ] **Step 5:** `pnpm flow:bilder` laufen lassen; alle 59 Bilder ansehen (Kontaktbogen genügt). Ein Bild mit abgeschnittener oder unklarer Haltung über `titelUebung` ersetzen und neu erzeugen.
- [ ] **Step 6:** Commit `feat(flow-import): Titelbilder aus den Übungsvideos` (Werkzeug, Flow-Dateien, Bilder).

### Task 7: Bildpfad in Datenbank und API

**Files:**
- Create: `supabase/migrations/0083_flows_bild.sql` (nächste freie Nummer zum Zeitpunkt der Arbeit)
- Modify: `packages/domain/src/flows.ts` (`Flow`, `listFlows`)
- Modify: `packages/domain/src/flows.test.ts`, `tests/integration/db-flows.test.ts`, `tests/integration/api-flows.test.ts`
- Modify: `tools/flow-import/flow-sql.ts`, `tools/flow-import/flow-sql.test.ts`

**Interfaces:**
- Produces: `Flow` bekommt `bildPfad: string | null` und `bildUrl: string | null`.
- Migration: `alter table public.flows add column bild_pfad text;` – keine neue Policy, kein Backfill.
- Ablage: derselbe Bucket und dasselbe Signieren wie die Übungsvideos (`packages/domain/src/exercise-videos.ts`, 15 Minuten), Pfad `flow-bilder/<flow-key>.jpg`. Alle Bilder werden in einem Aufruf signiert, nicht je Flow.
- `flowZuSql` schreibt `bild_pfad` (`flow-bilder/<key>.jpg`, wenn die Datei unter `catalog/media/flow-bilder/` liegt, sonst `null`).
- Schlägt das Signieren fehl, liefert `listFlows` die Flows mit `bildUrl: null` statt eines Fehlers.

- [ ] **Step 1: Tests schreiben**
  - `db-flows`: Spalte `bild_pfad` existiert, ist nullable.
  - `api-flows`: Flow mit `bild_pfad` liefert `bildPfad` und eine `bildUrl`, die mit `http` beginnt; Flow ohne liefert beide `null`.
  - `flow-sql`: Ausgabe enthält `bild_pfad` mit dem erwarteten Pfad bzw. `null`; ein erneuter Lauf überschreibt den Pfad (`on conflict … do update`).
- [ ] **Step 2:** `pnpm vitest run --config vitest.config.ts tests/integration/db-flows.test.ts tests/integration/api-flows.test.ts` und `pnpm vitest run tools/flow-import/flow-sql.test.ts` → FAIL.
- [ ] **Step 3:** Migration, `listFlows`, `flowZuSql` umsetzen. Das Hochladen der Bilder folgt dem bestehenden Weg der Katalogvideos (Schalter `--nur-videos`); Bilder kommen als eigener Schalter dazu, der Produktfotos nicht anfasst.
- [ ] **Step 4:** Tests → PASS; `pnpm typecheck`; `pnpm smoke:migrations`.
- [ ] **Step 5:** Commit `feat(flows): Bildpfad am Flow und signierte Adresse in der API`.

### Task 8: Bilder in der App

**Files:**
- Modify: `apps/ios-member/FitnessMember/Networking/DTOs/Flow.swift`
- Modify: `apps/ios-member/FitnessMember/Networking/Medienablage.swift` (neue Instanz)
- Create: `apps/ios-member/FitnessMember/Flows/FlowBilder.swift`
- Modify: `apps/ios-member/FitnessMember/Screens/Flows/FlowKarte.swift`
- Modify: `apps/ios-member/FitnessMemberTests/FlowDTOTests.swift`
- Test: `apps/ios-member/FitnessMemberTests/FlowBilderTests.swift`

**Interfaces:**
- Produces:
  ```swift
  // Flow
  var bildPfad: String? = nil
  var bildUrl: String? = nil            // beide nachsichtig dekodiert
  // Medienablage
  static let flowBilder: Medienablage   // Ordner "flowbilder", Endung "jpg"
  // FlowBilder
  @MainActor @Observable final class FlowBilder {
      init(ablage: Medienablage = .flowBilder)
      /// Aus dem Speicher, sonst von der Platte, sonst über bildUrl; nil ohne Pfad oder bei Fehlschlag.
      func bild(fuer flow: Flow) async -> UIImage?
  }
  ```
- Schlüssel in Ablage und Speicher ist `bildPfad`, nie die signierte Adresse. `FlowBilder` kommt wie `FlowStore` über die Umgebung.
- `FlowKarte` lädt in `.task(id: flow.bildPfad)` erst beim Erscheinen; bis dahin und bei `nil` der Platzhalter. Das Bild füllt die Fläche (`scaledToFill`, beschnitten), ohne Einblend-Animation.

- [ ] **Step 1: Tests schreiben**

  ```swift
  // FlowDTOTests
  @Test func dekodiertBildPfadUndUrl()
  @Test func ohneBildFelderBleibenNil()
  // FlowBilderTests – Medienablage mit eigenem Ordner und gestelltem `laden`
  @Test func ohnePfadKeinBildUndKeinAbruf()
  @Test func ladenLegtAbUndZweiterAbrufBrauchtKeinNetz()   // zweiter Aufruf mit laden, das nil liefert → Bild trotzdem da
  @Test func fehlschlagLiefertNilUndVersuchtSpaeterWieder()
  @Test func abgelaufeneAdresseAberDateiAufDerPlatte()     // andere bildUrl, gleicher Pfad → Bild von der Platte
  ```

- [ ] **Step 2:** iOS-Tests `FlowDTOTests`, `FlowBilderTests` → FAIL.
- [ ] **Step 3:** DTO, Ablage, `FlowBilder` und `FlowKarte` umsetzen.
- [ ] **Step 4:** Tests → PASS; ganze iOS-Testsuite → PASS.
- [ ] **Step 5: Sichtprüfung** gegen eine lokale Supabase mit Migration, einem Flow mit Bild und einem ohne: Bild erscheint, Platzhalter beim zweiten; schnelles Wischen durch ein Regal ruckelt nicht; Flugmodus nach dem ersten Laden → Bilder bleiben.
- [ ] **Step 6:** Commit `feat(flows): Vorschaubilder in Karte und Regal`; PR Etappe 3 öffnen.

### Task 9: Prod – nur mit Tims Freigabe

- [ ] **Step 1:** Tim fragen, mit genauer Liste: Migration `0083_flows_bild` auf Prod anwenden; 59 JPEGs in den Bucket laden; `bild_pfad` der 59 Flows per SQL setzen. Ohne ausdrückliches Ja hier anhalten.
- [ ] **Step 2:** Nach dem Ja in dieser Reihenfolge ausführen: Migration, Upload (nur der Bilder-Schalter, Produktfotos unberührt), SQL. Danach `GET /api/v1/me/flows` mit dem Testaccount: 59 Flows, jeder mit `bildUrl`.
- [ ] **Step 3:** Signierten iOS-Build auf Simulator oder Gerät: Übersicht und Training-Tab zeigen Bilder.
