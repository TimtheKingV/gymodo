import type { SupabaseClient } from "@supabase/supabase-js";
import { DomainError } from "./errors.js";
import { MEDIA_URL_TTL_SECONDS, VIDEO_BUCKET } from "./media.js";
import { signMediaUrls } from "./media-store.js";
import type { Bereich, Equipment, FlowArt, FokusBereich } from "./trainingsplan-typen.js";

export type FlowSchritt = {
  position: number;
  name: string;
  beschreibung: string | null;
  workS: number;
  restS: number;
  istWarmup: boolean;
  /** Verweis auf eine Katalog-Uebung (deren Video die App zeigen kann); null = kein Verweis. */
  exerciseId: string | null;
};

export type Flow = {
  id: string;
  studioId: string;
  key: string;
  titel: string;
  beschreibung: string | null;
  level: "einsteiger" | "mittel" | "fortgeschritten" | null;
  art: FlowArt | null;
  fokus: FokusBereich[];
  bereiche: Bereich[];
  equipment: Equipment[];
  /** Speicherpfad des Titelbilds (Bucket der Katalogvideos); null = kein Bild. */
  bildPfad: string | null;
  /** Signierte Adresse des Titelbilds (15 Minuten); null = kein Bild oder Signieren fehlgeschlagen. */
  bildUrl: string | null;
  schritte: FlowSchritt[];
  dauerS: number;
};

/**
 * Kamera-Messwert eines Schritts, wie ihn die App schickt: Position und genau einer der beiden Werte.
 * Ein Schritt ohne Messwert fehlt in der Liste (keine 0). Uebung, Katalogschluessel und Arbeitsdauer
 * zum Zeitpunkt des Laufs haelt der Server selbst fest (`recordFlowRun`), weil Flows neu eingespielt
 * werden und `flow_steps` nur nach Position geschluesselt ist.
 */
export type FlowRunSchritt = {
  /** 1-basiert, wie flow_steps.position. */
  position: number;
  wiederholungen: number | null;
  gehaltenS: number | null;
};

export type FlowRunEingabe = {
  id: string;
  flowId: string;
  startedAt: string;
  endedAt: string;
  lastStep: number;
  outcome: "finished" | "aborted";
  schritte?: FlowRunSchritt[];
};

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const ISO_ZEIT = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(\.\d{1,6})?(Z|[+-]\d{2}:\d{2})$/;

/**
 * Strikter ISO-8601-Zeitpunkt mit Zeitzone. Date.parse ist zu nachsichtig
 * (nimmt z. B. den 30. Februar), die Datenbank lehnt ihn aber ab -- das wuerde
 * als 500 enden und von der App endlos wiederholt.
 */
export function istIsoZeitpunkt(wert: unknown): wert is string {
  if (typeof wert !== "string") return false;
  const m = ISO_ZEIT.exec(wert);
  if (!m) return false;
  const [jahr, monat, tag, std, min, sek] = [m[1], m[2], m[3], m[4], m[5], m[6]].map(Number) as [number, number, number, number, number, number];
  if (monat < 1 || monat > 12 || std > 23 || min > 59 || sek > 59) return false;
  if (tag < 1 || tag > new Date(Date.UTC(jahr, monat, 0)).getUTCDate()) return false;
  const offset = m[8]!;
  if (offset !== "Z") {
    const [oh, om] = [Number(offset.slice(1, 3)), Number(offset.slice(4, 6))];
    if (oh > 23 || om > 59) return false;
  }
  return !Number.isNaN(Date.parse(wert));
}

/**
 * Gesamtdauer in Sekunden: Arbeit plus Pause. Die Pause des LETZTEN Schritts
 * zaehlt nicht (nach ihm ist der Flow fertig; die App ignoriert sie).
 */
export function flowDauerS(schritte: Pick<FlowSchritt, "workS" | "restS">[]): number {
  return schritte.reduce((summe, s, i) => summe + s.workS + (i === schritte.length - 1 ? 0 : s.restS), 0);
}

