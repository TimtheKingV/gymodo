import XCTest
@testable import Koerperbild

/// Spielt Tims echte Frontal-Aufnahmen (Handy vor der Matte, Spec
/// docs/superpowers/specs/2026-11-29-flow-frontal-design.md) durch den `FlowZaehler`.
/// Daten: `data/koerperbild/frontal/<key>.skelett.json` (nur Gelenkpunkte, die Videos bleiben bei Tim)
/// und `data/koerperbild/frontal/wahrheit.json` (von Hand gezaehlt, mit Pruefabschnitt).
/// Jede Aufnahme laeuft einmal ueber ihren Abschnitt (Start = Tim ist in der Startlage), kein Loop.
/// Ein Schluessel steht genau dann in `data/koerperbild/flow-zuordnung.json`, wenn er hier besteht.
final class FlowFrontalAbspielTests: XCTestCase {
    private static let wurzel: String = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // KoerperbildTests
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent() // Koerperbild
        .deletingLastPathComponent() // Packages
        .deletingLastPathComponent() // ios-member
        .deletingLastPathComponent() // apps
        .deletingLastPathComponent() // Repo
        .path

    struct Fall {
        let key: String
        let profil: Kameraprofil
        let signal: Signal
        let seite: Seitenwahl
        let beginntMit: Tempophase
    }

    /// Frontale Einrichtung je Uebung; die Ergebnisse stehen in docs/flows/hiit-20-min-frontal-bericht.md.
    static let faelle: [Fall] = [
        // Liegestuetz von vorn: Huefte und Beine verdeckt (Huefte 9 % sicher), Arme 60-80 %.
        Fall(key: "bw_pushup", profil: .oberkoerper, signal: .ellbogen, seite: .beide, beginntMit: .senken),
        // Russian Twist von vorn: Haende meist unsicher (dunkler Pulli, Gegenlicht), Nase und Schultern fast immer
        // sicher; die Drehung schiebt die Nase gegen die Schultermitte (Ausschlag +-60 bis +-130, Ruhe +-5).
        Fall(key: "bw_russian_twist", profil: .frontalKopf, signal: .kopfSeitlich, seite: .jede, beginntMit: .heben),
        // Klappmesser von vorn, Fuesse zur Kamera: Huefte 0 % sicher, Nase und Schultern um 45-63 %; der Kopf
        // steigt je Wiederholung um etwa 0,19 Bildhoehen (Nase y 0,63 -> 0,44).
        Fall(key: "bw_v_up", profil: .frontalKopf, signal: .kopfHoehe, seite: .beide, beginntMit: .heben),
        // High Kicks von vorn (Hypothese aus einer Aufnahme): das Bein kommt auf die Kamera zu, der Abstand im Bild
        // aendert sich kaum; dafuer wird der Fuss des Kickbeins 0,3-0,7 s unsicher, waehrend Hueften und der andere
        // Fuss sicher bleiben, abwechselnd links und rechts.
        Fall(key: "bw_high_kicks", profil: .frontalKopf, signal: .fussLuecke, seite: .jede, beginntMit: .heben),
        // Plank von vorn (Unterarmstuetz, Kopf zur Kamera): Huefte, Knie, Fuesse 0 % sicher, Oberkoerper 94-96 %.
        Fall(key: "bw_plank", profil: .frontalKopf, signal: .haltungPlankFrontal, seite: .beide, beginntMit: .senken),
    ]

    struct Wahrheit: Decodable {
        let quelle: String
        let abschnitt: [Double]
        let art: String
        let wahrheit: Double
        let zeitpunkte: [Double]
        let gegenproben: [Gegenprobe]
        struct Gegenprobe: Decodable { let signal: String; let abschnitt: [Double]; let grund: String }
        var bereich: ClosedRange<Double> { abschnitt[0]...abschnitt[1] }
    }

    struct Ergebnis {
        let gezaehlt: Int
        let gehalten: TimeInterval
        let erkanntAnteil: Double
    }

