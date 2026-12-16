import { beforeAll, describe, expect, it } from "vitest";
import { GET } from "@/app/api/v1/me/flows/route";
import { PUT } from "@/app/api/v1/me/flow-runs/[runId]/route";
import { accessTokenFor, createTestUser, serviceClient, uniqueEmail } from "./helpers/clients.js";

const get = (auth?: string): Request =>
  new Request("http://localhost/api/v1/me/flows", { method: "GET", headers: auth ? { authorization: `Bearer ${auth}` } : {} });

const put = (runId: string, auth?: string, body?: unknown): [Request, { params: Promise<{ runId: string }> }] => [
  new Request(`http://localhost/api/v1/me/flow-runs/${runId}`, {
    method: "PUT",
    headers: { ...(auth ? { authorization: `Bearer ${auth}` } : {}), "content-type": "application/json" },
    body: body !== undefined ? JSON.stringify(body) : null,
  }),
  { params: Promise.resolve({ runId }) },
];

// Festes Katalog-Studio aus Migration 0047: seine Flows sieht jeder Angemeldete (0079).
const KATALOG_STUDIO = "00000000-0000-4000-8000-000000000001";

let studioA: string;
let studioB: string;
let flowA: string;
let flowB: string;
let flowKatalog: string;
let tokenA: string;
let tokenOhne: string;

async function neuesStudio(name: string): Promise<string> {
  const { data, error } = await serviceClient().from("studios").insert({ name, timezone: "Europe/Berlin" }).select("id").single();
  if (error) throw error;
  return data!.id;
}

async function neuerFlow(studioId: string, key: string, merkmale: Record<string, unknown> = {}): Promise<string> {
  const admin = serviceClient();
  const { data, error } = await admin.from("flows").insert({ studio_id: studioId, key, titel: `Flow ${key}`, ...merkmale }).select("id").single();
  if (error) throw error;
  const { error: e2 } = await admin.from("flow_steps").insert([
    { flow_id: data!.id, position: 2, name: "Kniebeuge", work_s: 40, rest_s: 20, is_warmup: false },
    { flow_id: data!.id, position: 1, name: "Aufwaermen", work_s: 30, rest_s: 10, is_warmup: true },
  ]);
  if (e2) throw e2;
  return data!.id;
}

beforeAll(async () => {
  studioA = await neuesStudio("API Flows A");
  studioB = await neuesStudio("API Flows B");
  flowA = await neuerFlow(studioA, "api-flow-a");
  flowB = await neuerFlow(studioB, "api-flow-b");
  flowKatalog = await neuerFlow(KATALOG_STUDIO, `api-katalog-${crypto.randomUUID().slice(0, 8)}`);
  const email = uniqueEmail("api-flows-a");
  const id = await createTestUser(email);
  const { error } = await serviceClient().from("studio_memberships").insert({ studio_id: studioA, user_id: id, role: "member" });
  if (error) throw error;
  tokenA = await accessTokenFor(email);
  const email2 = uniqueEmail("api-flows-x");
  await createTestUser(email2);
  tokenOhne = await accessTokenFor(email2);
});

const lauf = (over: Record<string, unknown> = {}) => ({
  flowId: flowA,
  startedAt: "2026-11-26T10:00:00Z",
  endedAt: "2026-11-26T10:10:00Z",
  lastStep: 2,
  outcome: "finished",
  ...over,
});

