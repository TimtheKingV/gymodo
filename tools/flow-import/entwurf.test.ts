import { describe, expect, it } from "vitest";
import { pruefeFlowEntwurf } from "./entwurf";

function gueltig() {
  return {
    key: "mobility-10-min",
    titel: "Mobility 10 Min",
    beschreibung: null,
    level: "einsteiger",
    art: "mobility",
    fokus: [] as string[],
    quelle: { url: "https://www.youtube.com/watch?v=abc", kanal: "Kanal" },
    schritte: [
      { name: "Katze", beschreibung: null, workS: 40, restS: 5, istWarmup: true },
      { name: "Kuh", beschreibung: "ruhig", workS: 40, restS: 0, istWarmup: false },
    ],
  };
}

describe("pruefeFlowEntwurf", () => {
  it("akzeptiert einen gueltigen Entwurf", () => {
    const e = pruefeFlowEntwurf(gueltig());
    expect(e.schritte).toHaveLength(2);
    expect(e.key).toBe("mobility-10-min");
  });

  it("prueft titelUebung gegen die Schritte", () => {
    const g = gueltig();
    const e = { ...g, schritte: [g.schritte[0], { ...g.schritte[1], uebung: "bw_cow" }] };
    expect(pruefeFlowEntwurf({ ...e, titelUebung: "bw_cow" }).titelUebung).toBe("bw_cow");
    expect(() => pruefeFlowEntwurf({ ...e, titelUebung: "bw_anders" })).toThrow(/titelUebung/);
  });

  it("wirft ohne Schritte", () => {
    expect(() => pruefeFlowEntwurf({ ...gueltig(), schritte: [] })).toThrow(/Schritt/);
  });

  it("wirft bei workS <= 0", () => {
    const e = gueltig();
    e.schritte[0]!.workS = 0;
    expect(() => pruefeFlowEntwurf(e)).toThrow(/workS/);
  });

  it("wirft bei restS < 0", () => {
    const e = gueltig();
    e.schritte[0]!.restS = -1;
    expect(() => pruefeFlowEntwurf(e)).toThrow(/restS/);
  });

  it("wirft bei nicht ganzzahligen Zeiten", () => {
    const e = gueltig();
    e.schritte[0]!.workS = 40.5;
    expect(() => pruefeFlowEntwurf(e)).toThrow(/ganzzahlig/);
  });

  it("wirft bei leerem Namen", () => {
    const e = gueltig();
    e.schritte[0]!.name = "  ";
    expect(() => pruefeFlowEntwurf(e)).toThrow(/Name/);
  });

  it("wirft bei ungueltigem key", () => {
    expect(() => pruefeFlowEntwurf({ ...gueltig(), key: "Mobility 10" })).toThrow(/key/);
  });

  it("wirft wenn der letzte Schritt Pause hat", () => {
    const e = gueltig();
    e.schritte[1]!.restS = 5;
    expect(() => pruefeFlowEntwurf(e)).toThrow(/letzte/);
  });

  it("akzeptiert einen Katalogschluessel als uebung", () => {
    const e = gueltig() as { schritte: Array<Record<string, unknown>> };
    e.schritte[0]!.uebung = "bw_pushup";
    expect(pruefeFlowEntwurf(e).schritte[0]).toMatchObject({ uebung: "bw_pushup" });
  });

  it.each([[""], [5], ["Bw Pushup"]])("wirft bei uebung %j", (wert) => {
    const e = gueltig() as { schritte: Array<Record<string, unknown>> };
    e.schritte[0]!.uebung = wert;
    expect(() => pruefeFlowEntwurf(e)).toThrow("Schritt 1: uebung muss ein Katalogschluessel sein.");
  });

  it("verlangt art", () => expect(() => pruefeFlowEntwurf({ ...gueltig(), art: undefined })).toThrow(/art/));
  it("lehnt unbekannte art ab", () => expect(() => pruefeFlowEntwurf({ ...gueltig(), art: "yoga" })).toThrow(/art/));
  it("verlangt fokus als Liste", () => expect(() => pruefeFlowEntwurf({ ...gueltig(), fokus: undefined })).toThrow(/fokus/));
  it("akzeptiert einen oder zwei fokus", () => {
    expect(pruefeFlowEntwurf({ ...gueltig(), fokus: ["brust"] }).fokus).toEqual(["brust"]);
    expect(pruefeFlowEntwurf({ ...gueltig(), fokus: ["brust", "arme"] }).fokus).toEqual(["brust", "arme"]);
  });
  it("lehnt mehr als zwei fokus ab", () =>
    expect(() => pruefeFlowEntwurf({ ...gueltig(), fokus: ["brust", "arme", "po"] })).toThrow(/fokus/));
  it("lehnt doppelte fokus ab", () =>
    expect(() => pruefeFlowEntwurf({ ...gueltig(), fokus: ["po", "po"] })).toThrow(/fokus/));
  it("lehnt unbekannte fokus ab", () =>
    expect(() => pruefeFlowEntwurf({ ...gueltig(), fokus: ["knie"] })).toThrow(/fokus/));
});
