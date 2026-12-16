import AVFoundation
import Observation
import UIKit

/// Kleine Standbilder der Uebungen fuer die Schrittliste eines Flows. Uebungen haben kein
/// eigenes Bild, nur ein Video: das Bild ist ein Standbild aus dessen Mitte, einmal erzeugt
/// und in Caches abgelegt.
///
/// Der Dateiname haengt an der Videodatei, nicht an der Uebung: ein neues Video ergibt ein
/// neues Bild.
@MainActor @Observable
final class SchrittBilder {
    typealias Standbild = @Sendable (URL) async -> UIImage?

    @ObservationIgnored private let ordner: URL
    @ObservationIgnored private let standbild: Standbild
    @ObservationIgnored private var speicher: [String: UIImage] = [:]
    /// Laufende Vorgaenge je Uebung: ein Zirkel nennt dieselbe Uebung mehrfach.
    @ObservationIgnored private var laufend: [String: Task<UIImage?, Never>] = [:]

    /// Kante in Pixeln: die Zeile zeigt 48 pt bei 3x, mit etwas Luft.
    nonisolated static let kantePixel = 192

    init(ordner: URL = SchrittBilder.standardOrdner, standbild: @escaping Standbild = SchrittBilder.ausVideo) {
        self.ordner = ordner
        self.standbild = standbild
    }

    nonisolated static var standardOrdner: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("schrittbilder", isDirectory: true)
    }

    func bild(exerciseId: String, videos: UebungsVideoVorrat) async -> UIImage? {
        await bild(exerciseId: exerciseId) { await videos.datei(exerciseId: exerciseId) }
    }

    /// `video` liefert die lokale Videodatei der Uebung (laedt sie bei Bedarf); nil ohne Video.
    func bild(exerciseId: String, video: @escaping @MainActor () async -> URL?) async -> UIImage? {
        if let bekannt = speicher[exerciseId] { return bekannt }
        if let laeuft = laufend[exerciseId] { return await laeuft.value }
        // Anlegen und Eintragen ohne await dazwischen: eine zweite Zeile sieht den Eintrag sicher.
        let aufgabe = Task { [ordner, standbild] () -> UIImage? in
            guard let datei = await video() else { return nil }
            return await Self.holen(video: datei, ordner: ordner, standbild: standbild)
        }
        laufend[exerciseId] = aufgabe
        let ergebnis = await aufgabe.value
        // Ein Fehlschlag wird nicht gemerkt: der naechste Besuch versucht es neu.
        laufend[exerciseId] = nil
        if let ergebnis { speicher[exerciseId] = ergebnis }
        return ergebnis
    }

    /// Von der Platte, sonst aus dem Video erzeugen und ablegen. Neben dem Hauptakteur.
    private nonisolated static func holen(video: URL, ordner: URL, standbild: @escaping Standbild) async -> UIImage? {
        let ziel = ordner.appendingPathComponent(video.deletingPathExtension().lastPathComponent + ".jpg")
        let abgelegt = await Task.detached(priority: .utility) { () -> UIImage? in
            guard let daten = try? Data(contentsOf: ziel),
                  let bild = Vorschau.verkleinert(daten, kantePixel: kantePixel) else { return nil }
            return UIImage(cgImage: bild)
        }.value
        if let abgelegt { return abgelegt }
        guard let neu = await standbild(video) else { return nil }
        await Task.detached(priority: .utility) {
            try? FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
            try? neu.jpegData(compressionQuality: 0.8)?.write(to: ziel, options: .atomic)
        }.value
        return neu
    }

    /// Standbild aus der Mitte des Videos, aufrecht und hoechstens doppelt so gross wie die Kante
    /// (die kurze Seite fuellt das Quadrat, auch bei Hoch- oder Querformat).
    static let ausVideo: Standbild = { datei in
        let asset = AVURLAsset(url: datei)
        guard let dauer = try? await asset.load(.duration) else { return nil }
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        // Genau die Mitte: ohne das springt der Generator zum naechsten Schluesselbild,
        // bei den kurzen Schleifen meist das erste Bild (die Ausgangsstellung).
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        generator.maximumSize = CGSize(width: kantePixel * 2, height: kantePixel * 2)
        let mitte = CMTimeMultiplyByFloat64(dauer, multiplier: 0.5)
        guard let bild = try? await generator.image(at: mitte).image else { return nil }
        return UIImage(cgImage: bild)
    }
}
