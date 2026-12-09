#if DEBUG
import Foundation
import Koerperbild
import Sensorik
import Testing
@testable import FitnessMember

/// Debug-Mitschnitt der Gelenkpunkte je Kamera-Schritt: direkt an `FlowMitschnittDateien` und im Zusammenspiel
/// mit `FlowKameraModell` (Test-Bildquelle wie in den FlowKameraModellTests, Leerlauf-Takt aus).
@MainActor
struct FlowMitschnittTests {
    private static let kniebeuge = #","kamera":{"profil":"ganzkoerper_stehend","signal":"knie","seite":"links","beginntMit":"senken"},"tempo":{"senkenS":2,"haltenS":0,"hebenS":1}"#
    private static let tempo = Uebungstempo(senken: 2, halten: 0, heben: 1, beginntMit: .senken)
    private static let vorgabe = Kameravorgabe(profil: .ganzkoerperStehend, signal: .knie, seite: .links)!
    private static let rate = 30.0

    private static let bootstrap: BootstrapResponse = GeraetTestdaten.dekodiere("""
    {"member":{"displayName":null,"goals":{"weeklyDays":null,"targetWeight":null}},
     "studios":[{"id":"s1","name":"Keller-Gym","timezone":"Europe/Berlin"}],
     "machines":[],"calibrations":[],"lastSets":[],
     "catalog":{"studioId":"s1","equipmentTypes":[
       {"id":"em2","name":"Eigengewicht","manufacturer":null,"photoPath":null,"category":"kraft","loadUnit":"kg",
        "loadStep":1,"loadMin":0,"loadMax":null,"settingDefinitions":[],
        "exercises":[{"id":"knie","name":"Mitschnittbeuge","volumeKind":"reps","targetMin":8,"targetMax":12\(kniebeuge)},
                     {"id":"video","name":"Mitschnittsprung","volumeKind":"reps","targetMin":8,"targetMax":12}]}]}}
    """)
    private static let uebungen = FlowUebungen(bootstrap: bootstrap, testprofile: false)
    /// 0 und 1: Kniebeuge mit Kamera.
    private static let flow = Flow(
        id: "f1", studioId: "s1", key: "k", titel: "HIIT", beschreibung: nil, level: nil,
        schritte: [FlowSchritt(position: 1, name: "Mitschnittbeuge", beschreibung: nil, workS: 40, restS: 20,
                               istWarmup: false, exerciseId: "knie"),
                   FlowSchritt(position: 2, name: "Mitschnittbeuge", beschreibung: nil, workS: 40, restS: 20,
                               istWarmup: false, exerciseId: "knie")],
        dauerS: 120)
    /// 0: Video (Uhr, Kamera zeigt nur das Bild), 1: Kniebeuge mit Kamera.
    private static let flowMitBild = Flow(
        id: "f2", studioId: "s1", key: "k2", titel: "HIIT", beschreibung: nil, level: nil,
        schritte: [FlowSchritt(position: 1, name: "Mitschnittsprung", beschreibung: nil, workS: 40, restS: 20,
                               istWarmup: false, exerciseId: "video"),
                   FlowSchritt(position: 2, name: "Mitschnittbeuge", beschreibung: nil, workS: 40, restS: 20,
                               istWarmup: false, exerciseId: "knie")],
        dauerS: 120)

    private static let start = KameraStart(exerciseId: "knie", name: "Mitschnittbeuge", geraet: nil, vorgabe: vorgabe,
                                           tempo: tempo, sollWiederholungen: nil, satzZiel: 1, katalogKey: "bw_squat")

    private static func skelett(knie winkel: Double) -> Skelett {
        let a = winkel * .pi / 180
        return Skelett(punkte: [
            .schulterL: Punkt(x: 0.5, y: 0.2, sicherheit: 1),
            .hueftL: Punkt(x: 0.5, y: 0.5, sicherheit: 1),
            .knieL: Punkt(x: 0.5, y: 0.7, sicherheit: 1),
            .fussL: Punkt(x: 0.5 + 0.2 * sin(a), y: 0.7 - 0.2 * cos(a), sicherheit: 1),
        ], seitenverhaeltnis: 1)
    }

