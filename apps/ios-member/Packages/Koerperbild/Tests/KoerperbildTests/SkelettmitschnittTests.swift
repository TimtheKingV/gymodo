import XCTest
@testable import Koerperbild
import Sensorik

final class SkelettmitschnittTests: XCTestCase {
    let kniebeuge = Kameravorgabe(profil: .ganzkoerperStehend, signal: .knie, seite: .links)!
    /// Wie `FlowZaehlerTests`: 2 s senken, 1 s heben, Hub 90 Grad (170 -> 80).
    let tempo = Uebungstempo(senken: 2, halten: 0, heben: 1, beginntMit: .senken)
    let rate = 30.0

    /// Kniewinkel nach der Soll-Welle ab `los`, davor steht die Person (170 Grad).
    func winkel(_ t: Double, los: Double) -> Double {
        170 - 90 * Sollwelle(vorgabe: tempo.vorgabe).lage(bei: max(0, t - los))
    }

    /// 2 s stehen, ab 2 s zehn Kniebeugen bis 32 s; Start bei 2 s.
    func kniebeugen() -> [Skelettmitschnitt.Bild] {
        (0..<Int(32 * rate)).map { i in
            let t = Double(i) / rate
            return .init(t: t, skelett: kniebeugeSkelett(knie: winkel(t, los: 2)))
        }
    }

    func testDatenHinUndZurueckGleich() throws {
        let skelett = Skelett(punkte: [
            .nase: Punkt(x: 0.5123, y: 0.25, sicherheit: 0.9),
            .schulterL: Punkt(x: 0.4, y: 0.3333, sicherheit: 0.71),
        ], seitenverhaeltnis: 0.5625)
        let m = Skelettmitschnitt(key: "bw_squat", vorgabe: kniebeuge, tempo: tempo, start: 0.5,
                                  bilder: [.init(t: 0.4667, skelett: skelett), .init(t: 0.5, skelett: nil)],
                                  ergebnis: .wiederholungen(2))
        let zurueck = try Skelettmitschnitt(daten: try m.daten())
        XCTAssertEqual(zurueck, m)

        let halten = Skelettmitschnitt(key: "bw_plank", vorgabe: Kameravorgabe(profil: .stuetzBoden, signal: .haltungPlank, seite: .beide)!,
                                       tempo: .standard(beginntMit: .heben), start: nil, bilder: [], ergebnis: .gehalten(sekunden: 31))
        XCTAssertEqual(try Skelettmitschnitt(daten: try halten.daten()), halten)
        let ohne = Skelettmitschnitt(key: "x", vorgabe: kniebeuge, tempo: tempo, start: nil, bilder: [], ergebnis: nil)
        XCTAssertEqual(try Skelettmitschnitt(daten: try ohne.daten()), ohne)
    }

    func testDatenSindLesbaresJSONWieSkelettfolge() throws {
        let m = Skelettmitschnitt(key: "bw_squat", vorgabe: kniebeuge, tempo: tempo, start: 1,
                                  bilder: [.init(t: 1.123456, skelett: kniebeugeSkelett(knie: 170))],
                                  ergebnis: .wiederholungen(0))
        let json = try XCTUnwrap(String(data: try m.daten(), encoding: .utf8))
        XCTAssertTrue(json.contains("\"key\":\"bw_squat\""), json)
        XCTAssertTrue(json.contains("\"profil\":\"ganzkoerper_stehend\""), json)
        XCTAssertTrue(json.contains("\"t\":1.1235"), json)
        XCTAssertTrue(json.contains("\"knieL\":[0.5,0.7,1]"), json)
    }

    func testNachzaehlenWieFlowZaehler() {
        let bilder = kniebeugen()
        var z = FlowZaehler(vorgabe: kniebeuge, tempo: tempo)
        for b in bilder where b.t < 2 { z.bild(t: b.t, skelett: b.skelett) }
        z.start(t: 2)
        for b in bilder where b.t >= 2 { z.bild(t: b.t, skelett: b.skelett) }

        let m = Skelettmitschnitt(key: "bw_squat", vorgabe: kniebeuge, tempo: tempo, start: 2,
                                  bilder: bilder, ergebnis: nil)
        XCTAssertEqual(m.nachzaehlen(), z.messwert)
        XCTAssertTrue([.wiederholungen(9), .wiederholungen(10)].contains(m.nachzaehlen()), "\(m.nachzaehlen())")
    }

    /// Die Bildzeit liegt gegen die Uhr der App versetzt (hier 1,5 s darunter): Arbeitsbilder nach `start` tragen
    /// ein `t` vor `start`. Die Marke haelt fest, wo `start` in der Bildfolge wirklich kam.
    func testStartMarkeGiltStattZeit() {
        // Eingang nach der Uhr wie in `kniebeugen()`, Bildzeit 1,5 s darunter; `start` kommt bei Uhr 2.
        let eingang = kniebeugen()
        let bilder = eingang.map { Skelettmitschnitt.Bild(t: $0.t - 1.5, skelett: $0.skelett) }
        let vorher = eingang.filter { $0.t < 2 }.count
        var z = FlowZaehler(vorgabe: kniebeuge, tempo: tempo)
        for b in bilder[..<vorher] { z.bild(t: b.t, skelett: b.skelett) }
        z.start(t: 2)
        for b in bilder[vorher...] { z.bild(t: b.t, skelett: b.skelett) }

        let m = Skelettmitschnitt(key: "bw_squat", vorgabe: kniebeuge, tempo: tempo, start: 2, bilder: bilder,
                                  ergebnis: nil, marken: [.init(art: .start, t: 2, nachBildern: vorher)])
        XCTAssertEqual(m.nachzaehlen(), z.messwert)
        // Die Stelle der Marke gilt, nicht die Zeit: Start nach dem letzten Bild zaehlt nichts mehr.
        let spaet = Skelettmitschnitt(key: "bw_squat", vorgabe: kniebeuge, tempo: tempo, start: 2, bilder: bilder,
                                      ergebnis: nil, marken: [.init(art: .start, t: 2, nachBildern: bilder.count)])
        XCTAssertEqual(spaet.nachzaehlen(), .wiederholungen(0))
    }

