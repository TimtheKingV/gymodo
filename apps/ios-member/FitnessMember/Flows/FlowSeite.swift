import Foundation

/// Was der Hauptbereich der Phase zeigt.
enum FlowFlaeche: Equatable {
    /// Livebild, Zahl und Welle.
    case kameraZaehlt(KameraStart)
    /// Livebild, kleines Video.
    case kameraBild(exerciseId: String)
    /// Video ueber den ganzen Bildschirm.
    case video(exerciseId: String)
    case ring
}

/// Die Seite einer Phase, aus dem Zustand abgeleitet: reine Werte, ohne Kamera und Uhr.
struct FlowSeite: Equatable {
    let schrittIndex: Int
    let flaeche: FlowFlaeche
    /// "PAUSE" oder "START"; nil in der Arbeitsphase.
    let pille: String?
    /// "3 / 20"; nur in der Arbeitsphase.
    let zaehler: String?
    let restS: Int
    /// 0...1, Anteil der Restzeit an der Phasendauer.
    let anteil: Double
    let name: String
    /// Pause und Countdown: "ALS NÄCHSTES" ueber dem Namen.
    let alsNaechstes: Bool
    /// Nur Pause/Countdown vor einem Zaehlschritt mit Kamera.
    let blickzeile: String?
}

/// Reine Entscheidungen, was jede Phase des Flow-Laufs zeigt.
enum FlowSeitenPlan {
    /// `ansichten` sind die Ansichten mit Kamera; `mitKamera` sagt, ob die Kamera gerade zaehlt.
    /// Nil im Zustand `fertig`, ohne Schritte oder wenn `ansichten` nicht zu `schritte` passt.
    static func seite(zustand: FlowZustand, schritte: [FlowSchritt], ansichten: [FlowSchrittAnsicht],
                      mitKamera: Bool) -> FlowSeite? {
        guard !schritte.isEmpty, ansichten.count == schritte.count else { return nil }
        let letzter = schritte.count - 1
        switch zustand {
        case .countdown(let rest):
            return vorschau(index: 0, pille: "START", rest: rest, dauer: FlowAblauf.countdownS,
                            schritte: schritte, ansichten: ansichten, mitKamera: mitKamera)
        case .pause(let naechster, let rest):
            let i = max(0, min(naechster, letzter))
            let davor = schritte[max(0, i - 1)]
            return vorschau(index: i, pille: "PAUSE", rest: rest, dauer: davor.restS,
                            schritte: schritte, ansichten: ansichten, mitKamera: mitKamera)
        case .arbeit(let index, let rest):
            let i = max(0, min(index, letzter))
            let schritt = schritte[i]
            let flaeche: FlowFlaeche = switch ansichten[i] {
            case .kamera(let start): mitKamera ? .kameraZaehlt(start) : .video(exerciseId: start.exerciseId)
            case .video(let id): mitKamera ? .kameraBild(exerciseId: id) : .video(exerciseId: id)
            case .ring: .ring
            }
            return FlowSeite(schrittIndex: i, flaeche: flaeche, pille: nil, zaehler: "\(i + 1) / \(schritte.count)",
                             restS: rest, anteil: anteil(rest: rest, dauer: schritt.workS), name: schritt.name,
                             alsNaechstes: false, blickzeile: nil)
        case .fertig:
            return nil
        }
    }

    /// Countdown und Pause zeigen den kommenden Schritt als Video (oder Ring), nie die Kamera.
    private static func vorschau(index i: Int, pille: String, rest: Int, dauer: Int, schritte: [FlowSchritt],
                                 ansichten: [FlowSchrittAnsicht], mitKamera: Bool) -> FlowSeite {
        let flaeche: FlowFlaeche
        var blickzeile: String?
        switch ansichten[i] {
        case .kamera(let start):
            flaeche = .video(exerciseId: start.exerciseId)
            if mitKamera { blickzeile = start.vorgabe.profil.blickzeile }
        case .video(let id): flaeche = .video(exerciseId: id)
        case .ring: flaeche = .ring
        }
        return FlowSeite(schrittIndex: i, flaeche: flaeche, pille: pille, zaehler: nil, restS: rest,
                         anteil: anteil(rest: rest, dauer: dauer), name: schritte[i].name, alsNaechstes: true,
                         blickzeile: blickzeile)
    }

    private static func anteil(rest: Int, dauer: Int) -> Double {
        guard dauer > 0 else { return 0 }
        return min(1, max(0, Double(rest) / Double(dauer)))
    }
}
