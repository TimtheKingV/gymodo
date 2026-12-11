import { describe, expect, it } from "vitest";
import { GYMTAVO_STUDIO_ID, pruefeKatalog } from "./katalog-datei.js";
import { pruefeMedien } from "./katalog-medien.js";
import { berichtText, nurVideos, planeImport, type ImportPlan, type IstStand } from "./katalog-plan.js";
import { beispielKatalog, mitProdukten, mp4Bytes, pngBytes } from "./katalog-testdaten.js";

const LEER: IstStand = {
  geraetetypen: [], einstellungen: [], uebungen: [], verknuepfungen: [], videos: [], produkte: [], produktTypen: [], objekte: new Set(),
};

function plane(beispiel: ReturnType<typeof beispielKatalog>, ist: IstStand): ImportPlan {
  const k = pruefeKatalog(beispiel.roh);
  if (!k.ok) throw new Error(k.fehler.join("\n"));
  const m = pruefeMedien(k.wert, (d) => beispiel.dateien.get(d) ?? null);
  if (!m.ok) throw new Error(m.fehler.join("\n"));
  return planeImport(k.wert, m.wert, ist);
}

/** Ein Ist-Stand, der genau dem Plan entspricht -- als waere er schon importiert. */
function istAus(plan: ImportPlan): IstStand {
  const typId = (k: string) => `typ-${k}`;
  const uebId = (k: string) => `ueb-${k}`;
  const linkId = (s: string) => `link-${s}`;
  return {
    geraetetypen: plan.geraetetypen.map((p) => ({ id: typId(p.schluessel), ...p.zeile })),
    einstellungen: plan.einstellungen.map((p) => {
      const { geraetetyp, ...zeile } = p.zeile;
      return { id: `e-${p.schluessel}`, equipment_model_id: typId(geraetetyp), ...zeile };
    }),
    uebungen: plan.uebungen.map((p) => ({ id: uebId(p.schluessel), ...p.zeile })),
    verknuepfungen: plan.verknuepfungen.map((p) => ({
      id: linkId(p.schluessel),
      equipment_model_id: typId(p.zeile.geraetetyp),
      exercise_id: uebId(p.zeile.uebung),
      sort_order: p.zeile.sort_order,
    })),
    videos: plan.videos.map((p) => ({
      id: `v-${p.schluessel}`,
      equipment_model_exercise_id: linkId(p.schluessel),
      storage_path: p.zeile.storage_path,
      duration_s: p.zeile.duration_s,
    })),
    produkte: plan.produkte.map((p) => ({ id: `prod-${p.schluessel}`, ...p.zeile })),
    produktTypen: plan.produktTypen.map((p) => ({ product_id: `prod-${p.zeile.produkt}`, equipment_model_id: typId(p.zeile.geraetetyp) })),
    objekte: new Set(plan.uploads.map((m) => `${m.bucket}/${m.storagePath}`)),
  };
}

const arten = (liste: { art: string }[]) => liste.map((p) => p.art);

