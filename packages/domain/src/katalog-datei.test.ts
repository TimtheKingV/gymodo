import { describe, expect, it } from "vitest";
import { pruefeKatalog } from "./katalog-datei.js";
import { beispielKatalog, mitProdukten } from "./katalog-testdaten.js";

function fehlerVon(aendern: (roh: ReturnType<typeof beispielKatalog>["roh"]) => void): string[] {
  const { roh } = beispielKatalog();
  aendern(roh);
  const pruefung = pruefeKatalog(roh);
  if (pruefung.ok) throw new Error("Pruefung haette scheitern muessen");
  return pruefung.fehler;
}

describe("pruefeKatalog", () => {
  it("laesst den Beispielkatalog durch", () => {
    const pruefung = pruefeKatalog(beispielKatalog().roh);
    expect(pruefung.ok).toBe(true);
    if (pruefung.ok) expect(pruefung.wert.equipment.map((g) => g.key)).toEqual(["brustpresse", "trizepsmaschine", "laufband"]);
  });

  it("nennt den Ort mit Index und Schluessel", () => {
    expect(fehlerVon((roh) => delete (roh.equipment[2] as Record<string, unknown>).load_step)).toEqual([
      'equipment[2] "laufband" load_step: fehlt',
    ]);
  });

  it("sammelt alle Fehler auf einmal", () => {
    const fehler = fehlerVon((roh) => {
      roh.equipment[0]!.load_unit = "lbs";
      (roh.exercises[0] as Record<string, unknown>).grp = "x";
    });
    expect(fehler).toEqual([
      'equipment[0] "brustpresse" load_unit: ist "lbs", erlaubt: kg, watt, level, kmh, pct, rpm',
      'exercises[0] "brustpresse_neutral": unbekanntes Feld "grp"',
    ]);
  });

  it("verlangt die Nebenbelastung vollstaendig", () => {
    expect(fehlerVon((roh) => delete (roh.equipment[2]!.secondary as Record<string, unknown>).max)).toEqual([
      'equipment[2] "laufband" secondary.max: fehlt',
    ]);
  });

  it("prueft Schluessel, Format und Wurzel", () => {
    expect(fehlerVon((roh) => (roh.equipment[0]!.key = "Brust-Presse"))).toContain(
      'equipment[0] "Brust-Presse" key: darf nur a-z, 0-9 und _ enthalten',
    );
    expect(fehlerVon((roh) => (roh.format = 2))).toEqual(["format: muss 1 sein"]);
    const liste = pruefeKatalog([]);
    expect(liste.ok ? [] : liste.fehler).toEqual(["Datei: muss Objekt sein, ist Liste"]);
  });

  it("prueft Einstellungen", () => {
    expect(fehlerVon((roh) => (roh.equipment[0]!.settings[1]!.allowed_values = ["eng"]))).toEqual([
      'equipment[0] "brustpresse" settings[1] "griff" allowed_values: braucht mindestens zwei Werte',
    ]);
    expect(fehlerVon((roh) => (roh.equipment[0]!.settings[1]!.allowed_values = ["eng", "eng"]))).toEqual([
      'equipment[0] "brustpresse" settings[1] "griff": allowed_values enthaelt "eng" mehrfach',
    ]);
    expect(fehlerVon((roh) => (roh.equipment[0]!.settings[0]!.allowed_values = ["a", "b"]))).toEqual([
      'equipment[0] "brustpresse" settings[0] "sitzhoehe": unbekanntes Feld "allowed_values"',
    ]);
    expect(fehlerVon((roh) => (roh.equipment[0]!.settings[0]!.kind = "slider"))).toEqual([
      'equipment[0] "brustpresse" settings[0] "sitzhoehe" kind: muss number oder enum sein',
    ]);
    expect(fehlerVon((roh) => (roh.equipment[0]!.settings[0]!.min = 11))).toEqual([
      'equipment[0] "brustpresse" settings[0] "sitzhoehe": max ist kleiner als min',
    ]);
  });

  it("prueft Belastungsgrenzen", () => {
    expect(fehlerVon((roh) => (roh.equipment[0]!.load_max = -1))).toEqual([
      'equipment[0] "brustpresse" load_max: darf nicht negativ sein',
    ]);
    expect(fehlerVon((roh) => (roh.equipment[0]!.load_min = 130))).toEqual([
      'equipment[0] "brustpresse": load_max ist kleiner als load_min',
    ]);
    expect(fehlerVon((roh) => (roh.equipment[0]!.load_step = 0))).toEqual([
      'equipment[0] "brustpresse" load_step: muss groesser als 0 sein',
    ]);
  });

  it("prueft Schluessel und Verweise ueber Listen hinweg", () => {
    expect(fehlerVon((roh) => (roh.equipment[1]!.key = "brustpresse"))).toEqual([
      'equipment: Schluessel "brustpresse" kommt mehrfach vor',
    ]);
    expect(fehlerVon((roh) => roh.equipment[2]!.exercises.push("rudern"))).toEqual([
      'equipment[2] "laufband" exercises: Uebung "rudern" gibt es in exercises nicht',
    ]);
    expect(fehlerVon((roh) => (roh.equipment[2]!.exercises = []))).toEqual([
      'exercises[2] "gehen": haengt an keinem Geraetetyp',
    ]);
  });

  it("prueft den Zielkorridor gegen die Umfangsart", () => {
    expect(fehlerVon((roh) => (roh.exercises[0]!.target_min = 13))).toEqual([
      'exercises[0] "brustpresse_neutral": target_max ist kleiner als target_min',
    ]);
    expect(fehlerVon((roh) => (roh.exercises[0]!.target_max = 1001))).toEqual([
      'exercises[0] "brustpresse_neutral": target_max ist groesser als 1000 (Obergrenze fuer reps)',
    ]);
    expect(fehlerVon((roh) => (roh.exercises[0]!.target_min = 8.5))).toEqual([
      'exercises[0] "brustpresse_neutral" target_min: muss eine ganze Zahl sein',
    ]);
  });

  it("prueft Video, Muskeln und Quellen", () => {
    expect(fehlerVon((roh) => (roh.exercises[0]!.video = { file: "a.mp4", duration_s: 46 }))).toEqual([
      'exercises[0] "brustpresse_neutral" video.duration_s: darf hoechstens 45 sein',
    ]);
    expect(fehlerVon((roh) => (roh.exercises[0]!.video = { file: "../a.mp4", duration_s: 6 }))).toEqual([
      'exercises[0] "brustpresse_neutral" video.file: muss relativ zur Datei sein und darf nicht mit .. hinausfuehren',
    ]);
    expect(fehlerVon((roh) => (roh.exercises[1]!.muscles = [{ muscle: "trizeps", role: "secondary" }]))).toEqual([
      'exercises[1] "trizeps_druecken": braucht mindestens einen Muskel mit role "primary"',
    ]);
    expect(fehlerVon((roh) => roh.exercises[1]!.muscles.push({ muscle: "bizeps", role: "secondary" }))).toEqual([
      'exercises[1] "trizeps_druecken" muscles: Muskel "bizeps" gibt es in muscles nicht',
    ]);
    expect(fehlerVon((roh) => roh.exercises[1]!.sources.push("quelle_b"))).toEqual([
      'exercises[1] "trizeps_druecken" sources: Quelle "quelle_b" gibt es in sources nicht',
    ]);
    expect(fehlerVon((roh) => (roh.sources[0]!.url = "http://example.org"))).toEqual([
      'sources[0] "quelle_a" url: muss eine https-Adresse sein',
    ]);
  });
});

