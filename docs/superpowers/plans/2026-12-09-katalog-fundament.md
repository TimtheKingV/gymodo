# Katalog-Fundament (Etappe 1) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Jede Katalog-Übung kennt ihren Equipment-Bedarf und einen Rang, jeder Flow kennt Art, Schwerpunkt, Equipment, belastete Bereiche und Dauer; die Flow-Liste der App lässt sich danach filtern.

**Architecture:** Bedarf und Flow-Merkmale werden nicht von Hand in die Datenbank geschrieben, sondern aus `catalog/gymtavo.json` und den Flow-Dateien abgeleitet: eine reine Funktion in `packages/domain` berechnet den Bedarf je Übung, der Katalog-Import und zwei SQL-Werkzeuge schreiben ihn. Die App bekommt die neuen Flow-Felder über `GET /api/v1/me/flows` und filtert lokal. Der Generator bleibt in dieser Etappe unverändert (Regeln 1.5.0).

**Tech Stack:** TypeScript, Zod, Vitest (`packages/domain`, `tools/`), Supabase-Migration (Postgres), Next-Route, SwiftUI + XCTest (`apps/ios-member`, Projekt aus `project.yml`).

**Spec:** `docs/superpowers/specs/2026-12-09-ein-trainingssystem-design.md` (Abschnitte 6.1–6.3, 9 Etappe 1)

## Global Constraints

