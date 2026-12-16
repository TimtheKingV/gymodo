import { mkdtempSync, writeFileSync, readFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import type { SupabaseClient } from "@supabase/supabase-js";
import { describe, expect, it } from "vitest";
import { flowBildPfad, flowBilderBericht, planeFlowBilder } from "./flow-bilder.js";
import { ladeFlowBilderHoch } from "./flow-bilder-upload.js";

const KATALOG = "00000000-0000-4000-8000-000000000001";

describe("planeFlowBilder", () => {
  it("plant nur <flow-key>.jpg, sortiert, im Katalog-Ordner des Videobuckets", () => {
    const plan = planeFlowBilder(["b-flow.jpg", ".DS_Store", "a-flow.jpg", "Gross.jpg", "c.png", "x y.jpg"]);
    expect(plan.bucket).toBe("instruction-videos");
    expect(plan.uploads.map((u) => [u.flowKey, u.storagePath])).toEqual([
      ["a-flow", `${KATALOG}/flow-bilder/a-flow.jpg`],
      ["b-flow", `${KATALOG}/flow-bilder/b-flow.jpg`],
    ]);
    expect(plan.uebersprungen).toEqual([".DS_Store", "Gross.jpg", "c.png", "x y.jpg"].sort());
    expect(flowBildPfad("a-flow")).toBe(plan.uploads[0]!.storagePath);
    expect(flowBilderBericht(plan)).toContain("2 Dateien");
  });
});

describe("ladeFlowBilderHoch", () => {
  const ordner = mkdtempSync(join(tmpdir(), "flow-bilder-upload-"));
  writeFileSync(join(ordner, "a-flow.jpg"), "bytes");
  const plan = planeFlowBilder(["a-flow.jpg"]);
  const fake = (aufrufe: unknown[][], fehler: { message: string } | null = null): SupabaseClient =>
    ({ storage: { from: (b: string) => ({ upload: async (...a: unknown[]) => (aufrufe.push([b, ...a]), { error: fehler }) }) } }) as unknown as SupabaseClient;

  it("Trockenlauf laedt nichts hoch", async () => {
    const aufrufe: unknown[][] = [];
    expect(await ladeFlowBilderHoch(fake(aufrufe), plan, ordner, { trocken: true })).toBe(0);
    expect(aufrufe).toEqual([]);
  });

  it("laedt mit upsert in den Videobucket und zaehlt", async () => {
    const aufrufe: unknown[][] = [];
    expect(await ladeFlowBilderHoch(fake(aufrufe), plan, ordner, { trocken: false })).toBe(1);
    expect(aufrufe[0]![0]).toBe("instruction-videos");
    expect(aufrufe[0]![1]).toBe(`${KATALOG}/flow-bilder/a-flow.jpg`);
    expect(Buffer.from(aufrufe[0]![2] as Uint8Array).toString()).toBe(readFileSync(join(ordner, "a-flow.jpg"), "utf8"));
    expect(aufrufe[0]![3]).toEqual({ contentType: "image/jpeg", upsert: true });
  });

  it("meldet einen fehlgeschlagenen Upload", async () => {
    await expect(ladeFlowBilderHoch(fake([], { message: "kaputt" }), plan, ordner, { trocken: false })).rejects.toMatchObject({ code: "internal" });
  });
});