describe("planeImport", () => {
  it("legt bei leerem Katalog alles neu an", () => {
    const plan = plane(beispielKatalog(), LEER);
    expect(arten(plan.geraetetypen)).toEqual(["neu", "neu", "neu"]);
    expect(plan.einstellungen.map((p) => p.schluessel)).toEqual(["brustpresse.sitzhoehe", "brustpresse.griff"]);
    expect(plan.einstellungen.map((p) => p.zeile.sort_order)).toEqual([1, 2]);
    expect(plan.verknuepfungen.map((p) => p.schluessel)).toEqual([
      "brustpresse > brustpresse_neutral",
      "brustpresse > trizeps_druecken",
      "trizepsmaschine > trizeps_druecken",
      "laufband > gehen",
    ]);
    // trizeps_druecken haengt an zwei Typen: das Video an beiden Verknuepfungen.
    expect(plan.videos.map((p) => p.schluessel)).toEqual([
      "brustpresse > brustpresse_neutral",
      "brustpresse > trizeps_druecken",
      "trizepsmaschine > trizeps_druecken",
    ]);
    expect(plan.uploads).toHaveLength(3);
    expect(plan.geraetetypen[2]?.zeile).toMatchObject({ load_step: 0.1, secondary_unit: "pct", secondary_max: 15 });
    expect(plan.geraetetypen[0]?.zeile.photo_path).toMatch(new RegExp(`^${GYMTAVO_STUDIO_ID}/catalog/photos/brustpresse-`));
  });

  it("meldet beim zweiten Lauf alles unveraendert und laedt nichts hoch", () => {
    const beispiel = beispielKatalog();
    const zweiter = plane(beispiel, istAus(plane(beispiel, LEER)));
    for (const liste of [zweiter.geraetetypen, zweiter.einstellungen, zweiter.uebungen, zweiter.verknuepfungen, zweiter.videos]) {
      expect(arten(liste).every((a) => a === "unveraendert")).toBe(true);
    }
    expect(zweiter.uploads).toEqual([]);
  });

  it("haelt Zahlen aus der Datenbank, die als Text kommen, fuer gleich", () => {
    const beispiel = beispielKatalog();
    const ist = istAus(plane(beispiel, LEER));
    const laufband = ist.geraetetypen.find((g) => g.catalog_key === "laufband")!;
    (laufband as Record<string, unknown>).load_step = "0.1";
    (laufband as Record<string, unknown>).secondary_step = "0.50";
    expect(plane(beispiel, ist).geraetetypen[2]?.art).toBe("unveraendert");
  });

  it("schreibt die Muskeln je Uebung mit Namen in Dateireihenfolge", () => {
    const plan = plane(beispielKatalog(), LEER);
    expect(plan.uebungen[0]?.zeile.muscles).toEqual([
      { key: "brust", name: "Brust", role: "primary" },
      { key: "trizeps", name: "Trizeps", role: "secondary" },
    ]);
  });

  it("nennt fehlende Muskeln im Ist-Stand als geaendert (Feld muscles)", () => {
    const beispiel = beispielKatalog();
    const ist = istAus(plane(beispiel, LEER));
    ist.uebungen = ist.uebungen.map((u) => ({ ...u, muscles: [] }));
    const plan = plane(beispiel, ist);
    expect(plan.uebungen.map((p) => p.art)).toEqual(["geaendert", "geaendert", "geaendert"]);
    expect(plan.uebungen.every((p) => p.felder.length === 1 && p.felder[0] === "muscles")).toBe(true);
  });

  it("vergleicht Muskeln nach Inhalt, nicht nach Schluesselreihenfolge", () => {
    const beispiel = beispielKatalog();
    const ist = istAus(plane(beispiel, LEER));
    ist.uebungen = ist.uebungen.map((u) => ({
      ...u,
      muscles: u.muscles.map((m) => ({ role: m.role, name: m.name, key: m.key })),
    }));
    expect(plane(beispiel, ist).uebungen.map((p) => p.art)).toEqual(["unveraendert", "unveraendert", "unveraendert"]);
    // Die Reihenfolge der Muskeln selbst ist dagegen bedeutsam.
    ist.uebungen = ist.uebungen.map((u) => ({ ...u, muscles: [...u.muscles].reverse() }));
    expect(plane(beispiel, ist).uebungen[0]?.art).toBe("geaendert");
  });

  it("nennt geaenderte Felder", () => {
    const beispiel = beispielKatalog();
    const ist = istAus(plane(beispiel, LEER));
    beispiel.roh.equipment[0]!.name = "Brustpresse neu";
    beispiel.roh.equipment[0]!.exercises.reverse();
    const plan = plane(beispiel, ist);
    expect(plan.geraetetypen[0]).toMatchObject({ art: "geaendert", felder: ["name"], id: "typ-brustpresse" });
    expect(plan.verknuepfungen.filter((p) => p.art === "geaendert").map((p) => p.felder)).toEqual([["sort_order"], ["sort_order"]]);
  });

  // Testnotiz 12.10., #1-#5: ohne die beiden Felder im Vergleich sahe ein
  // zweiter Lauf das Abloesen nie -- und die App zeigte den Typ weiter.
  it("schreibt Gruppe und Abloesung und nennt sie als geaendert", () => {
    const beispiel = beispielKatalog();
    const neu = plane(beispiel, LEER);
    expect(neu.geraetetypen[0]?.zeile).toMatchObject({ equipment_group: "geraete", retired: false });
    const ist = istAus(neu);
    beispiel.roh.equipment[0]!.group = "freihantel";
    (beispiel.roh.equipment[1] as Record<string, unknown>).retired = true;
    beispiel.roh.equipment[0]!.exercises.push(...beispiel.roh.equipment[1]!.exercises.filter((u) => !beispiel.roh.equipment[0]!.exercises.includes(u)));
    const plan = plane(beispiel, ist);
    expect(plan.geraetetypen.map((p) => p.felder)).toEqual([["equipment_group"], ["retired"], []]);
  });

  // Testnotiz 12.10. abends, #3: ein neuer Startwert muss beim zweiten
  // Lauf ankommen, sonst startet das Rad in Prod weiter bei 0.
  it("schreibt den Startwert und nennt ihn als geaendert", () => {
    const beispiel = beispielKatalog();
    const neu = plane(beispiel, LEER);
    expect(neu.geraetetypen[0]?.zeile).toMatchObject({ load_start: null });
    const ist = istAus(neu);
    (beispiel.roh.equipment[0] as Record<string, unknown>).load_start = 20;
    const plan = plane(beispiel, ist);
    expect(plan.geraetetypen.map((p) => p.felder)).toEqual([["load_start"], [], []]);
    expect(plan.geraetetypen[0]?.zeile).toMatchObject({ load_start: 20 });
  });

  it("schreibt die Cardio-Werte und nennt einen Unterschied als geaendert", () => {
    const beispiel = beispielKatalog();
    const neu = plane(beispiel, LEER);
    expect(neu.geraetetypen[0]?.zeile).toMatchObject({ cardio_werte: [] });
    expect(neu.geraetetypen[2]?.zeile).toMatchObject({ cardio_werte: ["zeit", "strecke"] });
    const ist = istAus(neu);
    (beispiel.roh.equipment[2] as Record<string, unknown>).cardio_values = ["strecke", "zeit"];
    const plan = plane(beispiel, ist);
    expect(plan.geraetetypen.map((p) => p.felder)).toEqual([[], [], ["cardio_werte"]]);
  });

  it("meldet ersetzte eigene Medien, aber keine fremden", () => {
    const beispiel = beispielKatalog();
    const ist = istAus(plane(beispiel, LEER));
    const altesVideo = ist.videos[1]!.storage_path;
    beispiel.dateien.set("media/videos/trizeps.mp4", mp4Bytes(5, 77));
    beispiel.dateien.set("media/photos/brustpresse.png", pngBytes(77));
    // Das Foto der Brustpresse stammt aus dem Portal, nicht vom Import.
    ist.geraetetypen[0]!.photo_path = `${GYMTAVO_STUDIO_ID}/portal-foto.png`;

    const plan = plane(beispiel, ist);
    expect(plan.videos.filter((p) => p.art === "geaendert").map((p) => p.felder)).toEqual([["storage_path"], ["storage_path"]]);
    expect(plan.gemeldet.ersetzteMedien).toEqual([`instruction-videos/${altesVideo}`]);
    // Das Portalfoto bleibt, also wird das Katalogfoto gar nicht erst hochgeladen.
    expect(plan.uploads.map((m) => m.datei)).toEqual(["media/videos/trizeps.mp4"]);
  });

  it("laesst ein Foto aus dem Portal stehen und meldet es", () => {
    const beispiel = beispielKatalog();
    const ist = istAus(plane(beispiel, LEER));
    const portalFoto = `${GYMTAVO_STUDIO_ID}/portal-foto.png`;
    ist.geraetetypen[0]!.photo_path = portalFoto;
    ist.geraetetypen[1]!.photo_path = portalFoto;

    const plan = plane(beispiel, ist);
    // Auch "photo": null in der Datei nimmt dem Typ das Portalfoto nicht weg.
    expect(plan.geraetetypen.slice(0, 2).map((p) => [p.art, p.zeile.photo_path])).toEqual([
      ["unveraendert", portalFoto],
      ["unveraendert", portalFoto],
    ]);
    expect(plan.gemeldet.fremdeFotos).toEqual(["brustpresse", "trizepsmaschine"]);
    expect(berichtText(plan)).toContain("Foto aus dem Portal behalten, Katalogfoto nicht gesetzt: 2");
  });

  it("meldet, was nur noch in der Datenbank steht, und plant kein Loeschen", () => {
    const beispiel = beispielKatalog();
    const ist = istAus(plane(beispiel, LEER));
    beispiel.roh.equipment[0]!.settings.pop();
    beispiel.roh.equipment[0]!.exercises = [`brustpresse_neutral`];
    beispiel.roh.equipment.splice(2, 1);
    beispiel.roh.exercises.splice(2, 1);
    beispiel.roh.exercises[0]!.video = null;

    const plan = plane(beispiel, ist);
    expect(plan.gemeldet).toMatchObject({
      geraetetypen: ["laufband"],
      uebungen: ["gehen"],
      einstellungen: ["brustpresse.griff"],
      verknuepfungen: ["brustpresse > trizeps_druecken"],
      videos: ["brustpresse > brustpresse_neutral"],
    });
  });

  it("laesst fremde Videos und Zeilen ohne Schluessel in Ruhe", () => {
    const beispiel = beispielKatalog();
    const ist = istAus(plane(beispiel, LEER));
    ist.videos[0]!.storage_path = `${GYMTAVO_STUDIO_ID}/portal/eigenes.mp4`;
    ist.geraetetypen.push({ ...ist.geraetetypen[0]!, id: "hand", catalog_key: null, name: "Von Hand" });
    ist.uebungen.push({ ...ist.uebungen[0]!, id: "hand-u", catalog_key: null, name: "Von Hand Uebung" });

    const plan = plane(beispiel, ist);
    // Ein zweites Video daneben machte zufaellig, welches die App zeigt:
    // der Import haengt seines nicht an, sondern meldet die Stelle.
    expect(plan.videos.map((p) => p.schluessel)).not.toContain("brustpresse > brustpresse_neutral");
    expect(plan.gemeldet.fremdeVideos).toEqual(["brustpresse > brustpresse_neutral"]);
    expect(plan.gemeldet.ersetzteMedien).toEqual([]);
    expect(berichtText(plan)).toContain("Video aus dem Portal behalten, Katalogvideo nicht angehaengt: 1");
    expect(plan.gemeldet.ohneSchluessel).toEqual(['Geraetetyp "Von Hand"', 'Uebung "Von Hand Uebung"']);
  });
});

