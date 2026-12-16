#!/usr/bin/env tsx
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, readdirSync, readFileSync, realpathSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { pruefeFlowEntwurf } from "./entwurf";

/**
 * Titelbilder der Flows: je Flow ein Standbild aus dem Video einer Hauptuebung,
 * quadratisch 640 px, JPEG. Innerhalb einer Kategorie soll moeglichst jedes Bild
 * eine andere Uebung zeigen, damit ein Regal nicht aus Wiederholungen besteht.
 */

export type FlowKurz = {
  key: string;
  art: string | null;
  fokus: string[];
  titelUebung?: string;
  schritte: { uebung?: string; istWarmup: boolean }[];
};

/** Dieselbe Regel wie FlowKategorie.von in der App (apps/ios-member/FitnessMember/Flows/FlowKategorie.swift). */
export function kategorie(f: Pick<FlowKurz, "art" | "fokus">): string | null {
  const { art, fokus } = f;
  if (art === null || !["kraft", "hiit", "cardio", "core", "mobility"].includes(art)) return null;
  if (art === "cardio" || art === "hiit") return "Cardio und HIIT";
  if (art === "mobility") return "Mobility";
  const erster = fokus[0];
  if (art === "core" || erster === "bauch") return "Bauch und Core";
  switch (erster) {
    case "po":
    case "beine":
      return "Beine und Po";
    case "brust":
    case "ruecken":
    case "schultern":
    case "arme":
      return "Oberkörper";
    default:
      return "Ganzkörper";
  }
}

/** Flow-Schluessel -> Uebungsschluessel; nur Uebungen aus `mitVideo`. Flows ohne passende Uebung fehlen. */
export function waehleTitelUebungen(flows: FlowKurz[], mitVideo: Set<string>): Map<string, string> {
  const ergebnis = new Map<string, string>();
  // Wie oft eine Uebung je Kategorie schon gewaehlt wurde.
  const benutzt = new Map<string, Map<string, number>>();
  const zaehler = (kat: string | null) => {
    const k = kat ?? "";
    if (!benutzt.has(k)) benutzt.set(k, new Map());
    return benutzt.get(k)!;
  };
  const sortiert = [...flows].sort((a, b) => (a.key < b.key ? -1 : a.key > b.key ? 1 : 0));

  // Von Hand gesetzte Titeluebungen zaehlen zuerst, damit die Automatik ihnen ausweicht.
  for (const f of sortiert) {
    if (!f.titelUebung) continue;
    ergebnis.set(f.key, f.titelUebung);
    const z = zaehler(kategorie(f));
    z.set(f.titelUebung, (z.get(f.titelUebung) ?? 0) + 1);
  }

  for (const f of sortiert) {
    if (f.titelUebung) continue;
    const z = zaehler(kategorie(f));
    const kandidaten = f.schritte
      .filter((s) => !s.istWarmup && s.uebung !== undefined && mitVideo.has(s.uebung))
      .map((s) => s.uebung as string);
    if (kandidaten.length === 0) continue;
    const frei = kandidaten.find((u) => !z.has(u));
    let wahl = frei;
    if (wahl === undefined) {
      // Seltenste zuerst; bei Gleichstand gewinnt die fruehere (find behaelt die erste).
      wahl = kandidaten.reduce((beste, u) => ((z.get(u) ?? 0) < (z.get(beste) ?? 0) ? u : beste));
    }
    ergebnis.set(f.key, wahl);
    z.set(wahl, (z.get(wahl) ?? 0) + 1);
  }
  return ergebnis;
}

const WURZEL = fileURLToPath(new URL("../../", import.meta.url));
const FLOW_ORDNER = join(WURZEL, "tools/flow-import/flows");
const VIDEO_ORDNER = join(WURZEL, "catalog/media/videos");
const BILD_ORDNER = join(WURZEL, "catalog/media/flow-bilder");

export function ladeFlows(ordner = FLOW_ORDNER): FlowKurz[] {
  return readdirSync(ordner)
    .filter((n) => n.endsWith(".json"))
    .sort()
    .map((n) => pruefeFlowEntwurf(JSON.parse(readFileSync(join(ordner, n), "utf8"))));
}

export function videoUebungen(ordner = VIDEO_ORDNER): Set<string> {
  return new Set(readdirSync(ordner).filter((n) => n.endsWith(".mp4")).map((n) => n.slice(0, -4)));
}

function ffmpegPfad(): string | null {
  for (const kandidat of ["ffmpeg", "/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg"]) {
    if (spawnSync(kandidat, ["-version"], { stdio: "ignore" }).status === 0) return kandidat;
  }
  return null;
}

function dauerS(video: string): number {
  const ffprobe = ffmpegPfad()?.replace(/ffmpeg$/, "ffprobe") ?? "ffprobe";
  const r = spawnSync(ffprobe, ["-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", video], { encoding: "utf8" });
  const d = Number.parseFloat(r.stdout);
  return Number.isFinite(d) && d > 0 ? d : 0;
}

function main(): void {
  const ffmpeg = ffmpegPfad();
  if (!ffmpeg) {
    console.error("ffmpeg nicht gefunden. Bitte installieren (brew install ffmpeg) und erneut starten.");
    process.exit(1);
  }
  const flows = ladeFlows();
  const wahl = waehleTitelUebungen(flows, videoUebungen());
  mkdirSync(BILD_ORDNER, { recursive: true });
  console.log("Flow | Kategorie | Uebung");
  for (const f of [...flows].sort((a, b) => (a.key < b.key ? -1 : 1))) {
    const uebung = wahl.get(f.key);
    if (!uebung) {
      console.log(`${f.key} | ${kategorie(f) ?? "-"} | KEINE UEBUNG MIT VIDEO`);
      continue;
    }
    const video = join(VIDEO_ORDNER, `${uebung}.mp4`);
    if (!existsSync(video)) throw new Error(`Video fehlt: ${video}`);
    const mitte = dauerS(video) / 2;
    // Mittiger Quadratausschnitt; nie hochskalieren: Kante = min(Breite, Hoehe, 640).
    const filter = "crop=min(iw\\,ih):min(iw\\,ih),scale='min(640,iw)':-2";
    const r = spawnSync(
      ffmpeg,
      ["-y", "-v", "error", "-ss", mitte.toFixed(2), "-i", video, "-frames:v", "1", "-vf", filter, "-q:v", "3", join(BILD_ORDNER, `${f.key}.jpg`)],
      { encoding: "utf8" },
    );
    if (r.status !== 0) throw new Error(`ffmpeg schlug fuer ${f.key} fehl: ${r.stderr}`);
    console.log(`${f.key} | ${kategorie(f) ?? "-"} | ${uebung}`);
  }
}

if (process.argv[1] && realpathSync(process.argv[1]) === realpathSync(fileURLToPath(import.meta.url))) main();
