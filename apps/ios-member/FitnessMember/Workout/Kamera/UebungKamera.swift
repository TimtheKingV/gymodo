import Foundation
import Koerperbild

/// Abbildung der Server-Felder `kamera` und `tempo` auf die Typen des
/// Pakets Koerperbild. Unbekannte Werte (ein neuerer Server) ergeben nil
/// statt eines Fehlers: die Uebung laeuft dann ohne Kamera.
extension BootstrapResponse.Exercise {
    /// Das normale Training: wie `kameravorgabe(imFlow: false)`.
    var kameravorgabe: Kameravorgabe? { kameravorgabe(imFlow: false) }

    /// nil bei Meter-Uebungen, ohne `kamera`, bei unbekanntem Profil, Signal
    /// oder unbekannter Seite sowie bei einem Kameraprofil ohne Signal. Fehlende
    /// Seite (null bei `ohne_kamera`) gilt als `.beide`.
    /// Ausserhalb des Flows (`imFlow: false`) zusaetzlich nil bei Sekunden-
    /// Uebungen, bei den Profilen `ganzkoerper_frontal` und `frontal_kopf`, bei der Seite `jede` und bei
    /// allen Signalen ausser den vier Gelenkwinkeln: `KameraSatzAblauf` bekommt
    /// nie ein Halte- oder Positionssignal. Im Flow (Spec 5.1a) gilt jedes
    /// bekannte Signal, auch an Sekunden-Uebungen (Plank, Mountain Climber).
    func kameravorgabe(imFlow: Bool) -> Kameravorgabe? {
        let umfangPasst = volumeKind == .reps || (imFlow && volumeKind == .seconds)
        guard umfangPasst, let kamera,
              tempophase(kamera.beginntMit) != nil,
              let profil = Kameraprofil(rawValue: kamera.profil),
              imFlow || (profil != .ganzkoerperFrontal && profil != .frontalKopf) else { return nil }
        var signal: Signal?
        if let roh = kamera.signal {
            guard let bekannt = Signal(rawValue: roh), imFlow || bekannt.istWinkel else { return nil }
            signal = bekannt
        }
        var seite = Seitenwahl.beide
        if let roh = kamera.seite {
            guard let bekannt = Seitenwahl(rawValue: roh), imFlow || bekannt != .jede else { return nil }
            seite = bekannt
        }
        return Kameravorgabe(profil: profil, signal: signal, seite: seite)
    }

    /// Das normale Training: wie `uebungstempo(imFlow: false)`.
    var uebungstempo: Uebungstempo? { uebungstempo(imFlow: false) }

    /// Nil ohne `kameravorgabe(imFlow:)`. Ohne `tempo` gilt der Standard; die
    /// Werte werden unveraendert uebergeben (Grenzen setzt die Sensorik).
    func uebungstempo(imFlow: Bool) -> Uebungstempo? {
        guard kameravorgabe(imFlow: imFlow) != nil, let kamera,
              let beginntMit = tempophase(kamera.beginntMit) else { return nil }
        guard let tempo else { return .standard(beginntMit: beginntMit) }
        return Uebungstempo(senken: tempo.senkenS, halten: tempo.haltenS, heben: tempo.hebenS, beginntMit: beginntMit)
    }

    /// Nur senken/heben: `Uebungstempo.init` bricht sonst per precondition ab.
    private func tempophase(_ roh: String) -> Tempophase? {
        guard let phase = Tempophase(rawValue: roh), phase == .senken || phase == .heben else { return nil }
        return phase
    }
}
