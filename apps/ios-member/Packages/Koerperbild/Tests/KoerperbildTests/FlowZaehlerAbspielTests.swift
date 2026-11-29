import XCTest
@testable import Koerperbild

/// Spielt die vorgerechneten Skelette der Uebungsvideos aus dem Flow "HIIT 20 Minuten" durch den
/// `FlowZaehler`: Start bei t = 0, das Video laeuft in Schleife, bis 40 s erreicht sind.
/// Erwartet sind die Wiederholungen im Loop mal die Durchlaeufe, Toleranz hoechstens 1 oder ein Zehntel.
/// Eine Uebung steht genau dann in `data/koerperbild/flow-zuordnung.json`, wenn sie so zaehlt;
/// durchgefallene Uebungen laufen im Flow mit der Uhr (Bericht: docs/flows/hiit-20-min-kamera-bericht.md).
final class FlowZaehlerAbspielTests: XCTestCase {
    private let wurzel: String = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // KoerperbildTests
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent() // Koerperbild
        .deletingLastPathComponent() // Packages
        .deletingLastPathComponent() // ios-member
        .deletingLastPathComponent() // apps
        .deletingLastPathComponent() // Repo
        .path

    /// Laenge der Arbeitsphase, ueber die gezaehlt wird.
    private static let arbeitsphase: TimeInterval = 40

    struct Fall {
        let key: String
        let profil: Kameraprofil
        let signal: Signal
        var seite: Seitenwahl = .beide
        let beginntMit: Tempophase
        /// Aus dem Video bestimmt: Umkehrpunkte des Signalwinkels und Sichtpruefung der Einzelbilder.
        let wiederholungenImLoop: Int
    }