function produktFehler(aendern: (roh: ReturnType<typeof mitProdukten>["roh"]) => void): string[] {
  const { roh } = mitProdukten(beispielKatalog());
  aendern(roh);
  const pruefung = pruefeKatalog(roh);
  if (pruefung.ok) throw new Error("Pruefung haette scheitern muessen");
  return pruefung.fehler;
}

describe("pruefeKatalog products", () => {
  it("nimmt eine Datei ohne products als leere Liste", () => {
    const pruefung = pruefeKatalog(beispielKatalog().roh);
    expect(pruefung.ok && pruefung.wert.products).toEqual([]);
  });

  it("laesst Produkte mit und ohne Belastung durch", () => {
    const pruefung = pruefeKatalog(mitProdukten(beispielKatalog()).roh);
    if (!pruefung.ok) throw new Error(pruefung.fehler.join("\n"));
    expect(pruefung.wert.products.map((x) => x.key)).toEqual(["gym80_pure_kraft_4345", "precor_trm_885"]);
  });

  it("meldet Formfehler mit Ort", () => {
    expect(
      produktFehler((roh) => {
        roh.products[0]!.product_url = "http://gym80.de";
        roh.products[0]!.photo_rights = "unklar";
        roh.products[1]!.types = [];
        roh.products[1]!.series = " ";
      }),
    ).toEqual([
      'products[0] "gym80_pure_kraft_4345" product_url: muss eine https-Adresse sein',
      'products[0] "gym80_pure_kraft_4345" photo_rights: ist "unklar", erlaubt: pending, cleared',
      'products[1] "precor_trm_885" series: darf nicht leer sein',
      'products[1] "precor_trm_885" types: braucht mindestens einen Geraetetyp',
    ]);
  });

  it("meldet Verweise, Doppelte und halbe Belastung", () => {
    expect(
      produktFehler((roh) => {
        roh.products[0]!.types = ["brustpresse", "brustpresse", "rudergeraet"];
        roh.products[0]!.load_unit = "kg";
        roh.products[1]!.load_max = 0.5;
        roh.products.push({ ...roh.products[1]!, load_max: 25 });
      }),
    ).toEqual([
      'products: Schluessel "precor_trm_885" kommt mehrfach vor',
      'products[0] "gym80_pure_kraft_4345" types: Geraetetyp "brustpresse" kommt mehrfach vor',
      'products[0] "gym80_pure_kraft_4345" types: Geraetetyp "rudergeraet" gibt es in equipment nicht',
      'products[0] "gym80_pure_kraft_4345": load_unit, load_step, load_min und load_max nur alle zusammen oder keins',
      'products[1] "precor_trm_885": load_max ist kleiner als load_min',
    ]);
  });
});

