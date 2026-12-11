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

  describe("Plan-Spalten je Uebung", () => {
    const basis = k.exercises.find((u) => u.plan === undefined) ?? k.exercises[0]!;
    const planBasis = k.exercises.find((u) => u.plan !== undefined)!.plan!;
    function updateFuer(u: (typeof k.exercises)[number]): string {
      const text = merkmaleZuSql({ ...k, exercises: [u] });
      return text.split("\n").find((z) => z.startsWith("update public.exercises"))!;
    }

    it("setzt ohne Plan baustein/typ null, bereiche '{}', vorschlag true, rang 100", () => {
      const z = updateFuer({ ...basis, plan: undefined });
      expect(z).toContain("plan_rang = 100");
      expect(z).toContain("plan_baustein = null");
      expect(z).toContain("plan_typ = null");
      expect(z).toContain("plan_bereiche = '{}'");
      expect(z).toContain("plan_vorschlag = true");
    });

    it("schreibt plan_vorschlag = false, wenn der Plan vorschlag: false traegt", () => {
      expect(updateFuer({ ...basis, plan: { ...planBasis, vorschlag: false } })).toContain("plan_vorschlag = false");
    });

    it("schreibt plan_vorschlag = true und die Plan-Werte, wenn der Plan keinen vorschlag nennt", () => {
      const { vorschlag: _weg, ...ohneVorschlag } = planBasis;
      const z = updateFuer({ ...basis, plan: ohneVorschlag as typeof planBasis });
      expect(z).toContain("plan_vorschlag = true");
      expect(z).toContain(`plan_baustein = '${planBasis.baustein}'`);
      expect(z).toContain(`plan_rang = ${planBasis.rang}`);
    });
  });
});
