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
    /// Laufende Ladevorgaenge je Pfad: zwei Karten desselben Flows laden und dekodieren einmal.
    /// Gemerkt wird auch die Adresse, mit der der Vorgang gestartet wurde.
    @ObservationIgnored private var laufend: [String: Laufend] = [:]

    private struct Laufend {
        let adresse: String?
        let aufgabe: Task<UIImage?, Never>
    }
    @ObservationIgnored private var speicherWarnung: Beobachter?
    @ObservationIgnored private var belegt = 0
    @ObservationIgnored private var wartende: [CheckedContinuation<Void, Never>] = []

    init(ablage: Medienablage = .flowBilder, maxGleichzeitig: Int = 4) {
        self.ablage = ablage
        self.maxGleichzeitig = maxGleichzeitig
        // Die Platte haelt die Dateien; neu dekodieren ist billig.
        speicherWarnung = Beobachter(UIApplication.didReceiveMemoryWarningNotification) { [weak self] in
            MainActor.assumeIsolated { self?.speicher.removeAll() }
        }
    }

    /// Haelt die Anmeldung beim NotificationCenter und meldet sie beim Freigeben ab.
    private final class Beobachter: @unchecked Sendable {
        private let token: any NSObjectProtocol
        init(_ name: Notification.Name, aktion: @escaping @Sendable () -> Void) {
            token = NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in aktion() }
        }
        deinit { NotificationCenter.default.removeObserver(token) }
    }

    /// Kante des quadratischen Bildes in Pixeln: die Regalkarte zeigt es mit 150 pt bei 3x
    /// (die Listenform nur mit 96 pt, wird also nicht hochgezogen).
    nonisolated static let kantePixel = 450

    /// Aus dem Speicher, sonst von der Platte, sonst ueber bildUrl; nil ohne Pfad oder bei Fehlschlag.
    func bild(fuer flow: Flow) async -> UIImage? {
        await bild(fuer: flow, nachladen: true)
    }

    /// `nachladen`: darf nach einem Fehlschlag des mitgenutzten Vorgangs einmal selbst laden.
    private func bild(fuer flow: Flow, nachladen: Bool) async -> UIImage? {
        guard let pfad = flow.bildPfad else { return nil }
        if let bekannt = speicher[pfad] { return bekannt }
        if let laeuft = laufend[pfad] {
            let ergebnis = await laeuft.aufgabe.value
            if let ergebnis { return ergebnis }
            // Der mitgenutzte Vorgang lief mit einer anderen (etwa abgelaufenen) Adresse und
            // scheiterte: mit der eigenen neuen Adresse einmal selbst laden.
            guard nachladen, let eigene = flow.bildUrl, eigene != laeuft.adresse else { return nil }
            if laufend[pfad]?.aufgabe == laeuft.aufgabe { laufend[pfad] = nil }
            return await bild(fuer: flow, nachladen: false)
        }
        // Anlegen und Eintragen ohne await dazwischen: eine zweite Karte sieht den Eintrag sicher.
        let aufgabe = Task { await laden(flow: flow, pfad: pfad) }
        laufend[pfad] = Laufend(adresse: flow.bildUrl, aufgabe: aufgabe)
        let ergebnis = await aufgabe.value
        // Auch ein Fehlschlag wird ausgetragen, damit ein spaeterer Versuch neu laedt --
        // aber nur der eigene Eintrag, ein Nachladen darf schon einen neuen angelegt haben.
        if laufend[pfad]?.aufgabe == aufgabe { laufend[pfad] = nil }
        if let ergebnis { speicher[pfad] = ergebnis }
        return ergebnis
    }

    private func laden(flow: Flow, pfad: String) async -> UIImage? {
        // Ohne Quelle: nur nachsehen, was auf der Platte liegt -- ohne Platz in der Schlange.
        var datei = await ablage.datei(schluessel: pfad, quelle: nil)
        if datei == nil, let adresse = flow.bildUrl.flatMap(URL.init(string:)) {
            await platzBelegen()
            defer { platzFreigeben() }
            guard !Task.isCancelled else { return nil }
            datei = await ablage.datei(schluessel: pfad, quelle: Medienquelle(url: adresse, pfad: pfad))
        }
        guard let datei else { return nil }
        return await Self.dekodieren(datei)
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

    /// Lesen und Dekodieren neben dem Hauptakteur, gleich auf Kartengroesse verkleinert
    /// (`Vorschau.verkleinert` legt die Pixel schon dort an, das erste Zeichnen ruckelt nicht).
    private nonisolated static func dekodieren(_ datei: URL) async -> UIImage? {
        await Task.detached(priority: .utility) {
            guard let daten = try? Data(contentsOf: datei),
                  let verkleinert = Vorschau.verkleinert(daten, kantePixel: Self.kantePixel) else { return nil }
            return UIImage(cgImage: verkleinert)
        }.value
    }
}
