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

    @Test func geraeteAuswahlVerlangtTeilmenge() {
        let wahl = EquipmentAuswahl.geraete(["kurzhantel", "bank"])
        #expect(wahl.passt(flow(art: "kraft", equipment: ["kurzhantel", "bank"])))
        #expect(wahl.passt(flow(art: "kraft", equipment: [])))
        #expect(!wahl.passt(flow(art: "kraft", equipment: ["kurzhantel", "kettlebell"])))
        #expect(!wahl.passt(flow(art: nil, equipment: [])))
    }

    @Test func nurOhneTrifftNurEingeordneteFlowsOhneGeraet() {
        let wahl = EquipmentAuswahl.nurOhne
        #expect(wahl.passt(flow(art: "kraft", equipment: [])))
        #expect(!wahl.passt(flow(art: "kraft", equipment: ["miniband"])))
        #expect(!wahl.passt(flow(art: nil, equipment: [])))
    }

    @Test func alleLaesstAuchFlowsOhneArtDurch() {
        #expect(EquipmentAuswahl.alle.passt(flow(art: nil, equipment: [])))
        #expect(EquipmentAuswahl.alle.passt(flow(art: nil, equipment: ["kurzhantel"])))
    }

    @Test func leereGeraeteMengeWirdZuAlle() {
        #expect(EquipmentAuswahl.aus([]) == .alle)
        #expect(EquipmentAuswahl.aus(["bank"]) == .geraete(["bank"]))
    }

    @Test func levelFilterSchliesstFlowsOhneLevelAus() {
        var filter = FlowFilter()
        filter.level = "mittel"
        #expect(filter.istAktiv)
        #expect(filter.passt(flow(art: "kraft", level: "mittel")))
        #expect(!filter.passt(flow(art: "kraft", level: "einsteiger")))
        #expect(!filter.passt(flow(art: "kraft", level: nil)))
    }

    @Test func unbekannteArtIstNichtEingeordnetWieNil() {
        for art in [nil, "yoga"] as [String?] {
            #expect(!EquipmentAuswahl.nurOhne.passt(flow(art: art, equipment: [])))
            #expect(!EquipmentAuswahl.geraete(["bank"]).passt(flow(art: art, equipment: [])))
            var level = FlowFilter()
            level.level = "einsteiger"
            #expect(!level.passt(flow(art: art)))
            var dauer = FlowFilter()
            dauer.dauer = .bis20
            #expect(!dauer.passt(flow(art: art, dauerS: 900)))
        }
        #expect(!FlowFilter.zeigtLeiste(fuer: [flow(art: "yoga")]))
    }

    @Test func gespeichertHinUndZurueck() {
        #expect(EquipmentAuswahl.alle.gespeichert == [])
        #expect(EquipmentAuswahl.nurOhne.gespeichert == ["ohne"])
        #expect(EquipmentAuswahl.geraete(["kurzhantel", "bank"]).gespeichert == ["bank", "kurzhantel"])
        for wahl in [EquipmentAuswahl.alle, .nurOhne, .geraete(["bank", "kurzhantel"])] {
            #expect(EquipmentAuswahl(gespeichert: wahl.gespeichert) == wahl)
        }
    }

    @Test func unbekannteGespeicherteWerteWerdenVerworfen() {
        #expect(EquipmentAuswahl(gespeichert: ["langhantel"]) == .alle)
        #expect(EquipmentAuswahl(gespeichert: ["langhantel", "bank"]) == .geraete(["bank"]))
        #expect(EquipmentAuswahl(gespeichert: ["ohne", "bank"]) == .nurOhne)
    }

    @Test func speicherLiestUndSchreibt() {
        let name = "FlowFilterTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(FlowEquipmentSpeicher.lesen(defaults) == .alle)
        FlowEquipmentSpeicher.schreiben(.geraete(["bank", "miniband"]), defaults)
        #expect(FlowEquipmentSpeicher.lesen(defaults) == .geraete(["bank", "miniband"]))
        FlowEquipmentSpeicher.schreiben(.nurOhne, defaults)
        #expect(FlowEquipmentSpeicher.lesen(defaults) == .nurOhne)
        FlowEquipmentSpeicher.schreiben(.alle, defaults)
        #expect(FlowEquipmentSpeicher.lesen(defaults) == .alle)
    }

    @Test func jederFilterSchliesstFlowsOhneArtAus() {
        let ohneArt = flow(art: nil, equipment: [], dauerS: 900, level: "mittel")
        #expect(FlowFilter().passt(ohneArt))
        var equipment = FlowFilter()
        equipment.equipment = .geraete(["bank"])
        #expect(!equipment.passt(ohneArt))
        var level = FlowFilter()
        level.level = "mittel"
        #expect(!level.passt(ohneArt))
        var dauer = FlowFilter()
        dauer.dauer = .bis20
        #expect(!dauer.passt(ohneArt))
        #expect(dauer.passt(flow(art: "kraft", dauerS: 900)))
    }

    @Test func dauerGrenzen() {
        var filter = FlowFilter()
        filter.dauer = .bis10
        #expect(filter.passt(flow(art: "kraft", dauerS: 600)))
        #expect(!filter.passt(flow(art: "kraft", dauerS: 630)))
        filter.dauer = .bis20
        #expect(filter.passt(flow(art: "kraft", dauerS: 630)))
        #expect(filter.passt(flow(art: "kraft", dauerS: 1200)))
        #expect(!filter.passt(flow(art: "kraft", dauerS: 600)))
        #expect(!filter.passt(flow(art: "kraft", dauerS: 1260)))
        filter.dauer = .ueber20
        #expect(filter.passt(flow(art: "kraft", dauerS: 1260)))
        #expect(!filter.passt(flow(art: "kraft", dauerS: 1200)))
    }

    @Test func kombinationIstUnd() {
        let filter = FlowFilter(equipment: .geraete(["kettlebell"]), level: "mittel", dauer: .bis20)
        #expect(filter.passt(flow(art: "kraft", equipment: ["kettlebell"], dauerS: 900, level: "mittel")))
        #expect(!filter.passt(flow(art: "kraft", equipment: ["kettlebell"], dauerS: 900, level: "einsteiger")))
        #expect(!filter.passt(flow(art: "kraft", equipment: ["bank"], dauerS: 900, level: "mittel")))
        #expect(!filter.passt(flow(art: "kraft", equipment: ["kettlebell"], dauerS: 2000, level: "mittel")))
    }

    @Test func keinTrefferStattLeer() {
        let filter = FlowFilter(level: "fortgeschritten")
        #expect(FlowListeInhalt.von(flowsLeer: false, ladeZustand: .geladen, filterTrifftNichts: true) == .keinTreffer)
        #expect(FlowListeInhalt.von(flowsLeer: false, ladeZustand: .geladen, filterTrifftNichts: false) == .flows)
        #expect(FlowListeInhalt.von(flowsLeer: true, ladeZustand: .geladen, filterTrifftNichts: false) == .leer)
        #expect(filter.filtern([flow(art: "hiit", level: "mittel")]).isEmpty)
        #expect(filter.filtern([flow(art: "cardio", level: "fortgeschritten")]).count == 1)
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
