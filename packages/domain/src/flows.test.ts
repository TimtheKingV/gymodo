import { describe, expect, it } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import { flowDauerS, listFlows, pruefeFlowRun, recordFlowRun, type FlowRunEingabe, type FlowRunSchritt } from "./flows.js";

const basis: FlowRunEingabe = {
  id: "11111111-1111-4111-8111-111111111111",
  flowId: "22222222-2222-4222-8222-222222222222",
  startedAt: "2026-11-26T10:00:00Z",
  endedAt: "2026-11-26T10:20:00Z",
  lastStep: 20,
  outcome: "finished",
};

describe("flowDauerS", () => {
  it("summiert Arbeit und Pause aller Schritte", () => {
    expect(flowDauerS([{ workS: 40, restS: 20 }, { workS: 40, restS: 0 }])).toBe(100);
  });
  it("ignoriert die Pause des letzten Schritts", () => {
    expect(flowDauerS([{ workS: 40, restS: 20 }, { workS: 40, restS: 20 }])).toBe(100);
    expect(flowDauerS([{ workS: 30, restS: 99 }])).toBe(30);
  });
  it("ist 0 ohne Schritte", () => {
    expect(flowDauerS([])).toBe(0);
  });
});

describe("pruefeFlowRun", () => {
  it("nimmt einen beendeten Lauf", () => {
    expect(pruefeFlowRun(basis, 20)).toEqual(basis);
  });
  it("nimmt Bruchsekunden und Offset", () => {
    const run = { ...basis, startedAt: "2026-11-26T11:00:00.250+01:00", endedAt: "2026-11-26T10:20:00.5Z" };
    expect(pruefeFlowRun(run, 20)).toEqual(run);
  });
  it("nimmt einen Abbruch bei Schritt 3 von 20", () => {
    const run = { ...basis, outcome: "aborted" as const, lastStep: 3 };
    expect(pruefeFlowRun(run, 20)).toEqual(run);
  });
  it.each([
    ["lastStep 0", { lastStep: 0, outcome: "aborted" as const }],
    ["lastStep ueber Schrittzahl", { lastStep: 21, outcome: "aborted" as const }],
    ["Ende vor Start", { endedAt: "2026-11-26T09:00:00Z" }],
    ["finished mit lastStep ungleich Schrittzahl", { lastStep: 19 }],
    ["id keine UUID", { id: "abc" }],
    ["flowId keine UUID", { flowId: "nicht-uuid" }],
    ["Datum ohne Zeitzone", { startedAt: "2026-11-26T10:00:00" }],
    ["Datum nur Tag", { startedAt: "2026-11-26" }],
    ["Datum lose formatiert", { endedAt: "Nov 26 2026 10:20" }],
    ["30. Februar", { startedAt: "2026-02-30T10:00:00Z" }],
    ["Stunde 25", { endedAt: "2026-11-26T25:00:00Z" }],
  ])("weist ab: %s", (_n, abw) => {
    expect(() => pruefeFlowRun({ ...basis, ...abw }, 20)).toThrow(expect.objectContaining({ code: "validation_failed" }));
  });
});

describe("pruefeFlowRun schritte", () => {
  const wdh: FlowRunSchritt = { position: 3, wiederholungen: 14, gehaltenS: null };
  const halten: FlowRunSchritt = { position: 8, wiederholungen: null, gehaltenS: 32 };

  it("nimmt eine Liste mit einem Wiederholungs- und einem Halte-Schritt", () => {
    const run = { ...basis, schritte: [wdh, halten] };
    expect(pruefeFlowRun(run, 20)).toEqual(run);
  });
  it("nimmt einen Lauf ohne Liste und mit leerer Liste", () => {
    expect(pruefeFlowRun(basis, 20)).toEqual(basis);
    expect(pruefeFlowRun({ ...basis, schritte: [] }, 20)).toEqual({ ...basis, schritte: [] });
  });
  it("nimmt 0 Wiederholungen und 0 Sekunden (gemessen, nichts geschafft)", () => {
    const run = { ...basis, schritte: [{ ...wdh, wiederholungen: 0 }, { ...halten, gehaltenS: 0 }] };
    expect(pruefeFlowRun(run, 20)).toEqual(run);
  });
  it.each([
    ["Position 0", [{ ...wdh, position: 0 }]],
    ["Position ueber Schrittzahl", [{ ...wdh, position: 21 }]],
    ["Position nicht ganzzahlig", [{ ...wdh, position: 2.5 }]],
    ["doppelte Position", [wdh, { ...halten, position: 3 }]],
    ["beide Werte gesetzt", [{ ...wdh, gehaltenS: 10 }]],
    ["kein Wert gesetzt", [{ ...wdh, wiederholungen: null }]],
    ["negative Wiederholungen", [{ ...wdh, wiederholungen: -1 }]],
    ["negative Haltezeit", [{ ...halten, gehaltenS: -5 }]],
    ["Wiederholungen nicht ganzzahlig", [{ ...wdh, wiederholungen: 1.5 }]],
    ["Haltezeit nicht ganzzahlig", [{ ...halten, gehaltenS: 3.2 }]],
  ])("weist ab: %s", (_n, schritte) => {
    expect(() => pruefeFlowRun({ ...basis, schritte: schritte as FlowRunSchritt[] }, 20)).toThrow(
      expect.objectContaining({ code: "validation_failed" }),
    );
  });
});