    static func wahrheiten() throws -> [String: Wahrheit] {
        try JSONDecoder().decode([String: Wahrheit].self, from: Data(contentsOf: URL(
            fileURLWithPath: wurzel + "/data/koerperbild/frontal/wahrheit.json")))
    }

    static func folge(_ key: String) throws -> Skelettfolge {
        try Skelettfolge(daten: Data(contentsOf: URL(
            fileURLWithPath: wurzel + "/data/koerperbild/frontal/\(key).skelett.json")))
    }

    static func flowZuordnung() throws -> [String: [String: Any]] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: URL(
            fileURLWithPath: wurzel + "/data/koerperbild/flow-zuordnung.json"))) as? [String: [String: Any]])
    }

    /// So lange vor dem Abschnitt bekommt der Zaehler schon Bilder, ohne `start`: wie der Vorlauf in der App
    /// (FlowKameraModell `vorbereitet`), in dem man die Startlage einnimmt.
    static let vorlauf: TimeInterval = 1.5

    /// Ein Durchlauf ueber `abschnitt`: Bilder ab `vorlauf` davor, `start` beim ersten Bild im Abschnitt,
    /// Tempo 1 / 0 / 1. Gezaehlt und auf Erkennung geprueft wird nur im Abschnitt.
    static func spiele(_ fall: Fall, abschnitt: ClosedRange<Double>) throws -> Ergebnis {
        let folge = try folge(fall.key)
        let vorgabe = try XCTUnwrap(Kameravorgabe(profil: fall.profil, signal: fall.signal, seite: fall.seite))
        var z = FlowZaehler(vorgabe: vorgabe, tempo: Uebungstempo(senken: 1, halten: 0, heben: 1, beginntMit: fall.beginntMit))
        var gestartet = false
        var bilder = 0
        var erkannt = 0
        for (i, bild) in folge.bilder.enumerated() {
            let t = Double(i) / folge.bildrate
            if t >= abschnitt.lowerBound - vorlauf, t < abschnitt.lowerBound {
                z.bild(t: t, skelett: bild)
                continue
            }
            guard abschnitt.contains(t) else { continue }
            if !gestartet { z.start(t: t); gestartet = true }
            z.bild(t: t, skelett: bild)
            bilder += 1
            if z.erkannt { erkannt += 1 }
        }
        return Ergebnis(gezaehlt: z.wiederholungen, gehalten: z.haltezaehler?.gehalten ?? 0,
                        erkanntAnteil: bilder == 0 ? 0 : Double(erkannt) / Double(bilder))
    }

    /// Zaehlen: Abweichung hoechstens max(1, Wahrheit / 10). Halten: 0,9 bis 1,1 x Wahrheit.
    static func bestanden(_ e: Ergebnis, _ w: Wahrheit, halten: Bool) -> Bool {
        if halten { return e.gehalten >= 0.9 * w.wahrheit && e.gehalten <= 1.1 * w.wahrheit }
        let soll = Int(w.wahrheit.rounded())
        return abs(e.gezaehlt - soll) <= max(1, soll / 10)
    }

    func testFlowZuordnungEnthaeltGenauDieFrontalBestandenen() throws {
        let wahrheiten = try Self.wahrheiten()
        let zuordnung = try Self.flowZuordnung()
        var bestandene = Set<String>()
        for fall in Self.faelle {
            let w = try XCTUnwrap(wahrheiten[fall.key], fall.key)
            let halten = fall.signal.istHaltung
            XCTAssertEqual(w.art, halten ? "halten" : "zaehlen", fall.key)
            let e = try Self.spiele(fall, abschnitt: w.bereich)
            let ok = Self.bestanden(e, w, halten: halten)
            if ok { bestandene.insert(fall.key) }
            print(String(format: "FlowFrontalAbspiel %@ %@/%@/%@/%@ %@ wahrheit %.1f erkannt %.1f %% %@",
                         fall.key, fall.profil.rawValue, fall.signal.rawValue, fall.seite.rawValue, fall.beginntMit.rawValue,
                         halten ? String(format: "gehalten %.2f s", e.gehalten) : "gezaehlt \(e.gezaehlt)",
                         w.wahrheit, e.erkanntAnteil * 100, ok ? "bestanden" : "durchgefallen"))
        }
        XCTAssertEqual(Set(zuordnung.keys), bestandene)
    }

    /// Die Eintraege tragen genau die Werte, mit denen hier gezaehlt wurde, Tempo 1 / 0 / 1.
    func testEintraegeStimmenMitDemFallUeberein() throws {
        let zuordnung = try Self.flowZuordnung()
        for fall in Self.faelle {
            guard let eintrag = zuordnung[fall.key] else { continue }
            let kamera = try XCTUnwrap(eintrag["kamera"] as? [String: Any], fall.key)
            XCTAssertEqual(kamera["profil"] as? String, fall.profil.rawValue, fall.key)
            XCTAssertEqual(kamera["signal"] as? String, fall.signal.rawValue, fall.key)
            XCTAssertEqual(kamera["seite"] as? String, fall.seite.rawValue, fall.key)
            XCTAssertEqual(kamera["beginnt_mit"] as? String, fall.beginntMit.rawValue, fall.key)
            let tempo = try XCTUnwrap(eintrag["tempo"] as? [String: Double], fall.key)
            XCTAssertEqual(tempo, ["senken_s": 1, "halten_s": 0, "heben_s": 1], fall.key)
        }
    }

    /// Review-Befund I2: Die App fuettert den vorbereiteten Zaehler schon im Vorlauf (FlowKameraModell `vorbereitet`),
    /// die Erkennung ist bei `start` also bestanden und die erste Wiederholung zaehlt. Ohne Vorlauf fehlte sie
    /// (Russian Twist 7, Klappmesser 5).
    func testVorlaufWieInDerAppZaehltDieErsteWiederholung() throws {
        let wahrheiten = try Self.wahrheiten()
        for key in ["bw_russian_twist", "bw_v_up"] {
            let fall = try XCTUnwrap(Self.faelle.first { $0.key == key })
            let w = try XCTUnwrap(wahrheiten[key])
            XCTAssertEqual(try Self.spiele(fall, abschnitt: w.bereich).gezaehlt, Int(w.wahrheit), key)
        }
    }

    /// Nur Auskunft: dieselben Faelle ab t = 0 ueber die ganze Aufnahme (mit Hinlegen bzw. Aufstellen).
    func testAuskunftAbNull() throws {
        for fall in Self.faelle {
            let e = try Self.spiele(fall, abschnitt: 0...Double.greatestFiniteMagnitude)
            print(String(format: "FlowFrontalAbspiel Auskunft ab 0 %@ gezaehlt %d gehalten %.2f s erkannt %.1f %%",
                         fall.key, e.gezaehlt, e.gehalten, e.erkanntAnteil * 100))
        }
    }

    /// Gegenproben aus wahrheit.json: in diesen Abschnitten darf das Signal nichts zaehlen bzw. halten.
    /// Signalnamen, die es (noch) nicht gibt, werden uebersprungen.
    func testGegenproben() throws {
        for (key, w) in try Self.wahrheiten().sorted(by: { $0.key < $1.key }) {
            for probe in w.gegenproben {
                guard let signal = Signal(rawValue: probe.signal) else { continue }
                let fall = Fall(key: key, profil: .frontalKopf, signal: signal,
                                seite: signal.istGeteilt ? .jede : .beide, beginntMit: .heben)
                let e = try Self.spiele(fall, abschnitt: probe.abschnitt[0]...probe.abschnitt[1])
                print(String(format: "FlowFrontalAbspiel Gegenprobe %@ als %@ (%@) gezaehlt %d gehalten %.2f s",
                             key, probe.signal, probe.grund, e.gezaehlt, e.gehalten))
                XCTAssertEqual(e.gezaehlt, 0, "\(key) als \(probe.signal): \(probe.grund)")
                XCTAssertEqual(e.gehalten, 0, "\(key) als \(probe.signal): \(probe.grund)")
            }
        }
    }
}
