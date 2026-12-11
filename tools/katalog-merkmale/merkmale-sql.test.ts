import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { equipmentBedarf } from "@fitretro/domain";
import { GYMTAVO_STUDIO_ID, pruefeKatalog, type KatalogDatei } from "@fitretro/domain/katalog-import";
import { describe, expect, it } from "vitest";
import { merkmaleZuSql } from "./merkmale-sql";

function echterKatalog(): KatalogDatei {
  const roh: unknown = JSON.parse(readFileSync(fileURLToPath(new URL("../../catalog/gymtavo.json", import.meta.url)), "utf8"));
  const p = pruefeKatalog(roh);
  if (!p.ok) throw new Error(p.fehler.join("\n"));
  return p.wert;
}

describe("merkmaleZuSql", () => {
  const k = echterKatalog();
  const sql = merkmaleZuSql(k);

  it("ist eine Transaktion mit genau einem Update je Uebung", () => {
    expect(sql).toMatch(/^begin;/);
    expect(sql.trimEnd()).toMatch(/commit;$/);
    const updates = sql.match(/^update public\.exercises set/gm) ?? [];
    expect(updates).toHaveLength(k.exercises.length);
    expect(sql).toContain(`where studio_id = '${GYMTAVO_STUDIO_ID}' and catalog_key = `);
  });

  it("ist deterministisch", () => {
    expect(merkmaleZuSql(k)).toBe(sql);
  });

  it("maskiert Hochkommata im Schluessel", () => {
    const klein: KatalogDatei = { ...k, exercises: [{ ...k.exercises[0]!, key: "o'brien" }] };
    expect(merkmaleZuSql(klein)).toContain("catalog_key = 'o''brien'");
  });

  it("enthaelt die Heim-Geraete und Koerpergewicht", () => {
    expect(sql).toContain("'{kurzhantel}'");
    expect(sql).toContain("'{kettlebell}'");
    expect(sql).toContain("'{miniband}'");
    expect(sql).toContain("equipment_bedarf = '{}'");
  });

  it("endet mit einem Sicherungsblock ueber die Zahl der Nicht-Studio-Uebungen", () => {
    const erwartet = [...equipmentBedarf(k).values()].filter((b) => !(b.length === 1 && b[0] === "studio")).length;
    expect(sql).toContain("do $$");
    expect(sql).toContain("equipment_bedarf <> '{studio}'");
    expect(sql).toContain(`<> ${erwartet} then`);
    expect(sql).toContain("raise exception");
  });
});