    /// Profile wie in der Planvorgabe, Seite beide, Tempo 1 / 0 / 1.
    static let faelle: [Fall] = [
        Fall(key: "bw_jumping_jack", profil: .oberkoerper, signal: .schulter, beginntMit: .heben, wiederholungenImLoop: 1),
        Fall(key: "bw_squat_floor_touch", profil: .ganzkoerperStehend, signal: .knie, beginntMit: .senken, wiederholungenImLoop: 1),
        Fall(key: "bw_squat_pulse", profil: .ganzkoerperStehend, signal: .knie, beginntMit: .senken, wiederholungenImLoop: 1),
        // Burpees: die Hand verlaesst den Boden nur einmal je Wiederholung (handHoehe); Hueft- und Fusslage zaehlen 2-3 je Burpee.
        Fall(key: "bw_burpee_slow", profil: .ganzkoerperStehend, signal: .handHoehe, beginntMit: .senken, wiederholungenImLoop: 1),
        Fall(key: "bw_burpee_jump", profil: .ganzkoerperStehend, signal: .handHoehe, beginntMit: .senken, wiederholungenImLoop: 1),
        Fall(key: "bw_pushup", profil: .stuetzBoden, signal: .ellbogen, beginntMit: .senken, wiederholungenImLoop: 1),
        // Flow vereinfacht (27.11.2026): Profil, Signal und Beginn aus data/koerperbild/zuordnung.json.
        // bw_lunge_kick und bw_leg_drop_pull sind nicht mehr im Flow (ihr letzter Stand steht im Bericht);
        Fall(key: "bw_back_extension_floor", profil: .liegend, signal: .huefte, beginntMit: .heben, wiederholungenImLoop: 1),
        Fall(key: "bw_reverse_lunge", profil: .ganzkoerperStehend, signal: .knie, beginntMit: .senken, wiederholungenImLoop: 1),
        Fall(key: "bw_leg_raise_lying", profil: .liegend, signal: .huefte, beginntMit: .heben, wiederholungenImLoop: 1),
        // Videos von Tim am 27.11.2026 abgenommen. bw_v_up steht in zuordnung.json ohne Kamera und ohne
        // Signal; geprueft wird mit den Werten des Beinhebens (liegend / huefte, beginnt mit heben wie dort).
        // bw_squat_jump hat keinen Eintrag dort; Werte wie bw_squat_floor_touch.
        // bw_v_up neues Video (29.11.2026, 3,0 s, seitlich): Kontaktbogen Bild 1-2 liegt, 3-9 klappt hoch,
        // 8-10 oben, 11-16 senkt, 17-18 liegt; Hueftwinkel 151 (0,5 s) -> 56 (1,25 s) -> 155 (2,4 s), liegend
        // ohne sichere Huefte. Eine Wiederholung je Loop.
        Fall(key: "bw_v_up", profil: .liegend, signal: .huefte, beginntMit: .heben, wiederholungenImLoop: 1),
        Fall(key: "bw_squat_jump", profil: .ganzkoerperStehend, signal: .knie, beginntMit: .senken, wiederholungenImLoop: 1),
        // Abwechselnde Uebungen, seite .jede: jede Seite zaehlt ihre eigenen Wiederholungen, die Summe gilt.
        // Erwartet aus Skelettdatei (Umkehrpunkte je Seite) und Kontaktbogen (6 Bilder/s), unabhaengig vom Zaehler:
        // bw_high_kicks (5,25 s, seitlich): rechts kickt 0,6-1,8 s (Fuss-Schulter 254 -> 196 -> 257),
        // links 3,3-4,6 s (238 -> 191 -> 242); je Loop ein Kick je Bein = 2. Gezaehlt links 7, rechts 8 (8 Loops).
        Fall(key: "bw_high_kicks", profil: .ganzkoerperStehend, signal: .fussZuSchulter, seite: .jede, beginntMit: .senken, wiederholungenImLoop: 2),
        // bw_mountain_climber (6,33 s, schraeg): rechtes Knie 0,5-2,7 s (Knie-Schulter 163 -> 129 -> 161),
        // linkes 3,75-6,0 s (186 -> 97 -> 183); 2 je Loop. Gezaehlt je Seite 7 (7 Loops).
        Fall(key: "bw_mountain_climber", profil: .stuetzBoden, signal: .knieZuSchulter, seite: .jede, beginntMit: .senken, wiederholungenImLoop: 2),
        // bw_skater_jump (3,75 s, von vorn): beginnt in der Landung am linken Bildrand, springt zur rechten
        // (Hueftmitte 207 -> 401 bei 1,5 s) und zurueck (207 bei 3,4 s): 2 Spruenge je Loop. In jeder Landung
        // hebt sich der freie Fuss nach hinten: rechter Fuss 1,0-2,2 s (Fusshoehe -150 -> -93 -> -160),
        // linker Fuss zu Beginn und Ende des Loops (-104, dazwischen -160); je Seite 1, zusammen 2.
        // Gezaehlt je Seite 11 (11 Loops). hueftSeitlich ergab zwar auch 22, aber nur weil der Wert noch
        // ungeteilt fuer beide Seiten gilt (dieselbe Bewegung doppelt); geteilt um die Startlage am Rand
        // bliebe links 0 und rechts 11 (Task 5, Startlage nicht in der Mitte). Daher die Fusshoehe.
        Fall(key: "bw_skater_jump", profil: .ganzkoerperFrontal, signal: .fussHoehe, seite: .jede, beginntMit: .heben, wiederholungenImLoop: 2),
        // bw_russian_twist (7,04 s, von vorn, sitzend): Drehung zur Bildlinken 0,6-2,8 s (Handmitte gegen
        // Schultermitte 0 -> -424 -> 0, je Schulterbreite x 100; die Schulterbreite schrumpft in der Drehung),
        // Mitte 2,8-4,1 s, Drehung zur Bildrechten 4,1-6,4 s (0 -> +160 -> 0), dann Mitte. Kontaktbogen:
        // Bilder 5-14 links, 26-37 rechts, sonst frontal. Eine Drehung je Seite = 2 je Loop; gezaehlt 11 (6 Loops).
        // Die Huefte ist sitzend fast nie sicher (Vision unter 0,3), daher Bezug Schultermitte (Spec 5.1 Punkt 3).
        Fall(key: "bw_russian_twist", profil: .oberkoerper, signal: .haendeSeitlich, seite: .jede, beginntMit: .heben, wiederholungenImLoop: 2),
        // Kicks liegend (neue Videos 29.11.2026, seitlich), jedes Bein zaehlt einzeln. Welches Bein oben ist,
        // aus der Ueberdeckung im Einzelbild (das nahe Bein liegt vorn) und der Fusshoehe im Skelett.
        // bw_scissor_kicks (4,92 s): nahes (rechtes) Bein oben 0-0,7 s, Kreuzen 0,8-1,2 s, fernes (linkes) oben
        // 1,4-3,3 s, Kreuzen 3,8-4,0 s, rechtes oben ab 4,2 s bis in den naechsten Loop: 2 je Loop.
        // fussHoehe nimmt fuer das ferne Bein die nahe Huefte (die ferne ist in 5 % der Bilder sicher).
        // Gezaehlt je Seite 8 = 16 (9 Loops): von 1,75 bis 3,4 s ist keine Huefte sicher, die Erkennung verliert
        // die Person (erkannt 64 %) und setzt die Startlage neu; jeder Kick zaehlt erst einen Loop spaeter, die
        // Kicks des letzten Loops fallen hinter die Arbeitsphase. Ohne Rueckgriff: rechts 8, links 0.
        // Durchgefallen (Toleranz 1), Uhr.
        Fall(key: "bw_scissor_kicks", profil: .liegend, signal: .fussHoehe, seite: .jede, beginntMit: .heben, wiederholungenImLoop: 2),
        // bw_flutter_kicks (4,79 s): rechts oben 0-0,5 s, Kreuzen 0,7 s, links oben 1,0-1,8 s, beide Beine treffen
        // sich bei 2,0 s, links wieder oben 2,3-3,2 s, Kreuzen 3,7 s, rechts oben ab 4,0 s bis in den naechsten Loop:
        // 3 je Loop (rechts 1, links 2): im Kontaktbogen trennen sich die Beine nach dem Treffen wieder mit dem
        // fernen Bein oben (Bild 14-18); das nahe Bein kommt bei 2,0 s nur bis zur Mitte, nie darueber.
        // Gezaehlt 0 mit fussHoehe (auch mit Rueckgriff auf die nahe Huefte), huefte, knieZuSchulter,
        // fussZuSchulter: von 0,75 bis 3,4 s ist keine Huefte sicher (Sicherheit 0,15-0,3), der Wert sieht nur
        // die Lage mit dem rechten Bein oben. Durchgefallen, Uhr.
        Fall(key: "bw_flutter_kicks", profil: .liegend, signal: .fussHoehe, seite: .jede, beginntMit: .heben, wiederholungenImLoop: 3),
    ]

