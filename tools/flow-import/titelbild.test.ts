import { describe, expect, it } from "vitest";
import { kategorie, ladeFlows, videoUebungen, waehleTitelUebungen, type FlowKurz } from "./titelbild";

function flow(key: string, uebungen: string[], extra: Partial<FlowKurz> = {}): FlowKurz {
  return {
    key,
    art: "kraft",
    fokus: ["beine"],
    schritte: uebungen.map((u) => ({ uebung: u, istWarmup: false })),
    ...extra,
  };
}

describe("waehleTitelUebungen", () => {
  it("nimmt je Kategorie eine noch freie Hauptuebung", () => {
    const m = waehleTitelUebungen(
      [flow("a", ["bw_squat", "lunge"]), flow("b", ["bw_squat", "bridge"])],
      new Set(["bw_squat", "lunge", "bridge"]),
    );
    expect(m.get("a")).toBe("bw_squat");
    expect(m.get("b")).toBe("bridge");
  });

  it("ueberspringt Aufwaermen und Uebungen ohne Video", () => {
    const f: FlowKurz = {
      ...flow("a", []),
      schritte: [
        { uebung: "warm", istWarmup: true },
        { uebung: "ohne", istWarmup: false },
        { uebung: "gut", istWarmup: false },
        { istWarmup: false },
      ],
    };
    expect(waehleTitelUebungen([f], new Set(["warm", "gut"])).get("a")).toBe("gut");
    expect(waehleTitelUebungen([f], new Set(["warm"])).has("a")).toBe(false);
  });

  it("faellt auf die seltenste zurueck, wenn nichts frei ist", () => {
    const flows = [flow("a", ["x"]), flow("b", ["y"]), flow("c", ["x", "y"]), flow("d", ["x", "y"])];
    const m = waehleTitelUebungen(flows, new Set(["x", "y"]));
    // c: beide je einmal benutzt -> die fruehere im Flow (x); d: x zweimal, y einmal -> y
    expect(m.get("c")).toBe("x");
    expect(m.get("d")).toBe("y");
  });

  it("titelUebung uebersteuert die Wahl", () => {
    const m = waehleTitelUebungen(
      [flow("a", ["x", "y"]), flow("b", ["x", "y"], { titelUebung: "x" })],
      new Set(["x", "y"]),
    );
    expect(m.get("b")).toBe("x");
    expect(m.get("a")).toBe("y");
  });

  it("gleiche Uebung in verschiedenen Kategorien ist erlaubt", () => {
    const m = waehleTitelUebungen(
      [flow("a", ["x"]), flow("b", ["x"], { art: "core", fokus: [] })],
      new Set(["x"]),
    );
    expect(m.get("a")).toBe("x");
    expect(m.get("b")).toBe("x");
  });
});

describe("die 59 Flow-Dateien", () => {
  const flows = ladeFlows();
  const m = waehleTitelUebungen(flows, videoUebungen());

  it("ergibt 59 Eintraege und je Kategorie hoechstens zwei gleiche Bilder", () => {
    expect(flows).toHaveLength(59);
    expect(m.size).toBe(59);
    const zahl = new Map<string, number>();
    for (const f of flows) {
      const k = `${kategorie(f)}|${m.get(f.key)}`;
      zahl.set(k, (zahl.get(k) ?? 0) + 1);
    }
    expect(Math.max(...zahl.values())).toBeLessThanOrEqual(2);
  });

  it("kategorie zaehlt die 59 Dateien wie die App", () => {
    const zahl = (k: string | null) => flows.filter((f) => kategorie(f) === k).length;
    const namen = ["Ganzkörper", "Beine und Po", "Bauch und Core", "Oberkörper", "Cardio und HIIT", "Mobility"];
    // Reihenfolge wie FlowKategorie.allCases; alle 59 Flows sind eingeordnet (keine "Weitere").
    expect(flows.filter((f) => kategorie(f) === null)).toHaveLength(0);
    expect(namen.map(zahl)).toEqual([9, 16, 13, 11, 9, 1]);
  });
});