/** Formatpruefung ohne Datenbank: IDs als UUID, Zeitpunkte als strenges ISO-8601, Ende nicht vor Start. */
export function pruefeFlowRunFormat(run: FlowRunEingabe): void {
  if (!UUID.test(run.id)) throw new DomainError("validation_failed", "Die Lauf-ID ist keine gueltige UUID.");
  if (!UUID.test(run.flowId)) throw new DomainError("validation_failed", "Die Flow-ID ist keine gueltige UUID.");
  if (!istIsoZeitpunkt(run.startedAt) || !istIsoZeitpunkt(run.endedAt)) {
    throw new DomainError("validation_failed", "Start und Ende muessen gueltige Zeitpunkte sein.");
  }
  if (Date.parse(run.endedAt) < Date.parse(run.startedAt)) throw new DomainError("validation_failed", "Das Ende liegt vor dem Start.");
}

/** Prueft einen gemeldeten Durchlauf gegen die Schrittzahl des Flows. */
export function pruefeFlowRun(run: FlowRunEingabe, schrittAnzahl: number): FlowRunEingabe {
  pruefeFlowRunFormat(run);
  if (!Number.isInteger(run.lastStep) || run.lastStep < 1 || run.lastStep > schrittAnzahl) {
    throw new DomainError("validation_failed", "Der letzte Schritt liegt ausserhalb des Flows.");
  }
  if (run.outcome === "finished" && run.lastStep !== schrittAnzahl) {
    throw new DomainError("validation_failed", "Ein beendeter Flow muss beim letzten Schritt enden.");
  }
  pruefeSchritte(run.schritte ?? [], schrittAnzahl);
  return run;
}

const istNichtNegativ = (wert: number | null): boolean => wert !== null && Number.isInteger(wert) && wert >= 0;

function pruefeSchritte(schritte: FlowRunSchritt[], schrittAnzahl: number): void {
  const gesehen = new Set<number>();
  for (const s of schritte) {
    if (!Number.isInteger(s.position) || s.position < 1 || s.position > schrittAnzahl) {
      throw new DomainError("validation_failed", "Ein Messwert liegt ausserhalb des Flows.");
    }
    if (gesehen.has(s.position)) throw new DomainError("validation_failed", "Ein Schritt hat mehr als einen Messwert.");
    gesehen.add(s.position);
    const mitWdh = s.wiederholungen !== null;
    const mitHalten = s.gehaltenS !== null;
    if (mitWdh === mitHalten) {
      throw new DomainError("validation_failed", "Ein Messwert hat genau Wiederholungen oder Haltezeit.");
    }
    if (!istNichtNegativ(mitWdh ? s.wiederholungen : s.gehaltenS)) {
      throw new DomainError("validation_failed", "Ein Messwert muss eine ganze Zahl ab 0 sein.");
    }
  }
}

type SchrittZeile = {
  position: number;
  name: string;
  beschreibung: string | null;
  work_s: number;
  rest_s: number;
  is_warmup: boolean;
  exercise_id: string | null;
};

type FlowZeile = {
  id: string;
  studio_id: string;
  key: string;
  titel: string;
  beschreibung: string | null;
  level: Flow["level"];
  art: FlowArt | null;
  fokus: FokusBereich[];
  bereiche: Bereich[];
  equipment: Equipment[];
  bild_pfad: string | null;
  flow_steps: SchrittZeile[] | null;
};

