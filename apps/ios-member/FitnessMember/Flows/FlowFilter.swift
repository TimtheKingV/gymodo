import Foundation

/// Die Equipment-Auswahl der Flow-Liste: alles, nur ohne Geraet oder eine
/// Menge erlaubter Geraete. `.geraete` ist nie leer; `aus(_:)` macht daraus `.alle`.
enum EquipmentAuswahl: Equatable {
    case alle
    case nurOhne
    case geraete(Set<String>)

    static let waehlbar = ["kurzhantel", "kettlebell", "miniband", "bank"]

    /// Baut aus einer Menge die Auswahl; eine leere Menge heisst "alle".
    static func aus(_ geraete: Set<String>) -> EquipmentAuswahl {
        geraete.isEmpty ? .alle : .geraete(geraete)
    }

    /// Alles ausser `.alle` ist ein aktiver Filter und gilt nur fuer eingeordnete
    /// Flows: `art == nil` (oder unbekannt) heisst "unbekannt", nicht "ohne Equipment".
    func passt(_ flow: Flow) -> Bool {
        switch self {
        case .alle: return true
        case .nurOhne: return flow.istEingeordnet && flow.equipment.isEmpty
        case .geraete(let erlaubt): return flow.istEingeordnet && Set(flow.equipment).isSubset(of: erlaubt)
        }
    }

    /// Wie in den UserDefaults abgelegt: [] | ["ohne"] | Geraete alphabetisch.
    var gespeichert: [String] {
        switch self {
        case .alle: []
        case .nurOhne: ["ohne"]
        case .geraete(let geraete): geraete.sorted()
        }
    }

    /// Unbekannte Werte fallen weg; "ohne" schlaegt Geraete; nichts Brauchbares heisst "alle".
    init(gespeichert: [String]) {
        if gespeichert.contains("ohne") {
            self = .nurOhne
        } else {
            self = .aus(Set(gespeichert).intersection(Self.waehlbar))
        }
    }
}

/// Merkt sich die Equipment-Auswahl ueber Sitzungen hinweg.
enum FlowEquipmentSpeicher {
    static let schluessel = "flows.equipment"

    static func lesen(_ defaults: UserDefaults = .standard) -> EquipmentAuswahl {
        EquipmentAuswahl(gespeichert: defaults.stringArray(forKey: schluessel) ?? [])
    }

    static func schreiben(_ wahl: EquipmentAuswahl, _ defaults: UserDefaults = .standard) {
        defaults.set(wahl.gespeichert, forKey: schluessel)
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

/// Die Auswahl der Filter in der Flow-Liste; die Filter verknuepfen sich mit UND.
/// Jeder aktive Filter schliesst Flows ohne Art (noch nicht eingeordnet) aus.
struct FlowFilter: Equatable {
    var equipment: EquipmentAuswahl = .alle
    /// nil = alle Level; sonst "einsteiger" | "mittel" | "fortgeschritten".
    var level: String? = nil
    var dauer: DauerWahl = .alle

    /// "Alle" zuerst (nil), dann aufsteigend.
    static let levelOptionen: [String?] = [nil, "einsteiger", "mittel", "fortgeschritten"]

    /// Die Leiste erscheint erst, wenn mindestens ein Flow eingeordnet ist.
    static func zeigtLeiste(fuer flows: [Flow]) -> Bool { flows.contains { $0.istEingeordnet } }

    var istAktiv: Bool { self != FlowFilter() }

    func passt(_ flow: Flow) -> Bool {
        if let level, !flow.istEingeordnet || flow.level != level { return false }
        if dauer != .alle, !flow.istEingeordnet { return false }
        return equipment.passt(flow) && dauer.passt(dauerS: flow.dauerS)
    }

    func filtern(_ flows: [Flow]) -> [Flow] { flows.filter(passt) }
}
