#!/usr/bin/env tsx
import { existsSync, readFileSync, realpathSync } from "node:fs";
import { fileURLToPath } from "node:url";
import {
  BEREICHE,
  EQUIPMENT,
  equipmentBedarf,
  flowBildPfad,
  flowDauerS,
  type Bereich,
  type Equipment,
} from "@fitretro/domain";
import { pruefeKatalog, type KatalogDatei } from "@fitretro/domain/katalog-import";
import { pruefeFlowEntwurf, type FlowEntwurf } from "./entwurf";

/**
 * Erzeugt aus einem geprueften Flow-Entwurf idempotentes Seed-SQL (eine
 * Transaktion). Das Werkzeug verbindet sich nie mit einer Datenbank: das SQL
 * wird auf stdout geschrieben und von Hand eingespielt.
 */

const KATALOG_DATEI = fileURLToPath(new URL("../../catalog/gymtavo.json", import.meta.url));

const BILDER_ORDNER = fileURLToPath(new URL("../../catalog/media/flow-bilder/", import.meta.url));

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Studio, dem der Gymtavo-Katalog gehoert (Migration 0047); Uebungen dort tragen catalog_key (0048). */
const GYMTAVO_KATALOG_STUDIO = "00000000-0000-4000-8000-000000000001";

function lit(v: string | null): string {
  return v === null ? "null" : `'${v.replace(/'/g, "''")}'`;
}

/** Arrayliteral fuer Postgres, z. B. '{kurzhantel,bank}' oder '{}'. */
function arrayLit(werte: readonly string[]): string {
  return lit(`{${werte.join(",")}}`);
}

/** Je Katalog-Uebung: Equipment-Bedarf und Plan-Bereiche (`null` = Uebung ohne Plan-Merkmale). */
export type KatalogAuszug = ReadonlyMap<string, { bedarf: readonly Equipment[]; bereiche: readonly Bereich[] | null }>;

export function katalogAuszug(k: KatalogDatei): KatalogAuszug {
  const bedarf = equipmentBedarf(k);
  return new Map(
    k.exercises.map((u) => {
      const b = bedarf.get(u.key);
      if (b === undefined) throw new Error(`Kein Equipment-Bedarf fuer ${u.key}`);
      return [u.key, { bedarf: b, bereiche: u.plan ? [...u.plan.bereiche] : null }];
    }),
  );
}

export type FlowMerkmale = { equipment: Equipment[]; bereiche: Bereich[]; dauerMin: number; ohnePlan: string[] };

/** Leitet Equipment, Bereiche und Dauer aus den Schritten ab; Listen ohne Doppelte in der Reihenfolge von EQUIPMENT/BEREICHE. */
export function flowMerkmale(e: FlowEntwurf, katalog: KatalogAuszug): FlowMerkmale {
  const equipment = new Set<Equipment>();
  const bereiche = new Set<Bereich>();
  const ohnePlan: string[] = [];
  for (const s of e.schritte) {
    if (s.uebung === undefined) continue;
    const eintrag = katalog.get(s.uebung);
    if (!eintrag) continue;
    eintrag.bedarf.forEach((b) => equipment.add(b));
    if (eintrag.bereiche === null) {
      if (!ohnePlan.includes(s.uebung)) ohnePlan.push(s.uebung);
    } else eintrag.bereiche.forEach((b) => bereiche.add(b));
  }
  return {
    equipment: EQUIPMENT.filter((x) => equipment.has(x)),
    bereiche: BEREICHE.filter((x) => bereiche.has(x)),
    dauerMin: Math.max(1, Math.round(flowDauerS(e.schritte) / 60)),
    ohnePlan,
  };
}

/** Pfad des Titelbilds, wenn die Datei im Bilderordner liegt, sonst null. `ordner` nur fuer Tests. */
export function bildPfadFuer(key: string, ordner: string = BILDER_ORDNER): string | null {
  return existsSync(`${ordner}${key}.jpg`) ? flowBildPfad(key) : null;
}