describe("/me/flows", () => {
  it("401 ohne Token", async () => {
    expect((await GET(get())).status).toBe(401);
    expect((await PUT(...put(crypto.randomUUID(), undefined, lauf()))).status).toBe(401);
  });

  it("GET liefert den Flow des eigenen Studios mit sortierten Schritten und dauerS", async () => {
    const antwort = await GET(get(tokenA));
    expect(antwort.status).toBe(200);
    expect(antwort.headers.get("cache-control")).toBe("private, no-store");
    const { flows } = (await antwort.json()) as { flows: { id: string; studioId: string; dauerS: number; schritte: { position: number }[] }[] };
    const eigener = flows.find((f) => f.id === flowA);
    expect(eigener).toBeDefined();
    expect(eigener!.schritte.map((s) => s.position)).toEqual([1, 2]);
    expect(eigener!.dauerS).toBe(80); // 30+10+40, die Pause des letzten Schritts zaehlt nicht
    expect(flows.map((f) => f.id)).not.toContain(flowB);
    // Mehr als das eigene Studio und der Katalog ist nie dabei.
    expect(flows.every((f) => f.studioId === studioA || f.studioId === KATALOG_STUDIO)).toBe(true);
  });

  it("ohne Mitgliedschaft: nur Flows des Katalog-Studios, keine fremden Studios", async () => {
    const { flows } = (await (await GET(get(tokenOhne))).json()) as { flows: { id: string; studioId: string }[] };
    expect(flows.map((f) => f.id)).toContain(flowKatalog);
    expect(flows.map((f) => f.id)).not.toContain(flowA);
    expect(flows.map((f) => f.id)).not.toContain(flowB);
    expect(flows.every((f) => f.studioId === KATALOG_STUDIO)).toBe(true);
  });
});

describe("/me/flows Merkmale", () => {
  it("liefert art, fokus, bereiche und equipment; ohne Merkmale art null und leere Listen", async () => {
    const mit = await neuerFlow(studioA, `api-merk-${crypto.randomUUID().slice(0, 8)}`, {
      art: "hiit",
      fokus: ["beine", "po"],
      bereiche: ["knie"],
      equipment: ["kurzhantel", "bank"],
    });
    const { flows } = (await (await GET(get(tokenA))).json()) as {
      flows: { id: string; art: string | null; fokus: string[]; bereiche: string[]; equipment: string[] }[];
    };
    expect(flows.find((f) => f.id === mit)).toMatchObject({ art: "hiit", fokus: ["beine", "po"], bereiche: ["knie"], equipment: ["kurzhantel", "bank"] });
    expect(flows.find((f) => f.id === flowA)).toMatchObject({ art: null, fokus: [], bereiche: [], equipment: [] });
  });
});

describe("/me/flows Titelbild", () => {
  it("liefert bildPfad und eine signierte bildUrl; ohne Bild beide null", async () => {
    const admin = serviceClient();
    const key = `api-bild-${crypto.randomUUID().slice(0, 8)}`;
    // Der Katalog-Ordner ist fuer jeden Angemeldeten lesbar (media_select, 0047).
    const pfad = `${KATALOG_STUDIO}/flow-bilder/${key}.jpg`;
    const { error: upload } = await admin.storage.from("instruction-videos").upload(pfad, new Blob([new Uint8Array([0xff, 0xd8, 0xff, 0xd9])], { type: "image/jpeg" }), { contentType: "image/jpeg" });
    if (upload) throw upload;
    const mit = await neuerFlow(KATALOG_STUDIO, key, { bild_pfad: pfad });
    const { flows } = (await (await GET(get(tokenA))).json()) as {
      flows: { id: string; bildPfad: string | null; bildUrl: string | null }[];
    };
    const flow = flows.find((f) => f.id === mit)!;
    expect(flow.bildPfad).toBe(pfad);
    expect(flow.bildUrl).toMatch(/^http/);
    const ohne = flows.find((f) => f.id === flowA)!;
    expect(ohne.bildPfad).toBeNull();
    expect(ohne.bildUrl).toBeNull();
  });
});

