import type { KatalogDatei } from "./katalog-datei.js";
import { equipmentBedarf } from "./equipment-bedarf.js";
import { kameraSpalten } from "./kamera.js";
import { fotoPraefix, videoPraefix, type Medien, type Medium } from "./katalog-medien.js";
import { PHOTO_BUCKET, VIDEO_BUCKET } from "./media.js";

/**
 * Vergleicht die Katalogdatei mit dem Ist-Stand des Gymtavo-Studios und
 * entscheidet je Zeile: neu, geaendert, unveraendert. Rein und ohne Netz --
 * der Trockenlauf zeigt genau diesen Plan, der echte Lauf fuehrt ihn aus.
 *
 * Geloescht wird nie (Spec 9.1): Saetze und Studio-Zuordnungen zeigen auf
 * Katalogzeilen. Was nur noch in der Datenbank steht, landet in `gemeldet`.
 */

export type GeraetetypZeile = {
  catalog_key: string;
  name: string;
  category: string;
  equipment_group: string;
  retired: boolean;
  manufacturer: string | null;
  photo_path: string | null;
  load_unit: string;
  load_step: number;
  load_min: number;
  load_max: number | null;
  load_start: number | null;
  secondary_unit: string | null;
  secondary_step: number | null;
  secondary_min: number | null;
  secondary_max: number | null;
  cardio_werte: string[];
};

export type EinstellungZeile = {
  key: string;
  label: string;
  kind: string;
  min_value: number | null;
  max_value: number | null;
  step_value: number | null;
  unit: string | null;
  allowed_values: string[] | null;
  sort_order: number;
};

export type UebungZeile = {
  catalog_key: string;
  name: string;
  description: string | null;
  volume_kind: string;
  target_min: number;
  target_max: number;
  plan_baustein: string | null;
  plan_typ: string | null;
  plan_bereiche: string[];
  /** false: nur frei waehlbar, kein Generator-Vorschlag. */
  plan_vorschlag: boolean;
  /** Benoetigtes Equipment (Migration 0082), abgeleitet aus den Geraetetypen der Uebung. */
  equipment_bedarf: string[];
  /** Rang im Plan (1-999, Standard 100). */
  plan_rang: number;
  /** Etikett des ersten nicht abgeloesten Geraetetyps der Uebung; null nur ohne solchen Typ. */
  geraet_label: string | null;
  /** Kameraprofil und Tempo (Migration 0077); alle null ohne kamera in der Datei. */
  kamera_profil: string | null;
  kamera_signal: string | null;
  kamera_seite: string | null;
  tempo_senken_s: number | null;
  tempo_halten_s: number | null;
  tempo_heben_s: number | null;
  tempo_beginnt_mit: string | null;
  /** In Reihenfolge der Katalogdatei; Name aus dem Muskelverzeichnis der Datei. */
  muscles: { key: string; name: string; role: "primary" | "secondary" }[];
};

export type ProduktZeile = {
  catalog_key: string;
  manufacturer: string;
  series: string | null;
  name: string;
  model_code: string | null;
  product_url: string | null;
  note: string | null;
  photo_path: string | null;
  photo_rights: "pending" | "cleared";
  load_unit: string | null;
  load_step: number | null;
  load_min: number | null;
  load_max: number | null;
  secondary_unit: string | null;
  secondary_step: number | null;
  secondary_min: number | null;
  secondary_max: number | null;
};

export type IstProdukt = ProduktZeile & { id: string };
export type IstProduktTyp = { product_id: string; equipment_model_id: string };

export type IstGeraetetyp = Omit<GeraetetypZeile, "catalog_key"> & { id: string; catalog_key: string | null };
export type IstEinstellung = EinstellungZeile & { id: string; equipment_model_id: string };
export type IstUebung = Omit<UebungZeile, "catalog_key"> & { id: string; catalog_key: string | null };
export type IstVerknuepfung = { id: string; equipment_model_id: string; exercise_id: string; sort_order: number };
export type IstVideo = { id: string; equipment_model_exercise_id: string; storage_path: string; duration_s: number };