- Basis ist `origin/master` (c1620750), eigener Zweig `claude/katalog-fundament` in eigenem Worktree. Der Hauptordner steht auf einem alten Zweig und wird nicht angefasst.
- Equipment-Werte, exakt: `studio`, `kurzhantel`, `kettlebell`, `miniband`, `bank`. Eigengewicht = leere Liste. `studio` schließt alle ein.
- Flow-Arten, exakt: `kraft`, `hiit`, `cardio`, `core`, `mobility`.
- Der Generator ändert sich nicht: `plan.vorschlag` der Heim-Übungen bleibt in dieser Etappe `false`; `trainingsplan-generator.bestand.json` bleibt unverändert grün.
- Alte App-Versionen und zwischengespeicherte Flow-Daten ohne die neuen Felder müssen weiter funktionieren (neue Felder optional).
- Der volle Katalog-Import läuft nicht gegen Prod (er würde 69 Produktfotos entfernen). Prod bekommt die neuen Übungsspalten nur über das SQL aus Task 4.
- Nichts auf Prod ohne Tims ausdrückliche Freigabe je Schritt (Migration, Übungs-SQL, Flow-SQL).
- Code, Kommentare und Commit-Texte auf Deutsch wie im Bestand (Umlaute im Code als ae/oe/ue).
- Commits enden mit `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Review Focus

1. **Flow-Daten ohne die neuen Felder** (alte API-Antwort im Cache von `FlowFileStore`, Flow noch nicht neu eingespielt): Die Liste zeigt den Flow weiter, er steht unter „Alle“ und unter keinem Art-Filter. → Test in Task 7 und 8.
2. **Filter ohne Treffer:** Statt „Noch keine Flows verfügbar.“ steht „Kein Flow passt zu deinem Filter.“ mit „Filter zurücksetzen“. → Test in Task 8.
3. **Übung ohne aktiven Gerätetyp** (nur an abgelösten Typen oder an keinem): Bedarf ist `["studio"]`, nie leer. → Test in Task 1.
4. **Flow-Schritt, dessen Übung keine Plan-Merkmale hat** (58 Heim-Übungen): Equipment wird trotzdem abgeleitet, `bereiche` bleibt für diesen Schritt leer, das SQL-Werkzeug meldet die Übung auf stderr statt zu scheitern. → Test in Task 5.
5. **Übung an Heim- und Studio-Gerät zugleich:** Es gilt der leichteste Bedarf (Heim vor Studio). → Test in Task 1.

---

### Task 1: Equipment-Bedarf als reine Funktion

**Files:**
- Modify: `packages/domain/src/trainingsplan-typen.ts` (Wertelisten)
- Modify: `packages/domain/src/katalog-datei.ts` (Felder `bank`, `plan.rang`)
- Create: `packages/domain/src/equipment-bedarf.ts`
- Test: `packages/domain/src/equipment-bedarf.test.ts`, `packages/domain/src/katalog-datei.test.ts`
- Modify: `packages/domain/src/index.ts` (Export)

**Interfaces:**
- Produces:
  - `EQUIPMENT = ["studio","kurzhantel","kettlebell","miniband","bank"] as const`, `type Equipment`
  - `FLOW_ARTEN = ["kraft","hiit","cardio","core","mobility"] as const`, `type FlowArt`
  - Katalogdatei: Übung bekommt `bank: boolean` (optional, Default `false`); `plan` bekommt `rang: number` (optional, ganze Zahl 1–999, Default `100`).
  - `equipmentBedarf(k: KatalogDatei): Map<string, Equipment[]>` – je Übungsschlüssel.
  - `istVerfuegbar(bedarf: readonly Equipment[], profil: readonly Equipment[]): boolean`

- [ ] **Step 1: Tests schreiben** (`equipment-bedarf.test.ts`, Katalog aus `katalog-testdaten.ts` aufbauen)

```ts
it("leitet den Bedarf aus dem Geraetetyp-Schluessel ab", () => {
  // Uebungen an: bodyweight, dumbbell, kettlebell, miniband, chest_press, barbell
  expect(b.get("bw_x")).toEqual([]);
  expect(b.get("db_x")).toEqual(["kurzhantel"]);
  expect(b.get("kb_x")).toEqual(["kettlebell"]);
  expect(b.get("mb_x")).toEqual(["miniband"]);
  expect(b.get("geraet_x")).toEqual(["studio"]);
  expect(b.get("langhantel_x")).toEqual(["studio"]);
});
it("haengt bank an, wenn die Uebung bank: true traegt", () => {
  expect(b.get("db_bank_x")).toEqual(["kurzhantel", "bank"]);
});
it("laesst bank bei Studio-Uebungen weg", () => {
  expect(b.get("geraet_bank_x")).toEqual(["studio"]);
});
it("nimmt bei mehreren Geraetetypen den leichtesten Bedarf", () => {
  // Uebung an dumbbell UND chest_press
  expect(b.get("beides_x")).toEqual(["kurzhantel"]);
});
it("gibt studio fuer Uebungen ohne aktiven Geraetetyp", () => {
  expect(b.get("waise_x")).toEqual(["studio"]);       // an keinem Typ
  expect(b.get("nur_abgeloest_x")).toEqual(["studio"]); // nur an retired
});
it("istVerfuegbar", () => {
  expect(istVerfuegbar([], [])).toBe(true);
  expect(istVerfuegbar(["kurzhantel"], [])).toBe(false);
  expect(istVerfuegbar(["kurzhantel", "bank"], ["kurzhantel"])).toBe(false);
  expect(istVerfuegbar(["kurzhantel", "bank"], ["kurzhantel", "bank"])).toBe(true);
  expect(istVerfuegbar(["studio"], ["kurzhantel", "kettlebell", "miniband", "bank"])).toBe(false);
  expect(istVerfuegbar(["studio"], ["studio"])).toBe(true);
  expect(istVerfuegbar(["kettlebell", "bank"], ["studio"])).toBe(true);
});
```

In `katalog-datei.test.ts`: `plan.rang` 0, 1000 und 1.5 werden abgelehnt; ohne Angabe ist `rang` 100 und `bank` false.

- [ ] **Step 2:** `pnpm --filter @fitretro/domain test -- equipment-bedarf katalog-datei` → FAIL (Modul fehlt).
- [ ] **Step 3: Umsetzen.** Zuordnung über den Gerätetyp-Schlüssel (nicht `group`): `bodyweight` → `[]`, `dumbbell` → `kurzhantel`, `kettlebell` → `kettlebell`, `miniband` → `miniband`, jeder andere → `studio`. Abgelöste Typen (`retired`) zählen nicht. Reihenfolge „leichtester“: `[]` vor Heim-Gerät vor `studio`; bei zwei verschiedenen Heim-Geräten das in `EQUIPMENT` frühere. `bank` wird nur an Nicht-Studio-Bedarf angehängt, immer als letztes Element.
- [ ] **Step 4:** Tests laufen grün; `pnpm typecheck` grün.
- [ ] **Step 5: Commit** `feat(katalog): Equipment-Bedarf je Uebung aus dem Geraetetyp`

### Task 2: Migration 0082

**Files:**
- Create: `supabase/migrations/0082_equipment_und_flow_merkmale.sql`
- Test: `tests/integration/migration-equipment-flow-merkmale.test.ts` (Muster: `tests/integration/migration-kamera-tempo.test.ts`)

**Interfaces:**
- Produces (Spalten):
  - `exercises.equipment_bedarf text[] not null default '{studio}'`, Check: Teilmenge von `{studio,kurzhantel,kettlebell,miniband,bank}`
  - `exercises.plan_rang int not null default 100`, Check 1–999
  - `flows.art text` (nullable), Check: einer der fünf Werte
  - `flows.fokus text[] not null default '{}'`, Check: Teilmenge von `{brust,ruecken,schultern,arme,po,beine,bauch}`, höchstens 2
  - `flows.bereiche text[] not null default '{}'`, Check: Teilmenge von `{knie,huefte,unterer_ruecken,schulter,ellenbogen_handgelenk}`
  - `flows.equipment text[] not null default '{}'`, Check wie `equipment_bedarf`, ohne `studio`
  - `flows.dauer_min int` (nullable), Check `> 0`

- [ ] **Step 1: Integrationstest schreiben:** nach der Migration hat eine bestehende Übung `equipment_bedarf = {studio}` und `plan_rang = 100`; ein bestehender Flow hat `art is null`, leere Listen, `dauer_min is null`; je ein Update mit ungültigem Wert (`equipment_bedarf = '{hantel}'`, `plan_rang = 0`, `art = 'yoga'`, `fokus` mit 3 Einträgen, `flows.equipment = '{studio}'`) scheitert am Check.
- [ ] **Step 2:** `pnpm test:integration -- migration-equipment-flow-merkmale` → FAIL.
- [ ] **Step 3: Migration schreiben.** Kopfkommentar im Stil von 0074 (Zweck, Verweis auf die Spec, warum Default `{studio}`: unbekannter Bedarf wird Heim-Profilen nie angeboten). Keine neue Policy: die Spalten erben die Lesezugriffe.
- [ ] **Step 4:** Integrationstest und `pnpm smoke:migrations` grün.
- [ ] **Step 5: Commit** `feat(db): 0082 Equipment-Bedarf, Rang und Flow-Merkmale`

### Task 3: Katalog-Import schreibt Bedarf und Rang

**Files:**
- Modify: `packages/domain/src/katalog-plan.ts` (`UebungZeile`, `UEBUNG_FELDER`, `planeImport`)
- Modify: `packages/domain/src/katalog-import.ts` (`leseIstStand` Zeile ~92, Schreibweg in `fuehreAus`)
- Test: `packages/domain/src/katalog-plan.test.ts`, `tests/integration/katalog-import.test.ts`

**Interfaces:**
- Consumes: `equipmentBedarf` (Task 1), Spalten (Task 2)
- Produces: `UebungZeile.equipment_bedarf: string[]`, `UebungZeile.plan_rang: number`

- [ ] **Step 1: Tests:** in `katalog-plan.test.ts` – eine neue Übung an `dumbbell` mit `bank: true` und `plan.rang: 20` ergibt die Zeile `equipment_bedarf: ["kurzhantel","bank"]`, `plan_rang: 20`; ändert sich nur der Rang, ist der Posten `geaendert` mit `felder: ["plan_rang"]`; `nurVideos` lässt Übungen weiter `unveraendert`. In `katalog-import.test.ts`: nach dem Import stehen beide Werte in der Datenbank, ein zweiter Lauf meldet 0 geändert.
- [ ] **Step 2:** Tests rot.
- [ ] **Step 3: Umsetzen.** `planeImport` ruft `equipmentBedarf(k)` einmal auf; Übungen ohne `plan` bekommen `plan_rang: 100`.
- [ ] **Step 4:** `pnpm --filter @fitretro/domain test`, `pnpm test:integration -- katalog-import` grün.
- [ ] **Step 5: Commit** `feat(katalog): Import schreibt Equipment-Bedarf und Rang`

### Task 4: SQL-Werkzeug für die Übungsmerkmale (Prod-Weg)

**Files:**
- Create: `tools/katalog-merkmale/merkmale-sql.ts`
- Test: `tools/katalog-merkmale/merkmale-sql.test.ts`
- Modify: `package.json` (Skript `"catalog:merkmale-sql": "tsx tools/katalog-merkmale/merkmale-sql.ts"`)

**Interfaces:**
- Consumes: `equipmentBedarf`, `pruefeKatalog`, `GYMTAVO_STUDIO_ID`
- Produces: `merkmaleZuSql(k: KatalogDatei): string` – eine Transaktion, je Übung ein `update public.exercises set equipment_bedarf = …, plan_rang = …, plan_baustein = …, plan_typ = …, plan_bereiche = …, plan_vorschlag = … where studio_id = '<Gymtavo>' and catalog_key = '<key>';`, am Ende ein `do $$`-Block, der abbricht, wenn die Zahl der Zeilen mit `equipment_bedarf <> '{studio}'` nicht der erwarteten entspricht.

- [ ] **Step 1: Tests:** beginnt mit `begin;`, endet mit `commit;`; genau ein Update je Übung; deterministisch (zweimal gleicher Text); Hochkommata maskiert; gegen den echten Katalog: enthält `'{kurzhantel}'`, `'{kettlebell}'`, `'{miniband}'` und `'{}'`.
- [ ] **Step 2:** `pnpm test:integration -- merkmale-sql` → FAIL.
- [ ] **Step 3: Umsetzen** nach dem Muster von `tools/flow-import/flow-sql.ts` (stdout, keine Datenbankverbindung, `alsSkript()`).
- [ ] **Step 4:** Tests grün; `pnpm catalog:merkmale-sql | head` zeigt plausibles SQL.
- [ ] **Step 5: Commit** `feat(tools): SQL fuer Uebungsmerkmale ohne vollen Katalogimport`

### Task 5: Flow-Entwurf mit Art und Schwerpunkt, SQL mit abgeleiteten Merkmalen

**Files:**
- Modify: `tools/flow-import/entwurf.ts`, `tools/flow-import/flow-sql.ts`
- Test: `tools/flow-import/entwurf.test.ts`, `tools/flow-import/flow-sql.test.ts`

**Interfaces:**
- Consumes: `equipmentBedarf`, `FLOW_ARTEN`, `FOKUS_BEREICHE`, `flowDauerS`
- Produces:
  - `FlowEntwurf.art: FlowArt` (Pflicht), `FlowEntwurf.fokus: FokusBereich[]` (Pflicht, 0–2 Einträge, ohne Doppelte; leer = Ganzkörper)
  - `type KatalogAuszug = ReadonlyMap<string, { bedarf: readonly Equipment[]; bereiche: readonly Bereich[] | null }>` (`bereiche: null` = Übung ohne Plan-Merkmale)
  - `katalogAuszug(k: KatalogDatei): KatalogAuszug`
  - `flowMerkmale(e: FlowEntwurf, katalog: KatalogAuszug): { equipment: Equipment[]; bereiche: Bereich[]; dauerMin: number; ohnePlan: string[] }`
  - `flowZuSql(e: FlowEntwurf, studioId: string, katalog: KatalogAuszug): string` – dritter Parameter ist jetzt Pflicht und ersetzt `katalogKeys`.

- [ ] **Step 1: Tests**

```ts
// entwurf.test.ts
it("verlangt art", () => expect(() => pruefeFlowEntwurf({ ...gut, art: undefined })).toThrow(/art/));
it("lehnt unbekannte art ab", () => expect(() => pruefeFlowEntwurf({ ...gut, art: "yoga" })).toThrow(/art/));
it("lehnt mehr als zwei fokus ab", () => expect(() => pruefeFlowEntwurf({ ...gut, fokus: ["brust","arme","po"] })).toThrow(/fokus/));
it("lehnt doppelte und unbekannte fokus ab", …);