    func testAnhaltenUndFortsetzenWerdenNachgespielt() throws {
        let bilder = kniebeugen()
        let bisPause = bilder.filter { $0.t < 12 }.count
        // 5 s angehalten: die Bilder danach kommen 5 s spaeter auf der Uhr.
        let danach = bilder[bisPause...].map { Skelettmitschnitt.Bild(t: $0.t + 5, skelett: $0.skelett) }
        let alle = Array(bilder[..<bisPause]) + danach
        let start = bilder.filter { $0.t < 2 }.count
        var z = FlowZaehler(vorgabe: kniebeuge, tempo: tempo)
        for (i, b) in alle.enumerated() {
            if i == start { z.start(t: 2) }
            if i == bisPause { z.anhalten(t: 12); z.fortsetzen(t: 17) }
            z.bild(t: b.t, skelett: b.skelett)
        }
        let m = Skelettmitschnitt(key: "bw_squat", vorgabe: kniebeuge, tempo: tempo, start: 2, bilder: alle,
                                  ergebnis: z.messwert,
                                  marken: [.init(art: .start, t: 2, nachBildern: start),
                                           .init(art: .anhalten, t: 12, nachBildern: bisPause),
                                           .init(art: .fortsetzen, t: 17, nachBildern: bisPause)])
        XCTAssertEqual(m.nachzaehlen(), z.messwert)
        let zurueck = try Skelettmitschnitt(daten: try m.daten())
        XCTAssertEqual(zurueck.marken, m.marken)
        XCTAssertEqual(zurueck.nachzaehlen(), z.messwert)
    }

    func testOhneStartNachzaehlenIstNull() {
        let m = Skelettmitschnitt(key: "bw_squat", vorgabe: kniebeuge, tempo: tempo, start: nil,
                                  bilder: kniebeugen(), ergebnis: nil)
        XCTAssertEqual(m.nachzaehlen(), .wiederholungen(0))
    }
    // MARK: Schritte ohne Zaehlung

    let aufstellen = Kameravorgabe(profil: .ganzkoerperStehend, signal: .knie, seite: .beide)!

    func testOhneZaehlungHinUndZurueckGleich() throws {
        let m = Skelettmitschnitt(key: "bw_burpee_slow", vorgabe: aufstellen, tempo: .standard(beginntMit: .senken),
                                  start: 0.5,
                                  bilder: [.init(t: 0.4, skelett: Skelett(punkte: [.nase: Punkt(x: 0.5, y: 0.2, sicherheit: 0.9)], seitenverhaeltnis: 0.5625)), .init(t: 0.6, skelett: nil)],
                                  ergebnis: nil, zaehlt: false)
        let daten = try m.daten()
        XCTAssertEqual(try Skelettmitschnitt(daten: daten), m)
        let json = try XCTUnwrap(String(data: daten, encoding: .utf8))
        XCTAssertTrue(json.contains("\"zaehlt\":false"), json)
    }

    func testAlteDateiOhneZaehltGiltAlsZaehlend() throws {
        let m = Skelettmitschnitt(key: "bw_squat", vorgabe: kniebeuge, tempo: tempo, start: 1,
                                  bilder: [.init(t: 1, skelett: kniebeugeSkelett(knie: 170))], ergebnis: .wiederholungen(0))
        XCTAssertTrue(m.zaehlt)
        let json = try XCTUnwrap(String(data: try m.daten(), encoding: .utf8))
        XCTAssertFalse(json.contains("zaehlt"), json)
        // Eine Datei aus PR #123 (ohne Feld) liest sich weiter als zaehlend.
        let alt = #"{"bilder":[],"key":"bw_squat","seitenverhaeltnis":1,"start":1,"tempo":{"beginntMit":"senken","halten":0,"heben":1,"senken":2},"vorgabe":{"profil":"ganzkoerper_stehend","seite":"links","signal":"knie"}}"#
        XCTAssertTrue(try Skelettmitschnitt(daten: Data(alt.utf8)).zaehlt)
    }

    /// Ein Uhr-Schritt traegt nur die Aufstell-Vorgabe; nachgezaehlt wird mit der Vorgabe, die man pruefen will.
    func testNachzaehlenMitFremderVorgabe() {
        let m = Skelettmitschnitt(key: "bw_squat", vorgabe: aufstellen, tempo: .standard(beginntMit: .senken), start: 2,
                                  bilder: kniebeugen(), ergebnis: nil, zaehlt: false)
        let gezaehlt = m.nachzaehlen(vorgabe: kniebeuge, tempo: tempo)
        XCTAssertTrue(gezaehlt == .wiederholungen(9) || gezaehlt == .wiederholungen(10), "\(gezaehlt)")
        let eigen = Skelettmitschnitt(key: "bw_squat", vorgabe: kniebeuge, tempo: tempo, start: 2, bilder: kniebeugen(), ergebnis: nil)
        XCTAssertEqual(gezaehlt, eigen.nachzaehlen())
    }
}
