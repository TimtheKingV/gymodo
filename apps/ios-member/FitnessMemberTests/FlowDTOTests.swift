import Foundation
import Testing
@testable import FitnessMember

/// Dekodiert die JSON-Form, die GET /me/flows liefert (flows.ts).
struct FlowDTOTests {

    private let json = """
    {"flows":[{"id":"f1","studioId":"s1","key":"hiit-20","titel":"HIIT 20 Minuten",
      "beschreibung":null,"level":"mittel","dauerS":100,
      "schritte":[
        {"position":1,"name":"Burpees","beschreibung":"Volle Kraft","workS":40,"restS":20,"istWarmup":true},
        {"position":2,"name":"Plank","beschreibung":null,"workS":40,"restS":0,"istWarmup":false}]}]}
    """

    private struct Antwort: Decodable { let flows: [Flow] }

    @Test func flowDekodiertFeldFuerFeld() throws {
        let flow = try JSONDecoder().decode(Antwort.self, from: Data(json.utf8)).flows[0]
        #expect(flow.id == "f1")
        #expect(flow.studioId == "s1")
        #expect(flow.key == "hiit-20")
        #expect(flow.titel == "HIIT 20 Minuten")
        #expect(flow.beschreibung == nil)
        #expect(flow.level == "mittel")
        #expect(flow.dauerS == 100)
        #expect(flow.schritte.count == 2)
        #expect(flow.schritte[0] == FlowSchritt(position: 1, name: "Burpees", beschreibung: "Volle Kraft",
                                                workS: 40, restS: 20, istWarmup: true))
        #expect(flow.schritte[1].beschreibung == nil)
    }

    @Test func dekodiertAltesJsonOhneNeueFelder() throws {
        let flow = try JSONDecoder().decode(Antwort.self, from: Data(json.utf8)).flows[0]
        #expect(flow.art == nil)
        #expect(flow.fokus.isEmpty)
        #expect(flow.bereiche.isEmpty)
        #expect(flow.equipment.isEmpty)
    }

    @Test func dekodiertBildPfadUndUrl() throws {
        let mit = json.replacingOccurrences(
            of: #""dauerS":100,"#,
            with: #""dauerS":100,"bildPfad":"s1/flow-bilder/hiit-20.jpg","bildUrl":"https://example.test/a.jpg?token=x","#)
        let flow = try JSONDecoder().decode(Antwort.self, from: Data(mit.utf8)).flows[0]
        #expect(flow.bildPfad == "s1/flow-bilder/hiit-20.jpg")
        #expect(flow.bildUrl == "https://example.test/a.jpg?token=x")
    }

    @Test func ohneBildFelderBleibenNil() throws {
        let flow = try JSONDecoder().decode(Antwort.self, from: Data(json.utf8)).flows[0]
        #expect(flow.bildPfad == nil)
        #expect(flow.bildUrl == nil)
        let mitNull = json.replacingOccurrences(of: #""dauerS":100,"#, with: #""dauerS":100,"bildPfad":null,"bildUrl":null,"#)
        let leer = try JSONDecoder().decode(Antwort.self, from: Data(mitNull.utf8)).flows[0]
        #expect(leer.bildPfad == nil && leer.bildUrl == nil)
    }

    @Test func dekodiertNeueFelderUndUnbekannteArt() throws {
        let neu = json.replacingOccurrences(
            of: #""dauerS":100,"#,
            with: #""dauerS":100,"art":"zukunft","fokus":["ganzkoerper"],"bereiche":["beine"],"equipment":["kurzhantel","bank"],"#)
        let flow = try JSONDecoder().decode(Antwort.self, from: Data(neu.utf8)).flows[0]
        #expect(flow.art == "zukunft")
        #expect(flow.fokus == ["ganzkoerper"])
        #expect(flow.bereiche == ["beine"])
        #expect(flow.equipment == ["kurzhantel", "bank"])
        let mitNull = json.replacingOccurrences(of: #""dauerS":100,"#, with: #""dauerS":100,"art":null,"#)
        #expect(try JSONDecoder().decode(Antwort.self, from: Data(mitNull.utf8)).flows[0].art == nil)
    }

    @Test func exerciseIdFehltAlsNilUndWirdUebernommen() throws {
        let flow = try JSONDecoder().decode(Antwort.self, from: Data(json.utf8)).flows[0]
        #expect(flow.schritte.allSatisfy { $0.exerciseId == nil })
        let mit = json.replacingOccurrences(of: #""name":"Plank","#, with: #""name":"Plank","exerciseId":"ex9","#)
        let flowMit = try JSONDecoder().decode(Antwort.self, from: Data(mit.utf8)).flows[0]
        #expect(flowMit.schritte[0].exerciseId == nil)
        #expect(flowMit.schritte[1].exerciseId == "ex9")
    }

    @Test func runEingabeKodiertMitDenFeldnamenDerApi() throws {
        let run = FlowRunEingabe(id: "r1", flowId: "f1", startedAt: "2026-11-26T10:00:00Z",
                                 endedAt: "2026-11-26T10:20:00Z", lastStep: 20, outcome: "finished")
        let data = try JSONEncoder().encode(run)
        let objekt = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(objekt.keys) == ["id", "flowId", "startedAt", "endedAt", "lastStep", "outcome"])
        #expect(try JSONDecoder().decode(FlowRunEingabe.self, from: data) == run)
    }

    @Test func runEingabeMitSchrittenKodiertDieFeldnamenDerApi() throws {
        let run = FlowRunEingabe(id: "r1", flowId: "f1", startedAt: "2026-11-26T10:00:00Z",
                                 endedAt: "2026-11-26T10:20:00Z", lastStep: 20, outcome: "finished",
                                 schritte: [FlowRunSchritt(position: 3, wiederholungen: 14, gehaltenS: nil)])
        let data = try JSONEncoder().encode(run)
        let objekt = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let schritte = try #require(objekt["schritte"] as? [[String: Any]])
        // Uebung und Arbeitsdauer schreibt der Server; die App schickt nur Position und Messwert.
        #expect(Set(schritte[0].keys) == ["position", "wiederholungen"])
        #expect(schritte[0]["position"] as? Int == 3)
        #expect(schritte[0]["wiederholungen"] as? Int == 14)
        #expect(try JSONDecoder().decode(FlowRunEingabe.self, from: data) == run)
    }

    /// Offene Runs aus einer frueheren App-Version liegen ohne `schritte` auf der Platte.
    @Test func gespeicherterRunOhneSchritteDekodiertMitNil() throws {
        let alt = #"{"id":"r1","flowId":"f1","startedAt":"a","endedAt":"b","lastStep":2,"outcome":"aborted"}"#
        let run = try JSONDecoder().decode(FlowRunEingabe.self, from: Data(alt.utf8))
        #expect(run.schritte == nil)
    }
}
