import Foundation

/// Die Regale der Flow-Uebersicht. Reihenfolge der Faelle = Reihenfolge auf dem Screen.
enum FlowKategorie: String, CaseIterable, Hashable {
    case ganzkoerper, beinePo, bauchCore, oberkoerper, cardioHiit, mobility

    var titel: String {
        switch self {
        case .ganzkoerper: "Ganzkörper"
        case .beinePo: "Beine und Po"
        case .bauchCore: "Bauch und Core"
        case .oberkoerper: "Oberkörper"
        case .cardioHiit: "Cardio und HIIT"
        case .mobility: "Mobility"
        }
    }

    /// SF-Symbol fuer den Platzhalter.
    var symbol: String {
        switch self {
        case .ganzkoerper: "figure.strengthtraining.traditional"
        case .beinePo: "figure.step.training"
        case .bauchCore: "figure.core.training"
        case .oberkoerper: "dumbbell"
        case .cardioHiit: "heart.circle"
        case .mobility: "figure.flexibility"
        }
    }

    /// nil ohne oder mit unbekannter Art.
    static func von(art: String?, fokus: [String]) -> FlowKategorie? {
        guard let art, ["kraft", "hiit", "cardio", "core", "mobility"].contains(art) else { return nil }
        if art == "cardio" || art == "hiit" { return .cardioHiit }
        if art == "mobility" { return .mobility }
        let erster = fokus.first
        if art == "core" || erster == "bauch" { return .bauchCore }
        switch erster {
        case "po", "beine": return .beinePo
        case "brust", "ruecken", "schultern", "arme": return .oberkoerper
        default: return .ganzkoerper
        }
    }

    static func von(_ flow: Flow) -> FlowKategorie? { von(art: flow.art, fokus: flow.fokus) }
}

extension Flow {
    /// Eingeordnet heisst: die Art ist einer der bekannten Werte. Nil und Unbekanntes sind gleich.
    var istEingeordnet: Bool { FlowKategorie.von(self) != nil }
}

/// Ein Regal der Uebersicht; `kategorie == nil` ist "Weitere".
struct FlowRegal: Equatable, Identifiable {
    let kategorie: FlowKategorie?
    let flows: [Flow]

    var titel: String { kategorie?.titel ?? "Weitere" }
    var id: String { kategorie?.rawValue ?? "weitere" }
}

enum FlowRegale {
    /// Eine Kategorie mit weniger Flows hat kein eigenes Regal.
    static let mindestgroesse = 3

    /// Kategorien, die ein eigenes Regal bekommen; gezaehlt ueber ALLE Flows, nicht die gefilterten.
    /// Ganzkoerper ist das Auffangbecken und immer dabei.
    static func eigene(_ flows: [Flow]) -> [FlowKategorie] {
        var zahl: [FlowKategorie: Int] = [:]
        for flow in flows {
            if let kategorie = FlowKategorie.von(flow) { zahl[kategorie, default: 0] += 1 }
        }
        return FlowKategorie.allCases.filter {
            $0 == .ganzkoerper || zahl[$0, default: 0] >= mindestgroesse
        }
    }

    /// Regale in Screen-Reihenfolge, leere weggelassen, "Weitere" zuletzt.
    static func bauen(_ flows: [Flow], gefiltert: [Flow]) -> [FlowRegal] {
        let eigene = eigene(flows)
        var proKategorie: [FlowKategorie: [Flow]] = [:]
        var weitere: [Flow] = []
        for flow in gefiltert {
            guard let kategorie = FlowKategorie.von(flow) else {
                weitere.append(flow)
                continue
            }
            proKategorie[eigene.contains(kategorie) ? kategorie : .ganzkoerper, default: []].append(flow)
        }
        var regale = eigene.compactMap { kategorie in
            proKategorie[kategorie].map { FlowRegal(kategorie: kategorie, flows: sortiert($0)) }
        }
        if !weitere.isEmpty { regale.append(FlowRegal(kategorie: nil, flows: sortiert(weitere))) }
        return regale
    }

    /// Level (Einsteiger, Mittel, Fortgeschritten, ohne), dann Dauer, dann Titel.
    static func sortiert(_ flows: [Flow]) -> [Flow] {
        func rang(_ level: String?) -> Int {
            switch level {
            case "einsteiger": 0
            case "mittel": 1
            case "fortgeschritten": 2
            default: 3
            }
        }
        return flows.sorted { a, b in
            if rang(a.level) != rang(b.level) { return rang(a.level) < rang(b.level) }
            if a.dauerS != b.dauerS { return a.dauerS < b.dauerS }
            return a.titel < b.titel
        }
    }
}
