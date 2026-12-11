import { z } from "zod";
import { CATEGORIES, GROUPS, LOAD_UNITS, MAX_VOLUME, VOLUME_KINDS } from "./belastung.js";
import { cardioWertSchema } from "./cardio.js";
import { kameraDateiSchema, kameraFehler, tempoDateiSchema } from "./kamera.js";
import { MAX_VIDEO_SECONDS } from "./media.js";
import { BAUSTEINE, BEREICHE, PLAN_TYPEN } from "./trainingsplan-typen.js";

/**
 * Das Format von catalog/gymtavo.json und seine Pruefung.
 *
 * Spec 2026-10-06-gymtavo-katalog-offener-zugang-design.md, Abschnitt 9.1.
 * Die Datei ist die gepflegte Quelle des Gymtavo-Katalogs; geschrieben wird
 * nur, was hier durchgeht. Alle Fehler kommen auf einmal, sonst wird eine
 * Datei mit 162 Uebungen in Dutzenden Laeufen repariert. Jede Meldung nennt
 * Index und Schluessel, weil eine Zeilennummer in einer 6000-Zeilen-Datei
 * niemandem hilft.
 *
 * Objekte sind strict: ein vertippter Feldname soll auffallen, statt still
 * ignoriert zu werden und als fehlender Wert zu enden.
 */

/** Feste id aus Migration 0047. */
export const GYMTAVO_STUDIO_ID = "00000000-0000-4000-8000-000000000001";

export const GRIFFE = [
  "neutral",
  "pronated",
  "supinated",
  "semi_pronated",
  "semi_supinated",
  "rotating",
  "front_rack",
  "none",
] as const;

const schluessel = z.string().regex(/^[a-z0-9_]+$/, "darf nur a-z, 0-9 und _ enthalten");
const text = z.string().trim().min(1, "darf nicht leer sein");
const positiv = z.number().positive("muss groesser als 0 sein");
const nichtNegativ = z.number().nonnegative("darf nicht negativ sein");
const ganzPositiv = z.number().int("muss eine ganze Zahl sein").positive("muss groesser als 0 sein");

// Ein Medienpfad, der aus dem Katalogordner hinausfuehrt, wuerde beliebige
// Dateien des Rechners hochladen, auf dem das Skript laeuft.
const medienPfad = z
  .string()
  .trim()
  .min(1, "darf nicht leer sein")
  .refine(
    (pfad) => !pfad.startsWith("/") && !pfad.split("/").includes(".."),
    "muss relativ zur Datei sein und darf nicht mit .. hinausfuehren",
  );

const einstellungSchema = z.discriminatedUnion("kind", [
  z
    .object({
      key: schluessel,
      label: text,
      kind: z.literal("number"),
      min: z.number().nullable(),
      max: z.number().nullable(),
      step: positiv.nullable(),
      unit: text.nullable(),
    })
    .strict(),
  z
    .object({
      key: schluessel,
      label: text,
      kind: z.literal("enum"),
      allowed_values: z.array(text).min(2, "braucht mindestens zwei Werte"),
    })
    .strict(),
]);

// Alle vier oder keiner: so verlangt es equipment_models_secondary_all_or_none (0046).
const nebenbelastungSchema = z
  .object({ unit: z.enum(LOAD_UNITS), step: positiv, min: nichtNegativ, max: nichtNegativ })
  .strict();

/** Laenge, die als Etikett neben einem Uebungsnamen noch in eine Zeile passt. */
export const MAX_ETIKETT = 20;

