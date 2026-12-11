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

    /// Seitenansicht: die ferne Huefte ist selten sicher, beide Hueften liegen aber fast am selben Punkt.
    /// fussHoehe nimmt dann Huefte (und Schulter) der Gegenseite; der Fuss bleibt der eigene.
    func testFussHoeheNimmtHuefteDerGegenseite() {
        var s = Skelett(punkte: [
            .schulterR: Punkt(x: 0.2, y: 0.5, sicherheit: 1),
            .hueftR: Punkt(x: 0.5, y: 0.5, sicherheit: 1),
            .fussR: Punkt(x: 0.9, y: 0.5, sicherheit: 1),
            .schulterL: Punkt(x: 0.2, y: 0.5, sicherheit: 0.1),
            .hueftL: Punkt(x: 0.5, y: 0.5, sicherheit: 0.1),
            .fussL: Punkt(x: 0.8, y: 0.2, sicherheit: 1),   // fernes Bein oben
        ], seitenverhaeltnis: 1)
        XCTAssertEqual(try XCTUnwrap(s.wert(.fussHoehe, seite: .links)), 100, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(s.wert(.fussHoehe, seite: .rechts)), 0, accuracy: 0.01)
        // Eigene Huefte sicher: sie gilt, nicht die der Gegenseite.
        s.punkte[.schulterL] = Punkt(x: 0.2, y: 0.4, sicherheit: 1)
        s.punkte[.hueftL] = Punkt(x: 0.5, y: 0.4, sicherheit: 1)
        XCTAssertEqual(try XCTUnwrap(s.wert(.fussHoehe, seite: .links)), 66.67, accuracy: 0.01)
        // Beide Hueften unsicher: kein Wert.
        s.punkte[.hueftL] = Punkt(x: 0.5, y: 0.4, sicherheit: 0.1)
        s.punkte[.hueftR] = Punkt(x: 0.5, y: 0.5, sicherheit: 0.1)
        XCTAssertNil(s.wert(.fussHoehe, seite: .links))
        XCTAssertNil(s.wert(.fussHoehe, seite: .rechts))
        // Winkel bleiben streng je Seite.
        s.punkte[.hueftR] = Punkt(x: 0.5, y: 0.5, sicherheit: 1)
        s.punkte[.knieL] = Punkt(x: 0.65, y: 0.35, sicherheit: 1)
        XCTAssertNil(s.wert(.huefte, seite: .links))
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

    // MARK: Frontale Signale (Handy vor der Matte)

    private func kopf(naseX: Double, naseY: Double = 0.3, schulterBreite: Double = 0.2, naseSicher: Double = 1) -> Skelett {
        Skelett(punkte: [
            .nase: Punkt(x: naseX, y: naseY, sicherheit: naseSicher),
            .schulterL: Punkt(x: 0.5 - schulterBreite / 2, y: 0.5, sicherheit: 1),
            .schulterR: Punkt(x: 0.5 + schulterBreite / 2, y: 0.5, sicherheit: 1),
        ], seitenverhaeltnis: 1)
    }

    func testKopfSeitlichTeiltNachSeite() throws {
        let rechts = kopf(naseX: 0.6)
        XCTAssertEqual(try XCTUnwrap(rechts.wert(.kopfSeitlich, seite: .rechts)), 50, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(rechts.wert(.kopfSeitlich, seite: .links)), 0, accuracy: 0.01)
        let mitte = kopf(naseX: 0.5)
        XCTAssertEqual(try XCTUnwrap(mitte.wert(.kopfSeitlich, seite: .links)), 0, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(mitte.wert(.kopfSeitlich, seite: .rechts)), 0, accuracy: 0.01)
        XCTAssertTrue(Signal.kopfSeitlich.istGeteilt)
        XCTAssertEqual(Signal.kopfSeitlich.gelenke(.links), [.nase, .schulterL, .schulterR])
    }

    func testKopfSeitlichNilOhneNase() {
        XCTAssertNil(kopf(naseX: 0.6, naseSicher: 0.1).wert(.kopfSeitlich, seite: .rechts))
    }

    func testKopfHoeheSteigtWennKopfHoeher() throws {
        let hoch = try XCTUnwrap(kopf(naseX: 0.5, naseY: 0.4).wert(.kopfHoehe, seite: .links))
        let tief = try XCTUnwrap(kopf(naseX: 0.5, naseY: 0.6).wert(.kopfHoehe, seite: .links))
        XCTAssertGreaterThan(hoch, tief)
        XCTAssertEqual(hoch - tief, 100, accuracy: 0.01)  // 0,2 Bildhoehen x 500
        // Kein Bezug auf die Schultern: sie duerfen fehlen (Klappmesser von vorn, nur ~45 % sicher).
        let ohneSchultern = Skelett(punkte: [.nase: Punkt(x: 0.5, y: 0.4, sicherheit: 1)], seitenverhaeltnis: 1)
        XCTAssertEqual(try XCTUnwrap(ohneSchultern.wert(.kopfHoehe, seite: .rechts)), hoch, accuracy: 0.01)
        XCTAssertNil(kopf(naseX: 0.5, naseSicher: 0.1).wert(.kopfHoehe, seite: .links))
        XCTAssertFalse(Signal.kopfHoehe.istGeteilt)
        XCTAssertEqual(Signal.kopfHoehe.gelenke(.rechts), [.nase])
    }

    /// Klappmesser von vorn: in der Liegephase verdecken die Fuesse den Koerper, Vision verliert die Person
    /// bis zu 1,5 s (Tims Aufnahme 7,2-8,7 s). Die Wiederholungen danach muessen trotzdem zaehlen.
    func testKopfHoeheUeberstehtLueckeInDerLiegephase() throws {
        let vorgabe = try XCTUnwrap(Kameravorgabe(profil: .frontalKopf, signal: .kopfHoehe, seite: .beide))
        var z = FlowZaehler(vorgabe: vorgabe, tempo: Uebungstempo(senken: 1, halten: 0, heben: 1, beginntMit: .heben))
        let rate = 30.0
        var i = 0
        func bild(_ y: Double?) {
            z.bild(t: Double(i) / rate, skelett: y.map { kopf(naseX: 0.5, naseY: $0) })
            i += 1
        }
        z.start(t: 0)
        for _ in 0..<Int(1.5 * rate) { bild(0.6) }
        for _ in 0..<4 {
            let n = Int(1.2 * rate)
            for k in 0..<n { bild(0.6 - 0.2 * (1 - cos(.pi * Double(k) / Double(n))) / 2) }
            for k in 0..<n { bild(0.4 + 0.2 * (1 - cos(.pi * Double(k) / Double(n))) / 2) }
            for _ in 0..<Int(0.3 * rate) { bild(0.6) }
            for _ in 0..<Int(1.2 * rate) { bild(nil) }
            for _ in 0..<Int(0.3 * rate) { bild(0.6) }
        }
        XCTAssertEqual(z.wiederholungen, 4)
    }

    private func beine(fussL: Double, fussR: Double, huefte: Double = 1) -> Skelett {
        Skelett(punkte: [
            .hueftL: Punkt(x: 0.45, y: 0.5, sicherheit: huefte),
            .hueftR: Punkt(x: 0.55, y: 0.5, sicherheit: huefte),
            .fussL: Punkt(x: 0.45, y: 0.95, sicherheit: fussL),
            .fussR: Punkt(x: 0.55, y: 0.95, sicherheit: fussR),
        ], seitenverhaeltnis: 1)
    }

    func testFussLueckeSchlaegtAufDerFehlendenSeiteAus() throws {
        let s = beine(fussL: 0.1, fussR: 0.8)
        XCTAssertEqual(try XCTUnwrap(s.wert(.fussLuecke, seite: .links)), 100)
        XCTAssertEqual(try XCTUnwrap(s.wert(.fussLuecke, seite: .rechts)), 0)
        let stehen = beine(fussL: 0.9, fussR: 0.9)
        XCTAssertEqual(try XCTUnwrap(stehen.wert(.fussLuecke, seite: .links)), 0)
        XCTAssertTrue(Signal.fussLuecke.istGeteilt)
        XCTAssertEqual(Signal.fussLuecke.gelenke(.links), [.hueftL, .hueftR])
    }

    func testFussLueckeNilWennBeideFuesseFehlen() {
        XCTAssertNil(beine(fussL: 0.1, fussR: 0.1).wert(.fussLuecke, seite: .links))
        XCTAssertNil(beine(fussL: 0.1, fussR: 0.1).wert(.fussLuecke, seite: .rechts))
        XCTAssertNil(beine(fussL: 0.1, fussR: 0.8, huefte: 0.1).wert(.fussLuecke, seite: .links))
    }

    /// Spielt `bilder` (je Bild Sicherheit linker und rechter Fuss, nil = kein Skelett) mit 30 Bildern/s durch einen
    /// FlowZaehler mit fuss_luecke / jede.
    private func zaehleFussLuecke(_ bilder: [(Double, Double)?]) throws -> Int {
        let vorgabe = try XCTUnwrap(Kameravorgabe(profil: .frontalKopf, signal: .fussLuecke, seite: .jede))
        var z = FlowZaehler(vorgabe: vorgabe, tempo: Uebungstempo(senken: 1, halten: 0, heben: 1, beginntMit: .heben))
        var nase = beine(fussL: 1, fussR: 1)
        z.start(t: 0)
        for (i, b) in bilder.enumerated() {
            var skelett: Skelett?
            if let (l, r) = b {
                nase = beine(fussL: l, fussR: r)
                nase.punkte[.nase] = Punkt(x: 0.5, y: 0.1, sicherheit: 1)
                skelett = nase
            }
            z.bild(t: Double(i) / 30, skelett: skelett)
        }
        return z.wiederholungen
    }

    /// Review-Befund C1: Fussgelenke flackern; ein Einzelbild ohne Fuss ist kein Kick.
    func testFussLueckeZaehltKeineKurzenAussetzer() throws {
        var stehen: [(Double, Double)?] = Array(repeating: (0.9, 0.9), count: 30)
        for _ in 0..<10 {
            stehen += Array(repeating: (0.9, 0.9), count: 57)
            stehen += Array(repeating: (0.1, 0.9), count: 3)   // 0,1 s linker Fuss weg
        }
        XCTAssertEqual(try zaehleFussLuecke(stehen), 0)
        // Gegenlicht wandert: links 1 Bild, beide 6 Bilder, rechts 1 Bild.
        var wandern: [(Double, Double)?] = Array(repeating: (0.9, 0.9), count: 30)
        for _ in 0..<5 {
            wandern += Array(repeating: (0.9, 0.9), count: 52)
            wandern += [(0.1, 0.9)] + Array(repeating: (0.1, 0.1), count: 6) + [(0.9, 0.1)]
        }
        XCTAssertEqual(try zaehleFussLuecke(wandern), 0)
        // Kurz weg, dann kein Skelett, dann wieder kurz weg: die Luecken addieren sich nicht.
        var getrennt: [(Double, Double)?] = Array(repeating: (0.9, 0.9), count: 30)
        for _ in 0..<5 {
            getrennt += Array(repeating: (0.9, 0.9), count: 40)
            getrennt += Array(repeating: (0.1, 0.9), count: 4)
            getrennt += Array(repeating: nil, count: 9)
            getrennt += Array(repeating: (0.1, 0.9), count: 4)
        }
        XCTAssertEqual(try zaehleFussLuecke(getrennt), 0)
    }

    /// Echte Kicks: der Fuss des Kickbeins ist 0,3-0,7 s weg (Tims Aufnahme), abwechselnd.
    func testFussLueckeZaehltEchteKicks() throws {
        var kicks: [(Double, Double)?] = Array(repeating: (0.9, 0.9), count: 45)
        for k in 0..<6 {
            kicks += Array(repeating: (0.9, 0.9), count: 25)
            kicks += Array(repeating: k % 2 == 0 ? (0.1, 0.9) : (0.9, 0.1), count: 12)  // 0,4 s
        }
        kicks += Array(repeating: (0.9, 0.9), count: 30)
        XCTAssertEqual(try zaehleFussLuecke(kicks), 6)
    }

    /// Rueckenlage seitlich: Schulter links, Fuss rechts auf einer Linie, Becken 0,1 darueber.
    private func bruecke(hueft: Double, sicherheit: Double = 0.15, f: Double = 1, gespiegelt: Bool = false) -> Skelett {
        func x(_ v: Double) -> Double { gespiegelt ? 1 - v : v }
        return Skelett(punkte: [
            .schulterR: Punkt(x: x(0.2) * f, y: 0.8 * f, sicherheit: 1),
            .fussR: Punkt(x: x(0.8) * f, y: 0.8 * f, sicherheit: 1),
            .knieR: Punkt(x: x(0.6) * f, y: 0.5 * f, sicherheit: 1),
            .hueftR: Punkt(x: x(0.5) * f, y: (0.8 - hueft) * f, sicherheit: sicherheit),
        ], seitenverhaeltnis: 1)
    }

    func testBeckenHoeheUeberLinieSchulterFuss() {
        // 0,1 ueber der Linie, halbe Laenge Schulter-Fuss 0,3: 33,3
        XCTAssertEqual(bruecke(hueft: 0.1).wert(.beckenHoehe, seite: .rechts)!, 33.3, accuracy: 0.1)
        XCTAssertEqual(bruecke(hueft: 0.1, f: 0.5).wert(.beckenHoehe, seite: .rechts)!, 33.3, accuracy: 0.1)
        XCTAssertEqual(bruecke(hueft: 0.1, gespiegelt: true).wert(.beckenHoehe, seite: .rechts)!, 33.3, accuracy: 0.1)
        XCTAssertEqual(bruecke(hueft: 0).wert(.beckenHoehe, seite: .rechts)!, 0, accuracy: 0.1)
    }

    func testBeckenHoeheNimmtUnsichereHuefteAberNichtGar() {
        // Vision meldet die Huefte in Rueckenlage mit 0,1-0,3 (bw_glute_bridge): das reicht hier.
        XCTAssertNotNil(bruecke(hueft: 0.1, sicherheit: 0.12).wert(.beckenHoehe, seite: .rechts))
        XCTAssertNil(bruecke(hueft: 0.1, sicherheit: 0.05).wert(.beckenHoehe, seite: .rechts))
        // Andere Signale bleiben bei der Mindestsicherheit 0,3.
        XCTAssertNil(bruecke(hueft: 0.1, sicherheit: 0.15).wert(.huefte, seite: .rechts))
    }

    func testBeckenHoeheNurEigeneHuefteFussZurNotGegenseite() {
        // Keine fremde Huefte und keine Wurzel: der Wechsel zwischen zwei Punkten springt (Seitstuetz).
        var s = bruecke(hueft: 0.1, sicherheit: 0)
        s.punkte[.wurzel] = Punkt(x: 0.5, y: 0.7, sicherheit: 0.9)
        s.punkte[.hueftL] = Punkt(x: 0.5, y: 0.7, sicherheit: 0.9)
        XCTAssertNil(s.wert(.beckenHoehe, seite: .rechts))
        // Fuss der Gegenseite, wenn der eigene fehlt.
        var f = bruecke(hueft: 0.1)
        f.punkte[.fussL] = f.punkte[.fussR]
        f.punkte[.fussR] = nil
        XCTAssertEqual(f.wert(.beckenHoehe, seite: .rechts)!, 33.3, accuracy: 0.1)
        // Ist der eigene Fuss sicher, gilt er, auch wenn der andere tiefer steht (kein Wechsel hin und her).
        var e = bruecke(hueft: 0.1)
        e.punkte[.fussL] = Punkt(x: 0.8, y: 0.9, sicherheit: 1)
        XCTAssertEqual(e.wert(.beckenHoehe, seite: .rechts)!, 33.3, accuracy: 0.1)
        // Pflicht ist nur die Schulter; die unsichere Huefte darf die Erkennung nicht kippen.
        XCTAssertEqual(Signal.beckenHoehe.gelenke(.rechts), [.schulterR])
    }

    func testSchulterKnieFussWinkel() {
        // Schulter (0,2|0,8), Knie (0,6|0,5), Fuss (0,8|0,8)
        let s = bruecke(hueft: 0.1)
        let erwartet = (atan2(0.3, -0.4) - atan2(0.3, 0.2)) * 180 / .pi
        XCTAssertEqual(s.wert(.schulterKnieFuss, seite: .rechts)!, abs(erwartet), accuracy: 0.01)
        XCTAssertEqual(Signal.schulterKnieFuss.gelenke(.rechts), [.schulterR, .knieR, .fussR])
        XCTAssertFalse(Signal.schulterKnieFuss.istWinkel)
    }
}
