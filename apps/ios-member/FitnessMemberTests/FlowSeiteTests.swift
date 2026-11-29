import Foundation
import Testing
@testable import FitnessMember

/// Der reine Seitenplan der Flow-Phasen: was der Hauptbereich zeigt, ohne Kamera und Uhr.
struct FlowSeiteTests {
    private static let kniebeuge = #","kamera":{"profil":"ganzkoerper_stehend","signal":"knie","seite":"links","beginntMit":"senken"},"tempo":{"senkenS":2,"haltenS":0,"hebenS":1}"#

    private static func uebung(id: String, name: String, extra: String = "") -> String {
        #"{"id":"\#(id)","name":"\#(name)","volumeKind":"reps","targetMin":8,"targetMax":12\#(extra)}"#
    }

    private static let bootstrap: BootstrapResponse = GeraetTestdaten.dekodiere("""
    {"member":{"displayName":null,"goals":{"weeklyDays":null,"targetWeight":null}},
     "studios":[{"id":"s1","name":"Keller-Gym","timezone":"Europe/Berlin"}],
     "machines":[],"calibrations":[],"lastSets":[],
     "catalog":{"studioId":"s1","equipmentTypes":[
       {"id":"em2","name":"Eigengewicht","manufacturer":null,"photoPath":null,"category":"kraft","loadUnit":"kg",
        "loadStep":1,"loadMin":0,"loadMax":null,"settingDefinitions":[],
        "exercises":[\(uebung(id: "knie", name: "Kniebeuge", extra: kniebeuge)),
                     \(uebung(id: "video", name: "Plank"))]}]}}
    """)

    private static let uebungen = FlowUebungen(bootstrap: bootstrap, testprofile: false)

    private static func schritt(_ position: Int, _ exerciseId: String?, name: String,
                                workS: Int = 40, restS: Int = 20) -> FlowSchritt {
        FlowSchritt(position: position, name: name, beschreibung: nil, workS: workS, restS: restS, istWarmup: false,
                    exerciseId: exerciseId)
    }

    /// 0 Kniebeuge (Kamera), 1 Plank (Video), 2 Kniebeuge (Kamera), 3 Plank (Video), 4 ohne Verweis.
    private static let schritte = [
        schritt(1, "knie", name: "Kniebeuge"), schritt(2, "video", name: "Plank"),
        schritt(3, "knie", name: "Kniebeuge"), schritt(4, "video", name: "Plank"),
        schritt(5, nil, name: "Auslaufen"),
    ]

    private static var ansichten: [FlowSchrittAnsicht] { schritte.map { uebungen.ansicht($0, mitKamera: true) } }

    private static var kniebeugeStart: KameraStart {
        guard case .kamera(let start) = ansichten[0] else { fatalError("Kniebeuge ohne Kamera") }
        return start
    }

    private static func seite(_ zustand: FlowZustand, mitKamera: Bool = true,
                              schritte: [FlowSchritt] = schritte) -> FlowSeite? {
        FlowSeitenPlan.seite(zustand: zustand, schritte: schritte,
                             ansichten: schritte.map { uebungen.ansicht($0, mitKamera: true) }, mitKamera: mitKamera)
    }

    @Test func arbeitZaehlschrittMitKamera() throws {
        let s = try #require(Self.seite(.arbeit(schritt: 0, restS: 27)))
        #expect(s.flaeche == .kameraZaehlt(Self.kniebeugeStart))
        #expect(s.zaehler == "1 / 5")
        #expect(s.pille == nil)
        #expect(s.anteil == 27.0 / 40)
        #expect(s.blickzeile == nil)
        #expect(s.restS == 27)
        #expect(s.name == "Kniebeuge")
        #expect(!s.alsNaechstes)
    }

    @Test func arbeitVideoschrittMitKameraZeigtBild() throws {
        let s = try #require(Self.seite(.arbeit(schritt: 1, restS: 10)))
        #expect(s.flaeche == .kameraBild(exerciseId: "video"))
    }

    @Test func arbeitOhneKameraZeigtVideo() throws {
        let s = try #require(Self.seite(.arbeit(schritt: 0, restS: 27), mitKamera: false))
        #expect(s.flaeche == .video(exerciseId: "knie"))
        let v = try #require(Self.seite(.arbeit(schritt: 1, restS: 10), mitKamera: false))
        #expect(v.flaeche == .video(exerciseId: "video"))
    }

