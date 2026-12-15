#if DEBUG
import Foundation
import Koerperbild
import Testing
@testable import FitnessMember

/// Die Testprofile gibt es nur im Debug-Build; der Schalter ist ein
/// UserDefaults-Wert, deshalb laufen die Tests nacheinander.
@MainActor
@Suite(.serialized)
struct KameraTestprofileTests {
    private static func uebung(name: String, kamera: String = "") -> BootstrapResponse.Exercise {
        GeraetTestdaten.dekodiere("""
        {"id":"u1","name":"\(name)","volumeKind":"reps","targetMin":8,"targetMax":12\(kamera)}
        """)
    }

    private static func mitSchalter(_ an: Bool, _ pruefung: () -> Void) {
        let vorher = KameraTestprofile.aktiv
        KameraTestprofile.aktiv = an
        defer { KameraTestprofile.aktiv = vorher }
        pruefung()
    }

    @Test func dateiLiegtImBundle() {
        #expect(KameraTestprofile.eintraege.values.contains { $0.key == "assisted_dip" })
        #expect(KameraTestprofile.katalogKey(name: "Dips") == "assisted_dip")
    }

    /// Die Flow-Uebungen (data/koerperbild/flow-zuordnung.json, frontal geprueft) stehen als eigene Eintraege
    /// mit `"flow": true` in der Datei und wirken nur im Flow.
    @Test func flowUebungenHabenEinTestprofil() {
        let liegestuetz = KameraTestprofile.flowEintraege["Liegestütz"]
        #expect(liegestuetz?.key == "bw_pushup")
        #expect(liegestuetz?.kamera.profil == "oberkoerper")
        #expect(liegestuetz?.kamera.signal == "ellbogen")
        #expect(liegestuetz?.tempo.senkenS == 1)
        #expect(liegestuetz?.tempo.haltenS == 0)
        #expect(liegestuetz?.tempo.hebenS == 1)
        let plank = KameraTestprofile.flowEintraege["Plank"]
        #expect(plank?.kamera.profil == "frontal_kopf")
        #expect(plank?.kamera.signal == "haltung_plank_frontal")
        #expect(KameraTestprofile.eintraege["Dips"]?.key == "assisted_dip")
        #expect(KameraTestprofile.eintraege["Bizepscurl"]?.key == "bb_curl")
    }

    /// Das normale Training nimmt keine Flow-Eintraege (frontal), behaelt aber die seitlich am Video
    /// geprueften Profile (data/koerperbild/seitlich-geprueft.json) wie vor dem Flow frontal (Review-Befund I1).
    @Test func trainingNimmtKeineFlowEintraege() {
        #expect(KameraTestprofile.eintraege.values.allSatisfy { $0.flow != true })
        let liegestuetz = KameraTestprofile.eintraege["Liegestütz"]
        #expect(liegestuetz?.key == "bw_pushup")
        #expect(liegestuetz?.kamera.profil == "stuetz_boden")
        #expect(liegestuetz?.kamera.signal == "ellbogen")
        let jack = KameraTestprofile.eintraege["Jumping Jack"]
        #expect(jack?.kamera.profil == "oberkoerper")
        #expect(jack?.kamera.signal == "schulter")
        #expect(KameraTestprofile.eintraege["Klappmesser"]?.kamera.profil == "liegend")
        let normal = KameraTestprofile.ergaenzt(Self.uebung(name: "Russian Twist"), eingeschaltet: true)
        #expect(normal.kamera?.signal == "haende_seitlich")
    }

    /// Drei Katalogübungen heißen „Russian Twist“. Der Flow nutzt `bw_russian_twist` mit seinem
    /// Frontal-Eintrag; das normale Training bekommt keinen.
    @Test func flowLoestGleichnamigeUebungAufIhrenFlowEintragAuf() {
        let flow = KameraTestprofile.ergaenzt(Self.uebung(name: "Russian Twist"), eingeschaltet: true, imFlow: true)
        #expect(flow.kamera?.signal == "kopf_seitlich")
        #expect(flow.tempo == TempoDTO(senkenS: 1, haltenS: 0, hebenS: 1))
        #expect(KameraTestprofile.flowKatalogKey(name: "Russian Twist") == "bw_russian_twist")
        #expect(KameraTestprofile.katalogKey(name: "Russian Twist") == "bw_russian_twist")
    }