describe("berichtText", () => {
  it("zaehlt je Tabelle, nennt Aenderungen und Gemeldetes", () => {
    const beispiel = beispielKatalog();
    const ist = istAus(plane(beispiel, LEER));
    ist.geraetetypen.push({ ...ist.geraetetypen[0]!, id: "alt", catalog_key: "alte_bank" });
    beispiel.roh.equipment[0]!.name = "Brustpresse neu";

    const text = berichtText(plane(beispiel, ist));
    expect(text).toContain("Geraetetypen: 0 neu, 1 geaendert, 2 unveraendert");
    expect(text).toContain("  ~ brustpresse (name)");
    expect(text).toContain("Uploads: 0 Dateien (0.0 MB)");
    expect(text).toContain("Nur in der Datenbank, nicht geloescht -- Geraetetypen: 1");
    expect(text).toContain("  - alte_bank");
  });

  it("kuerzt lange Listen auf 20 Eintraege", () => {
    const beispiel = beispielKatalog();
    const ist = istAus(plane(beispiel, LEER));
    for (let i = 0; i < 25; i += 1) ist.uebungen.push({ ...ist.uebungen[0]!, id: `h${i}`, catalog_key: null, name: `Hand ${i}` });
    const text = berichtText(plane(beispiel, ist));
    expect(text).toContain("Katalogzeilen ohne Schluessel, nicht verwaltet: 25");
    expect(text).toContain("  ... und 5 weitere");
  });
});