export type IstStand = {
  geraetetypen: IstGeraetetyp[];
  einstellungen: IstEinstellung[];
  uebungen: IstUebung[];
  verknuepfungen: IstVerknuepfung[];
  videos: IstVideo[];
  produkte: IstProdukt[];
  produktTypen: IstProduktTyp[];
  /** "<bucket>/<pfad>" aller Objekte unter <Gymtavo-ID>/catalog/ (photos, videos, products). */
  objekte: ReadonlySet<string>;
};

export type Art = "neu" | "geaendert" | "unveraendert";
export type Posten<Z> = { schluessel: string; art: Art; felder: string[]; id: string | null; zeile: Z };

export type ImportPlan = {
  geraetetypen: Posten<GeraetetypZeile>[];
  einstellungen: Posten<EinstellungZeile & { geraetetyp: string }>[];
  uebungen: Posten<UebungZeile>[];
  verknuepfungen: Posten<{ geraetetyp: string; uebung: string; sort_order: number }>[];
  videos: Posten<{ geraetetyp: string; uebung: string; storage_path: string; duration_s: number }>[];
  produkte: Posten<ProduktZeile>[];
  produktTypen: Posten<{ produkt: string; geraetetyp: string }>[];
  uploads: Medium[];
  gemeldet: {
    geraetetypen: string[];
    uebungen: string[];
    einstellungen: string[];
    verknuepfungen: string[];
    videos: string[];
    ersetzteMedien: string[];
    ohneSchluessel: string[];
    /** Geraetetypen, deren Foto aus dem Portal stammt und deshalb bleibt. */
    fremdeFotos: string[];
    /** Verknuepfungen mit Portalvideo, an die der Import kein zweites haengt. */
    fremdeVideos: string[];
    produkte: string[];
    produktTypen: string[];
    /** Produktfotos in der Datei, deren Rechte offen sind -- nicht hochgeladen. */
    zurueckgehalteneFotos: string[];
    /** "<key>: <bucket>/<pfad>" -- Rechte entzogen, photo_path geleert, Objekt bleibt. */
    entzogeneFotos: string[];
  };
};

const GERAETETYP_FELDER = [
  "name", "category", "equipment_group", "retired", "manufacturer", "photo_path", "load_unit", "load_step", "load_min", "load_max", "load_start",
  "secondary_unit", "secondary_step", "secondary_min", "secondary_max", "cardio_werte",
] as const;
const EINSTELLUNG_FELDER = [
  "label", "kind", "min_value", "max_value", "step_value", "unit", "allowed_values", "sort_order",
] as const;
const UEBUNG_FELDER = ["name", "description", "volume_kind", "target_min", "target_max", "plan_baustein", "plan_typ", "plan_bereiche", "plan_vorschlag", "equipment_bedarf", "plan_rang", "geraet_label", "kamera_profil", "kamera_signal", "kamera_seite", "tempo_senken_s", "tempo_halten_s", "tempo_heben_s", "tempo_beginnt_mit", "muscles"] as const;
const PRODUKT_FELDER = [
  "manufacturer", "series", "name", "model_code", "product_url", "note", "photo_path", "photo_rights",
  "load_unit", "load_step", "load_min", "load_max", "secondary_unit", "secondary_step", "secondary_min", "secondary_max",
] as const;

// PostgREST liefert numeric je nach Groesse als Zahl oder als Text. Ohne
// diesen Vergleich meldete jeder zweite Lauf das Laufband (0.1) als geaendert.
// Tiefer Vergleich nach Inhalt: Postgres liefert jsonb-Schluessel in anderer
// Reihenfolge als geschrieben; die Reihenfolge von Listenelementen zaehlt.
function inhaltGleich(a: unknown, b: unknown): boolean {
  if (Array.isArray(a) || Array.isArray(b)) {
    return Array.isArray(a) && Array.isArray(b) && a.length === b.length && a.every((x, i) => inhaltGleich(x, b[i]));
  }
  if (typeof a === "object" && a !== null && typeof b === "object" && b !== null) {
    const ka = Object.keys(a);
    return ka.length === Object.keys(b).length && ka.every((k) => k in b && inhaltGleich((a as Record<string, unknown>)[k], (b as Record<string, unknown>)[k]));
  }
  return a === b;
}