const geraetetypSchema = z
  .object({
    key: schluessel,
    name: text,
    // Kurzes Etikett neben dem Uebungsnamen ("Bizepscurl [Kurzhantel]"); der
    // Uebungsname nennt das Geraet nicht mehr (docs/katalog-stilleitfaden.md).
    // Ohne Angabe traegt die Uebung den vollen Typnamen.
    label: text.max(MAX_ETIKETT, `darf hoechstens ${MAX_ETIKETT} Zeichen haben`).nullable().default(null),
    category: z.enum(CATEGORIES),
    group: z.enum(GROUPS),
    // Testnotiz 12.10., #1: der Import loescht nie (Spec 9.1). Ein Typ, der
    // in einem anderen aufgeht, bleibt deshalb stehen und wird abgeloest --
    // ausgeblendet in Listen, aber aufloesbar fuer alte Saetze und Bloecke.
    retired: z.boolean().default(false),
    manufacturer: text.nullable(),
    photo: medienPfad.nullable(),
    load_unit: z.enum(LOAD_UNITS),
    load_step: positiv,
    load_min: nichtNegativ,
    load_max: nichtNegativ.nullable(),
    // Testnotiz 12.10. abends, #3: wo das Rad ohne Historie steht. Ein
    // Ausgangspunkt je Geraet, keine Empfehlung je Person -- eine
    // Beinpresse beginnt hoeher als ein Bizepscurl.
    load_start: nichtNegativ.nullable().default(null),
    secondary: nebenbelastungSchema.nullable(),
    // Welche Werte ein Cardio-Geraet erfasst (Testnotiz 14.10., 18:45 #7).
    cardio_values: z.array(cardioWertSchema).default([]),
    settings: z.array(einstellungSchema),
    exercises: z.array(schluessel),
  })
  .strict();

const uebungSchema = z
  .object({
    key: schluessel,
    name: text,
    description: text.nullable(),
    volume_kind: z.enum(VOLUME_KINDS),
    target_min: ganzPositiv,
    target_max: ganzPositiv,
    video: z
      .object({
        file: medienPfad,
        duration_s: z
          .number()
          .int("muss eine ganze Zahl sein")
          .min(1, "muss mindestens 1 sein")
          .max(MAX_VIDEO_SECONDS, `darf hoechstens ${MAX_VIDEO_SECONDS} sein`),
      })
      .strict()
      .nullable(),
    grip: z.enum(GRIFFE).nullable(),
    muscles: z.array(z.object({ muscle: schluessel, role: z.enum(["primary", "secondary"]) }).strict()),
    review: z.enum(["draft", "reviewed"]),
    sources: z.array(schluessel),
    // true = die Uebung braucht zusaetzlich eine Bank (nur bei Heim-Equipment relevant).
    bank: z.boolean().default(false),
    // Vorhanden = fuer Trainingsplaene freigegeben (Spec Trainingsplan, Abschnitt 2).
    plan: z
      .object({
        baustein: z.enum(BAUSTEINE),
        typ: z.enum(PLAN_TYPEN),
        bereiche: z.array(z.enum(BEREICHE)).default([]),
        // false = frei waehlbar und tauschbar, der Generator schlaegt die Uebung nie vor.
        vorschlag: z.boolean().default(true),
        // Rang innerhalb des Bausteins; kleiner = frueher vorgeschlagen.
        rang: z.number().int("muss eine ganze Zahl sein").min(1, "muss mindestens 1 sein").max(999, "darf hoechstens 999 sein").default(100),
      })
      .strict()
      .optional(),
    // Kameraprofil und Uebungstempo (Migration 0077); ohne Angabe bleibt die Uebung ohne beides.
    kamera: kameraDateiSchema.optional(),
    tempo: tempoDateiSchema.optional(),
  })
  .strict();

const httpsAdresse = z.string().regex(/^https:\/\/\S+$/, "muss eine https-Adresse sein");