// Testnotiz 12.10., #1-#5: die Kategorie-Kacheln der App und das Abloesen
// zusammengelegter Kabelzug-Typen.
describe("pruefeKatalog label", () => {
  it("ist optional, aber hoechstens 20 Zeichen lang", () => {
    const pruefung = pruefeKatalog(beispielKatalog().roh);
    expect(pruefung.ok && pruefung.wert.equipment.map((g) => g.label)).toEqual([null, null, null]);
    const mitLabel = beispielKatalog().roh;
    (mitLabel.equipment[0] as Record<string, unknown>).label = "Kurzhantel";
    const zweite = pruefeKatalog(mitLabel);
    expect(zweite.ok && zweite.wert.equipment[0]?.label).toBe("Kurzhantel");
    expect(fehlerVon((roh) => ((roh.equipment[0] as Record<string, unknown>).label = "x".repeat(21)))).toEqual([
      'equipment[0] "brustpresse" label: darf hoechstens 20 Zeichen haben',
    ]);
  });
});

describe("pruefeKatalog group und retired", () => {
  it("verlangt die Gruppe und setzt retired ohne Angabe auf false", () => {
    expect(fehlerVon((roh) => delete (roh.equipment[0] as Record<string, unknown>).group)).toEqual([
      'equipment[0] "brustpresse" group: fehlt',
    ]);
    const pruefung = pruefeKatalog(beispielKatalog().roh);
    expect(pruefung.ok && pruefung.wert.equipment.map((g) => [g.group, g.retired])).toEqual([
      ["geraete", false],
      ["geraete", false],
      ["cardio", false],
    ]);
  });

  it("haelt Cardio-Gruppe und Cardio-Kategorie zusammen", () => {
    expect(
      fehlerVon((roh) => {
        roh.equipment[0]!.group = "cardio";
        roh.equipment[2]!.group = "geraete";
      }),
    ).toEqual([
      'equipment[0] "brustpresse": group "cardio" passt nur zu category "cardio"',
      'equipment[2] "laufband": category "cardio" verlangt group "cardio"',
    ]);
  });

  it("verlangt Cardio-Werte beim Cardio-Typ und verbietet sie sonst", () => {
    expect(fehlerVon((roh) => delete (roh.equipment[2] as Record<string, unknown>).cardio_values)).toEqual([
      'equipment[2] "laufband": category "cardio" verlangt cardio_values',
    ]);
    expect(fehlerVon((roh) => ((roh.equipment[0] as Record<string, unknown>).cardio_values = ["zeit"]))).toEqual([
      'equipment[0] "brustpresse": cardio_values nur bei category "cardio"',
    ]);
    expect(fehlerVon((roh) => ((roh.equipment[2] as Record<string, unknown>).cardio_values = ["zeit", "zeit"]))).toEqual([
      'equipment[2] "laufband": cardio_values enthaelt "zeit" mehrfach',
    ]);
  });

  it("lehnt einen unbekannten Cardio-Wert am Schema ab", () => {
    expect(fehlerVon((roh) => ((roh.equipment[2] as Record<string, unknown>).cardio_values = ["puls"])).length).toBeGreaterThan(0);
  });

  it("zaehlt einen abgeloesten Typ nicht als Heimat einer Uebung", () => {
    expect(fehlerVon((roh) => ((roh.equipment[2] as Record<string, unknown>).retired = true))).toEqual([
      'exercises[2] "gehen": haengt an keinem Geraetetyp',
    ]);
  });

  it("verbietet Produkte an einem abgeloesten Typ", () => {
    expect(
      produktFehler((roh) => {
        (roh.equipment[1] as Record<string, unknown>).retired = true;
        roh.products[0]!.types = ["trizepsmaschine"];
      }),
    ).toEqual([
      'products[0] "gym80_pure_kraft_4345" types: Geraetetyp "trizepsmaschine" ist abgeloest',
    ]);
  });
});