    @Test func pauseZeigtKommendesVideoMitBlickzeile() throws {
        let s = try #require(Self.seite(.pause(naechster: 2, restS: 14)))
        #expect(s.flaeche == .video(exerciseId: "knie"))
        #expect(s.pille == "PAUSE")
        #expect(s.zaehler == nil)
        #expect(s.alsNaechstes)
        #expect(s.name == "Kniebeuge")
        #expect(s.schrittIndex == 2)
        #expect(s.anteil == 14.0 / 20)
        #expect(s.blickzeile == "Handy vor die Matte – schau zur Kamera")
    }

    @Test func pauseOhneKameraOhneBlickzeile() throws {
        let s = try #require(Self.seite(.pause(naechster: 2, restS: 14), mitKamera: false))
        #expect(s.flaeche == .video(exerciseId: "knie"))
        #expect(s.blickzeile == nil)
    }

    @Test func pauseVorVideoschrittOhneBlickzeile() throws {
        let s = try #require(Self.seite(.pause(naechster: 1, restS: 5)))
        #expect(s.flaeche == .video(exerciseId: "video"))
        #expect(s.blickzeile == nil)
    }

    @Test func countdownHeisstStart() throws {
        let s = try #require(Self.seite(.countdown(restS: 3)))
        #expect(s.pille == "START")
        #expect(s.schrittIndex == 0)
        #expect(s.alsNaechstes)
        #expect(s.name == "Kniebeuge")
        #expect(s.flaeche == .video(exerciseId: "knie"))
        #expect(s.anteil == 3.0 / Double(FlowAblauf.countdownS))
        #expect(s.blickzeile == "Handy vor die Matte – schau zur Kamera")
    }

    @Test func schrittOhneUebungBleibtRing() throws {
        let arbeit = try #require(Self.seite(.arbeit(schritt: 4, restS: 5)))
        #expect(arbeit.flaeche == .ring)
        let pause = try #require(Self.seite(.pause(naechster: 4, restS: 5)))
        #expect(pause.flaeche == .ring)
    }

    @Test func anteilBleibtImBereich() throws {
        let ohneDauer = [Self.schritt(1, "video", name: "Plank", workS: 0)]
        let leer = try #require(Self.seite(.arbeit(schritt: 0, restS: 5), schritte: ohneDauer))
        #expect(leer.anteil == 0)
        let kurz = [Self.schritt(1, "video", name: "Plank", workS: 10)]
        let voll = try #require(Self.seite(.arbeit(schritt: 0, restS: 25), schritte: kurz))
        #expect(voll.anteil == 1)
    }

    @Test func indexUeberDemLetztenWirdGeklemmt() throws {
        let s = try #require(Self.seite(.arbeit(schritt: 99, restS: 5)))
        #expect(s.schrittIndex == 4)
        #expect(s.zaehler == "5 / 5")
    }

    @Test func fertigUndLeerSindNil() {
        #expect(Self.seite(.fertig) == nil)
        #expect(Self.seite(.countdown(restS: 3), schritte: []) == nil)
    }

    @Test func ungleicheAnzahlGibtNilStattAbsturz() {
        let zuKurz = Array(Self.ansichten.dropLast())
        #expect(FlowSeitenPlan.seite(zustand: .arbeit(schritt: 4, restS: 5), schritte: Self.schritte,
                                     ansichten: zuKurz, mitKamera: true) == nil)
        #expect(FlowSeitenPlan.seite(zustand: .countdown(restS: 3), schritte: Self.schritte,
                                     ansichten: [], mitKamera: true) == nil)
    }

    /// Die Flaeche der Seite folgt dem Kamera-Plan: zaehlen, Bild oder aus (Ring) sind dasselbe Urteil.
    @Test func flaecheFolgtDemKameraPlan() throws {
        let ansichten = Self.ansichten
        let art = { (i: Int) in FlowKameraPlan.art(ansichten[i]) }
        for index in Self.schritte.indices {
            let zustand = FlowZustand.arbeit(schritt: index, restS: 10)
            let soll = FlowKameraPlan.soll(zustand, art: art)
            let flaeche = try #require(Self.seite(zustand, mitKamera: true)).flaeche
            var zaehlt = false, bild = false, ring = false
            switch flaeche {
            case .kameraZaehlt: zaehlt = true
            case .kameraBild: bild = true
            case .ring: ring = true
            case .video: break
            }
            #expect(zaehlt == (soll == .zaehlen(index)), "Schritt \(index): kameraZaehlt")
            #expect(bild == (soll == .bild(index)), "Schritt \(index): kameraBild")
            #expect(ring == (soll == .aus), "Schritt \(index): ring")
        }
    }
}
