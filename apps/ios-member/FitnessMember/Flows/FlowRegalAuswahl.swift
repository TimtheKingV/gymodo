import Foundation

/// Welche Flows das Regal im Training-Tab zeigt.
enum FlowRegalAuswahl {
    static let hoechstens = 8

    /// Zum Equipment passende, eingeordnete Flows. Reihum eine Karte je Kategorie in
    /// Screen-Reihenfolge, innerhalb der Kategorie nach `FlowRegale.sortiert`; "Weitere" fehlt.
    static func fuerTrainingTab(_ flows: [Flow], equipment: EquipmentAuswahl) -> [Flow] {
        let passend = flows.filter { $0.istEingeordnet && equipment.passt($0) }
        let reihen = FlowRegale.bauen(flows, gefiltert: passend)
            .filter { $0.kategorie != nil }
            .map(\.flows)
        var ergebnis: [Flow] = []
        var runde = 0
        while ergebnis.count < hoechstens, reihen.contains(where: { runde < $0.count }) {
            for reihe in reihen where runde < reihe.count && ergebnis.count < hoechstens {
                ergebnis.append(reihe[runde])
            }
            runde += 1
        }
        return ergebnis
    }
}

/// Was der Flow-Bereich im Training-Tab zeigt: das Regal oder die Einstiegszeile.
enum FlowsBereichInhalt: Equatable {
    case regal, zeile

    static func von(auswahlLeer: Bool) -> FlowsBereichInhalt { auswahlLeer ? .zeile : .regal }
}