function gleich(a: unknown, b: unknown): boolean {
  if (a === null || a === undefined || b === null || b === undefined) return (a ?? null) === (b ?? null);
  if (typeof a === "number" || typeof b === "number") return Number(a) === Number(b);
  if (Array.isArray(a) || Array.isArray(b)) return inhaltGleich(a, b);
  return a === b;
}

function vergleiche<Z extends Record<string, unknown>>(
  schluessel: string,
  zeile: Z,
  ist: (Record<string, unknown> & { id: string }) | undefined,
  felder: readonly (keyof Z & string)[],
): Posten<Z> {
  if (ist === undefined) return { schluessel, art: "neu", felder: [], id: null, zeile };
  const anders = felder.filter((f) => !gleich(zeile[f], ist[f]));
  return { schluessel, art: anders.length > 0 ? "geaendert" : "unveraendert", felder: anders, id: ist.id, zeile };
}

/** Bedarf einer Uebung; fehlt er, ist der Katalog inkonsistent (equipmentBedarf deckt jede Uebung ab). */
function bedarfVon<T>(bedarf: ReadonlyMap<string, T>, key: string): T {
  const b = bedarf.get(key);
  if (b === undefined) throw new Error(`Kein Equipment-Bedarf fuer ${key}`);
  return b;
}