describe("planeImport Produkte", () => {
  it("legt Produkte und ihre Typzuordnungen neu an", () => {
    const plan = plane(mitProdukten(beispielKatalog()), LEER);
    expect(plan.produkte.map((p) => [p.schluessel, p.art])).toEqual([
      ["gym80_pure_kraft_4345", "neu"],
      ["precor_trm_885", "neu"],
    ]);
    expect(plan.produktTypen.map((p) => p.schluessel)).toEqual([
      "gym80_pure_kraft_4345 > brustpresse",
      "gym80_pure_kraft_4345 > trizepsmaschine",
      "precor_trm_885 > laufband",
    ]);
    const precor = plan.produkte[1]!.zeile;
    expect(precor).toMatchObject({ photo_rights: "cleared", load_unit: "kmh", load_min: 0.8, secondary_unit: "pct", secondary_max: 15 });
    expect(precor.photo_path).toMatch(/\/catalog\/products\/precor_trm_885-[0-9a-f]{8}\.jpg$/);
    expect(plan.uploads.map((m) => m.datei)).toContain("media/products/precor_trm_885.jpg");
  });

  it("aendert beim zweiten Lauf nichts", () => {
    const beispiel = mitProdukten(beispielKatalog());
    const plan = plane(beispiel, istAus(plane(beispiel, LEER)));
    expect(arten(plan.produkte)).toEqual(["unveraendert", "unveraendert"]);
    expect(arten(plan.produktTypen)).toEqual(["unveraendert", "unveraendert", "unveraendert"]);
    expect(plan.uploads).toEqual([]);
  });

  it("haelt ein Foto ohne geklaerte Rechte zurueck und meldet es", () => {
    const beispiel = mitProdukten(beispielKatalog());
    beispiel.roh.products[1]!.photo_rights = "pending";
    const plan = plane(beispiel, LEER);
    expect(plan.produkte[1]!.zeile.photo_path).toBeNull();
    expect(plan.uploads.map((m) => m.datei)).not.toContain("media/products/precor_trm_885.jpg");
    expect(plan.gemeldet.zurueckgehalteneFotos).toEqual(["precor_trm_885"]);
  });

  it("nimmt bei Rechteentzug das Foto weg und meldet das Objekt", () => {
    const beispiel = mitProdukten(beispielKatalog());
    const vorher = plane(beispiel, LEER);
    const altesFoto = vorher.produkte[1]!.zeile.photo_path;
    beispiel.roh.products[1]!.photo_rights = "pending";
    const plan = plane(beispiel, istAus(vorher));
    expect(plan.produkte[1]).toMatchObject({ art: "geaendert", felder: ["photo_path", "photo_rights"] });
    expect(plan.produkte[1]!.zeile.photo_path).toBeNull();
    expect(plan.gemeldet.entzogeneFotos).toEqual([`precor_trm_885: equipment-photos/${altesFoto}`]);
    expect(plan.gemeldet.ersetzteMedien).toEqual([]);
  });

  it("meldet Produkte und Zuordnungen, die nur in der Datenbank stehen", () => {
    const beispiel = mitProdukten(beispielKatalog());
    const ist = istAus(plane(beispiel, LEER));
    beispiel.roh.products[0]!.types = ["brustpresse"];
    beispiel.roh.products.pop();
    const plan = plane(beispiel, ist);
    expect(plan.gemeldet.produkte).toEqual(["precor_trm_885"]);
    expect(plan.gemeldet.produktTypen).toEqual(["gym80_pure_kraft_4345 > trizepsmaschine"]);
  });

  it("zeigt Produkte im Bericht, auch ohne products in der Datei", () => {
    expect(berichtText(plane(beispielKatalog(), LEER))).toContain("Produkte: 0 neu, 0 geaendert, 0 unveraendert");
    const text = berichtText(plane(mitProdukten(beispielKatalog()), LEER));
    expect(text).toContain("Produkte: 2 neu, 0 geaendert, 0 unveraendert");
    expect(text).toContain("Produkt-Typen: 3 neu, 0 geaendert, 0 unveraendert");
  });
});

