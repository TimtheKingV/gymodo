import Foundation

/// Deckt FlowSchritt aus packages/domain/src/flows.ts Feld fuer Feld -- ein
/// Tippfehler hier scheitert erst beim Dekodieren zur Laufzeit.
struct FlowSchritt: Codable, Equatable, Identifiable, Sendable {
    var id: Int { position }

    /// 1-basiert.
    let position: Int
    let name: String
    let beschreibung: String?
    let workS: Int
    let restS: Int
    let istWarmup: Bool
    /// Katalog-Uebung des Schritts (Video, Kameraangaben); fehlt bei Flows ohne Verweis.
    var exerciseId: String? = nil
}

/// Deckt Flow aus flows.ts.
struct Flow: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let studioId: String
    let key: String
    let titel: String
    let beschreibung: String?
    /// "einsteiger" | "mittel" | "fortgeschritten" | nil.
    let level: String?
    let schritte: [FlowSchritt]
    let dauerS: Int
    /// "kraft" | "hiit" | "cardio" | "core" | "mobility" | nil. Als String, damit eine
    /// unbekannte Art das Dekodieren nicht scheitern laesst.
    var art: String? = nil
    var fokus: [String] = []
    var bereiche: [String] = []
    /// "kurzhantel" | "kettlebell" | "miniband" | "bank"; leer = ohne Equipment.
    var equipment: [String] = []
    /// Speicherpfad des Titelbilds (`<studio>/flow-bilder/<key>.jpg`); nur Cache-Schluessel.
    var bildPfad: String? = nil
    /// Signierte Adresse des Bildes, 15 Minuten gueltig; nil ohne Bild.
    var bildUrl: String? = nil
}

/// Eigene Dekodierung in der Erweiterung, damit die Memberwise-Init bleibt: eine API,
/// die art/fokus/bereiche/equipment noch nicht sendet, soll die Liste nicht brechen.
extension Flow {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try c.decode(String.self, forKey: .id),
            studioId: try c.decode(String.self, forKey: .studioId),
            key: try c.decode(String.self, forKey: .key),
            titel: try c.decode(String.self, forKey: .titel),
            beschreibung: try c.decodeIfPresent(String.self, forKey: .beschreibung),
            level: try c.decodeIfPresent(String.self, forKey: .level),
            schritte: try c.decode([FlowSchritt].self, forKey: .schritte),
            dauerS: try c.decode(Int.self, forKey: .dauerS),
            art: try c.decodeIfPresent(String.self, forKey: .art),
            fokus: try c.decodeIfPresent([String].self, forKey: .fokus) ?? [],
            bereiche: try c.decodeIfPresent([String].self, forKey: .bereiche) ?? [],
            equipment: try c.decodeIfPresent([String].self, forKey: .equipment) ?? [],
            bildPfad: try c.decodeIfPresent(String.self, forKey: .bildPfad),
            bildUrl: try c.decodeIfPresent(String.self, forKey: .bildUrl))
    }
}

/// Deckt FlowRunEingabe aus flows.ts (PUT /me/flow-runs/{id}).
struct FlowRunEingabe: Codable, Equatable, Sendable {
    let id: String
    let flowId: String
    /// ISO 8601, UTC.
    let startedAt: String
    let endedAt: String
    /// 1-basiert.
    let lastStep: Int
    /// "finished" | "aborted".
    let outcome: String
    /// Kamera-Messwerte; nil ohne jeden Messwert (der Schluessel fehlt dann im JSON).
    var schritte: [FlowRunSchritt]? = nil
}

/// Deckt FlowRunSchritt aus flows.ts: Messwert eines Schritts. Genau einer von
/// `wiederholungen`/`gehaltenS` ist gesetzt; ein Schritt ohne Messwert fehlt in der Liste.
/// Uebung, Katalogschluessel und Arbeitsdauer haelt der Server aus dem Flow fest.
struct FlowRunSchritt: Codable, Equatable, Sendable {
    /// 1-basiert, wie FlowSchritt.position.
    let position: Int
    let wiederholungen: Int?
    let gehaltenS: Int?
}
