import { beforeAll, describe, expect, it } from "vitest";
import { serviceClient } from "./helpers/clients.js";

// Migration 0082: Equipment-Bedarf und Rang an exercises, Merkmale an flows.
// Jede abgelehnte Zeile verletzt genau eine Regel, damit der Fehler den
// erwarteten Constraint nennt.
const kennung = crypto.randomUUID();
let studioId: string;
let uebungId: string;
let flowId: string;

async function lehntAb(
  tabelle: "exercises" | "flows",
  id: string,
  felder: Record<string, unknown>,
  constraint: string,
) {
  const { error } = await serviceClient().from(tabelle).update(felder).eq("id", id);
  expect(error?.code).toBe("23514");
  expect(error?.message).toContain(constraint);
}

async function nimmtAn(tabelle: "exercises" | "flows", id: string, felder: Record<string, unknown>) {
  const { error } = await serviceClient().from(tabelle).update(felder).eq("id", id);
  expect(error).toBeNull();
}

beforeAll(async () => {
  const admin = serviceClient();
  const s = await admin.from("studios").insert({ name: `Merkmale ${kennung}` }).select("id").single();
  if (s.error) throw s.error;
  studioId = s.data.id;
  const u = await admin
    .from("exercises")
    .insert({ studio_id: studioId, name: `Uebung ${kennung}`, volume_kind: "reps", target_min: 8, target_max: 12 })
    .select("id").single();
  if (u.error) throw u.error;
  uebungId = u.data.id;
  const f = await admin
    .from("flows").insert({ studio_id: studioId, key: `f-${kennung}`, titel: `Flow ${kennung}` })
    .select("id").single();
  if (f.error) throw f.error;
  flowId = f.data.id;
});

describe("exercises Equipment-Bedarf und Rang", () => {
  it("setzt fuer eine Zeile ohne die neuen Felder die Defaults", async () => {
    const { data, error } = await serviceClient().from("exercises").select("*").eq("id", uebungId).single();
    expect(error).toBeNull();
    expect(data).toMatchObject({ equipment_bedarf: ["studio"], plan_rang: 100 });
  });

  it("nimmt gueltige Werte an", async () => {
    await nimmtAn("exercises", uebungId, { equipment_bedarf: ["kurzhantel", "bank"], plan_rang: 999 });
    await nimmtAn("exercises", uebungId, { equipment_bedarf: [], plan_rang: 1 });
  });

  it("lehnt unbekanntes Equipment ab", async () => {
    await lehntAb("exercises", uebungId, { equipment_bedarf: ["hantel"] }, "exercises_equipment_bedarf_werte");
  });

  it("lehnt Rang ausserhalb 1 bis 999 ab", async () => {
    await lehntAb("exercises", uebungId, { plan_rang: 0 }, "exercises_plan_rang_bereich");
    await lehntAb("exercises", uebungId, { plan_rang: 1000 }, "exercises_plan_rang_bereich");
  });
});

describe("flows Merkmale", () => {
  it("setzt fuer einen Flow ohne die neuen Felder die Defaults", async () => {
    const { data, error } = await serviceClient().from("flows").select("*").eq("id", flowId).single();
    expect(error).toBeNull();
    expect(data).toMatchObject({ art: null, fokus: [], bereiche: [], equipment: [], dauer_min: null });
  });

  it("nimmt gueltige Werte an", async () => {
    await nimmtAn("flows", flowId, {
      art: "hiit", fokus: ["po", "beine"], bereiche: ["knie", "huefte"], equipment: ["miniband"], dauer_min: 20,
    });
  });

  it("lehnt eine unbekannte Art ab", async () => {
    await lehntAb("flows", flowId, { art: "yoga" }, "flows_art_wert");
  });

  it("lehnt unbekannten Fokus und mehr als zwei Eintraege ab", async () => {
    await lehntAb("flows", flowId, { fokus: ["nacken"] }, "flows_fokus_werte");
    await lehntAb("flows", flowId, { fokus: ["po", "beine", "bauch"] }, "flows_fokus_hoechstens_zwei");
  });

  it("lehnt unbekannte Bereiche ab", async () => {
    await lehntAb("flows", flowId, { bereiche: ["nacken"] }, "flows_bereiche_werte");
  });

  it("lehnt Studio als Flow-Equipment und unbekanntes Equipment ab", async () => {
    await lehntAb("flows", flowId, { equipment: ["studio"] }, "flows_equipment_werte");
    await lehntAb("flows", flowId, { equipment: ["hantel"] }, "flows_equipment_werte");
  });

  it("lehnt eine Dauer unter 1 ab", async () => {
    await lehntAb("flows", flowId, { dauer_min: 0 }, "flows_dauer_min_positiv");
  });
});