// Testnotiz 12.10. abends, #3: ein realistischer Startwert je Typ statt 0.
describe("pruefeKatalog load_start", () => {
  it("ist ohne Angabe null", () => {
    const pruefung = pruefeKatalog(beispielKatalog().roh);
    expect(pruefung.ok && pruefung.wert.equipment.map((g) => g.load_start)).toEqual([null, null, null]);
  });

  it("verlangt einen Startwert im Bereich und auf dem Raster", () => {
    expect(
      fehlerVon((roh) => {
        const g = roh.equipment as Record<string, unknown>[];
        g[0]!.load_start = 121; // ueber load_max 120
        g[1]!.load_start = 12; // Raster 5
        g[2]!.load_start = 6; // passt: 0,1er-Raster
      }),
    ).toEqual([
      'equipment[0] "brustpresse": load_start liegt ausserhalb von load_min bis load_max',
      'equipment[1] "trizepsmaschine": load_start liegt nicht auf dem Raster von load_step',
    ]);
  });
});

describe("pruefeKatalog plan", () => {
  const plan = { baustein: "druecken", typ: "mehrgelenk", bereiche: ["schulter"] };

  it("akzeptiert eine Uebung mit plan", () => {
    const { roh } = beispielKatalog();
    (roh.exercises[0] as Record<string, unknown>).plan = plan;
    const pruefung = pruefeKatalog(roh);
    expect(pruefung.ok).toBe(true);
    if (pruefung.ok) expect(pruefung.wert.exercises[0]?.plan).toEqual({ ...plan, vorschlag: true, rang: 100 });
  });

  it("setzt bereiche auf leer, wenn sie fehlen", () => {
    const { roh } = beispielKatalog();
    (roh.exercises[0] as Record<string, unknown>).plan = { baustein: "ziehen", typ: "isolation" };
    const pruefung = pruefeKatalog(roh);
    expect(pruefung.ok && pruefung.wert.exercises[0]?.plan?.bereiche).toEqual([]);
  });

  it("lehnt unbekannten Baustein ab", () => {
    const fehler = fehlerVon((roh) => ((roh.exercises[0] as Record<string, unknown>).plan = { ...plan, baustein: "waden" }));
    expect(fehler).toHaveLength(1);
    expect(fehler[0]).toContain("plan.baustein");
  });

  it("plan.vorschlag fehlt: true; false bleibt false; kein Boolean: Fehler", () => {
    const mit = (wert: unknown) => {
      const roh = beispielKatalog().roh;
      (roh.exercises[0] as Record<string, unknown>).plan = wert === undefined ? plan : { ...plan, vorschlag: wert };
      return pruefeKatalog(roh);
    };
    const ohne = mit(undefined);
    expect(ohne.ok && ohne.wert.exercises[0]?.plan?.vorschlag).toBe(true);
    const falsch = mit(false);
    expect(falsch.ok && falsch.wert.exercises[0]?.plan?.vorschlag).toBe(false);
    expect(mit("nein").ok).toBe(false);
  });

  it("lehnt plan ohne typ ab", () => {
    expect(fehlerVon((roh) => ((roh.exercises[0] as Record<string, unknown>).plan = { baustein: "druecken" }))).toEqual([
      'exercises[0] "brustpresse_neutral" plan.typ: fehlt',
    ]);
  });

  it("lehnt unbekannte Felder in plan ab", () => {
    const fehler = fehlerVon((roh) => ((roh.exercises[0] as Record<string, unknown>).plan = { ...plan, level: 2 }));
    expect(fehler).toEqual(['exercises[0] "brustpresse_neutral" plan: unbekanntes Feld "level"']);
  });

  it("plan.rang: Standard 100, ganze Zahl 1 bis 999", () => {
    const mit = (rang?: number) => {
      const roh = beispielKatalog().roh;
      (roh.exercises[0] as Record<string, unknown>).plan = rang === undefined ? plan : { ...plan, rang };
      return pruefeKatalog(roh);
    };
    const ohne = mit();
    expect(ohne.ok && ohne.wert.exercises[0]?.plan?.rang).toBe(100);
    const eins = mit(1);
    expect(eins.ok && eins.wert.exercises[0]?.plan?.rang).toBe(1);
    expect(mit(999).ok).toBe(true);
    expect(mit(0).ok).toBe(false);
    expect(mit(1000).ok).toBe(false);
    expect(mit(1.5).ok).toBe(false);
  });

  it("bank: Standard false, true bleibt true, kein Boolean: Fehler", () => {
    const mit = (bank?: unknown) => {
      const roh = beispielKatalog().roh;
      if (bank !== undefined) (roh.exercises[0] as Record<string, unknown>).bank = bank;
      return pruefeKatalog(roh);
    };
    const ohne = mit();
    expect(ohne.ok && ohne.wert.exercises[0]?.bank).toBe(false);
    const wahr = mit(true);
    expect(wahr.ok && wahr.wert.exercises[0]?.bank).toBe(true);
    expect(mit("ja").ok).toBe(false);
  });

  it("laesst eine Uebung ohne plan gueltig", () => {
    expect(pruefeKatalog(beispielKatalog().roh).ok).toBe(true);
  });
});