describe("recordFlowRun schritte", () => {
  type Aufruf = { tabelle: string; zeilen: unknown; optionen: unknown };
  let auswahl = "";

  /** Flow mit 20 Schritten (workS 30 + position); Schritt 3 verweist auf eine Katalog-, Schritt 8 auf eine Studio-Uebung. */
  function fakeClient(aufrufe: Aufruf[]): SupabaseClient {
    const flowSteps = Array.from({ length: 20 }, (_, i) => {
      const position = i + 1;
      const uebung =
        position === 3 ? { id: "ex-katalog", key: "bw_push_up" } : position === 8 ? { id: "ex-studio", key: null } : null;
      return {
        position,
        work_s: 30 + position,
        exercise_id: uebung?.id ?? null,
        exercises: uebung ? { catalog_key: uebung.key } : null,
      };
    });
    return {
      from: (tabelle: string) => ({
        select: (spalten: string) => {
          auswahl = spalten;
          return {
            eq: () => ({
              maybeSingle: async () => ({ data: { studio_id: "s1", flow_steps: flowSteps }, error: null }),
            }),
          };
        },
        upsert: async (zeilen: unknown, optionen: unknown) => {
          aufrufe.push({ tabelle, zeilen, optionen });
          return { error: null };
        },
      }),
    } as unknown as SupabaseClient;
  }

  it("schreibt erst den Lauf, dann die Schritte idempotent ueber run_id,position mit dem Schnappschuss des Servers", async () => {
    const aufrufe: Aufruf[] = [];
    await recordFlowRun(fakeClient(aufrufe), "u1", {
      ...basis,
      schritte: [
        { position: 3, wiederholungen: 14, gehaltenS: null },
        { position: 8, wiederholungen: null, gehaltenS: 32 },
        { position: 5, wiederholungen: 2, gehaltenS: null },
      ],
    });
    expect(auswahl).toContain("exercises(catalog_key)");
    expect(aufrufe.map((a) => a.tabelle)).toEqual(["flow_runs", "flow_run_steps"]);
    expect(aufrufe[1]!.optionen).toEqual({ onConflict: "run_id,position", ignoreDuplicates: true });
    expect(aufrufe[1]!.zeilen).toEqual([
      { run_id: basis.id, position: 3, exercise_id: "ex-katalog", exercise_key: "bw_push_up", work_s: 33, wiederholungen: 14, gehalten_s: null },
      { run_id: basis.id, position: 8, exercise_id: "ex-studio", exercise_key: null, work_s: 38, wiederholungen: null, gehalten_s: 32 },
      { run_id: basis.id, position: 5, exercise_id: null, exercise_key: null, work_s: 35, wiederholungen: 2, gehalten_s: null },
    ]);
  });

  it("vom Client mitgeschickte Schnappschuss-Felder ueberschreiben nichts", async () => {
    const aufrufe: Aufruf[] = [];
    const untergeschoben = { position: 3, wiederholungen: 14, gehaltenS: null, workS: 999, exerciseKey: "fremd", exerciseId: "x" };
    await recordFlowRun(fakeClient(aufrufe), "u1", { ...basis, schritte: [untergeschoben as FlowRunSchritt] });
    expect(aufrufe[1]!.zeilen).toEqual([
      { run_id: basis.id, position: 3, exercise_id: "ex-katalog", exercise_key: "bw_push_up", work_s: 33, wiederholungen: 14, gehalten_s: null },
    ]);
  });

  it("ohne oder mit leerer Liste: keine Schritt-Zeilen", async () => {
    for (const schritte of [undefined, []]) {
      const aufrufe: Aufruf[] = [];
      await recordFlowRun(fakeClient(aufrufe), "u1", { ...basis, ...(schritte ? { schritte } : {}) });
      expect(aufrufe.map((a) => a.tabelle)).toEqual(["flow_runs"]);
    }
  });

  it("ungueltige Schritte: nichts wird geschrieben", async () => {
    const aufrufe: Aufruf[] = [];
    await expect(
      recordFlowRun(fakeClient(aufrufe), "u1", { ...basis, schritte: [{ position: 21, wiederholungen: 1, gehaltenS: null }] }),
    ).rejects.toMatchObject({ code: "validation_failed" });
    expect(aufrufe).toEqual([]);
  });
});