    /// Halteuebungen: gemessen wird die gehaltene Zeit (`Haltezaehler`), nicht gezaehlt.
    struct Haltefall {
        let key: String
        let profil: Kameraprofil
        let signal: Signal
        /// Erwartete Haltezeit in der Arbeitsphase, unabhaengig vom Zaehler aus dem Kontaktbogen des
        /// Katalogvideos (6 Bilder/s) bestimmt: Anteil der still gehaltenen Bilder x Arbeitsphase.
        let erwartet: TimeInterval
    }

    static let haltefaelle: [Haltefall] = [
        // bw_plank (4 s, seitlich): alle 24 Kontaktbilder zeigen denselben Stuetz mit gestreckten Armen,
        // die Figur bewegt sich nicht. Erwartet: die ganze Arbeitsphase.
        Haltefall(key: "bw_plank", profil: .stuetzBoden, signal: .haltungPlank, erwartet: 40),
        // bw_crunch_hold (neues Video 29.11.2026, 4 s, seitlich): alle 24 Kontaktbilder zeigen denselben
        // Crunch oben, die Figur bewegt sich nicht. Erwartet: die ganze Arbeitsphase. Nachgestellt am Video
        // (Haltezaehler): Schulter ab 0,05 Rumpf ueber der Huefte (Skelett 0,06-0,15), Ruhe ueber den Median
        // (Ausreisser 110-114 statt 122 Grad), kurze Aussetzer (Huefte knapp unsicher) leeren die Ruhe nicht.
        // Vorher 0 s.
        Haltefall(key: "bw_crunch_hold", profil: .liegend, signal: .haltungCrunch, erwartet: 40),
    ]

