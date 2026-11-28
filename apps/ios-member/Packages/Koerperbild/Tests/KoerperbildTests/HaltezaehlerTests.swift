import XCTest
@testable import Koerperbild

/// Plank von der Seite (linke Seite zur Kamera): Schulter-Huefte-Knie fast gerade (175 Grad),
/// Rumpf 5 Grad gegen die Waagerechte; Ellbogen und Hand stuetzen unter der Schulter.
/// Geteilt von den Tests fuer `Haltezaehler` und `FlowZaehler`.
func plankSkelett() -> Skelett {
    Skelett(punkte: [
        .schulterL: Punkt(x: 0.70, y: 0.50, sicherheit: 1),
        .ellbogenL: Punkt(x: 0.70, y: 0.65, sicherheit: 1),
        .handL: Punkt(x: 0.76, y: 0.66, sicherheit: 1),
        .hueftL: Punkt(x: 0.45, y: 0.522, sicherheit: 1),
        .knieL: Punkt(x: 0.25, y: 0.557, sicherheit: 1),
        .fussL: Punkt(x: 0.08, y: 0.58, sicherheit: 1),
    ], seitenverhaeltnis: 1)
}

final class HaltezaehlerTests: XCTestCase {
    let rate = 30.0

    /// Speist Bilder von `von` bis `bis` (exklusiv); `skelett` nil heisst: kein Skelett.
    func speise(_ h: inout Haltezaehler, von: Double, bis: Double, _ skelett: Skelett?) {
        var i = Int((von * rate).rounded())
        while Double(i) / rate < bis - 1e-9 {
            h.bild(t: Double(i) / rate, skelett: skelett)
            i += 1
        }
    }

    func testPlankWirdGehalten() {
        var h = Haltezaehler(signal: .haltungPlank)
        speise(&h, von: 0, bis: 10, plankSkelett())
        XCTAssertEqual(h.gehalten, 10, accuracy: 0.2)
        XCTAssertTrue(h.inHaltung)
    }

    func testHaltenPausiertBeiVerlustUndLaeuftWeiter() {
        var h = Haltezaehler(signal: .haltungPlank)
        speise(&h, von: 0, bis: 4, plankSkelett())
        speise(&h, von: 4, bis: 7, nil)
        XCTAssertFalse(h.inHaltung)
        speise(&h, von: 7, bis: 11, plankSkelett())
        XCTAssertEqual(h.gehalten, 8, accuracy: 0.2)
    }

    func testKurzerAussetzerUnterbrichtNicht() {
        var h = Haltezaehler(signal: .haltungPlank)
        speise(&h, von: 0, bis: 4, plankSkelett())
        speise(&h, von: 4, bis: 4.5, nil)
        XCTAssertTrue(h.inHaltung)
        speise(&h, von: 4.5, bis: 8.5, plankSkelett())
        XCTAssertEqual(h.gehalten, 8.5, accuracy: 0.2)
    }

    /// Sichtbar abgelegt (Gelenke sicher, Haltung nicht erfuellt) ist kein Aussetzer der Erkennung:
    /// auch eine kurze Luecke zaehlt dann nicht mit (Anti-Ziel "Plank-Zeit laeuft weiter, obwohl man abgelegt hat").
    func testSichtbaresAblegenUnterbrichtAuchKurz() {
        var h = Haltezaehler(signal: .haltungPlank)
        speise(&h, von: 0, bis: 4, plankSkelett())
        speise(&h, von: 4, bis: 4.5, kniebeugeSkelett(knie: 170))
        XCTAssertFalse(h.inHaltung)
        speise(&h, von: 4.5, bis: 8.5, plankSkelett())
        XCTAssertEqual(h.gehalten, 8, accuracy: 0.2)
    }

    func testAngehalteneZeitZaehltNichtAlsGehalten() {
        var h = Haltezaehler(signal: .haltungPlank)
        speise(&h, von: 0, bis: 4, plankSkelett())
        h.anhalten(t: 4)
        speise(&h, von: 4, bis: 9, plankSkelett())
        h.fortsetzen(t: 9)
        speise(&h, von: 9, bis: 13, plankSkelett())
        XCTAssertEqual(h.gehalten, 8, accuracy: 0.2)
    }

