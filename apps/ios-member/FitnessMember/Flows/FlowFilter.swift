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

    /// "Ohne" gilt nur fuer eingeordnete Flows: leeres Equipment bei `art == nil`
    /// heisst "unbekannt", nicht "ohne Equipment".
    func passt(_ flow: Flow) -> Bool {
        let equipment = flow.equipment
        switch self {
        case .alle: return true
        case .ohne: return flow.art != nil && equipment.isEmpty
        case .kurzhantel: return equipment.contains("kurzhantel")
        case .kettlebell: return equipment.contains("kettlebell")
        case .miniband: return equipment.contains("miniband")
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
        let min = FlowAnzeige.gerundeteMinuten(dauerS)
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

    /// Die Leiste erscheint erst, wenn mindestens ein Flow eingeordnet ist.
    static func zeigtLeiste(fuer flows: [Flow]) -> Bool { flows.contains { $0.art != nil } }

    var istAktiv: Bool { self != FlowFilter() }

    func passt(_ flow: Flow) -> Bool {
        if let art, flow.art != art { return false }
        return equipment.passt(flow) && dauer.passt(dauerS: flow.dauerS)
    }

    func filtern(_ flows: [Flow]) -> [Flow] { flows.filter(passt) }
}