    /// Videos, die mit dieser Haltung nie gehalten sein duerfen (gehalten genau 0).
    /// Plank: stehend (Hampelmann, Kniebeuge) und flach liegend (Flutter Kicks, Rueckenstrecken auf dem Bauch,
    /// Beinheben auf dem Ruecken): Linie und Neigung passen dort oft, die Hand ist aber nicht unter der Schulter.
    /// Liegestuetz und Knie-Liegestuetz sind keine Gegenprobe: ihre Stuetzlage ist plank-aehnlich (Knie-Plank).
    /// Crunch-Halten: Crunch-Wiederholungen (gleiche Lage, aber nicht gehalten) und die Hocke (Fuss weit unter der Huefte).
    static let gegenproben: [(key: String, profil: Kameraprofil, signal: Signal)] = [
        ("bw_jumping_jack", .stuetzBoden, .haltungPlank),
        ("bw_squat_floor_touch", .stuetzBoden, .haltungPlank),
        ("bw_flutter_kicks", .stuetzBoden, .haltungPlank),
        ("bw_back_extension_floor", .stuetzBoden, .haltungPlank),
        ("bw_leg_raise_lying", .stuetzBoden, .haltungPlank),
        ("bw_crunch", .liegend, .haltungCrunch),
        ("bw_squat_floor_touch", .liegend, .haltungCrunch),
    ]

    struct Halteergebnis {
        let gehalten: TimeInterval
        let erwartet: TimeInterval
        /// Nur zur Auskunft: Anteil der Videobilder in der Lage (`Skelett.inHaltung`, ohne Ruhe) x Arbeitsphase.
        let videozeitInLage: TimeInterval
        let durchlaeufe: Int
        /// Gehalten 0,9 bis 1,1 x erwartet (beim Plank laeuft die Zeit ab dem ersten Bild, das erste
        /// Bildintervall faellt weg; beim Crunch kostet die Ruhezeit 1,5 s je Haltung).
        var bestanden: Bool { erwartet > 0 && gehalten >= 0.9 * erwartet && gehalten <= 1.1 * erwartet }
    }

    private func folge(_ key: String) throws -> Skelettfolge {
        try Skelettfolge(daten: Data(contentsOf: URL(
            fileURLWithPath: wurzel + "/data/koerperbild/skelette/\(key).skelett.json")))
    }

    private func spieleHalten(key: String, profil: Kameraprofil, signal: Signal, erwartet: TimeInterval = 0,
                              folge vorgegeben: Skelettfolge? = nil) throws -> Halteergebnis {
        let folge = try vorgegeben ?? folge(key)
        let vorgabe = try XCTUnwrap(Kameravorgabe(profil: profil, signal: signal, seite: .beide))
        var z = FlowZaehler(vorgabe: vorgabe, tempo: Uebungstempo(senken: 1, halten: 0, heben: 1, beginntMit: .senken))
        XCTAssertTrue(z.istHalten)
        var bilder = 0
        var durchlaeufe = 0
        z.start(t: 0)
        while Double(bilder) / folge.bildrate < Self.arbeitsphase {
            for bild in folge.bilder {
                z.bild(t: Double(bilder) / folge.bildrate, skelett: bild)
                bilder += 1
            }
            durchlaeufe += 1
        }
        let gehalten = try XCTUnwrap(z.haltezaehler, key).gehalten
        let inLage = folge.bilder.filter { $0?.inHaltung(signal) == true }.count
        return Halteergebnis(gehalten: gehalten, erwartet: erwartet,
                             videozeitInLage: Double(inLage) / Double(folge.bilder.count) * Self.arbeitsphase,
                             durchlaeufe: durchlaeufe)
    }

