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

    func testOhneStartNachzaehlenIstNull() {
        let m = Skelettmitschnitt(key: "bw_squat", vorgabe: kniebeuge, tempo: tempo, start: nil,
                                  bilder: kniebeugen(), ergebnis: nil)
        XCTAssertEqual(m.nachzaehlen(), .wiederholungen(0))
    }
}
