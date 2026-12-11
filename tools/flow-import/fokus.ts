import { FOKUS_BEREICHE, type FokusBereich } from "@fitretro/domain";
import type { KatalogDatei } from "@fitretro/domain/katalog-import";
import type { FlowSchritt } from "./entwurf";

/**
 * Schwerpunkt (`fokus`) eines Flows, berechnet aus seinen Schritten.
 *
 * Tims Regel (11.12.2026): die zwei Bereiche mit der meisten Arbeitszeit, wenn sie
 * zusammen mindestens die Haelfte der Arbeitszeit ausmachen. Alles Weitere hier ist
 * Umsetzung (von Claude festgelegt):
 *
 * - Arbeitszeit = workS der Schritte ohne Aufwaermen, die eine Uebung haben.
 * - Ein Schritt zaehlt fuer jeden Bereich, zu dem einer seiner HAUPTmuskeln gehoert
 *   (Nebenmuskeln zaehlen nicht); ein Schritt kann so fuer zwei Bereiche zaehlen.
 * - "Zusammen" = Arbeitszeit der Schritte, die mindestens einen der beiden Bereiche
 *   treffen (jeder Schritt einmal), nicht die Summe der Anteile.
 * - Gleichstand: Zwei gleiche erste Plaetze werden beide genommen (Reihenfolge wie
 *   FOKUS_BEREICHE). Ist Platz 2 mit Platz 3 gleichauf, bleibt Platz 2 frei; teilen sich
 *   drei oder mehr Bereiche Platz 1, bleibt alles frei. Die genommenen Bereiche muessen
 *   die Haelfte erreichen, sonst ist der Schwerpunkt leer.
 *
 * Abweichungen gibt es nur ueber FOKUS_AUSNAHMEN.
 */

/** Katalog-Muskel -> Schwerpunkt-Bereich (Hauptmuskeln). Wie FOKUS_MUSKELN, dazu deep_core und abductors. */
export const FOKUS_MUSKEL_BEREICH: Readonly<Record<string, FokusBereich>> = {
  pectorals: "brust",
  lats: "ruecken",
  upper_back: "ruecken",
  deltoid_lateral: "schultern",
  deltoid_anterior: "schultern",
  deltoid_posterior: "schultern",
  biceps: "arme",
  triceps: "arme",
  glutes: "po",
  abductors: "po",
  quads: "beine",
  hamstrings: "beine",
  calves: "beine",
  abs: "bauch",
  obliques: "bauch",
  deep_core: "bauch",
};

/** Je Katalog-Uebung ihre Hauptmuskeln. */
export type Hauptmuskeln = ReadonlyMap<string, readonly string[]>;

export function hauptmuskeln(k: KatalogDatei): Hauptmuskeln {
  return new Map(k.exercises.map((u) => [u.key, u.muscles.filter((m) => m.role === "primary").map((m) => m.muscle)]));
}

export type FokusErgebnis = {
  /** Anteil der Arbeitszeit je Bereich (0..1), jeder Bereich fuer sich. */
  anteile: Record<FokusBereich, number>;
  fokus: FokusBereich[];
};

function bereicheDesSchritts(s: FlowSchritt, muskeln: Hauptmuskeln): Set<FokusBereich> {
  const b = new Set<FokusBereich>();
  for (const m of muskeln.get(s.uebung!) ?? []) {
    const bereich = FOKUS_MUSKEL_BEREICH[m];
    if (bereich) b.add(bereich);
  }
  return b;
}