describe("/me/flows exerciseId", () => {
  it("liefert die Uebungs-ID beim verknuepften und null beim unverknuepften Schritt", async () => {
    const admin = serviceClient();
    const { data: uebung, error } = await admin
      .from("exercises")
      .insert({ studio_id: studioA, name: `API Verweis ${crypto.randomUUID().slice(0, 8)}`, target_min: 8, target_max: 12 })
      .select("id")
      .single();
    if (error) throw error;
    const { error: e2 } = await admin.from("flow_steps").update({ exercise_id: uebung!.id }).eq("flow_id", flowA).eq("position", 2);
    if (e2) throw e2;
    const { flows } = (await (await GET(get(tokenA))).json()) as {
      flows: { id: string; schritte: { position: number; exerciseId: string | null }[] }[];
    };
    const schritte = flows.find((f) => f.id === flowA)!.schritte;
    expect(schritte.find((s) => s.position === 2)!.exerciseId).toBe(uebung!.id);
    expect(schritte.find((s) => s.position === 1)!.exerciseId).toBeNull();
  });
});

describe("/me/flow-runs/{runId}", () => {
  it("PUT zweimal mit gleicher runId: beide 204, eine Zeile", async () => {
    const runId = crypto.randomUUID();
    expect((await PUT(...put(runId, tokenA, lauf()))).status).toBe(204);
    expect((await PUT(...put(runId, tokenA, lauf()))).status).toBe(204);
    const { data } = await serviceClient().from("flow_runs").select("id").eq("id", runId);
    expect(data).toHaveLength(1);
  });

  it("Nutzer ohne Studio speichert einen Lauf des Katalog-Flows (204), doppelt bleibt eine Zeile", async () => {
    const runId = crypto.randomUUID();
    expect((await PUT(...put(runId, tokenOhne, lauf({ flowId: flowKatalog })))).status).toBe(204);
    expect((await PUT(...put(runId, tokenOhne, lauf({ flowId: flowKatalog })))).status).toBe(204);
    const { data } = await serviceClient().from("flow_runs").select("id, studio_id").eq("id", runId);
    expect(data).toHaveLength(1);
    expect(data![0]!.studio_id).toBe(KATALOG_STUDIO);
  });

  it("Nutzer ohne Studio: Lauf eines Studio-Flows ist 404", async () => {
    const antwort = await PUT(...put(crypto.randomUUID(), tokenOhne, lauf({ flowId: flowA })));
    expect(antwort.status).toBe(404);
  });

  it("fremder Flow ist 404", async () => {
    const antwort = await PUT(...put(crypto.randomUUID(), tokenA, lauf({ flowId: flowB })));
    expect(antwort.status).toBe(404);
  });

  it("lastStep 0 ist 422 validation_failed", async () => {
    const antwort = await PUT(...put(crypto.randomUUID(), tokenA, lauf({ lastStep: 0 })));
    expect(antwort.status).toBe(422);
    expect((await antwort.json()).error.code).toBe("validation_failed");
  });

  it("runId ohne UUID-Form ist 422", async () => {
    expect((await PUT(...put("abc", tokenA, lauf()))).status).toBe(422);
  });

  it("flowId ohne UUID-Form oder lose Datumsangabe ist 422 statt 500", async () => {
    expect((await PUT(...put(crypto.randomUUID(), tokenA, lauf({ flowId: "kein-uuid" })))).status).toBe(422);
    expect((await PUT(...put(crypto.randomUUID(), tokenA, lauf({ startedAt: "2026-02-30T10:00:00Z" })))).status).toBe(422);
    expect((await PUT(...put(crypto.randomUUID(), tokenA, lauf({ endedAt: "gestern" })))).status).toBe(422);
  });

  it("kaputter Rumpf oder falsche Feldtypen sind 422", async () => {
    const [r, ctx] = put(crypto.randomUUID(), tokenA);
    expect((await PUT(new Request(r.url, { method: "PUT", headers: { authorization: `Bearer ${tokenA}` }, body: "{x" }), ctx)).status).toBe(422);
    expect((await PUT(...put(crypto.randomUUID(), tokenA, lauf({ lastStep: "2" })))).status).toBe(422);
    expect((await PUT(...put(crypto.randomUUID(), tokenA, lauf({ outcome: "x" })))).status).toBe(422);
    expect((await PUT(...put(crypto.randomUUID(), tokenA, lauf({ flowId: undefined })))).status).toBe(422);
  });
});