    /// Jede Übung aus data/koerperbild/flow-zuordnung.json (frontal geprüft) steht im
    /// Flow, dazu am Übungsvideo bestandene aus flow-video-geprueft.json, je Name
    /// höchstens eine: jeder Flow-Eintrag löst auf seinen eigenen Schlüssel auf, auch
    /// wenn sein Name im Katalog mehrfach vorkommt. Liest beide Dateien aus dem Repo
    /// (wie FlowZaehlerAbspielTests).
    @Test func jedeFlowZuordnungLoestAufIhrenSchluesselAuf() throws {
        let wurzel = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // FitnessMemberTests
            .deletingLastPathComponent() // ios-member
            .deletingLastPathComponent() // apps
            .deletingLastPathComponent() // Repo
        func schluessel(_ datei: String) throws -> Set<String> {
            let daten = try Data(contentsOf: wurzel.appendingPathComponent("data/koerperbild/\(datei)"))
            return Set(try #require(try JSONSerialization.jsonObject(with: daten) as? [String: Any]).keys)
        }
        let frontal = try schluessel("flow-zuordnung.json")
        let video = try schluessel("flow-video-geprueft.json")
        let flow = KameraTestprofile.alle.filter { $0.flow == true }
        let flowKeys = Set(flow.map(\.key))
        #expect(frontal.isSubset(of: flowKeys))
        #expect(flowKeys.isSubset(of: frontal.union(video)))
        #expect(flow.count == flowKeys.count)
        #expect(Set(flow.map(\.name)).count == flow.count)
        for eintrag in flow {
            #expect(KameraTestprofile.flowKatalogKey(name: eintrag.name) == eintrag.key, "\(eintrag.key)")
        }
    }

    /// Im Flow nur die am Video geprueften Eintraege: ein normales Testprofil
    /// (Dips) ergaenzt dort nichts, ausserhalb des Flows weiter wie bisher.
    @Test func imFlowNurEintraegeDerFlowZuordnung() {
        let flow = KameraTestprofile.ergaenzt(Self.uebung(name: "Dips"), eingeschaltet: true, imFlow: true)
        #expect(flow.kamera == nil)
        #expect(flow.tempo == nil)
        #expect(KameraTestprofile.flowKatalogKey(name: "Dips") == nil)
        let normal = KameraTestprofile.ergaenzt(Self.uebung(name: "Dips"), eingeschaltet: true)
        #expect(normal.kameravorgabe?.profil == .oberkoerper)
    }

    @Test func testprofilErgaenztBekannteUebung() {
        Self.mitSchalter(true) {
            let ergebnis = KameraTestprofile.ergaenzt(Self.uebung(name: "Dips"))
            #expect(ergebnis.kameravorgabe?.profil == .oberkoerper)
            #expect(ergebnis.uebungstempo != nil)
        }
    }

    @Test func ausgeschaltetBleibtAllesWieGeliefert() {
        Self.mitSchalter(false) {
            let ergebnis = KameraTestprofile.ergaenzt(Self.uebung(name: "Dips"))
            #expect(ergebnis.kamera == nil)
            #expect(ergebnis.tempo == nil)
        }
    }

    @Test func vorhandenesServerprofilGewinnt() {
        Self.mitSchalter(true) {
            let vom = #","kamera":{"profil":"liegend","signal":"ellbogen","seite":"beide","beginntMit":"senken"}"#
            let ergebnis = KameraTestprofile.ergaenzt(Self.uebung(name: "Dips", kamera: vom))
            #expect(ergebnis.kamera?.profil == "liegend")
            #expect(ergebnis.tempo == nil)
        }
    }

    @Test func unbekannterNameBleibtOhne() {
        Self.mitSchalter(true) {
            let ergebnis = KameraTestprofile.ergaenzt(Self.uebung(name: "Studio-Eigenbau"))
            #expect(ergebnis.kamera == nil)
            #expect(KameraTestprofile.katalogKey(name: "Studio-Eigenbau") == nil)
        }
    }
}
#endif