describe("listFlows", () => {
  it("bildet exercise_id auf exerciseId ab (null bleibt null) und fragt die Spalte ab", async () => {
    let auswahl = "";
    const client = {
      from: () => ({
        select: (spalten: string) => {
          auswahl = spalten;
          return {
            order: async () => ({
              data: [
                {
                  id: "f1",
                  studio_id: "s1",
                  key: "k",
                  titel: "T",
                  beschreibung: null,
                  level: null,
                  flow_steps: [
                    { position: 2, name: "B", beschreibung: null, work_s: 30, rest_s: 0, is_warmup: false, exercise_id: null },
                    { position: 1, name: "A", beschreibung: null, work_s: 30, rest_s: 10, is_warmup: false, exercise_id: "u1" },
                  ],
                },
              ],
              error: null,
            }),
          };
        },
      }),
    } as unknown as SupabaseClient;
    const [flow] = await listFlows(client);
    expect(auswahl).toContain("exercise_id");
    expect(flow!.schritte.map((s) => s.exerciseId)).toEqual(["u1", null]);
  });

  const clientMit = (zeilen: unknown[]): SupabaseClient =>
    ({ from: () => ({ select: () => ({ order: async () => ({ data: zeilen, error: null }) }) }) }) as unknown as SupabaseClient;
  const basisZeile = { id: "f1", studio_id: "s1", key: "k", titel: "T", beschreibung: null, level: null, flow_steps: [] };

  it("bildet art, fokus, bereiche und equipment ab und fragt die Spalten ab", async () => {
    let auswahl = "";
    const client = {
      from: () => ({
        select: (spalten: string) => {
          auswahl = spalten;
          return {
            order: async () => ({
              data: [{ ...basisZeile, art: "hiit", fokus: ["beine", "po"], bereiche: ["knie"], equipment: ["kurzhantel", "bank"] }],
              error: null,
            }),
          };
        },
      }),
    } as unknown as SupabaseClient;
    const [flow] = await listFlows(client);
    for (const spalte of ["art", "fokus", "bereiche", "equipment"]) expect(auswahl).toContain(spalte);
    expect(flow).toMatchObject({ art: "hiit", fokus: ["beine", "po"], bereiche: ["knie"], equipment: ["kurzhantel", "bank"] });
  });

  it("laesst art = null und leere Listen unveraendert durch", async () => {
    const [flow] = await listFlows(clientMit([{ ...basisZeile, art: null, fokus: [], bereiche: [], equipment: [] }]));
    expect(flow).toMatchObject({ art: null, fokus: [], bereiche: [], equipment: [] });
  });

  describe("Titelbild", () => {
    const mitStorage = (zeilen: unknown[], sign: (pfade: string[]) => Promise<unknown>, aufrufe: string[][] = []): SupabaseClient =>
      ({
        from: () => ({ select: () => ({ order: async () => ({ data: zeilen, error: null }) }) }),
        storage: { from: () => ({ createSignedUrls: (pfade: string[]) => (aufrufe.push(pfade), sign(pfade)) }) },
      }) as unknown as SupabaseClient;
    const zeile = (key: string, bild: string | null) => ({ ...basisZeile, id: key, key, art: null, fokus: [], bereiche: [], equipment: [], bild_pfad: bild });

    it("signiert alle Bilder in einem Aufruf; ohne Pfad bleiben bildPfad und bildUrl null", async () => {
      const aufrufe: string[][] = [];
      const client = mitStorage(
        [zeile("a", "s/flow-bilder/a.jpg"), zeile("b", "s/flow-bilder/b.jpg"), zeile("c", null)],
        async (pfade) => ({ data: pfade.map((p) => ({ path: p, signedUrl: `https://x/${p}?t=1`, error: null })), error: null }),
        aufrufe,
      );
      const flows = await listFlows(client);
      expect(aufrufe).toEqual([["s/flow-bilder/a.jpg", "s/flow-bilder/b.jpg"]]);
      expect(flows.map((f) => [f.bildPfad, f.bildUrl])).toEqual([
        ["s/flow-bilder/a.jpg", "https://x/s/flow-bilder/a.jpg?t=1"],
        ["s/flow-bilder/b.jpg", "https://x/s/flow-bilder/b.jpg?t=1"],
        [null, null],
      ]);
    });

    it("Signieren schlaegt fehl: Flows kommen mit bildUrl null, ohne Fehler", async () => {
      const client = mitStorage([zeile("a", "s/flow-bilder/a.jpg")], async () => {
        throw new Error("storage down");
      });
      const [flow] = await listFlows(client);
      expect(flow).toMatchObject({ bildPfad: "s/flow-bilder/a.jpg", bildUrl: null });
    });

    it("Pfad ohne Signatur im Ergebnis: bildUrl null", async () => {
      const client = mitStorage([zeile("a", "s/flow-bilder/a.jpg")], async () => ({ data: [], error: null }));
      expect((await listFlows(client))[0]!.bildUrl).toBeNull();
    });
  });
});
