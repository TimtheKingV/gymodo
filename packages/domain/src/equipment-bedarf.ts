import type { KatalogDatei } from "./katalog-datei.js";
import { EQUIPMENT, type Equipment } from "./trainingsplan-typen.js";

/**
 * Welches Equipment eine Katalog-Uebung braucht (Spec Ein Trainingssystem).
 *
 * Abgeleitet aus dem Schluessel der Geraetetypen, an denen die Uebung haengt:
 * bodyweight -> nichts, dumbbell/kettlebell/miniband (auch gummiband -> miniband) -> das jeweilige Heim-
 * Geraet, alles andere -> studio. Abgeloeste Typen zaehlen nicht; eine
 * Uebung ohne aktiven Typ gilt als Studio-Uebung.
 */

const HEIM: Readonly<Record<string, Equipment>> = {
  dumbbell: "kurzhantel",
  kettlebell: "kettlebell",
  miniband: "miniband",
  gummiband: "miniband",
};

/** Bedarf eines einzelnen Typs: null = Koerpergewicht, sonst das Geraet. */
function typBedarf(key: string): Equipment | null {
  if (key === "bodyweight") return null;
  return HEIM[key] ?? "studio";
}

/** Leichter = kleiner: Koerpergewicht, dann Heim-Geraet (in EQUIPMENT-Reihenfolge), dann studio. */
function gewicht(bedarf: Equipment | null): number {
  if (bedarf === null) return -1;
  // studio steht in EQUIPMENT vorn, ist aber das schwerste.
  return bedarf === "studio" ? EQUIPMENT.length : EQUIPMENT.indexOf(bedarf);
}

export function equipmentBedarf(k: KatalogDatei): Map<string, Equipment[]> {
  const leichtester = new Map<string, Equipment | null>();
  for (const typ of k.equipment) {
    if (typ.retired) continue;
    const bedarf = typBedarf(typ.key);
    for (const uebung of typ.exercises) {
      const bisher = leichtester.get(uebung);
      if (bisher === undefined || gewicht(bedarf) < gewicht(bisher)) leichtester.set(uebung, bedarf);
    }
  }
  const ergebnis = new Map<string, Equipment[]>();
  for (const uebung of k.exercises) {
    const bedarf = leichtester.has(uebung.key) ? leichtester.get(uebung.key)! : "studio";
    if (bedarf === null) ergebnis.set(uebung.key, []);
    else if (bedarf === "studio" || !uebung.bank) ergebnis.set(uebung.key, [bedarf]);
    else ergebnis.set(uebung.key, [bedarf, "bank"]);
  }
  return ergebnis;
}

/** Wer "studio" hat, hat alles; sonst muss jedes Bedarf-Element im Profil stehen. */
export function istVerfuegbar(bedarf: readonly Equipment[], profil: readonly Equipment[]): boolean {
  if (profil.includes("studio")) return true;
  return bedarf.every((e) => profil.includes(e));
}