// flow-sql.test.ts
it("leitet equipment als Vereinigung in fester Reihenfolge ab", () => {
  // Schritte: bw_x, db_bank_x, kb_x  ->  ["kurzhantel","kettlebell","bank"]
});
it("leitet bereiche als Vereinigung der plan.bereiche ab und meldet Uebungen ohne Plan", () => {
  expect(m.bereiche).toEqual(["knie","schulter"]);
  expect(m.ohnePlan).toEqual(["bw_ohne_plan"]);
});
it("rundet die Dauer auf ganze Minuten, mindestens 1", () => {
  // 1180 s -> 20; 25 s -> 1
});
it("schreibt art, fokus, bereiche, equipment, dauer_min in Insert und Upsert", () => {
  expect(sql).toContain("art = excluded.art");
  expect(sql).toContain("dauer_min = excluded.dauer_min");
  expect(sql).toContain("'{kurzhantel,kettlebell,bank}'");
});
it("wirft, wenn ein Schritt eine Studio-Uebung nutzt", () => {
  expect(() => flowZuSql(mitGeraet, STUDIO, katalog)).toThrow(/Studio-Uebung/);
});
```

Bestehende Tests auf die neue Signatur umstellen; „wirft bei Schlüsseln, die der Katalog nicht kennt“ bleibt (unbekannt = nicht im Auszug).

- [ ] **Step 2:** `pnpm test:integration -- flow-import` → FAIL.
- [ ] **Step 3: Umsetzen.** Reihenfolge der Listen wie in `EQUIPMENT` bzw. `BEREICHE`. `main()` baut den Auszug aus `catalog/gymtavo.json` und schreibt `ohnePlan` als Hinweis auf stderr.
- [ ] **Step 4:** Tests grün.
- [ ] **Step 5: Commit** `feat(flows): Art, Schwerpunkt und abgeleitete Merkmale im Flow-SQL`

### Task 6: Inhalt – 59 Flows einordnen, Heim-Übungen vorbereiten

Datenarbeit mit Abnahme durch Tim. Zwei Listen entstehen zuerst als Dokument, dann wandern sie in die Dateien.

**Files:**
- Create: `docs/flows/flow-merkmale-2026-12.md` (Tabelle: Flow, Dauer, Art, Schwerpunkt, abgeleitetes Equipment)
- Create: `docs/katalog-heim-freigabe-2026-12.md` (Tabelle je Heim-Übung: Schlüssel, Name, Bedarf, Baustein, Typ, Bank ja/nein, Rang, Freigabe-Vorschlag für Etappe 2)
- Modify: `tools/flow-import/flows/*.json` (59 Dateien: `art`, `fokus`)
- Modify: `catalog/gymtavo.json` (`bank`, `plan.rang`, Plan-Merkmale für die 6 Miniband-Übungen)
- Test: `tools/flow-import/flow-sql.test.ts`, `packages/domain/src/gymtavo-katalog.test.ts`

**Regeln für die Einordnung:**
- Art: Tabata/HIIT/Intervall mit Sprüngen → `hiit`; Walk/Ausdauer ohne Kraftanteil → `cardio`; Mobility/Stretch/Pilates → `mobility`; überwiegend Bauch/Rumpf → `core`; sonst `kraft`.
- Schwerpunkt: höchstens zwei Werte, nur wenn mindestens die Hälfte der Arbeitszeit darauf entfällt; sonst leer (Ganzkörper).
- Bank: `true` für Übungen, die eine Hantelbank brauchen (`db_bench_press`, `db_incline_press`, `db_preacher`, `db_row_chest_supported` und gleichartige). Stufe oder Stuhl (`bw_bench_dip`, `bw_step_up`, `bw_box_squat`) ist **keine** Bank.
- Rang: Studio-Übungen bleiben bei 100. Heim-Übungen bekommen 10 (Grundübung des Bausteins, einsteigertauglich), 20 (gute Alternative), 30 (speziell oder anspruchsvoll).
- `plan.vorschlag` der Heim-Übungen bleibt `false`. Die Spalte „Freigabe-Vorschlag“ im Dokument wird in Etappe 2 umgesetzt.
- Miniband: Plan-Merkmale (`baustein`, `typ`, `bereiche`) ergänzen, `vorschlag: false`.

- [ ] **Step 1: Tests**

```ts
// flow-sql.test.ts
it("alle Flows unter flows/ bestehen die Pruefung und haben art", () => { /* je Datei pruefeFlowEntwurf */ });
it("jede Art kommt vor", () => expect(new Set(arten)).toEqual(new Set(FLOW_ARTEN)));
it("kein Flow braucht studio", …);