// Spec 2026-10-10-gymtavo-katalog-geraeteeinrichtung-design.md, 6.2.
// Die Belastung ist hier nullable und wird in querPruefen als Ganzes
// geprueft -- zod kennt "alle vier oder keins" ueber Geschwisterfelder nicht.
const produktSchema = z
  .object({
    key: schluessel,
    manufacturer: text,
    series: text.nullable(),
    name: text,
    model_code: text.nullable(),
    product_url: httpsAdresse.nullable(),
    types: z.array(schluessel).min(1, "braucht mindestens einen Geraetetyp"),
    note: text.nullable(),
    photo: medienPfad.nullable(),
    photo_rights: z.enum(["pending", "cleared"]),
    load_unit: z.enum(LOAD_UNITS).nullable(),
    load_step: positiv.nullable(),
    load_min: nichtNegativ.nullable(),
    load_max: nichtNegativ.nullable(),
    secondary: nebenbelastungSchema.nullable(),
  })
  .strict();

const katalogSchema = z
  .object({
    format: z.literal(1),
    muscles: z.array(z.object({ key: schluessel, name: text }).strict()),
    sources: z.array(
      z
        .object({
          key: schluessel,
          title: text,
          url: httpsAdresse,
          accessed_at: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, "muss ein Datum JJJJ-MM-TT sein"),
        })
        .strict(),
    ),
    equipment: z.array(geraetetypSchema),
    exercises: z.array(uebungSchema),
    // Optional (Plan-Entscheidung P2): Dateien von vor Etappe B bleiben gueltig.
    products: z.array(produktSchema).default([]),
  })
  .strict();

export type KatalogDatei = z.infer<typeof katalogSchema>;
export type Geraetetyp = KatalogDatei["equipment"][number];
export type Uebung = KatalogDatei["exercises"][number];
export type Einstellung = Geraetetyp["settings"][number];
export type Produkt = KatalogDatei["products"][number];

export type Pruefung<T> = { ok: true; wert: T } | { ok: false; fehler: string[] };

const TYPEN: Record<string, string> = {
  string: "Text",
  number: "Zahl",
  integer: "ganze Zahl",
  boolean: "Wahrheitswert",
  object: "Objekt",
  array: "Liste",
  null: "null",
};

function meldung(issue: z.ZodIssue): string {
  switch (issue.code) {
    case z.ZodIssueCode.invalid_type:
      // int() meldet eine Kommazahl als invalid_type mit expected "integer";
      // die eigene Meldung aus dem Schema sagt das verstaendlicher.
      if (issue.expected === "integer") return issue.message;
      return issue.received === "undefined"
        ? "fehlt"
        : `muss ${TYPEN[issue.expected] ?? issue.expected} sein, ist ${TYPEN[issue.received] ?? issue.received}`;
    case z.ZodIssueCode.invalid_literal:
      return `muss ${JSON.stringify(issue.expected)} sein`;
    case z.ZodIssueCode.invalid_enum_value:
      return `ist ${JSON.stringify(issue.received)}, erlaubt: ${issue.options.join(", ")}`;
    case z.ZodIssueCode.invalid_union_discriminator:
      return `muss ${issue.options.map(String).join(" oder ")} sein`;
    case z.ZodIssueCode.unrecognized_keys:
      return `unbekanntes Feld ${issue.keys.map((k) => `"${k}"`).join(", ")}`;
    default:
      return issue.message;
  }
}

function istObjekt(wert: unknown): wert is Record<string | number, unknown> {
  return typeof wert === "object" && wert !== null;
}

/** 'equipment[2] "laufband" secondary.max' -- Index und Schluessel, damit man den Eintrag findet. */
export function ort(roh: unknown, pfad: ReadonlyArray<string | number>): string {
  let text = "";
  let knoten: unknown = roh;
  for (const teil of pfad) {
    knoten = istObjekt(knoten) ? knoten[teil] : undefined;
    if (typeof teil === "number") {
      text += `[${teil}]`;
      if (istObjekt(knoten) && typeof knoten.key === "string") text += ` "${knoten.key}"`;
    } else {
      text += text === "" ? teil : text.endsWith('"') ? ` ${teil}` : `.${teil}`;
    }
  }
  return text === "" ? "Datei" : text;
}

function doppelte(werte: readonly string[]): string[] {
  const gesehen = new Set<string>();
  const doppelt = new Set<string>();
  for (const wert of werte) {
    if (gesehen.has(wert)) doppelt.add(wert);
    gesehen.add(wert);
  }
  return [...doppelt];
}