    private static func tempOrdner() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("FlowMitschnittTests-\(UUID().uuidString)")
    }

    /// Alle Mitschnitt-Dateien unter `wurzel` (eine Ebene Zeitstempel-Ordner).
    private static func dateien(_ wurzel: URL) -> [URL] {
        let fm = FileManager.default
        let ordner = (try? fm.contentsOfDirectory(at: wurzel, includingPropertiesForKeys: nil)) ?? []
        return ordner.flatMap { (try? fm.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil)) ?? [] }
            .filter { $0.lastPathComponent.hasSuffix(".mitschnitt.json") }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    @MainActor private final class Aufbau {
        let quelle = TestBildquelle()
        var t = 100.0
        var modell: FlowKameraModell!

        init(mitschnitt: FlowMitschnitt?, flow: Flow = FlowMitschnittTests.flow) {
            modell = FlowKameraModell(
                flow: flow, uebungen: FlowMitschnittTests.uebungen,
                quelle: { [unowned self] _ in quelle },
                erlaubnis: { .erlaubt }, anfragen: { .erlaubt },
                uhr: { [unowned self] in t }, leerlaufTakt: nil,
                mitschnitt: mitschnitt)
        }

        func bilder(sekunden: Double, winkel: (Double) -> Double?) {
            let ende = t + sekunden
            while t < ende - 1e-9 {
                quelle.liefere(t: t, skelett: winkel(t).map { FlowMitschnittTests.skelett(knie: $0) })
                t += 1 / FlowMitschnittTests.rate
            }
        }

        func kniebeugen(sekunden: Double) {
            let los = t
            let welle = Sollwelle(vorgabe: FlowMitschnittTests.tempo.vorgabe)
            bilder(sekunden: sekunden) { 170 - 90 * welle.lage(bei: max(0, $0 - los)) }
        }

        /// Aufstellen, Vorlauf 5 s stehen, Arbeit mit `sekunden` Kniebeugen in Schritt 0.
        func ersterSchritt(sekunden: Double) async {
            await modell.aufstellenBeginnen()
            bilder(sekunden: 1.1) { _ in 170 }
            await modell.folge(.countdown(restS: 5), pausiert: false)
            bilder(sekunden: 5) { _ in 170 }
            await modell.folge(.arbeit(schritt: 0, restS: 40), pausiert: false)
            kniebeugen(sekunden: sekunden)
        }
    }

    // MARK: FlowMitschnittDateien

    @Test func schrittSchreibtEineDateiMitVorlaufUndErgebnis() throws {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let m = FlowMitschnittDateien(wurzel: wurzel)
        for i in 0..<3 { m.vorlaufBild(schritt: 0, start: Self.start, t: Double(i), skelett: Self.skelett(knie: 170), zaehlt: true) }
        m.schrittBegonnen(schritt: 0, start: Self.start, t: 3, zaehlt: true)
        for i in 3..<8 { m.bild(t: Double(i), skelett: i == 5 ? nil : Self.skelett(knie: 120)) }
        m.schrittBeendet(messwert: .wiederholungen(2))

        let dateien = Self.dateien(wurzel)
        #expect(dateien.map(\.lastPathComponent) == ["01-bw_squat.mitschnitt.json"])
        let gelesen = try Skelettmitschnitt(daten: Data(contentsOf: try #require(dateien.first)))
        #expect(gelesen.key == "bw_squat")
        #expect(gelesen.bilder.count == 8)
        #expect(gelesen.bilder[5].skelett == nil)
        #expect(gelesen.start == 3)
        #expect(gelesen.ergebnis == .wiederholungen(2))
        #expect(gelesen.vorgabe == Self.vorgabe)
        #expect(gelesen.tempo == Self.tempo)
    }

    @Test func nurVorlaufOhneBeginnSchreibtBeimNaechstenSchrittMitStartNil() throws {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let m = FlowMitschnittDateien(wurzel: wurzel)
        m.vorlaufBild(schritt: 0, start: Self.start, t: 0, skelett: nil, zaehlt: true)
        m.schrittBegonnen(schritt: 1, start: Self.start, t: 1, zaehlt: true)
        m.bild(t: 1, skelett: nil)
        m.schrittBeendet(messwert: nil)

        let dateien = Self.dateien(wurzel)
        #expect(dateien.map(\.lastPathComponent) == ["01-bw_squat.mitschnitt.json", "02-bw_squat.mitschnitt.json"])
        let erster = try Skelettmitschnitt(daten: Data(contentsOf: dateien[0]))
        #expect(erster.start == nil)
        #expect(erster.bilder.count == 1)
    }

    @Test func ohneKatalogschluesselGiltDieUebungsId() {
        let ohne = KameraStart(exerciseId: "abc-123", name: "Unbekannt", geraet: nil, vorgabe: Self.vorgabe,
                               tempo: Self.tempo, sollWiederholungen: nil, satzZiel: 1)
        #expect(FlowMitschnittDateien.key(ohne) == "abc-123")
        #expect(FlowMitschnittDateien.key(Self.start) == "bw_squat")
    }

    // MARK: Mit FlowKameraModell

    @Test func abbruchSchreibtAngefangenenSchritt() async throws {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let a = Aufbau(mitschnitt: FlowMitschnittDateien(wurzel: wurzel))
        await a.ersterSchritt(sekunden: 13)
        let angezeigt = try #require(a.modell.messwerte[0])
        a.modell.schliessen()

        let datei = try #require(Self.dateien(wurzel).first)
        #expect(datei.lastPathComponent == "01-knie.mitschnitt.json")
        let gelesen = try Skelettmitschnitt(daten: Data(contentsOf: datei))
        #expect(gelesen.ergebnis == angezeigt)
        #expect(gelesen.start != nil)
        // Vorlauf (5 s) und Arbeit (13 s) bei 30 Bildern je Sekunde.
        #expect(gelesen.bilder.count >= 17 * 30)
        #expect(gelesen.nachzaehlen() == angezeigt)
        if case .wiederholungen(let n) = angezeigt { #expect(n >= 3) } else { Issue.record("\(angezeigt)") }
    }

    @Test func hintergrundSchreibtAngefangenenSchritt() async throws {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let a = Aufbau(mitschnitt: FlowMitschnittDateien(wurzel: wurzel))
        await a.ersterSchritt(sekunden: 7)
        a.modell.szeneAktiv(false)
        #expect(Self.dateien(wurzel).count == 1)
    }

    @Test func schrittwechselSchreibtDenAbgeschlossenenSchritt() async throws {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let a = Aufbau(mitschnitt: FlowMitschnittDateien(wurzel: wurzel))
        await a.ersterSchritt(sekunden: 7)
        let angezeigt = a.modell.messwerte[0]
        await a.modell.folge(.pause(naechster: 1, restS: 20), pausiert: false)
        let gelesen = try Skelettmitschnitt(daten: Data(contentsOf: try #require(Self.dateien(wurzel).first)))
        #expect(gelesen.ergebnis == angezeigt)
    }

    @Test func startMarkeStehtNachDemVorlauf() async throws {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let a = Aufbau(mitschnitt: FlowMitschnittDateien(wurzel: wurzel))
        await a.ersterSchritt(sekunden: 4)
        a.modell.schliessen()
        let gelesen = try Skelettmitschnitt(daten: Data(contentsOf: try #require(Self.dateien(wurzel).first)))
        #expect(gelesen.marken.map(\.art) == [.start])
        #expect(gelesen.marken.first?.nachBildern == 5 * 30)
    }

    @Test func anhaltenUndFortsetzenStehenImMitschnittUndWerdenNachgespielt() async throws {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let a = Aufbau(mitschnitt: FlowMitschnittDateien(wurzel: wurzel))
        await a.ersterSchritt(sekunden: 7)
        await a.modell.folge(.arbeit(schritt: 0, restS: 33), pausiert: true)
        a.bilder(sekunden: 4) { _ in 170 }
        await a.modell.folge(.arbeit(schritt: 0, restS: 33), pausiert: false)
        a.kniebeugen(sekunden: 9)
        let angezeigt = try #require(a.modell.messwerte[0])
        a.modell.schliessen()

        let gelesen = try Skelettmitschnitt(daten: Data(contentsOf: try #require(Self.dateien(wurzel).first)))
        #expect(gelesen.marken.map(\.art) == [.start, .anhalten, .fortsetzen])
        #expect(gelesen.ergebnis == angezeigt)
        #expect(gelesen.nachzaehlen() == angezeigt)
    }

    @Test func abbruchImVorlaufSchreibtDenVorlauf() async throws {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let a = Aufbau(mitschnitt: FlowMitschnittDateien(wurzel: wurzel))
        await a.modell.aufstellenBeginnen()
        a.bilder(sekunden: 1.1) { _ in 170 }
        await a.modell.folge(.countdown(restS: 5), pausiert: false)
        a.bilder(sekunden: 2) { _ in 170 }
        a.modell.schliessen()
        let gelesen = try Skelettmitschnitt(daten: Data(contentsOf: try #require(Self.dateien(wurzel).first)))
        #expect(gelesen.start == nil)
        #expect(gelesen.bilder.count == 60)
    }

    @Test func zweiLaeufeInDerselbenMinuteUeberschreibenSichNicht() {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let jetzt = Date(timeIntervalSince1970: 1_796_000_000)
        for _ in 0..<2 {
            let m = FlowMitschnittDateien(wurzel: wurzel, jetzt: jetzt)
            m.schrittBegonnen(schritt: 0, start: Self.start, t: 0, zaehlt: true)
            m.bild(t: 0, skelett: nil)
            m.schrittBeendet(messwert: .wiederholungen(0))
        }
        #expect(Self.dateien(wurzel).count == 2)
    }

    @Test func schreibfehlerStoertDenFlowNicht() async throws {
        let kaputt = Self.tempOrdner()
        try Data("keine Ordner".utf8).write(to: kaputt)
        defer { try? FileManager.default.removeItem(at: kaputt) }
        let mit = Aufbau(mitschnitt: FlowMitschnittDateien(wurzel: kaputt))
        let ohne = Aufbau(mitschnitt: nil)
        await mit.ersterSchritt(sekunden: 10)
        await ohne.ersterSchritt(sekunden: 10)
        await mit.modell.folge(.pause(naechster: 1, restS: 20), pausiert: false)
        await ohne.modell.folge(.pause(naechster: 1, restS: 20), pausiert: false)
        mit.modell.schliessen()
        ohne.modell.schliessen()
        #expect(mit.modell.messwerte == ohne.modell.messwerte)
        #expect(mit.modell.messwerte[0] != nil)
        #expect(mit.modell.hinweis == ohne.modell.hinweis)
    }
    // MARK: Uhr-Schritte (Kamera zeigt nur das Bild)

    /// Aufstellen, Vorlauf 5 s stehen, dann Arbeit im Bild-Schritt 0.
    private static func bildSchrittBeginnen(_ a: Aufbau) async {
        await a.modell.aufstellenBeginnen()
        a.bilder(sekunden: 1.1) { _ in 170 }
        await a.modell.folge(.countdown(restS: 5), pausiert: false)
        a.bilder(sekunden: 5) { _ in 170 }
        await a.modell.folge(.arbeit(schritt: 0, restS: 40), pausiert: false)
    }

    @Test func bildSchrittSchreibtMitschnittOhneZaehlung() async throws {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let a = Aufbau(mitschnitt: FlowMitschnittDateien(wurzel: wurzel), flow: Self.flowMitBild)
        await Self.bildSchrittBeginnen(a)
        a.bilder(sekunden: 5.0 / Self.rate) { _ in 120 }
        await a.modell.folge(.pause(naechster: 1, restS: 20), pausiert: false)

        let dateien = Self.dateien(wurzel)
        #expect(dateien.count == 1)
        let datei = try #require(dateien.first)
        #expect(datei.lastPathComponent.hasPrefix("01-"))
        let gelesen = try Skelettmitschnitt(daten: Data(contentsOf: datei))
        #expect(!gelesen.zaehlt)
        #expect(gelesen.vorgabe == FlowKameraModell.aufstellVorgabe)
        #expect(gelesen.ergebnis == nil)
        #expect(gelesen.start != nil)
        #expect(gelesen.marken.map(\.art) == [.start])
        let vorlauf = 150
        #expect(gelesen.marken.first?.nachBildern == vorlauf)
        #expect(gelesen.bilder.count == vorlauf + 5)
    }

    @Test func bildSchrittHaeltPausenFest() async throws {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let a = Aufbau(mitschnitt: FlowMitschnittDateien(wurzel: wurzel), flow: Self.flowMitBild)
        await Self.bildSchrittBeginnen(a)
        a.bilder(sekunden: 1) { _ in 120 }
        await a.modell.folge(.arbeit(schritt: 0, restS: 39), pausiert: true)
        a.bilder(sekunden: 2) { _ in 170 }
        await a.modell.folge(.arbeit(schritt: 0, restS: 39), pausiert: false)
        a.bilder(sekunden: 1) { _ in 120 }
        a.modell.schliessen()

        let gelesen = try Skelettmitschnitt(daten: Data(contentsOf: try #require(Self.dateien(wurzel).first)))
        #expect(gelesen.marken.map(\.art) == [.start, .anhalten, .fortsetzen])
        // Bilder waehrend der Pause fehlen wie bei Zaehlschritten.
        let erwartet = 150 + 60
        #expect(gelesen.bilder.count == erwartet)
        #expect(gelesen.marken[1].nachBildern == gelesen.marken[2].nachBildern)
    }

    @Test func bildUndZaehlSchrittNacheinander() async throws {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let a = Aufbau(mitschnitt: FlowMitschnittDateien(wurzel: wurzel), flow: Self.flowMitBild)
        await Self.bildSchrittBeginnen(a)
        a.bilder(sekunden: 2) { _ in 120 }
        await a.modell.folge(.pause(naechster: 1, restS: 5), pausiert: false)
        a.bilder(sekunden: 5) { _ in 170 }
        await a.modell.folge(.arbeit(schritt: 1, restS: 40), pausiert: false)
        a.kniebeugen(sekunden: 7)
        let angezeigt = try #require(a.modell.messwerte[1])
        a.modell.schliessen()

        let dateien = Self.dateien(wurzel)
        #expect(dateien.count == 2)
        let bild = try Skelettmitschnitt(daten: Data(contentsOf: dateien[0]))
        let zaehl = try Skelettmitschnitt(daten: Data(contentsOf: dateien[1]))
        #expect(dateien[1].lastPathComponent == "02-knie.mitschnitt.json")
        #expect(!bild.zaehlt)
        #expect(zaehl.zaehlt)
        let imBild: Int = 150 + 60, imZaehl: Int = 150 + 210
        #expect(bild.bilder.count == imBild)
        #expect(zaehl.bilder.count == imZaehl)
        #expect(zaehl.ergebnis == angezeigt)
        #expect(zaehl.nachzaehlen() == angezeigt)
        #expect(a.modell.messwerte[0] == nil)
    }

    @Test func ohneKameraSchreibtNichts() async {
        let wurzel = Self.tempOrdner()
        defer { try? FileManager.default.removeItem(at: wurzel) }
        let a = Aufbau(mitschnitt: FlowMitschnittDateien(wurzel: wurzel), flow: Self.flowMitBild)
        a.modell.ohneKameraStarten()
        await a.modell.folge(.countdown(restS: 5), pausiert: false)
        await a.modell.folge(.arbeit(schritt: 0, restS: 40), pausiert: false)
        a.bilder(sekunden: 1) { _ in 120 }
        await a.modell.folge(.pause(naechster: 1, restS: 5), pausiert: false)
        await a.modell.folge(.arbeit(schritt: 1, restS: 40), pausiert: false)
        a.kniebeugen(sekunden: 2)
        await a.modell.folge(.fertig, pausiert: false)
        a.modell.schliessen()
        #expect(!FileManager.default.fileExists(atPath: wurzel.path))
    }
}
#endif
