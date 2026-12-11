#!/usr/bin/env tsx
import { readFileSync, realpathSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { equipmentBedarf } from "@fitretro/domain";
import { GYMTAVO_STUDIO_ID, pruefeKatalog, type KatalogDatei } from "@fitretro/domain/katalog-import";

/**
 * Erzeugt aus dem Katalog das SQL fuer die Uebungsmerkmale in einer Transaktion:
 * je Katalog-Uebung ein Update von equipment_bedarf, plan_rang, plan_baustein,
 * plan_typ, plan_bereiche und plan_vorschlag (ueberschreibt die Datenbank mit
 * der Datei). Der volle Katalogimport darf nicht gegen
 * Produktion laufen (er wuerde Produktfotos entfernen); dieses Werkzeug ist der
 * Prod-Weg. Es verbindet sich nie mit einer Datenbank: das SQL geht auf stdout
 * und wird von Hand eingespielt.
 */

const KATALOG_DATEI = fileURLToPath(new URL("../../catalog/gymtavo.json", import.meta.url));

function lit(v: string): string {
  return `'${v.replace(/'/g, "''")}'`;
}

/** Postgres-Array-Literal, z. B. '{kurzhantel,bank}' oder '{}'. */
function arrayLit(werte: readonly string[]): string {
  return lit(`{${werte.join(",")}}`);
}

export function merkmaleZuSql(k: KatalogDatei): string {
  const studio = lit(GYMTAVO_STUDIO_ID);
  const bedarf = equipmentBedarf(k);
  const zeilen = ["begin;", ""];
  let nichtStudio = 0;
  for (const u of k.exercises) {
    const b = bedarf.get(u.key);
    if (b === undefined) throw new Error(`Kein Equipment-Bedarf fuer ${u.key}`);
    if (!(b.length === 1 && b[0] === "studio")) nichtStudio++;
    // Dieselben Vorgaben wie planeImport in katalog-plan.ts.
    zeilen.push(
      "update public.exercises set " +
        [
          `equipment_bedarf = ${arrayLit(b)}`,
          `plan_rang = ${u.plan?.rang ?? 100}`,
          `plan_baustein = ${u.plan?.baustein != null ? lit(u.plan.baustein) : "null"}`,
          `plan_typ = ${u.plan?.typ != null ? lit(u.plan.typ) : "null"}`,
          `plan_bereiche = ${arrayLit(u.plan?.bereiche ?? [])}`,
          `plan_vorschlag = ${(u.plan?.vorschlag ?? true) ? "true" : "false"}`,
        ].join(", ") +
        ` where studio_id = ${studio} and catalog_key = ${lit(u.key)};`,
    );
  }
  zeilen.push(
    "",
    "-- Sicherung: vergleicht nur die Zahl der Uebungen mit Bedarf ausser studio mit dem Katalog. Sie erkennt",
    "-- einen fehlenden Schluessel nur, wenn dessen Uebung im Katalog einen Bedarf ausser studio hat; fehlende",
    "-- Studio-Uebungen und abweichende plan_*-Werte erkennt sie nicht.",
    "do $$",
    "begin",
    `  if (select count(*) from public.exercises where studio_id = ${studio} and equipment_bedarf <> '{studio}') <> ${nichtStudio} then`,
    "    raise exception 'Uebungsmerkmale: Zahl der Uebungen mit Bedarf ausser studio weicht vom Katalog ab';",
    "  end if;",
    "end $$;",
    "",
    "commit;",
    "",
  );
  return zeilen.join("\n");
}

function fehler(meldung: string): never {
  console.error(meldung);
  process.exit(1);
}

function main(): void {
  try {
    const p = pruefeKatalog(JSON.parse(readFileSync(KATALOG_DATEI, "utf8")));
    if (!p.ok) fehler(p.fehler.join("\n"));
    process.stdout.write(merkmaleZuSql(p.wert));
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