/** Was zod nicht sieht: Verweise zwischen Listen, Doppelte, Grenzen untereinander. */
/** Ganzzahliges Vielfaches, tolerant gegen 0,1-Rundungsfehler. */
function aufRaster(abstand: number, schritt: number): boolean {
  const n = abstand / schritt;
  return Math.abs(n - Math.round(n)) < 1e-6;
}

function querPruefen(k: KatalogDatei): string[] {
  const fehler: string[] = [];
  const eindeutig = (wo: string, schluessel: string[]) => {
    for (const d of doppelte(schluessel)) fehler.push(`${wo}: Schluessel "${d}" kommt mehrfach vor`);
  };
  eindeutig("muscles", k.muscles.map((m) => m.key));
  eindeutig("sources", k.sources.map((q) => q.key));
  eindeutig("equipment", k.equipment.map((g) => g.key));
  eindeutig("exercises", k.exercises.map((u) => u.key));
  eindeutig("products", k.products.map((p) => p.key));

  const uebungen = new Set(k.exercises.map((u) => u.key));
  const muskeln = new Set(k.muscles.map((m) => m.key));
  const quellen = new Set(k.sources.map((q) => q.key));
  const zugeordnet = new Set<string>();

  k.equipment.forEach((g, i) => {
    const wo = `equipment[${i}] "${g.key}"`;
    if (g.load_max !== null && g.load_max < g.load_min) fehler.push(`${wo}: load_max ist kleiner als load_min`);
    if (g.load_start !== null) {
      // Die App rastet den Startwert ohnehin ein; ein Wert daneben waere
      // still ein anderer, als in der Datei steht.
      if (g.load_start < g.load_min || (g.load_max !== null && g.load_start > g.load_max)) {
        fehler.push(`${wo}: load_start liegt ausserhalb von load_min bis load_max`);
      } else if (!aufRaster(g.load_start - g.load_min, g.load_step)) {
        fehler.push(`${wo}: load_start liegt nicht auf dem Raster von load_step`);
      }
    }
    if (g.secondary !== null && g.secondary.max < g.secondary.min) {
      fehler.push(`${wo}: secondary.max ist kleiner als secondary.min`);
    }
    eindeutig(`${wo} settings`, g.settings.map((e) => e.key));
    g.settings.forEach((e, j) => {
      const woE = `${wo} settings[${j}] "${e.key}"`;
      if (e.kind === "number" && e.min !== null && e.max !== null && e.max < e.min) {
        fehler.push(`${woE}: max ist kleiner als min`);
      }
      if (e.kind === "enum") {
        for (const d of doppelte(e.allowed_values)) fehler.push(`${woE}: allowed_values enthaelt "${d}" mehrfach`);
      }
    });
    // Die Cardio-Kachel muss genau die Cardio-Geraete zeigen: sonst stuende
    // ein Laufband unter "Geraete" mit kg-Logik im Kopf des Mitglieds.
    if (g.group === "cardio" && g.category !== "cardio") {
      fehler.push(`${wo}: group "cardio" passt nur zu category "cardio"`);
    }
    if (g.category === "cardio" && g.group !== "cardio") {
      fehler.push(`${wo}: category "cardio" verlangt group "cardio"`);
    }
    if (g.category === "cardio" && g.cardio_values.length === 0) {
      fehler.push(`${wo}: category "cardio" verlangt cardio_values`);
    }
    if (g.category !== "cardio" && g.cardio_values.length > 0) {
      fehler.push(`${wo}: cardio_values nur bei category "cardio"`);
    }
    for (const d of doppelte(g.cardio_values)) fehler.push(`${wo}: cardio_values enthaelt "${d}" mehrfach`);
    eindeutig(`${wo} exercises`, g.exercises);
    for (const u of g.exercises) {
      if (!uebungen.has(u)) fehler.push(`${wo} exercises: Uebung "${u}" gibt es in exercises nicht`);
      // Ein abgeloester Typ steht in keiner Liste -- eine Uebung nur dort
      // waere genauso unerreichbar wie eine ohne Typ.
      if (!g.retired) zugeordnet.add(u);
    }
  });

  k.exercises.forEach((u, i) => {
    const wo = `exercises[${i}] "${u.key}"`;
    if (u.target_max < u.target_min) fehler.push(`${wo}: target_max ist kleiner als target_min`);
    if (u.target_max > MAX_VOLUME[u.volume_kind]) {
      fehler.push(`${wo}: target_max ist groesser als ${MAX_VOLUME[u.volume_kind]} (Obergrenze fuer ${u.volume_kind})`);
    }
    for (const f of kameraFehler(u.kamera, u.tempo, u.volume_kind, { nurFreigeschaltet: true })) fehler.push(`${wo}: ${f}`);
    // Eine Uebung ohne Geraetetyp waere in der App unerreichbar.
    if (!zugeordnet.has(u.key)) fehler.push(`${wo}: haengt an keinem Geraetetyp`);
    if (!u.muscles.some((m) => m.role === "primary")) {
      fehler.push(`${wo}: braucht mindestens einen Muskel mit role "primary"`);
    }
    for (const d of doppelte(u.muscles.map((m) => m.muscle))) fehler.push(`${wo} muscles: Muskel "${d}" kommt mehrfach vor`);
    for (const m of u.muscles) {
      if (!muskeln.has(m.muscle)) fehler.push(`${wo} muscles: Muskel "${m.muscle}" gibt es in muscles nicht`);
    }
    for (const q of u.sources) {
      if (!quellen.has(q)) fehler.push(`${wo} sources: Quelle "${q}" gibt es in sources nicht`);
    }
  });
  const typen = new Set(k.equipment.map((g) => g.key));
  const abgeloest = new Set(k.equipment.filter((g) => g.retired).map((g) => g.key));
  k.products.forEach((p, i) => {
    const wo = `products[${i}] "${p.key}"`;
    for (const d of doppelte(p.types)) fehler.push(`${wo} types: Geraetetyp "${d}" kommt mehrfach vor`);
    for (const t of p.types) {
      if (!typen.has(t)) fehler.push(`${wo} types: Geraetetyp "${t}" gibt es in equipment nicht`);
      // Das Portal bietet abgeloeste Typen nicht mehr an; ein Produkt dort
      // waere eine Vorlage, die niemand findet.
      if (abgeloest.has(t)) fehler.push(`${wo} types: Geraetetyp "${t}" ist abgeloest`);
    }
    // Wie catalog_products_load_all_or_none (0050): ein halbes Raster ist keins.
    const gesetzt = [p.load_unit, p.load_step, p.load_min, p.load_max].filter((w) => w !== null).length;
    if (gesetzt !== 0 && gesetzt !== 4) {
      fehler.push(`${wo}: load_unit, load_step, load_min und load_max nur alle zusammen oder keins`);
    }
    if (p.load_min !== null && p.load_max !== null && p.load_max < p.load_min) {
      fehler.push(`${wo}: load_max ist kleiner als load_min`);
    }
    if (p.secondary !== null && p.secondary.max < p.secondary.min) {
      fehler.push(`${wo}: secondary.max ist kleiner als secondary.min`);
    }
  });
  return fehler;
}

export function pruefeKatalog(roh: unknown): Pruefung<KatalogDatei> {
  const ergebnis = katalogSchema.safeParse(roh);
  if (!ergebnis.success) {
    return { ok: false, fehler: ergebnis.error.issues.map((issue) => `${ort(roh, issue.path)}: ${meldung(issue)}`) };
  }
  const fehler = querPruefen(ergebnis.data);
  return fehler.length > 0 ? { ok: false, fehler } : { ok: true, wert: ergebnis.data };
}