export function berechneFokus(e: { schritte: readonly FlowSchritt[] }, muskeln: Hauptmuskeln): FokusErgebnis {
  const zaehlend = e.schritte.filter((s) => !s.istWarmup && s.uebung !== undefined);
  const gesamt = zaehlend.reduce((n, s) => n + s.workS, 0);
  const treffer = zaehlend.map((s) => ({ workS: s.workS, bereiche: bereicheDesSchritts(s, muskeln) }));
  const zeit = (bereiche: readonly FokusBereich[]) =>
    treffer.filter((t) => bereiche.some((b) => t.bereiche.has(b))).reduce((n, t) => n + t.workS, 0);

  const sekunden = new Map(FOKUS_BEREICHE.map((b) => [b, zeit([b])] as const));
  const anteile = Object.fromEntries(
    FOKUS_BEREICHE.map((b) => [b, gesamt === 0 ? 0 : sekunden.get(b)! / gesamt]),
  ) as Record<FokusBereich, number>;

  // Stabil sortiert: bei gleicher Zeit bleibt die Reihenfolge von FOKUS_BEREICHE.
  const rang = FOKUS_BEREICHE.filter((b) => sekunden.get(b)! > 0).sort((a, b) => sekunden.get(b)! - sekunden.get(a)!);
  const s = (i: number) => (i < rang.length ? sekunden.get(rang[i]!)! : -1);

  let genommen: FokusBereich[];
  if (rang.length === 0 || s(0) === s(2)) genommen = []; // drei oder mehr auf Platz 1
  else if (s(0) === s(1)) genommen = [rang[0]!, rang[1]!]; // zwei gleiche erste Plaetze
  else if (s(1) === s(2)) genommen = [rang[0]!]; // Platz 2 mehrdeutig
  else genommen = rang.slice(0, 2);

  const fokus = gesamt > 0 && 2 * zeit(genommen) >= gesamt ? genommen : [];
  return { anteile, fokus };
}

/**
 * Die einzigen Flows, deren fokus vom berechneten Wert abweicht. Abgenommen bzw.
 * festgelegt am 11.12.2026 (docs/flows/flow-merkmale-2026-12.md).
 */
export const FOKUS_AUSNAHMEN: Readonly<Record<string, { fokus: FokusBereich[]; grund: string }>> = {
  "kurzhantel-brust-und-ruecken-ohne-bank": {
    fokus: ["brust", "ruecken"],
    grund: "Einer der vier Oberkörper-Flows, bei denen Tim die Lesart mit zwei Werten übernommen hat (Punkt 5); Platz 2 ist zwischen Rücken und Schultern gleichauf, der Titel nennt Rücken (Gleichstandsentscheid von Claude).",
  },
  "schulter-und-trizeps-am-boden": {
    fokus: ["arme", "schultern"],
    grund: "Platz 2 ist zwischen Brust, Schultern und Bauch gleichauf, der Titel nennt Schulter.",
  },
  "stuetz-und-ruecken-im-wechsel": {
    fokus: ["bauch", "ruecken"],
    grund: "Platz 2 ist zwischen Brust und Rücken gleichauf, der Titel nennt Rücken.",
  },
  "bodyweight-ganzkoerper-a": {
    fokus: [],
    grund: "Als Ganzkörper gebaut (Drücken, Rücken, Beine, Rumpf); Po erreicht die Hälfte nur, weil Kniebeuge und Ausfallschritt neben den Beinen auch den Po zählen.",
  },
  "bodyweight-ganzkoerper-b": {
    fokus: [],
    grund: "Als Ganzkörper gebaut (Drücken, Rücken, Beine, Rumpf); Po erreicht die Hälfte nur, weil Kniebeuge und Ausfallschritt neben den Beinen auch den Po zählen.",
  },
  "kurzhantel-ganzkoerper-b": {
    fokus: [],
    grund: "Als Ganzkörper gebaut (Drücken, Ziehen, Beine); Po und Beine erreichen die Hälfte über dieselben Bein-Übungen, die beide Bereiche zählen.",
  },
  "kurzhantel-ganzkoerper-metcon-ohne-spruenge": {
    fokus: [],
    grund: "Als Ganzkörper gebaut (Drücken, Ziehen, Beine); Po und Beine erreichen die Hälfte über dieselben Bein-Übungen, die beide Bereiche zählen.",
  },
  "indoor-walking-einstieg": {
    fokus: [],
    grund: "Schrittfolge ohne Kraftanteil; Po und Beine zählen nur über Step Touch, Step Jack und Fersen zum Gesäß.",
  },
};
