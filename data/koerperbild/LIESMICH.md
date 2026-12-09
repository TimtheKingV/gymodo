# Koerperbild: Skelette der Uebungsvideos

`skelette/<key>.skelett.json` sind die mit Apples Vision (`VNDetectHumanBodyPoseRequest`)
erkannten Koerper-Skelette je Bild der Uebungsvideos aus `catalog/media/videos`
(ein `Skelettfolge`-Objekt: Bildrate, Seitenverhaeltnis, je Bild Gelenk -> [x, y, Sicherheit];
x/y 0...1 von oben links, vier Nachkommastellen). Sie sind Testdaten fuer den Bericht zur
Koerpererkennung (`SkelettDateienTests` liest sie).

Die Videos zeigen keine echten Personen (KI-erzeugte Uebungsvideos), die Dateien enthalten
nur Gelenkpunkte, keine Bilder.

## Erzeugen

Aus `apps/ios-member/Packages/Koerperbild`:

    swift run -c release skelette-rechnen ../../../../catalog/media/videos ../../../../data/koerperbild/skelette

Je Video eine Zeile `<key> <Bilder> <Anteil erkannt %>`.

## Letzter Lauf

- Datum: 24.11.2026
- macOS 26.7.1 (Build 25G241), Apple Silicon, Vision-Standardeinstellung
- 201 Videos, 201 Dateien, 7,6 MB
- Mittlerer Anteil erkannter Bilder: 92,6 % (je Video gemittelt)
- Ohne Erkennung (0 %): zehn Cardio-Geraete-Videos (`cardio_*`), `db_farmers_walk`,
  `row_machine_single`; fast nichts erkannt: `bb_reverse_grip_bench` (2,5 %),
  `cable_decline_fly` (30,2 %)

## Nachtrag 27.11.2026

- 16 Videos der Koerpergewichtsuebungen fuer den HIIT-Flow nachgerechnet (`bw_*`, die noch
  keine Datei hatten), gleiche Einstellung, macOS 26.7.1 (Build 25G241). `bw_pushup` dabei zur
  Kontrolle neu gerechnet: Datei byte-gleich mit der vorhandenen.
- Anteil erkannter Bilder: `bw_leg_drop_pull` 36,5 %, `bw_crunch_hold` 82,7 %, die uebrigen 100 %.
- `FlowZaehlerAbspielTests` zaehlt damit die Kamera-Schritte des Flows nach
  (Bericht: `docs/flows/hiit-20-min-kamera-bericht.md`).
- Nachgerechnet am 27.11.2026: `bw_v_up` (61,2 %) und `bw_squat_jump` (100 %), gleiche Einstellung.

## Mitschnitte aus der App

Der Debug-Build der Member-App schreibt bei jedem Flow je Kamera-Schritt die erkannten
Gelenkpunkte mit (`FlowMitschnittDateien`, nur `#if DEBUG`, Release schreibt nichts). So lassen
sich Geraetetests ohne Bildschirmaufnahme nachrechnen; die Aufnahme verfaelscht die Punkte
(Vorschau-Ausschnitt, gezeichnetes Skelett).

- Ort auf dem iPhone: `Documents/Flowaufnahmen/<yyyy-MM-dd-HHmmss>/<NN>-<key>.mitschnitt.json`,
  ein Ordner je Flow-Lauf (Startzeit; zwei Laeufe in derselben Sekunde bekommen `-2`),
  `NN` = Schritt des Flows ab 01, `key` = Katalogschluessel
  (aus den Testprofilen bzw. der Flow-Zuordnung, sonst die Uebungs-ID).
- Inhalt (`Skelettmitschnitt` im Paket `Koerperbild`): `key`, `vorgabe` (profil, signal, seite),
  `tempo`, `start` (Beginn der Arbeitsphase auf der Flow-Uhr; `null` = nur Vorlauf), `ergebnis`
  (`{"wiederholungen": n}` oder `{"gehalten": s}`, was die App gezeigt hat; `null` = keine Bilder),
  `seitenverhaeltnis` und `bilder`: je Bild `t` und `punkte` (Gelenk -> [x, y, sicherheit] wie in
  `Skelettfolge`, `null` = niemand erkannt). Die Bilder beginnen mit dem Vorlauf (5 s vor der
  Arbeit) und enthalten die leeren Bilder des Leerlaufs (kein Kamerabild fuer 0,5 s).
  `marken` (`art` = start, anhalten, fortsetzen; `t`; `nachBildern`) sagen, an welcher Stelle der
  Bildfolge die App den Zaehler gestartet, angehalten oder fortgesetzt hat. Die Stelle zaehlt,
  nicht `t`: Die Bildzeit kann gegen die Uhr der App leicht versetzt sein.
- Auch Uhr-Schritte (Uebung mit Video, die Kamera zeigt nur das Bild) werden mitgeschrieben, sobald
  der Flow ueberhaupt mit Kamera laeuft: Sie tragen `"zaehlt": false`, `vorgabe` ist dann nur die
  Aufstell-Vorgabe (`ganzkoerper_stehend`, knie, beide), `ergebnis` ist `null`; `marken` und Bilder
  wie bei Zaehlschritten. Fehlt das Feld `zaehlt`, gilt true (Dateien von davor).
- Geschrieben wird am Ende des Schritts, beim Abbrechen/Fertig und wenn die App in den
  Hintergrund geht (auch ein Schritt, der nur im Vorlauf war); laeuft der Schritt danach weiter,
  wird die Datei neu geschrieben. Schreibfehler stehen nur im Log (Kategorie `flow`), der Flow
  merkt nichts.

### Vom iPhone holen

Dateien-App -> Auf meinem iPhone -> Gymtavo -> Flowaufnahmen, den Ordner des Laufs lange
druecken -> Teilen -> AirDrop an den Mac. (Alternativ Finder -> iPhone -> Dateien -> Gymtavo.)

### Nachzaehlen

    let m = try Skelettmitschnitt(daten: Data(contentsOf: url))
    print(m.ergebnis as Any, m.nachzaehlen())

`nachzaehlen()` spielt Bilder und Marken in ihrer Reihenfolge durch einen neuen `FlowZaehler`.
Bei unveraendertem Zaehler stimmt es mit `ergebnis` ueberein; nach einer Aenderung am Zaehler
zeigt der Vergleich, was sie am echten Lauf bewirkt. Uhr-Schritte zaehlt man probeweise mit der
Vorgabe, die man pruefen will:

    m.nachzaehlen(vorgabe: Kameravorgabe(profil: .ganzkoerperStehend, signal: .kopfHoehe, seite: .beide)!,
                  tempo: Uebungstempo(senken: 1, halten: 0, heben: 1, beginntMit: .senken))

 Mitschnitte enthalten keine Bilder, kommen
aber trotzdem nur nach Tims Freigabe ins Repo.
