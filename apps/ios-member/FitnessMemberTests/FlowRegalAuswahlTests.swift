import Foundation
import Testing
@testable import FitnessMember

struct FlowRegalAuswahlTests {
    private func flow(_ id: String, art: String? = "kraft", fokus: [String] = [], level: String? = "mittel",
                      dauerS: Int = 1200, equipment: [String] = []) -> Flow {
        Flow(id: id, studioId: "s", key: id, titel: id, beschreibung: nil, level: level,
             schritte: [], dauerS: dauerS, art: art, fokus: fokus, bereiche: [], equipment: equipment)
    }

    /// 4 Kategorien (Ganzkörper, Beine und Po, Bauch und Core, Cardio und HIIT) mit je 5 Flows.
    private var vierKategorien: [Flow] {
        (1...5).flatMap { i in
            [flow("g\(i)", dauerS: 600 + i), flow("b\(i)", fokus: ["beine"], dauerS: 600 + i),
             flow("c\(i)", art: "core", dauerS: 600 + i), flow("h\(i)", art: "hiit", dauerS: 600 + i)]
        }
    }

    @Test func reihumJeKategorieUndHoechstensAcht() {
        let ids = FlowRegalAuswahl.fuerTrainingTab(vierKategorien, equipment: .alle).map(\.id)
        #expect(ids == ["g1", "b1", "c1", "h1", "g2", "b2", "c2", "h2"])
    }

    @Test func equipmentAuswahlGilt() {
        let flows = [flow("kb", equipment: ["kettlebell"]), flow("kh", equipment: ["kurzhantel"]),
                     flow("frei", equipment: [])]
        let ids = FlowRegalAuswahl.fuerTrainingTab(flows, equipment: .geraete(["kettlebell"])).map(\.id)
        #expect(ids.contains("kb"))
        #expect(ids.contains("frei"))
        #expect(!ids.contains("kh"))
    }

    @Test func einsteigerZuerstJeKategorie() {
        let flows = [flow("mittel", level: "mittel"), flow("fort", level: "fortgeschritten"),
                     flow("einst", level: "einsteiger", dauerS: 1800)]
        let ids = FlowRegalAuswahl.fuerTrainingTab(flows, equipment: .alle).map(\.id)
        #expect(ids == ["einst", "mittel", "fort"])
    }

    @Test func flowsOhneArtFehlenImRegal() {
        let flows = [flow("ohne", art: nil), flow("unbekannt", art: "yoga"), flow("ok")]
        #expect(FlowRegalAuswahl.fuerTrainingTab(flows, equipment: .alle).map(\.id) == ["ok"])
        #expect(FlowRegalAuswahl.fuerTrainingTab([flow("ohne", art: nil)], equipment: .alle).isEmpty)
    }

    @Test func ohneFlowsZeileStattRegal() {
        #expect(FlowRegalAuswahl.fuerTrainingTab([], equipment: .alle).isEmpty)
        #expect(FlowsBereichInhalt.von(auswahlLeer: true) == .zeile)
        #expect(FlowsBereichInhalt.von(auswahlLeer: false) == .regal)
    }

    @Test func ungleicheKategorienLaufenReihumWeiter() {
        // Beine und Po hat 3 Flows und ist nach drei Runden leer, Ganzkoerper laeuft allein weiter.
        let flows = (1...6).map { flow("g\($0)") } + (1...3).map { flow("b\($0)", fokus: ["beine"]) }
        let ids = FlowRegalAuswahl.fuerTrainingTab(flows, equipment: .alle).map(\.id)
        #expect(ids == ["g1", "b1", "g2", "b2", "g3", "b3", "g4", "g5"])
    }

    @Test func kleineKategorieGehtInGanzkoerperAuf() {
        // Beine und Po hat nur 2 Flows und kein eigenes Regal: sie laufen im Ganzkoerper-Regal mit.
        let flows = (1...3).map { flow("g\($0)") } + (1...2).map { flow("b\($0)", fokus: ["beine"]) }
            + (1...3).map { flow("c\($0)", art: "core") }
        let ids = FlowRegalAuswahl.fuerTrainingTab(flows, equipment: .alle).map(\.id)
        #expect(ids == ["b1", "c1", "b2", "c2", "g1", "c3", "g2", "g3"])
    }
}