describe("planeImport Geraete-Etikett", () => {
  it("nimmt das label des ersten nicht abgeloesten Typs, ohne label den Typnamen", () => {
    const b = beispielKatalog();
    (b.roh.equipment[0] as Record<string, unknown>).label = "Presse";
    const plan = plane(b, LEER);
    const etikett = Object.fromEntries(plan.uebungen.map((p) => [p.schluessel, p.zeile.geraet_label]));
    expect(etikett).toEqual({ brustpresse_neutral: "Presse", trizeps_druecken: "Presse", gehen: b.roh.equipment[2]?.name });
  });

  it("ueberspringt abgeloeste Typen und erkennt ein neues label als Aenderung", () => {
    const b = beispielKatalog();
    (b.roh.equipment[0] as Record<string, unknown>).label = "Presse";
    (b.roh.equipment[1] as Record<string, unknown>).label = "Trizeps";
    const erster = plane(b, LEER);
    (b.roh.equipment[0] as Record<string, unknown>).retired = true;
    (b.roh.equipment[0] as Record<string, unknown>).exercises = [b.roh.equipment[0]?.exercises[1]];
    (b.roh.equipment[1] as Record<string, unknown>).exercises = [...(b.roh.equipment[1]?.exercises ?? []), b.roh.exercises[0]?.key];
    const zweiter = plane(b, istAus(erster));
    const trizeps = zweiter.uebungen.find((p) => p.schluessel === "trizeps_druecken");
    expect(trizeps?.zeile.geraet_label).toBe("Trizeps");
    expect(trizeps?.felder).toEqual(["geraet_label"]);
  });
});

