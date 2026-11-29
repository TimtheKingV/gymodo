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
    /// Stehend mit haengenden Armen: alle Punkte sicher, Rumpf senkrecht.
    let stehend = armSkelett(ellbogenL: 180, ellbogenR: 180)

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
        speise(&h, von: 4, bis: 4.5, stehend)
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
        speise(&h, von: 0, bis: 10, stehend)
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
        // Fuss auf dem Boden vor der Huefte (gleiche Hoehe: liegend).
        let fuss = Punkt(x: 0.5 - 0.3, y: 0.8, sicherheit: 1)
        return Skelett(punkte: [.schulterL: schulter, .hueftL: huefte, .knieL: knie, .fussL: fuss], seitenverhaeltnis: 1)
    }

    /// Crunch oben, still gehalten (Hueftwinkel 110 Grad): die Zeit laeuft erst nach `ruheFenster` Ruhe.
    func testCrunchGehaltenZaehltNachDerRuhezeit() {
        var h = Haltezaehler(signal: .haltungCrunch)
        speise(&h, von: 0, bis: 10, crunchSkelett(huefte: 110, schulterHoch: 0.08))
        XCTAssertEqual(h.gehalten, 10 - Haltezaehler.ruheFenster, accuracy: 0.2)
    }

    /// Einzelne Ausreisser im Hueftwinkel (bw_crunch_hold: drei Bilder 113 statt 122 Grad, Vision verrutscht
    /// die Schulter) brechen die Ruhe nicht: es zaehlt, ob der Grossteil des Fensters beim Median liegt.
    func testCrunchHaltenUeberstehtAusreisser() {
        var h = Haltezaehler(signal: .haltungCrunch)
        var i = 0
        while Double(i) / rate < 10 {
            let t = Double(i) / rate
            // Alle 1,3 s drei Bilder (0,1 s) mit 12 Grad weniger.
            let ausreisser = (i % 39) < 3
            h.bild(t: t, skelett: crunchSkelett(huefte: ausreisser ? 98 : 110, schulterHoch: 0.08))
            i += 1
        }
        XCTAssertEqual(h.gehalten, 10 - Haltezaehler.ruheFenster, accuracy: 0.3)
    }

    /// Ein kurzer Aussetzer der Erkennung (unter `aussetzerToleranz`) leert die Ruhe nicht: nach dem
    /// Wiederkommen laeuft die Zeit gleich weiter, statt erst wieder `ruheFenster` zu warten.
    func testCrunchKurzerAussetzerBrauchtKeineNeueRuhezeit() {
        var h = Haltezaehler(signal: .haltungCrunch)
        let crunch = crunchSkelett(huefte: 110, schulterHoch: 0.08)
        speise(&h, von: 0, bis: 4, crunch)
        speise(&h, von: 4, bis: 4.8, nil)
        speise(&h, von: 4.8, bis: 8, crunch)
        XCTAssertEqual(h.gehalten, 8 - Haltezaehler.ruheFenster, accuracy: 0.2)
    }

    /// Schulterhoehe: am neuen Video bw_crunch_hold steht die Schulter nur 0,06-0,15 Rumpflaengen ueber der
    /// Huefte; ab 0,05 gilt die Lage, flach (0,02) nicht.
    func testCrunchSchulterKnappUeberDerHuefte() {
        let rumpf = 0.25
        XCTAssertTrue(crunchSkelett(huefte: 110, schulterHoch: 0.06 * rumpf).inHaltung(.haltungCrunch))
        XCTAssertFalse(crunchSkelett(huefte: 110, schulterHoch: 0.02 * rumpf).inHaltung(.haltungCrunch))
    }

    /// Beide Seiten sicher, aber nur eine in der Lage (bw_crunch unten: rechts liegt der Oberkoerper, links
    /// zeigt Vision mit vertauschten Seiten die Crunch-Lage): kein Halten, auch wenn alles ruhig ist.
    func testCrunchBeideSeitenSicherMuessenUebereinstimmen() {
        let oben = crunchSkelett(huefte: 120, schulterHoch: 0.05)
        var beide = crunchSkelett(huefte: 132, schulterHoch: 0)
        beide.punkte[.schulterR] = oben.punkte[.schulterL]
        beide.punkte[.hueftR] = oben.punkte[.hueftL]
        beide.punkte[.knieR] = oben.punkte[.knieL]
        beide.punkte[.fussR] = oben.punkte[.fussL]
        XCTAssertTrue(beide.haltungSeite(.haltungCrunch, seite: .rechts)?.inLage == true)
        XCTAssertTrue(beide.haltungSeite(.haltungCrunch, seite: .links)?.inLage == false)
        XCTAssertFalse(beide.inHaltung(.haltungCrunch))
        var h = Haltezaehler(signal: .haltungCrunch)
        speise(&h, von: 0, bis: 10, beide)
        XCTAssertEqual(h.gehalten, 0)
        // Nur die Seite in der Lage sicher: gehalten wie gewohnt.
        var h2 = Haltezaehler(signal: .haltungCrunch)
        speise(&h2, von: 0, bis: 10, oben)
        XCTAssertEqual(h2.gehalten, 10 - Haltezaehler.ruheFenster, accuracy: 0.2)
    }

    /// Crunch-Wiederholungen (Hueftwinkel 125 -> 105 -> 125 in 2,7 s) gehen durch die Crunch-Lage,
    /// halten sie aber nicht: kein Halten.
    func testCrunchWiederholungenSindKeinHalten() {
        var h = Haltezaehler(signal: .haltungCrunch)
        var i = 0
        while Double(i) / rate < 20 {
            let t = Double(i) / rate
            let winkel = 115 + 10 * cos(2 * .pi * t / 2.7)
            h.bild(t: t, skelett: crunchSkelett(huefte: winkel, schulterHoch: 0.08))
            i += 1
        }
        XCTAssertEqual(h.gehalten, 0)
    }

    /// Tiefe Hocke: Huefte gebeugt, Schulter ueber der Huefte, aber der Fuss steht weit unter der Huefte.
    func testHockeIstKeinCrunch() {
        let hocke = Skelett(punkte: [
            .schulterL: Punkt(x: 0.55, y: 0.35, sicherheit: 1),
            .hueftL: Punkt(x: 0.45, y: 0.55, sicherheit: 1),
            .knieL: Punkt(x: 0.62, y: 0.6, sicherheit: 1),
            .fussL: Punkt(x: 0.5, y: 0.8, sicherheit: 1),
        ], seitenverhaeltnis: 1)
        // Hueftwinkel (ca. 79 Grad) und Schulterhoehe allein passten zum Crunch.
        XCTAssertTrue((60.0...130.0).contains(hocke.winkel(.huefte, seite: .links).map(abs) ?? 0))
        XCTAssertFalse(hocke.inHaltung(.haltungCrunch))
    }

    /// Flach auf dem Bauch: Linie gerade und waagerecht wie beim Plank, aber die Hand liegt auf
    /// Schulterhoehe statt darunter.
    func testFlachLiegenIstKeinPlank() {
        let liegt = Skelett(punkte: [
            .schulterL: Punkt(x: 0.70, y: 0.80, sicherheit: 1),
            .handL: Punkt(x: 0.85, y: 0.81, sicherheit: 1),
            .hueftL: Punkt(x: 0.45, y: 0.81, sicherheit: 1),
            .knieL: Punkt(x: 0.25, y: 0.815, sicherheit: 1),
            .fussL: Punkt(x: 0.08, y: 0.82, sicherheit: 1),
        ], seitenverhaeltnis: 1)
        XCTAssertFalse(liegt.inHaltung(.haltungPlank))
        var h = Haltezaehler(signal: .haltungPlank)
        speise(&h, von: 0, bis: 10, liegt)
        XCTAssertEqual(h.gehalten, 0)
    }

    func testCrunchHaltungBrauchtGebeugteHuefteUndSchulterVomBoden() {
        XCTAssertEqual(crunchSkelett(huefte: 100, schulterHoch: 0.08).winkel(.huefte, seite: .links).map(abs) ?? 0,
                       100, accuracy: 1e-6)
        XCTAssertTrue(crunchSkelett(huefte: 100, schulterHoch: 0.08).inHaltung(.haltungCrunch))
        // Schulter liegt (weniger als 0,05 x Rumpf ueber der Huefte).
        XCTAssertFalse(crunchSkelett(huefte: 100, schulterHoch: 0.01).inHaltung(.haltungCrunch))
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
            .handL: Punkt(x: 0.75, y: 0.6, sicherheit: 1),
            .hueftL: Punkt(x: 0.5, y: 0.5, sicherheit: 1),
            .knieL: Punkt(x: 0.3, y: 0.7, sicherheit: 1),
        ], seitenverhaeltnis: 1)
        XCTAssertFalse(schraeg.inHaltung(.haltungPlank))
        // Unsichere Huefte: keine Haltung.
        var unsicher = plankSkelett()
        unsicher.punkte[.hueftL]?.sicherheit = 0.1
        XCTAssertFalse(unsicher.inHaltung(.haltungPlank))
    }

    // MARK: Plank von vorn (Handy vor der Matte): nur Oberkoerper, keine Huefte

    /// Schulterbreite 0,2; Haende `handUnter` Schulterbreiten unter den Schultern, Nase `naseUeber` darueber.
    func plankFrontal(handUnter: Double = 1.0, naseUeber: Double = 0.17) -> Skelett {
        Skelett(punkte: [
            .nase: Punkt(x: 0.5, y: 0.5 - naseUeber * 0.2, sicherheit: 1),
            .schulterL: Punkt(x: 0.4, y: 0.5, sicherheit: 1),
            .schulterR: Punkt(x: 0.6, y: 0.5, sicherheit: 1),
            .ellbogenL: Punkt(x: 0.38, y: 0.5 + handUnter * 0.2 + 0.04, sicherheit: 1),
            .ellbogenR: Punkt(x: 0.62, y: 0.5 + handUnter * 0.2 + 0.04, sicherheit: 1),
            .handL: Punkt(x: 0.47, y: 0.5 + handUnter * 0.2, sicherheit: 1),
            .handR: Punkt(x: 0.53, y: 0.5 + handUnter * 0.2, sicherheit: 1),
        ], seitenverhaeltnis: 1)
    }

    func testPlankFrontalOhneHuefteGehalten() {
        var h = Haltezaehler(signal: .haltungPlankFrontal)
        speise(&h, von: 0, bis: 5, plankFrontal())
        XCTAssertEqual(h.gehalten, 5, accuracy: 0.2)
        XCTAssertEqual(Signal.haltungPlankFrontal.gelenke(.links), [.schulterL, .ellbogenL, .handL])
        XCTAssertTrue(Signal.haltungPlankFrontal.istHaltung)
    }

    func testPlankFrontalSitzenIstAbgelegt() {
        var h = Haltezaehler(signal: .haltungPlankFrontal)
        speise(&h, von: 0, bis: 5, plankFrontal(handUnter: 0.9, naseUeber: 0.6))
        XCTAssertEqual(h.gehalten, 0)
    }

    func testPlankFrontalFlachLiegendIstAbgelegt() {
        var h = Haltezaehler(signal: .haltungPlankFrontal)
        speise(&h, von: 0, bis: 5, plankFrontal(handUnter: 0.1))
        XCTAssertEqual(h.gehalten, 0)
    }

    /// Russian Twist, tiefe Drehung: der Kopf sinkt, beide Haende auf einer Seite neben der Huefte; die Hand der
    /// anderen Seite ist dann nicht unter ihrer Schulter. Kein Plank.
    func testPlankFrontalVerlangtBeideHaendeUnterDenSchultern() {
        var s = plankFrontal()
        s.punkte[.handR] = Punkt(x: 0.3, y: 0.52, sicherheit: 1)
        var h = Haltezaehler(signal: .haltungPlankFrontal)
        speise(&h, von: 0, bis: 3, s)
        XCTAssertEqual(h.gehalten, 0)
        s.punkte[.handR] = Punkt(x: 0.3, y: 0.52, sicherheit: 0.1)
        var ohne = Haltezaehler(signal: .haltungPlankFrontal)
        speise(&ohne, von: 0, bis: 3, s)
        XCTAssertEqual(ohne.gehalten, 0)
    }
}