/** Alle sichtbaren Flows (nach Titel), Schritte nach Position. */
export async function listFlows(client: SupabaseClient): Promise<Flow[]> {
  const { data, error } = await client
    .from("flows")
    .select("id, studio_id, key, titel, beschreibung, level, art, fokus, bereiche, equipment, bild_pfad, flow_steps(position, name, beschreibung, work_s, rest_s, is_warmup, exercise_id)")
    .order("titel", { ascending: true });
  if (error) throw new DomainError("internal", "Flows konnten nicht geladen werden.");
  const zeilen = (data ?? []) as unknown as FlowZeile[];
  // Eine Anfrage fuer alle Bilder. Schlaegt das Signieren fehl, bleiben die Flows ohne Bild (kein Fehler).
  const bildUrls = await signMediaUrls(
    client,
    VIDEO_BUCKET,
    [...new Set(zeilen.flatMap((f) => (f.bild_pfad ? [f.bild_pfad] : [])))],
    MEDIA_URL_TTL_SECONDS,
  ).catch(() => new Map<string, string>());
  return zeilen.map((f) => {
    const schritte: FlowSchritt[] = (f.flow_steps ?? [])
      .map((s) => ({
        position: s.position,
        name: s.name,
        beschreibung: s.beschreibung,
        workS: s.work_s,
        restS: s.rest_s,
        istWarmup: s.is_warmup,
        exerciseId: s.exercise_id,
      }))
      .sort((a, b) => a.position - b.position);
    return {
      id: f.id,
      studioId: f.studio_id,
      key: f.key,
      titel: f.titel,
      beschreibung: f.beschreibung,
      level: f.level,
      art: f.art,
      fokus: f.fokus,
      bereiche: f.bereiche,
      equipment: f.equipment,
      bildPfad: f.bild_pfad ?? null,
      bildUrl: f.bild_pfad ? (bildUrls.get(f.bild_pfad) ?? null) : null,
      schritte,
      dauerS: flowDauerS(schritte),
    };
  });
}

type LaufSchrittZeile = {
  position: number;
  work_s: number;
  exercise_id: string | null;
  exercises: { catalog_key: string | null } | null;
};

/**
 * Speichert einen Durchlauf samt Messwerten. Idempotent: dieselbe `id` erneut zu senden aendert nichts
 * (Lauf ueber `id`, Messwerte ueber `run_id,position`, jeweils ignoreDuplicates). Je Messwert schreibt
 * der Server den Schnappschuss des Flow-Schritts mit: Uebung, ihren Katalogschluessel (null bei
 * Studio-Uebungen oder ohne Verweis) und die Arbeitsdauer.
 */
export async function recordFlowRun(client: SupabaseClient, userId: string, run: FlowRunEingabe): Promise<void> {
  pruefeFlowRunFormat(run);
  const flow = await client
    .from("flows")
    .select("studio_id, flow_steps(position, work_s, exercise_id, exercises(catalog_key))")
    .eq("id", run.flowId)
    .maybeSingle();
  if (flow.error) throw new DomainError("internal", "Der Flow konnte nicht geladen werden.");
  if (!flow.data) throw new DomainError("not_found", "Der Flow wurde nicht gefunden.");
  const zeile = flow.data as unknown as { studio_id: string; flow_steps: LaufSchrittZeile[] | null };
  const flowSchritte = new Map((zeile.flow_steps ?? []).map((s) => [s.position, s]));
  pruefeFlowRun(run, flowSchritte.size);
  const schritte = (run.schritte ?? []).map((s) => {
    const fs = flowSchritte.get(s.position);
    if (!fs) throw new DomainError("validation_failed", "Ein Messwert liegt ausserhalb des Flows.");
    return {
      run_id: run.id,
      position: s.position,
      exercise_id: fs.exercise_id,
      exercise_key: fs.exercises?.catalog_key ?? null,
      work_s: fs.work_s,
      wiederholungen: s.wiederholungen,
      gehalten_s: s.gehaltenS,
    };
  });
  const { error } = await client.from("flow_runs").upsert(
    {
      id: run.id,
      flow_id: run.flowId,
      user_id: userId,
      studio_id: zeile.studio_id,
      started_at: run.startedAt,
      ended_at: run.endedAt,
      last_step: run.lastStep,
      outcome: run.outcome,
    },
    { onConflict: "id", ignoreDuplicates: true },
  );
  if (error) throw new DomainError("internal", "Der Durchlauf konnte nicht gespeichert werden.");
  if (schritte.length === 0) return;
  const { error: fehlerSchritte } = await client
    .from("flow_run_steps")
    .upsert(schritte, { onConflict: "run_id,position", ignoreDuplicates: true });
  if (fehlerSchritte) throw new DomainError("internal", "Die Messwerte konnten nicht gespeichert werden.");
}
