import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { pruefeKatalog } from "@fitretro/domain/katalog-import";
import { describe, expect, it } from "vitest";
import type { FlowSchritt } from "./entwurf";
import { pruefeFlowEntwurf } from "./entwurf";
import { berechneFokus, FOKUS_AUSNAHMEN, hauptmuskeln, type Hauptmuskeln } from "./fokus";

// Kuenstliche Uebungen: je ein Hauptmuskel, dazu ein Nebenmuskel, der nie zaehlen darf.
const M: Hauptmuskeln = new Map([
  ["brust", ["pectorals"]],
  ["ruecken", ["lats"]],
  ["schulter", ["deltoid_lateral"]],
  ["arm", ["biceps"]],
  ["po", ["glutes"]],
  ["seitpo", ["abductors"]],
  ["bein", ["quads"]],
  ["bauch", ["abs"]],
  ["kern", ["deep_core"]],
  ["kniebeuge", ["quads", "glutes"]],
  ["rueckenstrecker", ["erectors"]],
]);

function schritt(uebung: string | undefined, workS: number, istWarmup = false): FlowSchritt {
  return { name: uebung ?? "Pause", beschreibung: null, workS, restS: 0, istWarmup, ...(uebung ? { uebung } : {}) };
}
const fokus = (...s: FlowSchritt[]) => berechneFokus({ schritte: s }, M).fokus;

describe("berechneFokus", () => {
  it("nimmt die zwei staerksten Bereiche, staerkster zuerst", () => {
    expect(fokus(schritt("bauch", 60), schritt("po", 30), schritt("brust", 10))).toEqual(["bauch", "po"]);
  });

  it("laesst den Schwerpunkt leer, wenn die zwei staerksten zusammen unter der Haelfte bleiben", () => {
    expect(fokus(schritt("brust", 20), schritt("ruecken", 19), schritt("bein", 18), schritt("bauch", 17), schritt("arm", 26))).toEqual([]);
  });

  it("zaehlt genau die Haelfte als erreicht", () => {
    expect(fokus(schritt("brust", 30), schritt("ruecken", 20), schritt("bein", 10), schritt("bauch", 10), schritt("arm", 10), schritt("schulter", 10), schritt("po", 10))).toEqual(["brust", "ruecken"]);
  });

  it("zaehlt 'zusammen' je Schritt einmal, nicht als Summe der Anteile", () => {
    // po und beine je 40 %, aber nur ueber dieselben Kniebeugen: zusammen 40 %.
    expect(fokus(schritt("kniebeuge", 40), schritt("brust", 30), schritt("bauch", 30))).toEqual([]);
  });

  it("zaehlt einen Schritt fuer jeden Bereich seiner Hauptmuskeln", () => {
    const r = berechneFokus({ schritte: [schritt("kniebeuge", 60), schritt("brust", 40)] }, M);
    expect(r.anteile.po).toBeCloseTo(0.6);
    expect(r.anteile.beine).toBeCloseTo(0.6);
    expect(r.fokus).toEqual(["po", "beine"]);
  });

  it("ordnet deep_core dem Bauch und abductors dem Po zu, andere Muskeln keinem Bereich", () => {
    expect(fokus(schritt("kern", 60), schritt("seitpo", 40))).toEqual(["bauch", "po"]);
    expect(fokus(schritt("rueckenstrecker", 100))).toEqual([]);
  });

  it("ignoriert Aufwaermschritte und Schritte ohne Uebung", () => {
    expect(fokus(schritt("brust", 500, true), schritt(undefined, 500), schritt("bauch", 60), schritt("po", 40))).toEqual(["bauch", "po"]);
  });

  it("nimmt zwei gleiche erste Plaetze beide, in der Reihenfolge von FOKUS_BEREICHE", () => {
    expect(fokus(schritt("bauch", 40), schritt("brust", 40), schritt("arm", 20))).toEqual(["brust", "bauch"]);
  });

  it("laesst Platz 2 frei, wenn er mit Platz 3 gleichauf ist; Platz 1 allein muss dann die Haelfte erreichen", () => {
    expect(fokus(schritt("brust", 50), schritt("ruecken", 25), schritt("schulter", 25))).toEqual(["brust"]);
    expect(fokus(schritt("brust", 40), schritt("ruecken", 30), schritt("schulter", 30))).toEqual([]);
  });

  it("laesst alles frei, wenn sich drei Bereiche Platz 1 teilen", () => {
    expect(fokus(schritt("brust", 30), schritt("ruecken", 30), schritt("schulter", 30), schritt("bauch", 10))).toEqual([]);
  });

  it("nimmt einen einzigen Bereich allein", () => {
    expect(fokus(schritt("bauch", 100))).toEqual(["bauch"]);
  });

  it("ist leer ohne zaehlende Schritte", () => {
    expect(fokus(schritt(undefined, 100), schritt("brust", 50, true))).toEqual([]);
  });
});