describe("planeImport Planfelder", () => {
  const mitPlan = () => {
    const b = beispielKatalog();
    (b.roh.exercises[0] as Record<string, unknown>).plan = { baustein: "druecken", typ: "mehrgelenk", bereiche: ["schulter"] };
    return b;
  };

  it("uebertraegt plan_* in die Zeile", () => {
    const plan = plane(mitPlan(), LEER);
    expect(plan.uebungen[0]?.zeile).toMatchObject({ plan_baustein: "druecken", plan_typ: "mehrgelenk", plan_bereiche: ["schulter"] });
    expect(plan.uebungen[1]?.zeile).toMatchObject({ plan_baustein: null, plan_typ: null, plan_bereiche: [] });
  });

  it("plan.vorschlag: fehlt = true, false wird uebertragen und als Aenderung erkannt", () => {
    const erster = plane(mitPlan(), LEER);
    expect(erster.uebungen[0]?.zeile).toMatchObject({ plan_vorschlag: true });
    expect(erster.uebungen[1]?.zeile).toMatchObject({ plan_vorschlag: true });
    const b = mitPlan();
    (b.roh.exercises[0] as Record<string, unknown>).plan = { baustein: "druecken", typ: "mehrgelenk", bereiche: ["schulter"], vorschlag: false };
    const zweiter = plane(b, istAus(erster));
    expect(zweiter.uebungen[0]?.art).toBe("geaendert");
    expect(zweiter.uebungen[0]?.felder).toEqual(["plan_vorschlag"]);
    expect(zweiter.uebungen[0]?.zeile).toMatchObject({ plan_vorschlag: false });
  });

  it("plan entfernt im Katalog setzt die Spalten auf null", () => {
    const ist = istAus(plane(mitPlan(), LEER));
    const zweiter = plane(beispielKatalog(), ist);
    expect(zweiter.uebungen[0]?.art).toBe("geaendert");
    expect(zweiter.uebungen[0]?.felder).toEqual(["plan_baustein", "plan_typ", "plan_bereiche"]);
    expect(zweiter.uebungen[0]?.zeile).toMatchObject({ plan_baustein: null, plan_typ: null, plan_bereiche: [] });
  });

  it("meldet bei unveraendertem plan nichts", () => {
    const b = mitPlan();
    expect(plane(b, istAus(plane(b, LEER))).uebungen[0]?.art).toBe("unveraendert");
  });
});

