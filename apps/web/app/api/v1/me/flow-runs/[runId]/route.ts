import { recordFlowRun, requireUserId, type FlowRunSchritt } from "@fitretro/domain";
import { errorResponse, fromDomainError } from "@/lib/api/respond";
import { bearerClientFrom } from "@/lib/supabase/bearer";

export const dynamic = "force-dynamic";

type Context = { params: Promise<{ runId: string }> };

/** Feld fehlt oder null -> null; eine Zahl bleibt; alles andere -> undefined (ungueltig). */
function zahlOderNull(wert: unknown): number | null | undefined {
  if (wert === undefined || wert === null) return null;
  return typeof wert === "number" ? wert : undefined;
}

/** Ein Messwert aus dem Rumpf; die Wertepruefung (Bereiche, genau ein Wert) macht pruefeFlowRun. */
function schrittAus(wert: unknown): FlowRunSchritt | null {
  if (typeof wert !== "object" || wert === null || Array.isArray(wert)) return null;
  const s = wert as Record<string, unknown>;
  if (typeof s.position !== "number" || typeof s.workS !== "number") return null;
  const exerciseKey = s.exerciseKey === undefined || s.exerciseKey === null ? null : s.exerciseKey;
  if (exerciseKey !== null && typeof exerciseKey !== "string") return null;
  const wiederholungen = zahlOderNull(s.wiederholungen);
  const gehaltenS = zahlOderNull(s.gehaltenS);
  if (wiederholungen === undefined || gehaltenS === undefined) return null;
  return { position: s.position, exerciseKey, workS: s.workS, wiederholungen, gehaltenS };
}

/**
 * Meldet den Abschluss eines Flow-Durchlaufs: Body `{flowId, startedAt, endedAt, lastStep, outcome, schritte?}`;
 * `schritte` sind die Kamera-Messwerte `[{position, exerciseKey, workS, wiederholungen, gehaltenS}]`.
 * Idempotent ueber die `runId` (von der App erzeugt): erneutes Senden aendert nichts, Antwort 204.
 * Unbekannter oder fremder Flow: 404.
 */
export async function PUT(request: Request, { params }: Context): Promise<Response> {
  const client = bearerClientFrom(request);
  if (!client) return errorResponse("unauthorized", "Anmeldung erforderlich.");
  const { runId } = await params;
  let payload: unknown;
  try {
    payload = await request.json();
  } catch {
    return errorResponse("validation_failed", "Der Rumpf ist kein gueltiges JSON.");
  }
  const body = typeof payload === "object" && payload !== null ? (payload as Record<string, unknown>) : {};
  if (typeof body.flowId !== "string") return errorResponse("validation_failed", "Der Parameter flowId fehlt.");
  if (typeof body.startedAt !== "string") return errorResponse("validation_failed", "Der Parameter startedAt fehlt.");
  if (typeof body.endedAt !== "string") return errorResponse("validation_failed", "Der Parameter endedAt fehlt.");
  if (typeof body.lastStep !== "number") return errorResponse("validation_failed", "Der letzte Schritt muss eine Zahl sein.");
  if (body.outcome !== "finished" && body.outcome !== "aborted") {
    return errorResponse("validation_failed", "Das Ergebnis muss finished oder aborted sein.");
  }
  let schritte: FlowRunSchritt[] | undefined;
  if (body.schritte !== undefined) {
    if (!Array.isArray(body.schritte)) return errorResponse("validation_failed", "Die Messwerte muessen eine Liste sein.");
    schritte = [];
    for (const roh of body.schritte) {
      const schritt = schrittAus(roh);
      if (!schritt) return errorResponse("validation_failed", "Ein Messwert hat falsche Feldtypen.");
      schritte.push(schritt);
    }
  }
  try {
    await recordFlowRun(client, await requireUserId(client), {
      id: runId,
      flowId: body.flowId,
      startedAt: body.startedAt,
      endedAt: body.endedAt,
      lastStep: body.lastStep,
      outcome: body.outcome,
      ...(schritte ? { schritte } : {}),
    });
    return new Response(null, { status: 204 });
  } catch (error) {
    return fromDomainError(error);
  }
}