export function planeImport(k: KatalogDatei, medien: Medien, ist: IstStand): ImportPlan {
  const gemeldet: ImportPlan["gemeldet"] = {
    geraetetypen: [], uebungen: [], einstellungen: [], verknuepfungen: [], videos: [], ersetzteMedien: [], ohneSchluessel: [],
    fremdeFotos: [], fremdeVideos: [], produkte: [], produktTypen: [], zurueckgehalteneFotos: [], entzogeneFotos: [],
  };
  const fremdesFotoBleibt = new Set<string>();
  const ersetzt = new Set<string>();
  const typNachKey = new Map(ist.geraetetypen.flatMap((g) => (g.catalog_key === null ? [] : [[g.catalog_key, g] as const])));
  const uebungNachKey = new Map(ist.uebungen.flatMap((u) => (u.catalog_key === null ? [] : [[u.catalog_key, u] as const])));
  const uebungNameNachId = new Map(ist.uebungen.map((u) => [u.id, u.catalog_key ?? u.name]));
  const uebungDatei = new Map(k.exercises.map((u) => [u.key, u]));

  const geraetetypen = k.equipment.map((g) => {
    const zeile: GeraetetypZeile = {
      catalog_key: g.key,
      name: g.name,
      category: g.category,
      equipment_group: g.group,
      retired: g.retired,
      manufacturer: g.manufacturer,
      photo_path: medien.fotos.get(g.key)?.storagePath ?? null,
      load_unit: g.load_unit,
      load_step: g.load_step,
      load_min: g.load_min,
      load_max: g.load_max,
      load_start: g.load_start,
      secondary_unit: g.secondary?.unit ?? null,
      secondary_step: g.secondary?.step ?? null,
      secondary_min: g.secondary?.min ?? null,
      secondary_max: g.secondary?.max ?? null,
      cardio_werte: g.cardio_values,
    };
    const istTyp = typNachKey.get(g.key);
    const altesFoto = istTyp?.photo_path;
    // Ein Foto ausserhalb des eigenen Praefixes hat jemand im Portal gesetzt.
    // Der Import ersetzt es nicht -- wie bei Videos -- und meldet die Stelle.
    if (altesFoto && !altesFoto.startsWith(fotoPraefix(g.key))) {
      zeile.photo_path = altesFoto;
      fremdesFotoBleibt.add(g.key);
      gemeldet.fremdeFotos.push(g.key);
    }
    const posten = vergleiche(g.key, zeile, istTyp, GERAETETYP_FELDER);
    if (posten.felder.includes("photo_path") && altesFoto?.startsWith(fotoPraefix(g.key))) {
      ersetzt.add(`${PHOTO_BUCKET}/${altesFoto}`);
    }
    return posten;
  });

  const einstellungen = k.equipment.flatMap((g) => {
    const istTyp = typNachKey.get(g.key);
    const istListe = istTyp === undefined ? [] : ist.einstellungen.filter((e) => e.equipment_model_id === istTyp.id);
    const dateiKeys = new Set(g.settings.map((e) => e.key));
    for (const e of istListe) if (!dateiKeys.has(e.key)) gemeldet.einstellungen.push(`${g.key}.${e.key}`);
    return g.settings.map((e, j) => {
      const zeile = {
        geraetetyp: g.key,
        key: e.key,
        label: e.label,
        kind: e.kind,
        min_value: e.kind === "number" ? e.min : null,
        max_value: e.kind === "number" ? e.max : null,
        step_value: e.kind === "number" ? e.step : null,
        unit: e.kind === "number" ? e.unit : null,
        allowed_values: e.kind === "enum" ? e.allowed_values : null,
        sort_order: j + 1,
      };
      return vergleiche(`${g.key}.${e.key}`, zeile, istListe.find((x) => x.key === e.key), EINSTELLUNG_FELDER);
    });
  });

  const muskelName = new Map(k.muscles.map((m) => [m.key, m.name]));
  const etikett = new Map<string, string>();
  for (const g of k.equipment) {
    if (g.retired) continue;
    for (const u of g.exercises) if (!etikett.has(u)) etikett.set(u, g.label ?? g.name);
  }
  const bedarf = equipmentBedarf(k);
  const uebungen = k.exercises.map((u) =>
    vergleiche(
      u.key,
      {
        catalog_key: u.key,
        name: u.name,
        description: u.description,
        volume_kind: u.volume_kind,
        target_min: u.target_min,
        target_max: u.target_max,
        plan_baustein: u.plan?.baustein ?? null,
        plan_typ: u.plan?.typ ?? null,
        plan_bereiche: u.plan?.bereiche ?? [],
        plan_vorschlag: u.plan?.vorschlag ?? true,
        equipment_bedarf: bedarfVon(bedarf, u.key),
        plan_rang: u.plan?.rang ?? 100,
        geraet_label: etikett.get(u.key) ?? null,
        ...kameraSpalten(u.kamera, u.tempo),
        muscles: u.muscles.map((m) => ({ key: m.muscle, name: muskelName.get(m.muscle) ?? m.muscle, role: m.role })),
      },
      uebungNachKey.get(u.key),
      UEBUNG_FELDER,
    ),
  );

  const verknuepfungen: ImportPlan["verknuepfungen"] = [];
  const videos: ImportPlan["videos"] = [];
  for (const g of k.equipment) {
    const istTyp = typNachKey.get(g.key);
    const sollIds = new Set<string>();
    g.exercises.forEach((uKey, j) => {
      const istU = uebungNachKey.get(uKey);
      if (istU) sollIds.add(istU.id);
      const istV =
        istTyp && istU
          ? ist.verknuepfungen.find((v) => v.equipment_model_id === istTyp.id && v.exercise_id === istU.id)
          : undefined;
      const schluessel = `${g.key} > ${uKey}`;
      verknuepfungen.push(vergleiche(schluessel, { geraetetyp: g.key, uebung: uKey, sort_order: j + 1 }, istV, ["sort_order"]));

      // Nur Videos unter dem eigenen Praefix gehoeren dem Import; ein im
      // Portal ergaenztes Video an derselben Verknuepfung bleibt unberuehrt.
      const eigene = istV
        ? ist.videos.filter((x) => x.equipment_model_exercise_id === istV.id && x.storage_path.startsWith(videoPraefix(uKey)))
        : [];
      const medium = medien.videos.get(uKey);
      const video = uebungDatei.get(uKey)?.video ?? null;
      if (medium === undefined || video === null) {
        if (eigene.length > 0) gemeldet.videos.push(schluessel);
        return;
      }
      // Bekommt eine Verknuepfung mit Portalvideo ein zweites, zeigt die App
      // ein zufaelliges der beiden (Leser nehmen instruction_assets[0]).
      const fremde = istV
        ? ist.videos.filter((x) => x.equipment_model_exercise_id === istV.id && !x.storage_path.startsWith(videoPraefix(uKey)))
        : [];
      if (eigene.length === 0 && fremde.length > 0) {
        gemeldet.fremdeVideos.push(schluessel);
        return;
      }
      const posten = vergleiche(
        schluessel,
        { geraetetyp: g.key, uebung: uKey, storage_path: medium.storagePath, duration_s: video.duration_s },
        eigene[0],
        ["storage_path", "duration_s"],
      );
      if (posten.felder.includes("storage_path") && eigene[0]) ersetzt.add(`${VIDEO_BUCKET}/${eigene[0].storage_path}`);
      videos.push(posten);
    });
    if (istTyp) {
      for (const v of ist.verknuepfungen) {
        if (v.equipment_model_id === istTyp.id && !sollIds.has(v.exercise_id)) {
          gemeldet.verknuepfungen.push(`${g.key} > ${uebungNameNachId.get(v.exercise_id) ?? v.exercise_id}`);
        }
      }
    }
  }

  // Produkte (Spec 2026-10-10 ..., 6.2). Ein Foto kommt nur mit geklaerten
  // Rechten in die Zeile und in den Upload; ein ungeklaertes bleibt in der
  // Datei und wird gemeldet (G3).
  const produktNachKey = new Map(ist.produkte.map((x) => [x.catalog_key, x]));
  const typKeyNachId = new Map(ist.geraetetypen.flatMap((g) => (g.catalog_key === null ? [] : [[g.id, g.catalog_key] as const])));
  const produktFotos: Medium[] = [];
  const produkte = k.products.map((p) => {
    const medium = medien.produktFotos.get(p.key);
    const geklaert = p.photo_rights === "cleared";
    if (medium && geklaert) produktFotos.push(medium);
    if (medium && !geklaert) gemeldet.zurueckgehalteneFotos.push(p.key);
    const zeile: ProduktZeile = {
      catalog_key: p.key,
      manufacturer: p.manufacturer,
      series: p.series,
      name: p.name,
      model_code: p.model_code,
      product_url: p.product_url,
      note: p.note,
      photo_path: geklaert ? (medium?.storagePath ?? null) : null,
      photo_rights: p.photo_rights,
      load_unit: p.load_unit,
      load_step: p.load_step,
      load_min: p.load_min,
      load_max: p.load_max,
      secondary_unit: p.secondary?.unit ?? null,
      secondary_step: p.secondary?.step ?? null,
      secondary_min: p.secondary?.min ?? null,
      secondary_max: p.secondary?.max ?? null,
    };
    const istP = produktNachKey.get(p.key);
    const posten = vergleiche(p.key, zeile, istP, PRODUKT_FELDER);
    if (istP?.photo_path && posten.felder.includes("photo_path")) {
      // Die einzige Stelle, an der der Import etwas wegnimmt (Spec 6.2):
      // ein Rechteentzug muss sofort wirken. Das Objekt bleibt liegen.
      if (!geklaert) gemeldet.entzogeneFotos.push(`${p.key}: ${PHOTO_BUCKET}/${istP.photo_path}`);
      else ersetzt.add(`${PHOTO_BUCKET}/${istP.photo_path}`);
    }
    return posten;
  });

  const produktTypen = k.products.flatMap((p) => {
    const istP = produktNachKey.get(p.key);
    const soll = new Set(p.types);
    if (istP) {
      for (const l of ist.produktTypen) {
        const typKey = typKeyNachId.get(l.equipment_model_id) ?? l.equipment_model_id;
        if (l.product_id === istP.id && !soll.has(typKey)) gemeldet.produktTypen.push(`${p.key} > ${typKey}`);
      }
    }
    return p.types.map((t) => {
      const istTyp = typNachKey.get(t);
      const istL =
        istP && istTyp
          ? ist.produktTypen.find((l) => l.product_id === istP.id && l.equipment_model_id === istTyp.id)
          : undefined;
      // Die Verknuepfung hat keine eigenen Felder: neu oder unveraendert.
      return vergleiche(
        `${p.key} > ${t}`,
        { produkt: p.key, geraetetyp: t },
        istL ? { ...istL, id: `${istL.product_id}|${istL.equipment_model_id}` } : undefined,
        [],
      );
    });
  });

  const produktKeys = new Set(k.products.map((p) => p.key));
  for (const x of ist.produkte) if (!produktKeys.has(x.catalog_key)) gemeldet.produkte.push(x.catalog_key);

  const typKeys = new Set(k.equipment.map((g) => g.key));
  const uebungKeys = new Set(k.exercises.map((u) => u.key));
  for (const g of ist.geraetetypen) {
    if (g.catalog_key === null) gemeldet.ohneSchluessel.push(`Geraetetyp "${g.name}"`);
    else if (!typKeys.has(g.catalog_key)) gemeldet.geraetetypen.push(g.catalog_key);
  }
  for (const u of ist.uebungen) {
    if (u.catalog_key === null) gemeldet.ohneSchluessel.push(`Uebung "${u.name}"`);
    else if (!uebungKeys.has(u.catalog_key)) gemeldet.uebungen.push(u.catalog_key);
  }
  gemeldet.ersetzteMedien = [...ersetzt];

  const fotos = [...medien.fotos].flatMap(([key, m]) => (fremdesFotoBleibt.has(key) ? [] : [m]));
  const uploads = [...fotos, ...medien.videos.values(), ...produktFotos].filter(
    (m) => !ist.objekte.has(`${m.bucket}/${m.storagePath}`),
  );

  return { geraetetypen, einstellungen, uebungen, verknuepfungen, videos, produkte, produktTypen, uploads, gemeldet };
}

