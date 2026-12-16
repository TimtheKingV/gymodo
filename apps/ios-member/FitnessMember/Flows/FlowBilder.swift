import Observation
import UIKit

/// Titelbilder der Flows: aus dem Speicher, sonst von der Platte, sonst ueber die signierte
/// Adresse. Schluessel ist der Speicherpfad (`bildPfad`), nie die Adresse -- sie traegt einen
/// Token, der nach 15 Minuten ablaeuft.
///
/// Die Regale bauen alle Karten auf einmal (bis zu 59), jede fragt beim Erscheinen. Darum
/// laufen nur wenige Downloads zugleich und das Dekodieren liegt neben dem Hauptakteur.
@MainActor @Observable
final class FlowBilder {
    private let ablage: Medienablage
    private let maxGleichzeitig: Int
    @ObservationIgnored private var speicher: [String: UIImage] = [:]
    @ObservationIgnored private var belegt = 0
    @ObservationIgnored private var wartende: [CheckedContinuation<Void, Never>] = []

    init(ablage: Medienablage = .flowBilder, maxGleichzeitig: Int = 4) {
        self.ablage = ablage
        self.maxGleichzeitig = maxGleichzeitig
    }

    /// Aus dem Speicher, sonst von der Platte, sonst ueber bildUrl; nil ohne Pfad oder bei Fehlschlag.
    func bild(fuer flow: Flow) async -> UIImage? {
        guard let pfad = flow.bildPfad else { return nil }
        if let bekannt = speicher[pfad] { return bekannt }

        // Ohne Quelle: nur nachsehen, was auf der Platte liegt -- ohne Platz in der Schlange.
        var datei = await ablage.datei(schluessel: pfad, quelle: nil)
        if datei == nil, let adresse = flow.bildUrl.flatMap(URL.init(string:)) {
            await platzBelegen()
            defer { platzFreigeben() }
            guard !Task.isCancelled else { return nil }
            datei = await ablage.datei(schluessel: pfad, quelle: Medienquelle(url: adresse, pfad: pfad))
        }
        guard let datei else { return nil }
        guard let bild = await Self.dekodieren(datei) else { return nil }
        speicher[pfad] = bild
        return bild
    }

    private func platzBelegen() async {
        if belegt < maxGleichzeitig {
            belegt += 1
        } else {
            // Der Platz geht beim Freigeben direkt an den Wartenden weiter.
            await withCheckedContinuation { wartende.append($0) }
        }
    }

    private func platzFreigeben() {
        if wartende.isEmpty {
            belegt -= 1
        } else {
            wartende.removeFirst().resume()
        }
    }

    /// Lesen und Dekodieren neben dem Hauptakteur; `preparingForDisplay` legt die Pixel schon
    /// dort an, damit das erste Zeichnen im Regal nicht ruckelt.
    private nonisolated static func dekodieren(_ datei: URL) async -> UIImage? {
        await Task.detached(priority: .utility) {
            guard let daten = try? Data(contentsOf: datei), let bild = UIImage(data: daten) else { return nil }
            return bild.preparingForDisplay() ?? bild
        }.value
    }
}
