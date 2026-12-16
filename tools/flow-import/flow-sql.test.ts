import { existsSync, mkdtempSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { FLOW_ARTEN, flowDauerS, type Bereich, type Equipment } from "@fitretro/domain";
import { pruefeKatalog } from "@fitretro/domain/katalog-import";
import { describe, expect, it } from "vitest";
import { pruefeFlowEntwurf, type FlowEntwurf } from "./entwurf";
import { flowMerkmale, flowZuSql, katalogAuszug, type KatalogAuszug } from "./flow-sql";

const STUDIO = "11111111-2222-4333-8444-555555555555";

function entwurf(): FlowEntwurf {
  return {
    key: "test-flow",
    titel: "Test Flow",
    beschreibung: null,
    level: "mittel",
    art: "kraft",
    fokus: ["brust"],
    quelle: { url: "https://www.youtube.com/watch?v=abc", kanal: "Kanal" },
    schritte: [
      { name: "Farmer's Walk", beschreibung: "Gehen mit Gewicht.", workS: 40, restS: 20, istWarmup: true },
      { name: "Plank", beschreibung: null, workS: 40, restS: 0, istWarmup: false },
    ],
  };
}

function auszug(...eintraege: Array<[string, Equipment[], Bereich[] | null]>): KatalogAuszug {
  return new Map(eintraege.map(([k, bedarf, bereiche]) => [k, { bedarf, bereiche }]));
}

const KATALOG_AUSZUG = auszug(
  ["bw_pushup", [], ["schulter"]],
  ["bw_x", [], ["knie"]],
  ["db_bank_x", ["kurzhantel", "bank"], ["schulter"]],
  ["kb_x", ["kettlebell"], []],
  ["bw_ohne_plan", [], null],
  ["bw_ohne_plan", [], null],
  ["geraet_x", ["studio"], []],
);

function mitSchritten(...uebungen: Array<string | undefined>): FlowEntwurf {
  const e = entwurf();
  e.schritte = uebungen.map((u, i) => ({
    name: `S${i + 1}`,
    beschreibung: null,
    workS: 40,
    restS: i === uebungen.length - 1 ? 0 : 20,
    istWarmup: false,
    ...(u ? { uebung: u } : {}),
  }));
  return e;
}

describe("flowMerkmale", () => {
  it("leitet equipment als Vereinigung in fester Reihenfolge ab", () => {
    const m = flowMerkmale(mitSchritten("bw_x", "db_bank_x", "kb_x", "kb_x"), KATALOG_AUSZUG);
    expect(m.equipment).toEqual(["kurzhantel", "kettlebell", "bank"]);
  });

  it("leitet bereiche als Vereinigung der plan.bereiche ab und meldet Uebungen ohne Plan", () => {
    const m = flowMerkmale(mitSchritten("db_bank_x", "bw_ohne_plan", "bw_x", "bw_ohne_plan", undefined), KATALOG_AUSZUG);
    expect(m.bereiche).toEqual(["knie", "schulter"]);
    expect(m.ohnePlan).toEqual(["bw_ohne_plan"]);
  });

  it("rundet die Dauer auf ganze Minuten, mindestens 1", () => {
    const lang = mitSchritten(...Array(20).fill(undefined));
    lang.schritte.forEach((s) => ((s.workS = 40), (s.restS = 20)));
    lang.schritte[19]!.restS = 0; // 20*40 + 19*20 = 1180
    expect(flowDauerS(lang.schritte)).toBe(1180);
    expect(flowMerkmale(lang, KATALOG_AUSZUG).dauerMin).toBe(20);
    const kurz = mitSchritten(undefined);
    kurz.schritte[0]!.workS = 25;
    expect(flowMerkmale(kurz, KATALOG_AUSZUG).dauerMin).toBe(1);
  });

  it("laesst Schritte ohne uebung ausser Acht", () => {
    const m = flowMerkmale(mitSchritten(undefined), KATALOG_AUSZUG);
    expect(m).toMatchObject({ equipment: [], bereiche: [], ohnePlan: [] });
  });
});

describe("flowZuSql Merkmale", () => {
  it("schreibt art, fokus, bereiche, equipment, dauer_min in Insert und Upsert", () => {
    const sql = flowZuSql(mitSchritten("bw_x", "db_bank_x", "kb_x"), STUDIO, KATALOG_AUSZUG);
    expect(sql).toContain("art = excluded.art");
    expect(sql).toContain("fokus = excluded.fokus");
    expect(sql).toContain("bereiche = excluded.bereiche");
    expect(sql).toContain("equipment = excluded.equipment");
    expect(sql).toContain("dauer_min = excluded.dauer_min");
    expect(sql).toContain("'{kurzhantel,kettlebell,bank}'");
    expect(sql).toContain("'{knie,schulter}'");
    expect(sql).toContain("'{brust}'");
    expect(sql).toContain("'kraft'");
  });

  it("schreibt leere Listen als '{}'", () => {
    const e = mitSchritten("bw_x");
    e.fokus = [];
    const sql = flowZuSql(e, STUDIO, KATALOG_AUSZUG);
    expect(sql).toContain("'{}'");
  });

  it("wirft, wenn ein Schritt eine Studio-Uebung nutzt", () => {
    expect(() => flowZuSql(mitSchritten("bw_x", "geraet_x"), STUDIO, KATALOG_AUSZUG)).toThrow(
      /Studio-Uebung.*2.*geraet_x/,
    );
  });
});

describe("flowZuSql", () => {
  it("erzeugt eine Transaktion mit Upsert und je einem Insert pro Schritt ab Position 1", () => {
    const sql = flowZuSql(entwurf(), STUDIO, KATALOG_AUSZUG);
    expect(sql).toMatch(/^begin;/);
    expect(sql.trimEnd()).toMatch(/commit;$/);
    expect(sql).toContain("on conflict (studio_id, key) do update set");
    expect(sql).toContain("delete from public.flow_steps");
    const inserts = sql.match(/insert into public\.flow_steps/g) ?? [];
    expect(inserts).toHaveLength(2);
    expect(sql).toMatch(/,\s*1,\s*'Farmer''s Walk'/);
    expect(sql).toMatch(/,\s*2,\s*'Plank'/);
  });

  it("maskiert Hochkommata", () => {
    expect(flowZuSql(entwurf(), STUDIO, KATALOG_AUSZUG)).toContain("'Farmer''s Walk'");
  });

  it("wirft bei unsicheren Schritten", () => {
    const e = entwurf();
    e.schritte[0]!.unsicher = true;
    expect(() => flowZuSql(e, STUDIO, KATALOG_AUSZUG)).toThrow(/unsicher/);
  });

  it("wirft bei ungueltiger Studio-ID", () => {
    expect(() => flowZuSql(entwurf(), "x'; drop table flows;--", KATALOG_AUSZUG)).toThrow(/UUID/);
  });

  it("ist deterministisch", () => {
    expect(flowZuSql(entwurf(), STUDIO, KATALOG_AUSZUG)).toBe(flowZuSql(entwurf(), STUDIO, KATALOG_AUSZUG));
  });
});

describe("flowZuSql mit uebung", () => {
  const KATALOG = "00000000-0000-4000-8000-000000000001";

  function mitUebung(): FlowEntwurf {
    const e = entwurf();
    e.schritte[1]!.uebung = "bw_pushup";
    return e;
  }

  it("ohne uebung entsteht kein exercise_id und keine Sicherung", () => {
    const sql = flowZuSql(entwurf(), STUDIO, KATALOG_AUSZUG);
    expect(sql).not.toContain("exercise_id");
    expect(sql).not.toContain("raise exception");
  });

  it("loest den Schluessel im Katalogstudio auf, unabhaengig vom Ziel-Studio", () => {
    const sql = flowZuSql(mitUebung(), STUDIO, KATALOG_AUSZUG);
    expect(sql).toContain("exercise_id");
    expect(sql).toContain(
      `(select id from public.exercises where studio_id = '${KATALOG}' and catalog_key = 'bw_pushup')`,
    );
    const inserts = sql.split("insert into public.flow_steps").slice(1);
    expect(inserts[0]).not.toContain("exercise_id");
    expect(inserts[1]).toContain("exercise_id");
  });

  it("bricht die Transaktion ab, wenn nicht jeder Schluessel aufgeloest wurde", () => {
    const sql = flowZuSql(mitUebung(), STUDIO, KATALOG_AUSZUG);
    expect(sql).toContain("raise exception");
    expect(sql).toMatch(/<> 1 then/);
    expect(sql.indexOf("raise exception")).toBeLessThan(sql.lastIndexOf("commit;"));
    expect(sql.indexOf("raise exception")).toBeGreaterThan(sql.lastIndexOf("insert into public.flow_steps"));
  });

  it("wirft bei Schluesseln, die der Katalog nicht kennt", () => {
    const e = entwurf();
    e.schritte[1]!.uebung = "bw_gibtsnicht";
    expect(() => flowZuSql(e, STUDIO, KATALOG_AUSZUG)).toThrow("Unbekannte Katalogschluessel: 2 (bw_gibtsnicht).");
  });

  it("akzeptiert Schluessel, die der Katalog kennt", () => {
    expect(() => flowZuSql(mitUebung(), STUDIO, KATALOG_AUSZUG)).not.toThrow();
  });
});

describe("flows/hiit-20-min.json", () => {
  const roh: unknown = JSON.parse(readFileSync(join(__dirname, "flows", "hiit-20-min.json"), "utf8"));

  function echterAuszug(): KatalogAuszug {
    const p = pruefeKatalog(JSON.parse(readFileSync(join(__dirname, "..", "..", "catalog", "gymtavo.json"), "utf8")));
    if (!p.ok) throw new Error(p.fehler.join("\n"));
    return katalogAuszug(p.wert);
  }

  it("besteht die Entwurfspruefung mit 20 Schritten, 3 Warm-ups und 1180 s", () => {
    const e = pruefeFlowEntwurf(roh);
    expect(e.schritte).toHaveLength(20);
    expect(e.schritte.filter((s) => s.istWarmup)).toHaveLength(3);
    expect(flowDauerS(e.schritte)).toBe(1180);
  });

  it("enthaelt nach Bestaetigung der Namen (26.11.) keine unsicheren Schritte mehr und laesst sich in SQL umsetzen", () => {
    const e = pruefeFlowEntwurf(roh);
    expect(e.schritte.some((s) => s.unsicher)).toBe(false);
    const sql = flowZuSql(e, STUDIO, echterAuszug());
    expect(sql).toContain("Squat-Pulse");
    expect(sql).toContain("Strecksprung");
    expect(sql).not.toContain("Weitsprung mit Bodenberührung");
    expect((sql.match(/insert into public\.flow_steps/g) ?? []).length).toBeGreaterThanOrEqual(1);
  });

  // Flow vereinfacht (27.11.2026): eine Bewegung je Schritt, fuenf Schritte getauscht.
  it("fuehrt in den Schritten 4, 9, 11, 13 und 14 die einfachen Uebungen", () => {
    const e = pruefeFlowEntwurf(roh);
    const tausch = [4, 9, 11, 13, 14].map((n) => [n, e.schritte[n - 1]!.uebung, e.schritte[n - 1]!.name]);
    expect(tausch).toEqual([
      [4, "bw_v_up", "Klappmesser"],
      [9, "bw_back_extension_floor", "Rückenstrecken"],
      [11, "bw_reverse_lunge", "Ausfallschritt rückwärts"],
      [13, "bw_leg_raise_lying", "Beinheben"],
      [14, "bw_squat_jump", "Strecksprung"],
    ]);
    expect(e.schritte.every((s) => s.workS === 40)).toBe(true);
    expect(e.schritte.map((s) => s.restS)).toEqual([...Array(19).fill(20), 0]);
  });

  it("nennt nur Schluessel, die der Katalog kennt", () => {
    expect(() => flowZuSql(pruefeFlowEntwurf(roh), STUDIO, echterAuszug())).not.toThrow();
  });

  it("ist ein HIIT-Flow ohne Schwerpunkt und schreibt Dauer 20", () => {
    const e = pruefeFlowEntwurf(roh);
    expect(e).toMatchObject({ art: "hiit", fokus: [] });
    const sql = flowZuSql(e, STUDIO, echterAuszug());
    expect(sql).toContain("'hiit'");
    expect(sql).toMatch(/, 20, /);
  });

  it("hat fuer jede Uebung eines Schritts ein Video im Katalog, dessen Datei existiert", () => {
    const katalog = JSON.parse(readFileSync(join(__dirname, "..", "..", "catalog", "gymtavo.json"), "utf8"));
    const jeKey = new Map<string, { video: { file: string } | null }>(
      katalog.exercises.map((u: { key: string; video: { file: string } | null }) => [u.key, u]),
    );
    const ohne = pruefeFlowEntwurf(roh)
      .schritte.map((s) => s.uebung!)
      .filter((key) => {
        const video = jeKey.get(key)?.video;
        return !video || !existsSync(join(__dirname, "..", "..", "catalog", video.file));
      });
    expect(ohne).toEqual([]);
  });

  // Die Kamera-Schritte (data/koerperbild/flow-zuordnung.json) muessen im Flow vorkommen.
  it("hat in der Flow-Zuordnung der Kamera nur Uebungen des Flows", () => {
    const zuordnung = JSON.parse(
      readFileSync(join(__dirname, "..", "..", "data", "koerperbild", "flow-zuordnung.json"), "utf8"),
    );
    const imFlow = new Set(pruefeFlowEntwurf(roh).schritte.map((s) => s.uebung));
    expect(Object.keys(zuordnung).filter((key) => !imFlow.has(key))).toEqual([]);
  });
});

// Flow-Merkmale, abgenommen am 11.12.2026 (docs/flows/flow-merkmale-2026-12.md).
describe("alle Flows unter flows/", () => {
  const ordner = join(__dirname, "flows");
  const dateien = readdirSync(ordner).filter((n) => n.endsWith(".json")).sort();
  const lade = (n: string): unknown => JSON.parse(readFileSync(join(ordner, n), "utf8"));

  function echterAuszug(): KatalogAuszug {
    const p = pruefeKatalog(JSON.parse(readFileSync(join(__dirname, "..", "..", "catalog", "gymtavo.json"), "utf8")));
    if (!p.ok) throw new Error(p.fehler.join("\n"));
    return katalogAuszug(p.wert);
  }

  it("sind 59 Dateien", () => {
    expect(dateien).toHaveLength(59);
  });

  it("bestehen die Pruefung und haben art", () => {
    const fehler: string[] = [];
    for (const n of dateien) {
      try {
        const e = pruefeFlowEntwurf(lade(n));
        if (!e.art) fehler.push(`${n}: ohne art`);
      } catch (err) {
        fehler.push(`${n}: ${err instanceof Error ? err.message : String(err)}`);
      }
    }
    expect(fehler).toEqual([]);
  });

  it("jede Art kommt vor", () => {
    const arten = dateien.map((n) => (lade(n) as { art?: string }).art);
    expect(new Set(arten)).toEqual(new Set(FLOW_ARTEN));
  });

  // Entscheidungen von Tim (11.12.2026); ein stiller Rueckfall soll hier auffallen.
  it("haelt Tims Entscheidungen vom 11.12.2026 fest", () => {
    const flow = (key: string) => lade(`${key}.json`) as { art: string; fokus: string[] };
    expect(flow("pilates-inspirierte-stabilitaet").art).toBe("core");
    expect(flow("pilates-seitkette-und-beckenstabilitaet").art).toBe("core");
    expect(flow("low-impact-intervalle").art).toBe("cardio");
    // Einer der vier Oberkoerper-Flows, fuer die Tim die Zwei-Werte-Lesart uebernommen hat; dass es ruecken
    // (nicht schultern) ist, entscheidet der Titel (Gleichstandsentscheid von Claude, nicht von Tim).
    expect(flow("kurzhantel-brust-und-ruecken-ohne-bank").fokus).toEqual(["brust", "ruecken"]);
    const k = JSON.parse(readFileSync(join(__dirname, "..", "..", "catalog", "gymtavo.json"), "utf8")) as {
      exercises: { key: string; bank?: boolean; plan?: { vorschlag?: boolean } }[];
    };
    const u = (key: string) => k.exercises.find((x) => x.key === key)!;
    for (const key of ["db_row_supported", "db_kickback_supported", "kb_row_supported"]) {
      expect(u(key).bank ?? false, key).toBe(false);
    }
    expect(u("kb_swing").plan?.vorschlag).toBe(false);
  });

  it("kein Flow braucht studio, jeder laesst sich in SQL umsetzen", () => {
    const katalog = echterAuszug();
    const mitStudio: string[] = [];
    for (const n of dateien) {
      const e = pruefeFlowEntwurf(lade(n));
      if (flowMerkmale(e, katalog).equipment.includes("studio")) mitStudio.push(n);
      expect(() => flowZuSql(e, STUDIO, katalog), n).not.toThrow();
    }
    expect(mitStudio).toEqual([]);
  });
});

describe("flowZuSql bild_pfad", () => {
  const ordnerMit = (...dateien: string[]): string => {
    const ordner = `${mkdtempSync(join(tmpdir(), "flow-bilder-"))}/`;
    for (const d of dateien) writeFileSync(join(ordner, d), "x");
    return ordner;
  };

  it("schreibt den Pfad, wenn das Bild im Ordner liegt, und aktualisiert ihn beim erneuten Lauf", () => {
    const sql = flowZuSql(entwurf(), STUDIO, KATALOG_AUSZUG, ordnerMit("test-flow.jpg"));
    expect(sql).toContain("bild_pfad)");
    expect(sql).toContain("'00000000-0000-4000-8000-000000000001/flow-bilder/test-flow.jpg'");
    expect(sql).toContain("bild_pfad = excluded.bild_pfad");
    expect(sql).toContain("on conflict (studio_id, key) do update set");
  });

  it("schreibt null, wenn es kein Bild gibt", () => {
    const sql = flowZuSql(entwurf(), STUDIO, KATALOG_AUSZUG, ordnerMit("anderer-flow.jpg"));
    expect(sql).not.toContain("flow-bilder/");
    expect(sql).toMatch(/, 2, null\)/);
  });
});