const HOECHSTENS = 20;

/** Der Text fuer Trockenlauf und echten Lauf -- derselbe, damit man vergleichen kann. */
export function berichtText(plan: ImportPlan): string {
  const zeilen: string[] = [];
  const liste = (eintraege: string[]) => {
    for (const e of eintraege.slice(0, HOECHSTENS)) zeilen.push(`  ${e}`);
    if (eintraege.length > HOECHSTENS) zeilen.push(`  ... und ${eintraege.length - HOECHSTENS} weitere`);
  };
  const tabelle = (titel: string, posten: Posten<unknown>[]) => {
    const zahl = (art: Art) => posten.filter((p) => p.art === art).length;
    zeilen.push(`${titel}: ${zahl("neu")} neu, ${zahl("geaendert")} geaendert, ${zahl("unveraendert")} unveraendert`);
    liste(
      posten.flatMap((p) =>
        p.art === "neu" ? [`+ ${p.schluessel}`] : p.art === "geaendert" ? [`~ ${p.schluessel} (${p.felder.join(", ")})`] : [],
      ),
    );
  };
  const melden = (titel: string, eintraege: string[]) => {
    if (eintraege.length === 0) return;
    zeilen.push(`${titel}: ${eintraege.length}`);
    liste(eintraege.map((e) => `- ${e}`));
  };

  tabelle("Geraetetypen", plan.geraetetypen);
  tabelle("Einstellungen", plan.einstellungen);
  tabelle("Uebungen", plan.uebungen);
  tabelle("Verknuepfungen", plan.verknuepfungen);
  tabelle("Videos", plan.videos);
  tabelle("Produkte", plan.produkte);
  tabelle("Produkt-Typen", plan.produktTypen);
  const bytes = plan.uploads.reduce((summe, m) => summe + m.bytes.length, 0);
  zeilen.push(`Uploads: ${plan.uploads.length} Dateien (${(bytes / 1024 / 1024).toFixed(1)} MB)`);

  melden("Nur in der Datenbank, nicht geloescht -- Geraetetypen", plan.gemeldet.geraetetypen);
  melden("Nur in der Datenbank, nicht geloescht -- Uebungen", plan.gemeldet.uebungen);
  melden("Nur in der Datenbank, nicht geloescht -- Einstellungen", plan.gemeldet.einstellungen);
  melden("Nur in der Datenbank, nicht geloescht -- Verknuepfungen", plan.gemeldet.verknuepfungen);
  melden("Video in der Datei entfernt, in der Datenbank behalten", plan.gemeldet.videos);
  melden("Ersetzte Medienobjekte, nicht geloescht", plan.gemeldet.ersetzteMedien);
  melden("Katalogzeilen ohne Schluessel, nicht verwaltet", plan.gemeldet.ohneSchluessel);
  melden("Foto aus dem Portal behalten, Katalogfoto nicht gesetzt", plan.gemeldet.fremdeFotos);
  melden("Video aus dem Portal behalten, Katalogvideo nicht angehaengt", plan.gemeldet.fremdeVideos);
  melden("Nur in der Datenbank, nicht geloescht -- Produkte", plan.gemeldet.produkte);
  melden("Nur in der Datenbank, nicht geloescht -- Produkt-Typen", plan.gemeldet.produktTypen);
  melden("Produktfoto ohne geklaerte Rechte, nicht hochgeladen", plan.gemeldet.zurueckgehalteneFotos);
  melden("Produktfoto nach Rechteentzug entfernt, Objekt bleibt liegen", plan.gemeldet.entzogeneFotos);
  return zeilen.join("\n");
}

