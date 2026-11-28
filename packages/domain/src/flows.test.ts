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
  const wdh: FlowRunSchritt = { position: 3, exerciseKey: "liegestuetz", workS: 40, wiederholungen: 14, gehaltenS: null };
  const halten: FlowRunSchritt = { position: 8, exerciseKey: null, workS: 40, wiederholungen: null, gehaltenS: 32 };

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
    ["workS 0", [{ ...wdh, workS: 0 }]],
    ["workS nicht ganzzahlig", [{ ...wdh, workS: 40.5 }]],
    ["leerer Uebungsschluessel", [{ ...wdh, exerciseKey: "" }]],
  ])("weist ab: %s", (_n, schritte) => {
    expect(() => pruefeFlowRun({ ...basis, schritte: schritte as FlowRunSchritt[] }, 20)).toThrow(
      expect.objectContaining({ code: "validation_failed" }),
    );
  });
});

describe("recordFlowRun schritte", () => {
  type Aufruf = { tabelle: string; zeilen: unknown; optionen: unknown };

  function fakeClient(aufrufe: Aufruf[]): SupabaseClient {
    return {
      from: (tabelle: string) => ({
        select: () => ({
          eq: () => ({
            maybeSingle: async () => ({
              data: { studio_id: "s1", flow_steps: Array.from({ length: 20 }, (_, i) => ({ position: i + 1 })) },
              error: null,
            }),
          }),
        }),
        upsert: async (zeilen: unknown, optionen: unknown) => {
          aufrufe.push({ tabelle, zeilen, optionen });
          return { error: null };
        },
      }),
    } as unknown as SupabaseClient;
  }

  it("schreibt erst den Lauf, dann die Schritte idempotent ueber run_id,position", async () => {
    const aufrufe: Aufruf[] = [];
    await recordFlowRun(fakeClient(aufrufe), "u1", {
      ...basis,
      schritte: [
        { position: 3, exerciseKey: "liegestuetz", workS: 40, wiederholungen: 14, gehaltenS: null },
        { position: 8, exerciseKey: null, workS: 30, wiederholungen: null, gehaltenS: 32 },
      ],
    });
    expect(aufrufe.map((a) => a.tabelle)).toEqual(["flow_runs", "flow_run_steps"]);
    expect(aufrufe[1]!.optionen).toEqual({ onConflict: "run_id,position", ignoreDuplicates: true });
    expect(aufrufe[1]!.zeilen).toEqual([
      { run_id: basis.id, position: 3, exercise_key: "liegestuetz", work_s: 40, wiederholungen: 14, gehalten_s: null },
      { run_id: basis.id, position: 8, exercise_key: null, work_s: 30, wiederholungen: null, gehalten_s: 32 },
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
      recordFlowRun(fakeClient(aufrufe), "u1", {
        ...basis,
        schritte: [{ position: 21, exerciseKey: null, workS: 40, wiederholungen: 1, gehaltenS: null }],
      }),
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
});
