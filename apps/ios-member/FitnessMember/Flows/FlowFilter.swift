import Foundation

enum EquipmentWahl: CaseIterable, Equatable, Hashable {
    case alle, ohne, kurzhantel, kettlebell, miniband

    var titel: String {
        switch self {
        case .alle: "Alle"
        case .ohne: "Ohne Equipment"
        case .kurzhantel: "Kurzhantel"
        case .kettlebell: "Kettlebell"
        case .miniband: "Miniband"
        }
    }

    func passt(_ equipment: [String]) -> Bool {
        switch self {
        case .alle: true
        case .ohne: equipment.isEmpty
        case .kurzhantel: equipment.contains("kurzhantel")
        case .kettlebell: equipment.contains("kettlebell")
        case .miniband: equipment.contains("miniband")
        }
    }
}

enum DauerWahl: CaseIterable, Equatable, Hashable {
    case alle, bis10, bis20, ueber20

    var titel: String {
        switch self {
        case .alle: "Alle"
        case .bis10: "Bis 10 min"
        case .bis20: "11–20 min"
        case .ueber20: "Über 20 min"
        }
    }

    /// Minuten wie `FlowAnzeige.minuten` gerundet, mindestens eine.
    func passt(dauerS: Int) -> Bool {
        let min = max(1, Int((Double(dauerS) / 60).rounded()))
        switch self {
        case .alle: return true
        case .bis10: return min <= 10
        case .bis20: return min > 10 && min <= 20
        case .ueber20: return min > 20
        }
    }
}

/// Die Auswahl der Chip-Reihen in der Flow-Liste; die Reihen verknuepfen sich mit UND.
struct FlowFilter: Equatable {
    /// nil = alle Arten; ein Flow ohne Art erscheint nur dann.
    var art: String? = nil
    var equipment: EquipmentWahl = .alle
    var dauer: DauerWahl = .alle

    /// "Alle" zuerst (nil), dann die Arten wie in `FlowAnzeige.art`.
    static let artOptionen: [String?] = [nil, "kraft", "hiit", "cardio", "core", "mobility"]

    var istAktiv: Bool { self != FlowFilter() }

    func passt(_ flow: Flow) -> Bool {
        if let art, flow.art != art { return false }
        return equipment.passt(flow.equipment) && dauer.passt(dauerS: flow.dauerS)
    }

    func filtern(_ flows: [Flow]) -> [Flow] { flows.filter(passt) }
}