describe("pruefeKatalog kamera und tempo", () => {
  const setze = (roh: ReturnType<typeof beispielKatalog>["roh"], felder: Record<string, unknown>) => Object.assign(roh.exercises[0] as Record<string, unknown>, felder);

  it("nimmt ohne_kamera mit Tempo an", () => {
    const { roh } = beispielKatalog();
    setze(roh, { kamera: { profil: "ohne_kamera", beginnt_mit: "senken" }, tempo: { senken_s: 3, halten_s: 1, heben_s: 2 } });
    const pruefung = pruefeKatalog(roh);
    expect(pruefung.ok && pruefung.wert.exercises[0]?.kamera).toEqual({ profil: "ohne_kamera", signal: null, seite: "beide", beginnt_mit: "senken" });
  });
  it("lehnt tempo ohne kamera mit Index und Schluessel ab", () => {
    const fehler = fehlerVon((roh) => setze(roh, { tempo: { senken_s: 3, halten_s: 1, heben_s: 2 } }));
    expect(fehler).toHaveLength(1);
    expect(fehler[0]).toMatch(/^exercises\[0\] "[^"]+": tempo nur zusammen mit kamera/);
  });
  it("lehnt ein nicht freigeschaltetes Profil ab", () => {
    const fehler = fehlerVon((roh) => setze(roh, { kamera: { profil: "oberkoerper", signal: "ellbogen", beginnt_mit: "heben" } }));
    expect(fehler).toHaveLength(1);
    expect(fehler[0]).toMatch(/^exercises\[0\] .*freigeschaltet/);
  });
  it("lehnt ein vertipptes Feld ab", () => {
    const fehler = fehlerVon((roh) => setze(roh, { kamera: { profil: "ohne_kamera", signl: null, beginnt_mit: "heben" } }));
    expect(fehler.join("\n")).toMatch(/unbekanntes Feld "signl"/);
  });
});
