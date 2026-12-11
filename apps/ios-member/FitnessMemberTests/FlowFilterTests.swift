import Foundation
import Testing
@testable import FitnessMember

struct FlowFilterTests {
    private func flow(art: String? = nil, equipment: [String] = [], dauerS: Int = 1200,
                      level: String? = "einsteiger") -> Flow {
        Flow(id: "f", studioId: "s", key: "k", titel: "T", beschreibung: nil, level: level,
             schritte: [], dauerS: dauerS, art: art, equipment: equipment)
    }

    @Test func alleFilterAusLaesstAllesDurch() {
        let filter = FlowFilter()
        #expect(!filter.istAktiv)
        #expect(filter.passt(flow()))
        #expect(filter.passt(flow(art: "hiit", equipment: ["kettlebell"], dauerS: 5000)))
    }

    @Test func artFilterSchliesstFlowsOhneArtAus() {
        var filter = FlowFilter()
        filter.art = "hiit"
        #expect(filter.istAktiv)
        #expect(filter.passt(flow(art: "hiit")))
        #expect(!filter.passt(flow(art: "kraft")))
        #expect(!filter.passt(flow(art: nil)))
        #expect(FlowFilter().passt(flow(art: nil)))
    }

    @Test func ohneEquipmentHeisstLeereListe() {
        var filter = FlowFilter()
        filter.equipment = .ohne
        #expect(filter.passt(flow(art: "kraft", equipment: [])))
        #expect(!filter.passt(flow(equipment: ["miniband"])))
    }

    @Test func kurzhantelTrifftAuchKurzhantelPlusBank() {
        var filter = FlowFilter()
        filter.equipment = .kurzhantel
        #expect(filter.passt(flow(equipment: ["kurzhantel", "bank"])))
        #expect(filter.passt(flow(equipment: ["kurzhantel"])))
        #expect(!filter.passt(flow(equipment: ["bank"])))
        #expect(!filter.passt(flow(equipment: [])))
    }

    @Test func dauerGrenzen() {
        var filter = FlowFilter()
        filter.dauer = .bis10
        #expect(filter.passt(flow(dauerS: 600)))
        #expect(!filter.passt(flow(dauerS: 630)))
        filter.dauer = .bis20
        #expect(filter.passt(flow(dauerS: 630)))
        #expect(filter.passt(flow(dauerS: 1200)))
        #expect(!filter.passt(flow(dauerS: 600)))
        #expect(!filter.passt(flow(dauerS: 1260)))
        filter.dauer = .ueber20
        #expect(filter.passt(flow(dauerS: 1260)))
        #expect(!filter.passt(flow(dauerS: 1200)))
    }

    @Test func kombinationIstUnd() {
        let filter = FlowFilter(art: "kraft", equipment: .kettlebell, dauer: .bis20)
        #expect(filter.passt(flow(art: "kraft", equipment: ["kettlebell"], dauerS: 900)))
        #expect(!filter.passt(flow(art: "hiit", equipment: ["kettlebell"], dauerS: 900)))
        #expect(!filter.passt(flow(art: "kraft", equipment: [], dauerS: 900)))
        #expect(!filter.passt(flow(art: "kraft", equipment: ["kettlebell"], dauerS: 2000)))
    }

    @Test func keinTrefferStattLeer() {
        let filter = FlowFilter(art: "cardio")
        #expect(FlowListeInhalt.von(flowsLeer: false, ladeZustand: .geladen, filterTrifftNichts: true) == .keinTreffer)
        #expect(FlowListeInhalt.von(flowsLeer: false, ladeZustand: .geladen, filterTrifftNichts: false) == .flows)
        #expect(FlowListeInhalt.von(flowsLeer: true, ladeZustand: .geladen, filterTrifftNichts: false) == .leer)
        #expect(filter.filtern([flow(art: "hiit")]).isEmpty)
        #expect(filter.filtern([flow(art: "cardio")]).count == 1)
    }

    @Test func metaZeile() {
        #expect(FlowAnzeige.meta(flow(art: "hiit")) == "HIIT · 20 min · ohne Equipment · Einsteiger")
        #expect(FlowAnzeige.meta(flow(art: "hiit", equipment: ["kurzhantel"])) == "HIIT · 20 min · Kurzhantel · Einsteiger")
        #expect(FlowAnzeige.equipment(["kurzhantel", "bank"]) == "Kurzhantel + Bank")
        #expect(FlowAnzeige.art("kraft") == "Kraft")
        #expect(FlowAnzeige.art("mobility") == "Mobility")
        #expect(FlowAnzeige.art("unbekannt") == nil)
    }

    // Merkmale unbekannt: art == nil (alte API oder noch nicht eingeordnet).
    @Test func metaOhneMerkmaleZeigtWederArtNochEquipment() {
        #expect(FlowAnzeige.meta(flow(art: nil)) == "20 min · Einsteiger")
        #expect(FlowAnzeige.meta(flow(art: nil, level: nil)) == "20 min")
    }

    @Test func ohneEquipmentTrifftKeinenFlowOhneArt() {
        var filter = FlowFilter()
        filter.equipment = .ohne
        #expect(!filter.passt(flow(art: nil, equipment: [])))
        #expect(filter.passt(flow(art: "kraft", equipment: [])))
        filter.equipment = .alle
        #expect(filter.passt(flow(art: nil, equipment: [])))
        filter.equipment = .kurzhantel
        #expect(filter.passt(flow(art: nil, equipment: ["kurzhantel"])))
    }

    @Test func filterLeisteNurWennEinFlowEineArtHat() {
        #expect(!FlowFilter.zeigtLeiste(fuer: []))
        #expect(!FlowFilter.zeigtLeiste(fuer: [flow(art: nil), flow(art: nil)]))
        #expect(FlowFilter.zeigtLeiste(fuer: [flow(art: nil), flow(art: "core")]))
    }

    @Test func minutenRundungTeilenAnzeigeUndFilter() {
        #expect(FlowAnzeige.gerundeteMinuten(630) == 11)
        #expect(FlowAnzeige.gerundeteMinuten(10) == 1)
        #expect(FlowAnzeige.minuten(630) == "11 min")
    }
}
