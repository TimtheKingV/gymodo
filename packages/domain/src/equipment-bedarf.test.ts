import { describe, expect, it } from "vitest";
import { equipmentBedarf, istVerfuegbar } from "./equipment-bedarf.js";
import { pruefeKatalog, type KatalogDatei } from "./katalog-datei.js";
import { beispielKatalog } from "./katalog-testdaten.js";

/**
 * Baut einen Katalog ueber pruefeKatalog. Der Validator verlangt je Uebung
 * einen aktiven Typ; Waisen und Uebungen nur an abgeloesten Typen entstehen
 * deshalb erst nach der Pruefung (ueber einen Hilfstyp, der wieder entfaellt).
 */
function katalogMit(
  typen: Record<string, { uebungen: string[]; retired?: boolean }>,
  bank: string[] = [],
): KatalogDatei {
  const { roh } = beispielKatalog();
  const vorlage = roh.equipment[1]!;
  const vorlageUebung = roh.exercises[1]!;
  const alle = [...new Set(Object.values(typen).flatMap((t) => t.uebungen)), "waise_x"];
  const hilfstyp = { uebungen: alle.filter((u) => !Object.values(typen).some((t) => !t.retired && t.uebungen.includes(u))) };
  roh.equipment = Object.entries({ ...typen, hilfstyp }).map(([key, t]) => ({
    ...vorlage,
    key,
    name: key,
    retired: (t as { retired?: boolean }).retired ?? false,
    exercises: t.uebungen,
  })) as typeof roh.equipment;
  roh.exercises = alle.map((key) => ({ ...vorlageUebung, key, name: key, bank: bank.includes(key) })) as typeof roh.exercises;
  const pruefung = pruefeKatalog(roh);
  if (!pruefung.ok) throw new Error(pruefung.fehler.join("\n"));
  return { ...pruefung.wert, equipment: pruefung.wert.equipment.filter((g) => g.key !== "hilfstyp") };
}

describe("equipmentBedarf", () => {
  const b = equipmentBedarf(
    katalogMit(
      {
        bodyweight: { uebungen: ["bw_x"] },
        dumbbell: { uebungen: ["db_x", "db_bank_x", "beides_x"] },
        kettlebell: { uebungen: ["kb_x"] },
        miniband: { uebungen: ["mb_x"] },
        chest_press: { uebungen: ["geraet_x", "geraet_bank_x", "beides_x"] },
        barbell: { uebungen: ["langhantel_x"] },
      },
      ["db_bank_x", "geraet_bank_x"],
    ),
  );

  it("leitet den Bedarf aus dem Geraetetyp-Schluessel ab", () => {
    expect(b.get("bw_x")).toEqual([]);
    expect(b.get("db_x")).toEqual(["kurzhantel"]);
    expect(b.get("kb_x")).toEqual(["kettlebell"]);
    expect(b.get("mb_x")).toEqual(["miniband"]);
    expect(b.get("geraet_x")).toEqual(["studio"]);
    expect(b.get("langhantel_x")).toEqual(["studio"]);
  });
  it("ordnet gummiband dem miniband zu", () => {
    const k = katalogMit({ gummiband: { uebungen: ["gb_x"] } });
    expect(equipmentBedarf(k).get("gb_x")).toEqual(["miniband"]);
  });
  it("haengt bank an, wenn die Uebung bank: true traegt", () => {
    expect(b.get("db_bank_x")).toEqual(["kurzhantel", "bank"]);
  });
  it("laesst bank bei Studio-Uebungen weg", () => {
    expect(b.get("geraet_bank_x")).toEqual(["studio"]);
  });
  it("nimmt bei mehreren Geraetetypen den leichtesten Bedarf", () => {
    expect(b.get("beides_x")).toEqual(["kurzhantel"]);
  });
  it("gibt studio fuer Uebungen ohne aktiven Geraetetyp", () => {
    expect(b.get("waise_x")).toEqual(["studio"]);
  });
  it("nimmt bei zwei Heim-Geraeten das in EQUIPMENT fruehere", () => {
    const k = katalogMit({ miniband: { uebungen: ["x"] }, dumbbell: { uebungen: ["x"] } });
    expect(equipmentBedarf(k).get("x")).toEqual(["kurzhantel"]);
  });
  it("nimmt den leichtesten Bedarf auch, wenn der Studio-Typ zuerst kommt", () => {
    const k = katalogMit({ chest_press: { uebungen: ["x"] }, dumbbell: { uebungen: ["x"] } });
    expect(equipmentBedarf(k).get("x")).toEqual(["kurzhantel"]);
  });
  it("ignoriert abgeloeste Heim-Typen", () => {
    const k = katalogMit({ dumbbell: { uebungen: ["nur_abgeloest_x"], retired: true } });
    expect(equipmentBedarf(k).get("nur_abgeloest_x")).toEqual(["studio"]);
  });
  it("ignoriert einen abgeloesten Heim-Typ neben einem aktiven Studio-Typ", () => {
    const k = katalogMit({ dumbbell: { uebungen: ["x"], retired: true }, chest_press: { uebungen: ["x"] } });
    expect(equipmentBedarf(k).get("x")).toEqual(["studio"]);
  });
  it("Koerpergewicht schlaegt alles", () => {
    const k = katalogMit({ dumbbell: { uebungen: ["x"] }, bodyweight: { uebungen: ["x"] } }, ["x"]);
    expect(equipmentBedarf(k).get("x")).toEqual([]);
  });
});

describe("istVerfuegbar", () => {
  it("prueft Bedarf gegen Profil", () => {
    expect(istVerfuegbar([], [])).toBe(true);
    expect(istVerfuegbar(["kurzhantel"], [])).toBe(false);
    expect(istVerfuegbar(["kurzhantel", "bank"], ["kurzhantel"])).toBe(false);
    expect(istVerfuegbar(["kurzhantel", "bank"], ["kurzhantel", "bank"])).toBe(true);
    expect(istVerfuegbar(["studio"], ["kurzhantel", "kettlebell", "miniband", "bank"])).toBe(false);
    expect(istVerfuegbar(["studio"], ["studio"])).toBe(true);
    expect(istVerfuegbar(["kettlebell", "bank"], ["studio"])).toBe(true);
  });
});