describe("/me/flow-runs/{runId} schritte (0081)", () => {
  let flowSnap: string;
  let uebungKatalog: string;
  const katalogKey = `api_snap_${crypto.randomUUID().slice(0, 8)}`;

  // Eigener Flow: Schritt 1 verweist auf eine Uebung mit Katalogschluessel, Schritt 2 auf keine.
  beforeAll(async () => {
    const admin = serviceClient();
    const { data: uebung, error } = await admin
      .from("exercises")
      .insert({ studio_id: studioA, name: `API Snap ${katalogKey}`, target_min: 8, target_max: 12, catalog_key: katalogKey })
      .select("id")
      .single();
    if (error) throw error;
    uebungKatalog = uebung!.id;
    flowSnap = await neuerFlow(studioA, `api-flow-snap-${katalogKey}`);
    const { error: e2 } = await admin.from("flow_steps").update({ exercise_id: uebungKatalog }).eq("flow_id", flowSnap).eq("position", 1);
    if (e2) throw e2;
  });

  const schritte = [
    { position: 1, wiederholungen: 14, gehaltenS: null },
    { position: 2, gehaltenS: 32 },
  ];

  it("PUT zweimal mit Messwerten (Netz-Wiederholung): beide 204, je Schritt eine Zeile mit dem Schnappschuss des Servers", async () => {
    const runId = crypto.randomUUID();
    // Untergeschobene Schnappschuss-Felder des Clients werden ignoriert.
    const mitFremdem = schritte.map((s) => ({ ...s, workS: 999, exerciseKey: "fremd" }));
    expect((await PUT(...put(runId, tokenA, lauf({ flowId: flowSnap, schritte: mitFremdem })))).status).toBe(204);
    expect((await PUT(...put(runId, tokenA, lauf({ flowId: flowSnap, schritte })))).status).toBe(204);
    const { data } = await serviceClient()
      .from("flow_run_steps")
      .select("position, exercise_id, exercise_key, work_s, wiederholungen, gehalten_s")
      .eq("run_id", runId)
      .order("position");
    expect(data).toEqual([
      { position: 1, exercise_id: uebungKatalog, exercise_key: katalogKey, work_s: 30, wiederholungen: 14, gehalten_s: null },
      { position: 2, exercise_id: null, exercise_key: null, work_s: 40, wiederholungen: null, gehalten_s: 32 },
    ]);
  });

  it("ohne Messwerte bleibt der Lauf gueltig und hat keine Schritt-Zeilen", async () => {
    const runId = crypto.randomUUID();
    expect((await PUT(...put(runId, tokenA, lauf({ schritte: [] })))).status).toBe(204);
    const { data } = await serviceClient().from("flow_run_steps").select("position").eq("run_id", runId);
    expect(data).toHaveLength(0);
  });

  it("Schritt ausserhalb des Flows, kein Array oder falscher Feldtyp ist 422 und speichert nichts", async () => {
    const runId = crypto.randomUUID();
    const ausserhalb = await PUT(...put(runId, tokenA, lauf({ schritte: [{ ...schritte[0], position: 3 }] })));
    expect(ausserhalb.status).toBe(422);
    expect((await ausserhalb.json()).error.code).toBe("validation_failed");
    const { data } = await serviceClient().from("flow_runs").select("id").eq("id", runId);
    expect(data).toHaveLength(0);
    expect((await PUT(...put(crypto.randomUUID(), tokenA, lauf({ schritte: "x" })))).status).toBe(422);
    expect((await PUT(...put(crypto.randomUUID(), tokenA, lauf({ schritte: [{ ...schritte[0], wiederholungen: "14" }] })))).status).toBe(422);
  });
});