    func testHalteuebungenMessenDieHaltezeit() throws {
        let zuordnung = try flowZuordnung()
        for fall in Self.haltefaelle {
            let e = try spieleHalten(key: fall.key, profil: fall.profil, signal: fall.signal, erwartet: fall.erwartet)
            print(String(format: "FlowZaehlerAbspiel %@ gehalten %.2f s erwartet %.2f s (%d Durchlaeufe, Bilder in Lage %.2f s) %@",
                         fall.key, e.gehalten, e.erwartet, e.durchlaeufe, e.videozeitInLage,
                         e.bestanden ? "bestanden" : "durchgefallen"))
            XCTAssertEqual(zuordnung[fall.key] != nil, e.bestanden,
                           "\(fall.key): gehalten \(e.gehalten) s, erwartet \(e.erwartet) s")
        }
        for probe in Self.gegenproben {
            let e = try spieleHalten(key: probe.key, profil: probe.profil, signal: probe.signal)
            print(String(format: "FlowZaehlerAbspiel Gegenprobe %@ als %@ gehalten %.2f s (Bilder in Lage %.2f s)",
                         probe.key, probe.signal.rawValue, e.gehalten, e.videozeitInLage))
            XCTAssertEqual(e.gehalten, 0, "\(probe.key) als \(probe.signal.rawValue)")
        }
        // Ruhig auf dem Ruecken liegen mit angewinkelten Knien ist kein Crunch-Halten: die Bilder der unteren
        // Lage aus bw_crunch (Bild 0-10 = 0-0,42 s und 53-64 = 2,21-2,67 s; rechts liegt die Schulter 0,05-0,08
        // Rumpf unter der Huefte, Hueftwinkel 131-132 Grad) als stilles Liegen 40 s lang. Die linke Seite zeigt
        // dort trotzdem die Crunch-Lage (Schulter 0,2 ueber der Huefte, 120 Grad): Vision verwechselt die Seiten.
        let crunch = try folge("bw_crunch")
        let unten = Array(crunch.bilder[0...10]) + Array(crunch.bilder[53...64])
        let liegen = Skelettfolge(bildrate: crunch.bildrate, seitenverhaeltnis: crunch.seitenverhaeltnis, bilder: unten)
        let e = try spieleHalten(key: "bw_crunch unten", profil: .liegend, signal: .haltungCrunch, folge: liegen)
        print(String(format: "FlowZaehlerAbspiel Gegenprobe bw_crunch untere Lage still als haltung_crunch gehalten %.2f s (Bilder in Lage %.2f s)",
                     e.gehalten, e.videozeitInLage))
        XCTAssertEqual(e.gehalten, 0, "bw_crunch untere Lage als haltung_crunch")
        // Nur zur Auskunft (nicht geprueft): Liegestuetz und Knie-Liegestuetz als Plank.
        for key in ["bw_pushup", "bw_pushup_knee"] {
            let e = try spieleHalten(key: key, profil: .stuetzBoden, signal: .haltungPlank)
            print(String(format: "FlowZaehlerAbspiel Auskunft %@ als Plank gehalten %.2f s (Bilder in Lage %.2f s)",
                         key, e.gehalten, e.videozeitInLage))
        }
    }

    struct Ergebnis {
        let gezaehlt: Int
        let erwartet: Int
        let durchlaeufe: Int
        /// Anteil der Bilder ab Start, in denen `FlowZaehler.erkannt` true war.
        let erkanntAnteil: Double
        /// Anteil der Videobilder, in denen ueberhaupt ein Skelett erkannt wurde.
        let skelettAnteil: Double
        /// Toleranz: hoechstens 1 daneben, ab 20 erwarteten Wiederholungen hoechstens ein Zehntel.
        /// (Vorher „unter 1 je Durchlauf“: bei einer Wiederholung je Loop liess das fast jede Zahl durch.)
        var bestanden: Bool { abs(gezaehlt - erwartet) <= max(1, erwartet / 10) }
    }

    private func spiele(_ fall: Fall) throws -> Ergebnis {
        let folge = try Skelettfolge(daten: Data(contentsOf: URL(
            fileURLWithPath: wurzel + "/data/koerperbild/skelette/\(fall.key).skelett.json")))
        let vorgabe = try XCTUnwrap(Kameravorgabe(profil: fall.profil, signal: fall.signal, seite: fall.seite))
        let tempo = Uebungstempo(senken: 1, halten: 0, heben: 1, beginntMit: fall.beginntMit)
        var z = FlowZaehler(vorgabe: vorgabe, tempo: tempo)
        // Zeit aus der Bildnummer, nicht aufsummiert: sonst laeuft ein Video von genau 8 s
        // wegen Rundung einen sechsten Durchlauf.
        var bilder = 0
        var erkannt = 0
        var durchlaeufe = 0
        z.start(t: 0)
        while Double(bilder) / folge.bildrate < Self.arbeitsphase {
            for bild in folge.bilder {
                z.bild(t: Double(bilder) / folge.bildrate, skelett: bild)
                bilder += 1
                if z.erkannt { erkannt += 1 }
            }
            durchlaeufe += 1
        }
        let mitSkelett = folge.bilder.filter { $0 != nil }.count
        return Ergebnis(gezaehlt: z.wiederholungen, erwartet: fall.wiederholungenImLoop * durchlaeufe,
                        durchlaeufe: durchlaeufe, erkanntAnteil: Double(erkannt) / Double(bilder),
                        skelettAnteil: Double(mitSkelett) / Double(folge.bilder.count))
    }

