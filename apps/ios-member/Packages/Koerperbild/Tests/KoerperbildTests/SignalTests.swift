import XCTest
@testable import Koerperbild

final class SignalTests: XCTestCase {
    func testWinkelSignaleGleichDemGelenkwinkel() {
        let s = armSkelett(ellbogenL: 60, ellbogenR: 135)
        for w in Gelenkwinkel.allCases {
            let signal = Signal(rawValue: w.rawValue)!
            XCTAssertEqual(signal.gelenkwinkel, w)
            XCTAssertTrue(signal.istWinkel)
            for seite in [Koerperseite.links, .rechts] {
                XCTAssertNotNil(s.winkel(w, seite: seite))
                XCTAssertEqual(s.wert(signal, seite: seite), s.winkel(w, seite: seite), "\(w) \(seite)")
            }
        }
    }

    func testHueftHoeheNormiertAufRumpf() {
        func skelett(_ f: Double) -> Skelett {
            Skelett(punkte: [
                .schulterL: Punkt(x: 0.5 * f, y: 0.2 * f, sicherheit: 1),
                .hueftL: Punkt(x: 0.5 * f, y: 0.5 * f, sicherheit: 1),
                .fussL: Punkt(x: 0.5 * f, y: 0.9 * f, sicherheit: 1),
            ], seitenverhaeltnis: 1)
        }
        XCTAssertEqual(skelett(1).wert(.hueftHoehe, seite: .links)!, 133.3, accuracy: 0.1)
        XCTAssertEqual(skelett(0.5).wert(.hueftHoehe, seite: .links)!, 133.3, accuracy: 0.1)
        XCTAssertEqual(skelett(1).wert(.fussHoehe, seite: .links)!, -133.3, accuracy: 0.1)
        XCTAssertEqual(skelett(1).wert(.fussZuSchulter, seite: .links)!, 233.3, accuracy: 0.1)
    }

    func testHandHoeheNormiertAufRumpf() {
        func skelett(_ f: Double) -> Skelett {
            Skelett(punkte: [
                .schulterL: Punkt(x: 0.5 * f, y: 0.2 * f, sicherheit: 1),
                .hueftL: Punkt(x: 0.5 * f, y: 0.5 * f, sicherheit: 1),
                .fussL: Punkt(x: 0.5 * f, y: 0.9 * f, sicherheit: 1),
                .handL: Punkt(x: 0.5 * f, y: 0.5 * f, sicherheit: 1),
                .schulterR: Punkt(x: 0.6 * f, y: 0.2 * f, sicherheit: 1),
                .hueftR: Punkt(x: 0.6 * f, y: 0.5 * f, sicherheit: 1),
                .fussR: Punkt(x: 0.6 * f, y: 0.9 * f, sicherheit: 1),
                .handR: Punkt(x: 0.6 * f, y: 1.0 * f, sicherheit: 1),   // unter der Fusslinie
            ], seitenverhaeltnis: 1)
        }
        XCTAssertEqual(skelett(1).wert(.handHoehe, seite: .links)!, 133.3, accuracy: 0.1)
        XCTAssertEqual(skelett(0.5).wert(.handHoehe, seite: .links)!, 133.3, accuracy: 0.1)
        XCTAssertEqual(skelett(1).wert(.handHoehe, seite: .rechts)!, -33.3, accuracy: 0.1)
        XCTAssertEqual(skelett(0.5).wert(.handHoehe, seite: .rechts)!, -33.3, accuracy: 0.1)
    }

    func testHaendeSeitlichTeiltLinksUndRechts() {
        func skelett(handX: Double) -> Skelett {
            Skelett(punkte: [
                .schulterL: Punkt(x: 0.4, y: 0.3, sicherheit: 1),
                .schulterR: Punkt(x: 0.6, y: 0.3, sicherheit: 1),
                .hueftL: Punkt(x: 0.45, y: 0.6, sicherheit: 1),
                .hueftR: Punkt(x: 0.55, y: 0.6, sicherheit: 1),
                .handL: Punkt(x: handX, y: 0.5, sicherheit: 1),
                .handR: Punkt(x: handX, y: 0.5, sicherheit: 1),
            ], seitenverhaeltnis: 1)
        }
        let rechts = skelett(handX: 0.6)
        XCTAssertEqual(rechts.wert(.haendeSeitlich, seite: .rechts)!, 50, accuracy: 0.01)
        XCTAssertEqual(rechts.wert(.haendeSeitlich, seite: .links)!, 0, accuracy: 0.01)
        let links = skelett(handX: 0.4)
        XCTAssertEqual(links.wert(.haendeSeitlich, seite: .links)!, 50, accuracy: 0.01)
        XCTAssertEqual(links.wert(.haendeSeitlich, seite: .rechts)!, 0, accuracy: 0.01)
    }

    func testHaendeSeitlichBrauchtKeineHuefte() throws {
        // Sitzend (Russian Twist) verdecken die Beine die Huefte; Bezug ist die Schultermitte.
        let s = Skelett(punkte: [
            .schulterL: Punkt(x: 0.4, y: 0.3, sicherheit: 1),
            .schulterR: Punkt(x: 0.6, y: 0.3, sicherheit: 1),
            .hueftL: Punkt(x: 0.45, y: 0.6, sicherheit: 0.2),
            .handL: Punkt(x: 0.35, y: 0.5, sicherheit: 1),
            .handR: Punkt(x: 0.35, y: 0.5, sicherheit: 1),
        ], seitenverhaeltnis: 1)
        XCTAssertEqual(try XCTUnwrap(s.wert(.haendeSeitlich, seite: .links)), 75, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(s.wert(.haendeSeitlich, seite: .rechts)), 0, accuracy: 0.01)
        XCTAssertFalse(Signal.haendeSeitlich.gelenke(.links).contains(.hueftL))
    }

    func testFehlenderPunktGibtNil() {
        var s = Skelett(punkte: [
            .schulterL: Punkt(x: 0.5, y: 0.2, sicherheit: 1),
            .hueftL: Punkt(x: 0.5, y: 0.5, sicherheit: 1),
            .fussL: Punkt(x: 0.5, y: 0.9, sicherheit: 0.1),
        ], seitenverhaeltnis: 1)
        XCTAssertNil(s.wert(.hueftHoehe, seite: .links))
        XCTAssertNil(s.wert(.hueftHoehe, seite: .rechts))
        XCTAssertNil(s.wert(.haendeSeitlich, seite: .links))
        // Rumpf zu klein: Schulter und Huefte fallen zusammen.
        s.punkte[.fussL] = Punkt(x: 0.5, y: 0.9, sicherheit: 1)
        s.punkte[.schulterL] = Punkt(x: 0.5, y: 0.495, sicherheit: 1)
        XCTAssertNil(s.wert(.hueftHoehe, seite: .links))
    }

    func testHaltungUndPflichtgelenke() {
        XCTAssertTrue(Signal.haltungPlank.istHaltung)
        XCTAssertFalse(Signal.hueftHoehe.istHaltung)
        XCTAssertNil(Signal.hueftHoehe.gelenkwinkel)
        XCTAssertEqual(Signal.knie.gelenke(.links), [.hueftL, .knieL, .fussL])
        XCTAssertEqual(Signal.haendeSeitlich.gelenke(.links), Signal.haendeSeitlich.gelenke(.rechts))
    }
}