export function flowZuSql(e: FlowEntwurf, studioId: string, katalog: KatalogAuszug, bilderOrdner?: string): string {
  if (!UUID.test(studioId)) throw new Error("Die Studio-ID ist keine gueltige UUID.");
  const entwurf = pruefeFlowEntwurf(e);
  const unsicher = entwurf.schritte.flatMap((s, i) => (s.unsicher ? [`${i + 1} (${s.name})`] : []));
  if (unsicher.length > 0) {
    throw new Error(`Der Entwurf hat unsichere Schritte, die erst geklaert werden muessen: ${unsicher.join(", ")}.`);
  }

  const unbekannt = entwurf.schritte.flatMap((s, i) =>
    s.uebung !== undefined && !katalog.has(s.uebung) ? [`${i + 1} (${s.uebung})`] : [],
  );
  if (unbekannt.length > 0) throw new Error(`Unbekannte Katalogschluessel: ${unbekannt.join(", ")}.`);

  const studioUebungen = entwurf.schritte.flatMap((s, i) =>
    s.uebung !== undefined && katalog.get(s.uebung)!.bedarf.includes("studio") ? [`${i + 1} (${s.uebung})`] : [],
  );
  if (studioUebungen.length > 0) {
    throw new Error(`Studio-Uebung in einem Flow, der ohne Studio laufen muss: Schritt ${studioUebungen.join(", ")}.`);
  }
  const m = flowMerkmale(entwurf, katalog);

  const studio = lit(studioId);
  const flowId = `(select id from public.flows where studio_id = ${studio} and key = ${lit(entwurf.key)})`;
  const zeilen = [
    "begin;",
    "",
    "insert into public.flows (studio_id, key, titel, beschreibung, level, source_url, source_channel, art, fokus, bereiche, equipment, dauer_min, bild_pfad)",
    `values (${studio}, ${lit(entwurf.key)}, ${lit(entwurf.titel)}, ${lit(entwurf.beschreibung)}, ${lit(entwurf.level)}, ${lit(entwurf.quelle.url)}, ${lit(entwurf.quelle.kanal)}, ${lit(entwurf.art)}, ${arrayLit(entwurf.fokus)}, ${arrayLit(m.bereiche)}, ${arrayLit(m.equipment)}, ${m.dauerMin}, ${lit(bildPfadFuer(entwurf.key, bilderOrdner))})`,
    "on conflict (studio_id, key) do update set",
    "  titel = excluded.titel,",
    "  beschreibung = excluded.beschreibung,",
    "  level = excluded.level,",
    "  source_url = excluded.source_url,",
    "  source_channel = excluded.source_channel,",
    "  art = excluded.art,",
    "  fokus = excluded.fokus,",
    "  bereiche = excluded.bereiche,",
    "  equipment = excluded.equipment,",
    "  dauer_min = excluded.dauer_min,",
    "  bild_pfad = excluded.bild_pfad;",
    "",
    `delete from public.flow_steps where flow_id = ${flowId};`,
    "",
  ];
  entwurf.schritte.forEach((s, i) => {
    const uebung =
      s.uebung === undefined
        ? null
        : `(select id from public.exercises where studio_id = ${lit(GYMTAVO_KATALOG_STUDIO)} and catalog_key = ${lit(s.uebung)})`;
    zeilen.push(
      `insert into public.flow_steps (flow_id, position, name, beschreibung, work_s, rest_s, is_warmup${uebung ? ", exercise_id" : ""})`,
      `values (${flowId}, ${i + 1}, ${lit(s.name)}, ${lit(s.beschreibung)}, ${s.workS}, ${s.restS}, ${s.istWarmup ? "true" : "false"}${uebung ? `, ${uebung}` : ""});`,
    );
  });
  const mitUebung = entwurf.schritte.filter((s) => s.uebung !== undefined).length;
  if (mitUebung > 0) {
    // Sicherung: loest ein Schluessel zu keiner Katalogzeile auf, bleibt exercise_id null.
    zeilen.push(
      "",
      "do $$",
      "begin",
      `  if (select count(*) from public.flow_steps where flow_id = ${flowId} and exercise_id is not null) <> ${mitUebung} then`,
      `    raise exception 'Flow ${entwurf.key}: mindestens ein Katalogschluessel wurde in public.exercises nicht gefunden';`,
      "  end if;",
      "end $$;",
    );
  }
  zeilen.push("", "commit;", "");
  return zeilen.join("\n");
}

function fehler(meldung: string): never {
  console.error(meldung);
  process.exit(1);
}

function main(): void {
  const args = process.argv.slice(2);
  const i = args.indexOf("--studio");
  const studio = i >= 0 ? args[i + 1] : undefined;
  const datei = args.find((a, j) => !a.startsWith("--") && j !== i + 1);
  if (!datei || !studio) fehler("Aufruf: pnpm flow:sql <flow.json> --studio <uuid>");
  try {
    const entwurf = pruefeFlowEntwurf(JSON.parse(readFileSync(datei, "utf8")));
    const p = pruefeKatalog(JSON.parse(readFileSync(KATALOG_DATEI, "utf8")));
    if (!p.ok) fehler(p.fehler.join("\n"));
    const katalog = katalogAuszug(p.wert);
    const sql = flowZuSql(entwurf, studio, katalog);
    const { ohnePlan } = flowMerkmale(entwurf, katalog);
    if (ohnePlan.length > 0) {
      console.error(`Hinweis: Uebungen ohne Plan-Merkmale (tragen nichts zu bereiche bei): ${ohnePlan.join(", ")}`);
    }
    process.stdout.write(sql);
  } catch (err) {
    fehler(err instanceof Error ? err.message : String(err));
  }
}

function alsSkript(): boolean {
  try {
    return realpathSync(process.argv[1] ?? "") === realpathSync(fileURLToPath(import.meta.url));
  } catch {
    return false;
  }
}

if (alsSkript()) main();