    private func flowZuordnung() throws -> [String: [String: Any]] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: URL(
            fileURLWithPath: wurzel + "/data/koerperbild/flow-zuordnung.json"))) as? [String: [String: Any]])
    }

    func testFlowZuordnungEnthaeltGenauDieUebungenDieRichtigZaehlen() throws {
        let zuordnung = try flowZuordnung()
        XCTAssertEqual(Set(zuordnung.keys).subtracting(Self.faelle.map(\.key) + Self.haltefaelle.map(\.key)), [],
                       "Eintrag ohne Pruefung gegen das Video")
        for fall in Self.faelle {
            let e = try spiele(fall)
            print(String(format: "FlowZaehlerAbspiel %@ gezaehlt %d erwartet %d (%d Durchlaeufe) erkannt %.1f %% Skelett %.1f %% %@",
                         fall.key, e.gezaehlt, e.erwartet, e.durchlaeufe, e.erkanntAnteil * 100, e.skelettAnteil * 100,
                         e.bestanden ? "bestanden" : "durchgefallen"))
            XCTAssertEqual(zuordnung[fall.key] != nil, e.bestanden,
                           "\(fall.key): gezaehlt \(e.gezaehlt), erwartet \(e.erwartet), Abweichung unter \(e.durchlaeufe) noetig")
        }
    }

    /// Die Toleranz laesst grobe Fehlzaehlungen nicht durch, auch bei einer Wiederholung je Loop.
    func testToleranzLaesstNurKleineAbweichungenDurch() {
        func ergebnis(_ gezaehlt: Int, _ erwartet: Int, _ durchlaeufe: Int) -> Ergebnis {
            Ergebnis(gezaehlt: gezaehlt, erwartet: erwartet, durchlaeufe: durchlaeufe, erkanntAnteil: 1, skelettAnteil: 1)
        }
        XCTAssertTrue(ergebnis(13, 13, 13).bestanden)
        XCTAssertTrue(ergebnis(12, 13, 13).bestanden)
        XCTAssertTrue(ergebnis(17, 18, 18).bestanden)
        XCTAssertFalse(ergebnis(11, 13, 13).bestanden)
        XCTAssertFalse(ergebnis(1, 13, 13).bestanden)
        XCTAssertFalse(ergebnis(24, 13, 13).bestanden)
        XCTAssertFalse(ergebnis(12, 6, 6).bestanden)
        XCTAssertFalse(ergebnis(0, 15, 15).bestanden)
        // Ab 20 erwarteten Wiederholungen ein Zehntel.
        XCTAssertTrue(ergebnis(36, 40, 40).bestanden)
        XCTAssertFalse(ergebnis(35, 40, 40).bestanden)
    }

    /// Die verbliebenen Eintraege tragen die Werte, mit denen hier gezaehlt wurde.
    func testEintraegeStimmenMitDerVorgabeUeberein() throws {
        let zuordnung = try flowZuordnung()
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
        // Halteuebungen: Seite beide; Tempo und Beginn braucht nur das Einlesen in der App.
        for fall in Self.haltefaelle {
            guard let eintrag = zuordnung[fall.key] else { continue }
            let kamera = try XCTUnwrap(eintrag["kamera"] as? [String: Any], fall.key)
            XCTAssertEqual(kamera["profil"] as? String, fall.profil.rawValue, fall.key)
            XCTAssertEqual(kamera["signal"] as? String, fall.signal.rawValue, fall.key)
            XCTAssertEqual(kamera["seite"] as? String, Seitenwahl.beide.rawValue, fall.key)
            XCTAssertEqual(kamera["beginnt_mit"] as? String, Tempophase.senken.rawValue, fall.key)
            let tempo = try XCTUnwrap(eintrag["tempo"] as? [String: Double], fall.key)
            XCTAssertEqual(tempo, ["senken_s": 1, "halten_s": 0, "heben_s": 1], fall.key)
        }
    }
}