/**
 * Engt einen Plan auf die Videos ein: alles andere gilt als unveraendert und
 * wird nicht geschrieben, hochgeladen wird nur im Video-Bucket. Die ids der
 * Geraete und Verknuepfungen bleiben, die neuen Videos brauchen sie.
 * Braucht ein Video eine Verknuepfung, die es noch nicht gibt, bricht es ab:
 * die muesste der volle Import anlegen.
 */
export function nurVideos(plan: ImportPlan): ImportPlan {
  const verknuepfungen = new Map(plan.verknuepfungen.map((p) => [p.schluessel, p]));
  for (const v of plan.videos) {
    if (v.art === "unveraendert" || v.id !== null) continue;
    if (verknuepfungen.get(v.schluessel)?.id == null) {
      throw new Error(`Video "${v.schluessel}": die Verknuepfung gibt es in der Datenbank noch nicht -- dafuer braucht es den vollen Import.`);
    }
  }
  const unveraendert = <Z>(liste: Posten<Z>[]): Posten<Z>[] =>
    liste.map((p) => ({ ...p, art: "unveraendert" as const, felder: [] }));
  return {
    ...plan,
    geraetetypen: unveraendert(plan.geraetetypen),
    einstellungen: unveraendert(plan.einstellungen),
    uebungen: unveraendert(plan.uebungen),
    verknuepfungen: unveraendert(plan.verknuepfungen),
    produkte: unveraendert(plan.produkte),
    produktTypen: unveraendert(plan.produktTypen),
    uploads: plan.uploads.filter((m) => m.bucket === VIDEO_BUCKET),
    gemeldet: {
      ...plan.gemeldet,
      geraetetypen: [],
      uebungen: [],
      einstellungen: [],
      verknuepfungen: [],
      fremdeFotos: [],
      produkte: [],
      produktTypen: [],
      zurueckgehalteneFotos: [],
      entzogeneFotos: [],
    },
  };
}
