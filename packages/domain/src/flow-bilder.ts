import { GYMTAVO_STUDIO_ID } from "./katalog-datei.js";
import { PHOTO_BUCKET } from "./media.js";

/**
 * Titelbilder der Flows: Dateien unter catalog/media/flow-bilder/<flow-key>.jpg,
 * im Bucket der Geraetefotos (equipment-photos, nimmt image/jpeg) unter dem Ordner des Gymtavo-Studios. Der Ordner
 * ist Pflicht: die Lese-Policy auf storage.objects prueft den ersten Pfad-
 * abschnitt als Studio (storage_studio_id), und der Katalog-Ordner ist fuer
 * jeden Angemeldeten lesbar.
 */

export const FLOW_BILD_ENDUNG = ".jpg";

/** Speicherpfad des Titelbilds eines Flows. */
export function flowBildPfad(flowKey: string): string {
  return `${GYMTAVO_STUDIO_ID}/flow-bilder/${flowKey}${FLOW_BILD_ENDUNG}`;
}

export type FlowBildPosten = { datei: string; flowKey: string; storagePath: string };

export type FlowBildPlan = {
  bucket: typeof PHOTO_BUCKET;
  uploads: FlowBildPosten[];
  /** Dateien im Ordner, die kein <flow-key>.jpg sind; sie werden nicht hochgeladen. */
  uebersprungen: string[];
};

const FLOW_KEY = /^[a-z0-9][a-z0-9-]*$/;

/**
 * Plant den Upload aus den Dateinamen des Ordners (ohne Netz, ohne Dateizugriff):
 * nur <flow-key>.jpg mit gueltigem Schluessel, sortiert, damit der Bericht stabil ist.
 */
export function planeFlowBilder(dateinamen: readonly string[]): FlowBildPlan {
  const uploads: FlowBildPosten[] = [];
  const uebersprungen: string[] = [];
  for (const datei of [...dateinamen].sort()) {
    const key = datei.endsWith(FLOW_BILD_ENDUNG) ? datei.slice(0, -FLOW_BILD_ENDUNG.length) : null;
    if (key === null || !FLOW_KEY.test(key)) uebersprungen.push(datei);
    else uploads.push({ datei, flowKey: key, storagePath: flowBildPfad(key) });
  }
  return { bucket: PHOTO_BUCKET, uploads, uebersprungen };
}

export function flowBilderBericht(plan: FlowBildPlan): string {
  const zeilen = [`Flow-Bilder: ${plan.uploads.length} Dateien nach ${plan.bucket}/${GYMTAVO_STUDIO_ID}/flow-bilder/`];
  for (const p of plan.uebersprungen) zeilen.push(`  uebersprungen: ${p}`);
  return zeilen.join("\n");
}