describe("fokus aller Flows unter flows/", () => {
  const ordner = join(__dirname, "flows");
  const dateien = readdirSync(ordner).filter((n) => n.endsWith(".json")).sort();
  const p = pruefeKatalog(JSON.parse(readFileSync(join(__dirname, "..", "..", "catalog", "gymtavo.json"), "utf8")));
  if (!p.ok) throw new Error(p.fehler.join("\n"));
  const muskeln = hauptmuskeln(p.wert);
  const flows = dateien.map((n) => pruefeFlowEntwurf(JSON.parse(readFileSync(join(ordner, n), "utf8"))));

  it("ist der berechnete Wert, ausser in FOKUS_AUSNAHMEN", () => {
    const abweichend = flows.flatMap((e) => {
      const soll = FOKUS_AUSNAHMEN[e.key]?.fokus ?? berechneFokus(e, muskeln).fokus;
      return JSON.stringify(soll) === JSON.stringify(e.fokus) ? [] : [`${e.key}: ${e.fokus.join(",")} statt ${soll.join(",")}`];
    });
    expect(abweichend).toEqual([]);
  });

  it("nennt in FOKUS_AUSNAHMEN nur Flows, die es gibt und die wirklich abweichen", () => {
    const keys = new Set(flows.map((e) => e.key));
    for (const [key, a] of Object.entries(FOKUS_AUSNAHMEN)) {
      expect(keys.has(key), key).toBe(true);
      const e = flows.find((x) => x.key === key)!;
      expect(berechneFokus(e, muskeln).fokus, key).not.toEqual(a.fokus);
      expect(a.grund.trim(), key).not.toBe("");
    }
  });

  it("stimmt mit der Ausnahmen-Tabelle in docs/flows/flow-merkmale-2026-12.md ueberein", () => {
    const doc = readFileSync(join(__dirname, "..", "..", "docs", "flows", "flow-merkmale-2026-12.md"), "utf8");
    const abschnitt = doc.slice(doc.indexOf("## Ausnahmen vom berechneten Schwerpunkt"), doc.indexOf("## Überblick"));
    const zeilen = abschnitt.split("\n").filter((z) => /^\| `[a-z0-9-]+` \|/.test(z));
    const eintraege = Object.entries(FOKUS_AUSNAHMEN);
    expect(zeilen).toHaveLength(eintraege.length);
    for (const [key, a] of eintraege) {
      const zeile = zeilen.find((z) => z.startsWith(`| \`${key}\` |`));
      expect(zeile, key).toBeDefined();
      expect(zeile, key).toContain(`| ${a.grund} |`);
      expect(zeile, key).toContain(`| ${a.fokus.length === 0 ? "– (leer)" : a.fokus.join(", ")} |`);
    }
  });

  // Einer der vier Oberkoerper-Flows aus Punkt 11 des Vorschlags, fuer die Tim die Zwei-Werte-Lesart
  // uebernommen hat; Platz 2 (ruecken vs. schultern) entscheidet der Titel (Gleichstandsentscheid von Claude).
  it("gibt kurzhantel-brust-und-ruecken-ohne-bank brust, ruecken", () => {
    expect(flows.find((e) => e.key === "kurzhantel-brust-und-ruecken-ohne-bank")!.fokus).toEqual(["brust", "ruecken"]);
  });
});
