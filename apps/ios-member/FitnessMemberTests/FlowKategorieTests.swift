import Foundation
import Testing
@testable import FitnessMember

struct FlowKategorieTests {
    private func flow(_ titel: String = "T", art: String? = "kraft", fokus: [String] = [],
                      level: String? = "einsteiger", dauerS: Int = 600) -> Flow {
        Flow(id: titel, studioId: "s", key: titel, titel: titel, beschreibung: nil, level: level,
             schritte: [], dauerS: dauerS, art: art, fokus: fokus)
    }

    private func mehrere(_ anzahl: Int, art: String, fokus: [String] = [], praefix: String) -> [Flow] {
        (0..<anzahl).map { flow("\(praefix)\($0)", art: art, fokus: fokus) }
    }

    @Test func mindestgroesseGrenze() {
        let kraft = mehrere(3, art: "kraft", praefix: "k")
        let zwei = kraft + mehrere(2, art: "mobility", praefix: "m")
        let regaleZwei = FlowRegale.bauen(zwei, gefiltert: zwei)
        #expect(regaleZwei.count == 1)
        #expect(regaleZwei.first?.kategorie == .ganzkoerper)
        #expect(regaleZwei.first?.flows.count == 5)

        let drei = kraft + mehrere(3, art: "mobility", praefix: "m")
        let regaleDrei = FlowRegale.bauen(drei, gefiltert: drei)
        #expect(regaleDrei.map(\.kategorie) == [.ganzkoerper, .mobility])
        #expect(regaleDrei.last?.flows.count == 3)
    }

    @Test func zuordnungNachRegel() {
        #expect(FlowKategorie.von(art: "hiit", fokus: ["beine"]) == .cardioHiit)
        #expect(FlowKategorie.von(art: "kraft", fokus: ["bauch", "ruecken"]) == .bauchCore)
        #expect(FlowKategorie.von(art: "core", fokus: ["brust", "bauch"]) == .bauchCore)
        #expect(FlowKategorie.von(art: "kraft", fokus: ["po", "ruecken"]) == .beinePo)
        #expect(FlowKategorie.von(art: "kraft", fokus: ["schultern"]) == .oberkoerper)
        #expect(FlowKategorie.von(art: "kraft", fokus: []) == .ganzkoerper)
        #expect(FlowKategorie.von(art: nil, fokus: ["beine"]) == nil)
        #expect(FlowKategorie.von(art: "yoga", fokus: []) == nil)
    }

    @Test func alleFlowDateienLandenInGenauEinerKategorie() throws {
        let ordner = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("tools/flow-import/flows")
        let dateien = try FileManager.default.contentsOfDirectory(at: ordner, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
        #expect(dateien.count == 59)

        var zaehlung: [FlowKategorie: Int] = [:]
        for datei in dateien {
            let json = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: datei)) as? [String: Any])
            let kategorie = FlowKategorie.von(art: json["art"] as? String,
                                              fokus: json["fokus"] as? [String] ?? [])
            let gefunden = try #require(kategorie, "\(datei.lastPathComponent) ohne Kategorie")
            zaehlung[gefunden, default: 0] += 1
        }
        #expect(zaehlung[.cardioHiit] == 9)
        #expect(zaehlung[.mobility] == 1)
        #expect(zaehlung[.bauchCore] == 13)
        #expect(zaehlung[.beinePo] == 16)
        #expect(zaehlung[.oberkoerper] == 11)
        #expect(zaehlung[.ganzkoerper] == 9)
    }

    @Test func kleineKategorieWandertNachGanzkoerper() {
        let flows = [flow("m", art: "mobility")] + mehrere(3, art: "kraft", praefix: "g")
        let regale = FlowRegale.bauen(flows, gefiltert: flows)
        #expect(regale.map(\.titel) == ["Ganzkörper"])
        #expect(regale.first?.flows.count == 4)
    }

    @Test func regaleInScreenReihenfolgeUndLeereFehlen() {
        let flows = mehrere(3, art: "hiit", praefix: "h")
            + mehrere(3, art: "kraft", fokus: ["brust"], praefix: "o")
            + mehrere(3, art: "kraft", fokus: ["bauch"], praefix: "b")
            + mehrere(3, art: "kraft", fokus: ["po"], praefix: "p")
            + mehrere(3, art: "kraft", praefix: "g")
            + mehrere(3, art: "mobility", praefix: "m")
            + [flow("x", art: nil)]
        let regale = FlowRegale.bauen(flows, gefiltert: flows)
        #expect(regale.map(\.titel) == ["Ganzkörper", "Beine und Po", "Bauch und Core",
                                         "Oberkörper", "Cardio und HIIT", "Mobility", "Weitere"])
        let ohneHiit = flows.filter { $0.art != "hiit" }
        let gefiltert = FlowRegale.bauen(flows, gefiltert: ohneHiit)
        #expect(!gefiltert.map(\.titel).contains("Cardio und HIIT"))
        #expect(FlowRegale.bauen(flows, gefiltert: []).isEmpty)
    }

    @Test func eigeneKategorienZaehlenUngefiltert() {
        let mobility = mehrere(3, art: "mobility", praefix: "m")
        let flows = mobility + mehrere(2, art: "kraft", praefix: "g")
        #expect(FlowRegale.eigene(flows).contains(.mobility))
        let regale = FlowRegale.bauen(flows, gefiltert: [mobility[0]])
        #expect(regale.map(\.titel) == ["Mobility"])
        #expect(regale.first?.flows.count == 1)
    }

    @Test func flowsOhneArtStehenInWeitere() {
        let flows = mehrere(3, art: "kraft", praefix: "g") + [flow("x", art: nil)]
        let regale = FlowRegale.bauen(flows, gefiltert: flows)
        let letztes = try? #require(regale.last)
        #expect(letztes?.kategorie == nil)
        #expect(letztes?.titel == "Weitere")
        #expect(letztes?.flows.map(\.titel) == ["x"])
    }

    @Test func sortierungLevelDauerTitel() {
        let flows = [
            flow("ohne", level: nil, dauerS: 60),
            flow("f", level: "fortgeschritten", dauerS: 60),
            flow("m", level: "mittel", dauerS: 60),
            flow("e-lang", level: "einsteiger", dauerS: 900),
            flow("e-b", level: "einsteiger", dauerS: 300),
            flow("e-a", level: "einsteiger", dauerS: 300),
        ]
        #expect(FlowRegale.sortiert(flows).map(\.titel) == ["e-a", "e-b", "e-lang", "m", "f", "ohne"])
    }
}