// gymtavo-katalog.test.ts
it("ohne Equipment gibt es je Pflicht-Baustein mindestens eine Uebung mit Rang unter 100", () => {
  // profil [] -> beine_knie, beine_huefte, druecken, ziehen
});
it("mit Kurzhantel bzw. Kettlebell ebenso", …);
it("jede Miniband-Uebung hat Plan-Merkmale", …);
it("keine Heim-Uebung mit bank ist an bodyweight gebunden", …);
```

- [ ] **Step 2:** Tests rot.
- [ ] **Step 3:** Beide Dokumente schreiben (Vorschlag für alle Zeilen, auffällige Fälle oben).
- [ ] **Step 4: Halt – Abnahme durch Tim.** Beide Dokumente vorlegen; erst nach seinem Ja geht es weiter. Korrekturen einarbeiten.
- [ ] **Step 5:** Werte in die 59 Flow-Dateien und in `catalog/gymtavo.json` übertragen.
- [ ] **Step 6:** Tests grün; zusätzlich `pnpm --filter @fitretro/domain test -- trainingsplan-generator` grün (Bestand unverändert).
- [ ] **Step 7: Commit** `feat(katalog): Flow-Merkmale und Heim-Uebungen fuer Plaene vorbereitet`

### Task 7: Domain und API liefern die Flow-Merkmale

**Files:**
- Modify: `packages/domain/src/flows.ts` (`Flow`, `FlowZeile`, `listFlows`)
- Test: `packages/domain/src/flows.test.ts`, `tests/integration/api-flows.test.ts`

**Interfaces:**
- Produces: `Flow` bekommt `art: FlowArt | null`, `fokus: FokusBereich[]`, `bereiche: Bereich[]`, `equipment: Equipment[]`. `dauerS` bleibt berechnet (die App nutzt es weiter).

- [ ] **Step 1: Tests:** `listFlows` bildet die vier Spalten ab; ein Flow mit `art = null` und leeren Listen kommt unverändert durch. `api-flows.test.ts`: die Antwort von `GET /api/v1/me/flows` enthält die vier Felder.
- [ ] **Step 2:** rot.
- [ ] **Step 3:** `select` und Abbildung erweitern.
- [ ] **Step 4:** grün; `pnpm typecheck`.
- [ ] **Step 5: Commit** `feat(flows): API liefert Art, Schwerpunkt, Bereiche und Equipment`

### Task 8: Filter in der Flow-Liste (iOS)

**Files:**
- Modify: `apps/ios-member/FitnessMember/Networking/DTOs/Flow.swift`
- Create: `apps/ios-member/FitnessMember/Flows/FlowFilter.swift`
- Modify: `apps/ios-member/FitnessMember/Screens/Flows/FlowListeView.swift`
- Test: `apps/ios-member/FitnessMemberTests/FlowFilterTests.swift`, `FlowDTOTests.swift`, `FlowAnzeigeTests.swift`
- Danach `xcodegen generate` in `apps/ios-member` (Projekt aus `project.yml`), `.xcodeproj` mit committen.

**Interfaces:**
- Consumes: Felder aus Task 7.
- Produces:
  - `Flow`: `var art: String? = nil`, `var fokus: [String] = []`, `var bereiche: [String] = []`, `var equipment: [String] = []` – fehlende Schlüssel dekodieren zu diesen Werten.
  - `struct FlowFilter: Equatable { var art: String?; var equipment: EquipmentWahl; var dauer: DauerWahl; func passt(_ flow: Flow) -> Bool; var istAktiv: Bool }`
  - `enum EquipmentWahl { case alle, ohne, kurzhantel, kettlebell, miniband }` – `ohne` = `equipment` leer; die anderen = `equipment` enthält den Wert.
  - `enum DauerWahl { case alle, bis10, bis20, ueber20 }` – Minuten wie `FlowAnzeige.minuten` gerundet: ≤10, 11–20, >20.
  - `FlowAnzeige.art(_:) -> String?`: „Kraft“, „HIIT“, „Cardio“, „Core“, „Mobility“.
  - `FlowAnzeige.equipment(_:) -> String`: leer → „ohne Equipment“, sonst Namen mit „ + “ („Kurzhantel + Bank“).
  - `FlowAnzeige.meta` wird „HIIT · 20 min · ohne Equipment · Einsteiger“ (Art entfällt, wenn nil; die Schrittzahl entfällt aus der Liste).
  - `FlowListeInhalt` bekommt `case keinTreffer`.

- [ ] **Step 1: Tests**

```swift
func testDekodiertAltesJsonOhneNeueFelder()      // art nil, Listen leer
func testAlleFilterAusLaesstAllesDurch()
func testArtFilterSchliesstFlowsOhneArtAus()      // art nil erscheint nur unter "Alle"
func testOhneEquipmentHeisstLeereListe()
func testKurzhantelTrifftAuchKurzhantelPlusBank()
func testDauerGrenzen()                           // 600 s -> bis10, 630 s -> bis20 (11 min), 1200 s -> bis20, 1260 s -> ueber20
func testKombinationIstUnd()
func testKeinTrefferStattLeer()                   // Flows vorhanden, Filter passt auf keinen -> .keinTreffer
func testMetaZeile()                              // "HIIT · 20 min · ohne Equipment · Einsteiger"
```

- [ ] **Step 2:** `xcodebuild test -scheme FitnessMember -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:FitnessMemberTests/FlowFilterTests` → FAIL.
- [ ] **Step 3: Umsetzen.** Über der Liste drei waagerecht wischbare Chip-Reihen (Art, Equipment, Dauer) im Stil der Filter im Plan-Tab (`PlanRootView`: Alle / Kraft / Kurse / Cardio), je Reihe Einfachauswahl mit „Alle“ zuerst. Der Filter lebt als `@State` in `FlowListeView` und gilt nur für die Sitzung. Bei `.keinTreffer`: Text „Kein Flow passt zu deinem Filter.“ und Knopf „Filter zurücksetzen“.
- [ ] **Step 4:** Alle Flow-Tests grün (`-only-testing:FitnessMemberTests` für `FlowFilterTests`, `FlowDTOTests`, `FlowAnzeigeTests`, `FlowStoreTests`).
- [ ] **Step 5:** Im Simulator ansehen: Liste, jede Chip-Reihe, kein Treffer, Zurücksetzen; schmale Breite (iPhone SE) ohne abgeschnittene Chips.
- [ ] **Step 6: Commit** `feat(ios): Flow-Liste mit Filter nach Art, Equipment und Dauer`

### Task 9: Abschluss und Einspielen

**Files:**
- Modify: `docs/flows/flow-aus-video.md` (neue Pflichtfelder `art`, `fokus`; Aufruf `pnpm flow:sql`)

- [ ] **Step 1:** Anleitung ergänzen.
- [ ] **Step 2:** Gesamtlauf: `pnpm test`, `pnpm typecheck`, `pnpm test:integration`, `pnpm smoke:migrations`, iOS-Tests lokal.
- [ ] **Step 3:** PR gegen master öffnen (Beschreibung endet mit `🤖 Generated with [Claude Code](https://claude.com/claude-code)`).
- [ ] **Step 4: Halt – Freigaben von Tim, einzeln:** (a) Merge, (b) Migration 0082 auf Prod, (c) Übungs-SQL aus `pnpm catalog:merkmale-sql`, (d) Flow-SQL für die 59 Flows. Reihenfolge auf Prod: 0082 → Übungs-SQL → Flow-SQL → API-Deploy. Die App-Version mit Filter kann danach jederzeit folgen; die alte App läuft unverändert weiter.
- [ ] **Step 5:** Nach dem Einspielen prüfen: Anzahl Flows mit `art is not null` = 59; Stichprobe `GET /api/v1/me/flows` mit dem Testaccount.

## Nicht in dieser Etappe

Equipment im Profil, Generator-Filter und Rang-Sortierung, Freischalten von `plan.vorschlag`, Progression für Eigengewicht und Miniband (Etappe 2); Flows in der Woche, Heute-Block (Etappe 3).