describe("planeImport Kamera und Tempo", () => {
  const SPALTEN = ["kamera_profil", "kamera_signal", "kamera_seite", "tempo_senken_s", "tempo_halten_s", "tempo_heben_s", "tempo_beginnt_mit"];
  const mitTempo = (senken: number) => {
    const b = beispielKatalog();
    Object.assign(b.roh.exercises[0] as Record<string, unknown>, {
      kamera: { profil: "ohne_kamera", beginnt_mit: "heben" },
      tempo: { senken_s: senken, halten_s: 0, heben_s: 1.5 },
    });
    return b;
  };

  it("ohne Angaben sind alle sieben Spalten null", () => {
    const zeile = plane(beispielKatalog(), LEER).uebungen[0]!.zeile as Record<string, unknown>;
    for (const s of SPALTEN) expect(zeile[s]).toBeNull();
  });

  it("nennt eine geaenderte tempo-Angabe als Feld der Uebung", () => {
    const ist = istAus(plane(mitTempo(2.5), LEER));
    const zweiter = plane(mitTempo(3), ist);
    expect(zweiter.uebungen[0]?.art).toBe("geaendert");
    expect(zweiter.uebungen[0]?.felder).toEqual(["tempo_senken_s"]);
  });

  it("haelt Zahlen aus der Datenbank, die als Text kommen, fuer gleich", () => {
    const b = mitTempo(2.5);
    const ist = istAus(plane(b, LEER));
    Object.assign(ist.uebungen[0]!, { tempo_senken_s: "2.5", tempo_halten_s: "0.0", tempo_heben_s: "1.5" });
    expect(plane(b, ist).uebungen[0]).toMatchObject({ art: "unveraendert", felder: [] });
  });
});

describe("planeImport Equipment-Bedarf und Rang", () => {
  const mitBedarf = () => {
    const b = beispielKatalog();
    (b.roh.equipment[1] as Record<string, unknown>).key = "dumbbell";
    (b.roh.exercises[1] as Record<string, unknown>).bank = true;
    (b.roh.exercises[1] as Record<string, unknown>).plan = { baustein: "druecken", typ: "isolation", bereiche: ["ellenbogen_handgelenk"], rang: 20 };
    return b;
  };

  it("schreibt equipment_bedarf und plan_rang in die Zeile", () => {
    const plan = plane(mitBedarf(), LEER);
    expect(plan.uebungen[1]?.zeile).toMatchObject({ equipment_bedarf: ["kurzhantel", "bank"], plan_rang: 20 });
    expect(plan.uebungen[0]?.zeile).toMatchObject({ equipment_bedarf: ["studio"], plan_rang: 100 });
  });

  it("nur der Rang aendert sich: Posten geaendert mit felder [plan_rang]", () => {
    const erster = plane(mitBedarf(), LEER);
    const b = mitBedarf();
    (b.roh.exercises[1] as Record<string, unknown>).plan = { baustein: "druecken", typ: "isolation", bereiche: ["ellenbogen_handgelenk"], rang: 30 };
    const zweiter = plane(b, istAus(erster));
    expect(zweiter.uebungen[1]?.art).toBe("geaendert");
    expect(zweiter.uebungen[1]?.felder).toEqual(["plan_rang"]);
  });

  it("nurVideos laesst Uebungen unveraendert", () => {
    const erster = plane(mitBedarf(), LEER);
    const b = mitBedarf();
    (b.roh.exercises[1] as Record<string, unknown>).bank = false;
    const voll = plane(b, istAus(erster));
    expect(voll.uebungen[1]?.art).toBe("geaendert");
    const eng = nurVideos(voll);
    expect(eng.uebungen.every((p) => p.art === "unveraendert")).toBe(true);
  });
});