    func testStehenIstKeinPlank() {
        var h = Haltezaehler(signal: .haltungPlank)
        speise(&h, von: 0, bis: 10, kniebeugeSkelett(knie: 170))
        XCTAssertEqual(h.gehalten, 0)
        XCTAssertFalse(h.inHaltung)
    }

    // MARK: Haltung

    /// Seitlich liegend, linke Seite zur Kamera: Huefte auf dem Boden (y 0,8), Knie angewinkelt,
    /// Schulter um `schulterHoch` (Bildhoehen) vom Boden, Hueftwinkel `huefte` Grad.
    func crunchSkelett(huefte winkel: Double, schulterHoch: Double) -> Skelett {
        let huefte = Punkt(x: 0.5, y: 0.8, sicherheit: 1)
        let rumpf = 0.25
        let hoch = min(schulterHoch, rumpf)
        let schulter = Punkt(x: 0.5 + (rumpf * rumpf - hoch * hoch).squareRoot(), y: 0.8 - hoch, sicherheit: 1)
        // Knie so, dass der Winkel an der Huefte zwischen Schulter und Knie `winkel` ist.
        let a = atan2(schulter.y - huefte.y, schulter.x - huefte.x) - winkel * .pi / 180
        let knie = Punkt(x: 0.5 + 0.2 * cos(a), y: 0.8 + 0.2 * sin(a), sicherheit: 1)
        return Skelett(punkte: [.schulterL: schulter, .hueftL: huefte, .knieL: knie], seitenverhaeltnis: 1)
    }

    func testCrunchHaltungBrauchtGebeugteHuefteUndSchulterVomBoden() {
        XCTAssertEqual(crunchSkelett(huefte: 100, schulterHoch: 0.08).winkel(.huefte, seite: .links).map(abs) ?? 0,
                       100, accuracy: 1e-6)
        XCTAssertTrue(crunchSkelett(huefte: 100, schulterHoch: 0.08).inHaltung(.haltungCrunch))
        // Schulter liegt (weniger als 0,1 x Rumpf ueber der Huefte).
        XCTAssertFalse(crunchSkelett(huefte: 100, schulterHoch: 0.02).inHaltung(.haltungCrunch))
        // Hueftwinkel ausserhalb 60...130.
        XCTAssertFalse(crunchSkelett(huefte: 140, schulterHoch: 0.08).inHaltung(.haltungCrunch))
        XCTAssertFalse(crunchSkelett(huefte: 50, schulterHoch: 0.08).inHaltung(.haltungCrunch))
        // Der Plank ist kein Crunch-Halten und umgekehrt.
        XCTAssertFalse(plankSkelett().inHaltung(.haltungCrunch))
        XCTAssertFalse(crunchSkelett(huefte: 100, schulterHoch: 0.08).inHaltung(.haltungPlank))
    }

    func testPlankBrauchtGeradeLinieUndFlachenRumpf() {
        XCTAssertTrue(plankSkelett().inHaltung(.haltungPlank))
        // Huefte hoch (Linie geknickt, ca. 130 Grad).
        var geknickt = plankSkelett()
        geknickt.punkte[.hueftL] = Punkt(x: 0.45, y: 0.40, sicherheit: 1)
        XCTAssertFalse(geknickt.inHaltung(.haltungPlank))
        // Gerade, aber schraeg (Rumpf 45 Grad).
        let schraeg = Skelett(punkte: [
            .schulterL: Punkt(x: 0.7, y: 0.3, sicherheit: 1),
            .hueftL: Punkt(x: 0.5, y: 0.5, sicherheit: 1),
            .knieL: Punkt(x: 0.3, y: 0.7, sicherheit: 1),
        ], seitenverhaeltnis: 1)
        XCTAssertFalse(schraeg.inHaltung(.haltungPlank))
        // Unsichere Huefte: keine Haltung.
        var unsicher = plankSkelett()
        unsicher.punkte[.hueftL]?.sicherheit = 0.1
        XCTAssertFalse(unsicher.inHaltung(.haltungPlank))
    }
}
