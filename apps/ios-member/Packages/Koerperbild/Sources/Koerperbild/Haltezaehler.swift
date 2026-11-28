import Foundation

/// Misst, wie lange eine Haltung (Plank, Crunch-Halten) gehalten wird, als reine Zustandsmaschine.
/// Die Zeit laeuft von Bild zu Bild, solange die Haltung erkannt ist. Faellt die Erkennung aus (kein Skelett,
/// Schulter/Huefte/Knie unsicher), ruht die Zeit; kommt die Haltung innerhalb von `aussetzerToleranz` zurueck,
/// zaehlt die Luecke mit (kurzer Aussetzer), sonst nicht. Ist die Person dagegen sicher zu sehen und die
/// Haltung nicht erfuellt (abgelegt, Huefte hoch), endet die Haltung sofort: diese Luecke zaehlt nie mit.
/// Angehaltene Zeit (`anhalten` bis `fortsetzen`) zaehlt nie.
public struct Haltezaehler: Sendable {
    /// Kuerzere Luecken der Erkennung unterbrechen nicht.
    public static let aussetzerToleranz: TimeInterval = 1.0

    private let signal: Signal
    public private(set) var gehalten: TimeInterval = 0
    /// Zeit des letzten Bildes mit Haltung; nil vor dem ersten, nach sichtbarem Ablegen und nach dem Anhalten.
    private var letzteHaltung: TimeInterval?
    private var letzteZeit: TimeInterval?
    private var angehalten = false

    public init(signal: Signal) {
        precondition(signal.istHaltung, "Haltezaehler nur fuer Haltungs-Signale")
        self.signal = signal
    }

    /// true, solange die Haltung im letzten Bild erkannt war oder die Luecke noch unter der Toleranz liegt.
    public var inHaltung: Bool {
        guard !angehalten, let h = letzteHaltung, let t = letzteZeit else { return false }
        return t - h <= Self.aussetzerToleranz
    }

    public mutating func bild(t: TimeInterval, skelett: Skelett?) {
        guard !angehalten else { return }
        letzteZeit = t
        switch skelett?.haltungsbefund(signal) {
        case true?:
            if let h = letzteHaltung, t > h, t - h <= Self.aussetzerToleranz { gehalten += t - h }
            letzteHaltung = t
        case false?:
            letzteHaltung = nil
        case nil:
            break
        }
    }

    /// Ab hier bis `fortsetzen` werden Bilder verworfen.
    public mutating func anhalten(t: TimeInterval) {
        guard !angehalten else { return }
        angehalten = true
        letzteZeit = t
    }

    /// Die angehaltene Zeit wird nie ueberbrueckt: die Haltung muss im naechsten Bild neu erkannt werden.
    public mutating func fortsetzen(t: TimeInterval) {
        guard angehalten else { return }
        angehalten = false
        letzteHaltung = nil
        letzteZeit = t
    }
}

/// Messwert eines Flow-Schritts.
public enum FlowMesswert: Equatable, Sendable {
    case wiederholungen(Int)
    /// Abgerundet auf ganze Sekunden.
    case gehalten(sekunden: Int)
}

extension Skelett {
    /// Plank: Winkel Schulter-Huefte-Knie (Betrag) mindestens so gross.
    static let plankLinieMindest = 150.0
    /// Plank: Rumpf (Schulter -> Huefte) hoechstens so steil gegen die Waagerechte (Grad).
    static let plankRumpfHoechstens = 30.0
    /// Crunch-Halten: Hueftwinkel (Betrag) in diesem Bereich (Grad).
    static let crunchHuefte = 60.0...130.0
    /// Crunch-Halten: Schulter mindestens so viel hoeher als die Huefte, je Rumpflaenge dieser Seite.
    static let crunchSchulterHoch = 0.1

    /// Haltung erkannt, wenn sie auf mindestens einer Seite mit sicheren Punkten Schulter, Huefte, Knie gilt.
    /// Fuer andere Signale false.
    public func inHaltung(_ s: Signal) -> Bool { haltungsbefund(s) == true }

    /// true: in Haltung (eine Seite genuegt). false: mindestens eine Seite sicher zu sehen, keine in Haltung
    /// (sichtbar abgelegt). nil: keine Seite mit sicheren Punkten (Aussetzer der Erkennung) oder kein Haltungs-Signal.
    func haltungsbefund(_ s: Signal) -> Bool? {
        guard s.istHaltung else { return nil }
        let seiten = [Koerperseite.links, .rechts].compactMap { haltung(s, seite: $0) }
        guard !seiten.isEmpty else { return nil }
        return seiten.contains(true)
    }

    /// nil, wenn Schulter, Huefte oder Knie dieser Seite unsicher sind oder der Rumpf zu kurz ist.
    private func haltung(_ s: Signal, seite: Koerperseite) -> Bool? {
        let l = seite == .links
        guard let schulter = sicher(l ? .schulterL : .schulterR),
              let huefte = sicher(l ? .hueftL : .hueftR),
              let winkel = winkel(.huefte, seite: seite).map(abs) else { return nil }
        let dx = (schulter.x - huefte.x) * seitenverhaeltnis
        let dy = schulter.y - huefte.y
        let rumpf = hypot(dx, dy)
        guard rumpf >= Self.mindestBezug else { return nil }
        switch s {
        case .haltungPlank:
            let neigung = atan2(abs(dy), abs(dx)) * 180 / .pi
            return winkel >= Self.plankLinieMindest && neigung <= Self.plankRumpfHoechstens
        case .haltungCrunch:
            // y waechst nach unten: hoeher heisst kleineres y.
            return Self.crunchHuefte.contains(winkel) && huefte.y - schulter.y >= Self.crunchSchulterHoch * rumpf
        default:
            return false
        }
    }
}
