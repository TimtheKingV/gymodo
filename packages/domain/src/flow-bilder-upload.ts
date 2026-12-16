import { readFileSync } from "node:fs";
import { join } from "node:path";
import type { SupabaseClient } from "@supabase/supabase-js";
import { DomainError } from "./errors.js";
import type { FlowBildPlan } from "./flow-bilder.js";

/**
 * Laedt die geplanten Flow-Bilder hoch (`upsert`: ein neu erzeugtes Bild ersetzt
 * das alte unter demselben Pfad). Fasst weder Produktfotos noch Videos noch
 * Katalogdatensaetze an. Mit `trocken` passiert nichts.
 * Rueckgabe: Zahl der hochgeladenen Dateien (0 im Trockenlauf).
 */
export async function ladeFlowBilderHoch(
  admin: SupabaseClient,
  plan: FlowBildPlan,
  ordner: string,
  optionen: { trocken: boolean },
): Promise<number> {
  if (optionen.trocken) return 0;
  for (const p of plan.uploads) {
    const bytes = readFileSync(join(ordner, p.datei));
    const { error } = await admin.storage.from(plan.bucket).upload(p.storagePath, bytes, { contentType: "image/jpeg", upsert: true });
    if (error) throw new DomainError("internal", `${p.datei}: Upload fehlgeschlagen (${error.message})`);
  }
  return plan.uploads.length;
}
