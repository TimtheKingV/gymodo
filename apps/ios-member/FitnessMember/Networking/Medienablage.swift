import CryptoKit
import Foundation

/// Uebungsvideos und Geraetefotos als Dateien in Caches (Testnotiz
/// 11.10., #1; Fotos seit #14 der Sitzung 12:10). Eine Instanz je Art,
/// jede mit eigenem Ordner.
///
/// Nicht URLCache: die signierte URL traegt einen Token, der nach 15
/// Minuten ablaeuft und bei jedem Abruf ein anderer ist -- ein Cache nach
/// URL traefe nie wieder. Schluessel ist deshalb der Speicherpfad. Und
/// eine Schleife, die nach dem ersten Laden auf der Platte liegt, laeuft
/// auch im Keller ohne Empfang weiter.
///
/// Die Dateien sind klein (Katalog: ca. 30 KB je Uebung) -- kein Aufraeumen
/// noetig, Caches darf das System selbst leeren.
actor Medienablage {
    /// Die Geraetefotos der Liste, der Geraeteseite und der Einweisung.
    /// Geteilt, weil alle drei dieselben Fotos zeigen.
    static let fotos = Medienablage(
        ordner: FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("geraetefotos", isDirectory: true),
        endung: "bild")

    /// Die Titelbilder der Flows. Schluessel ist der Speicherpfad des Bildes.
    static let flowBilder = Medienablage(
        ordner: FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("flowbilder", isDirectory: true),
        endung: "jpg")

    typealias Laden = @Sendable (URL) async -> Data?

    private let ordner: URL
    private let laden: Laden
    private let endung: String
    /// Schluessel (Uebung, Modell) -> Dateiname der zuletzt abgelegten Fassung. Liegt neben den
    /// Dateien auf der Platte: nach einem Neustart ohne Netz kennt der
    /// Vorrat keine Quellen, die Datei soll trotzdem laufen.
    private var index: [String: String]
    /// Laufende Downloads je Datei -- zwei Zeilen derselben Uebung (Liste
    /// und Blockzeile) sollen nicht zweimal laden. Gleiche Begruendung wie
    /// `laufend` im VorschauLader.
    private var laufend: [String: Task<URL?, Never>] = [:]

    init(ordner: URL = Medienablage.standardOrdner, endung: String = "mp4",
         laden: @escaping Laden = Medienablage.netz) {
        self.ordner = ordner
        self.endung = endung
        self.laden = laden
        let gelesen = try? Data(contentsOf: ordner.appendingPathComponent("index.json"))
        self.index = gelesen.flatMap { try? JSONDecoder().decode([String: String].self, from: $0) } ?? [:]
    }

    static var standardOrdner: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("uebungsvideos", isDirectory: true)
    }

    // Ephemeral aus demselben Grund wie im VorschauLader: eine Antwort im
    // URLCache traefe mit der naechsten Signatur nie wieder. EINE Session
    // statt einer je Download, und 20 s statt 60 s: im Keller soll ein
    // haengender Download die Kachel nicht eine Minute blockieren
    // (Offline-Spec 2).
    static let netzSession: URLSession = {
        let konfiguration = URLSessionConfiguration.ephemeral
        konfiguration.timeoutIntervalForRequest = 20
        return URLSession(configuration: konfiguration)
    }()

    static let netz: Laden = { url in
        guard let (daten, antwort) = try? await netzSession.data(from: url),
              (antwort as? HTTPURLResponse)?.statusCode == 200
        else { return nil }
        return daten
    }

    /// Die lokale Datei fuer die Uebung. Mit Quelle wird sie bei Bedarf
    /// geladen, ohne Quelle nur die zuletzt abgelegte gesucht.
    func datei(schluessel: String, quelle: Medienquelle?) async -> URL? {
        guard let quelle else {
            return index[schluessel].map(ziel).flatMap(vorhanden)
        }
        let name = Self.dateiname(quelle.pfad, endung: endung)
        let datei: URL?
        if let fertig = vorhanden(ziel(name)) {
            datei = fertig
        } else if let download = laufend[name] {
            datei = await download.value
        } else {
            // Ohne await zwischen Anlegen und Eintragen: eine gleichzeitige
            // zweite Anfrage sieht den Download garantiert.
            let download = Task<URL?, Never> { [laden, ordner] in
                guard let daten = await laden(quelle.url) else { return nil }
                let ziel = ordner.appendingPathComponent(name)
                do {
                    try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
                    try daten.write(to: ziel, options: .atomic)
                    return ziel
                } catch {
                    return nil
                }
            }
            laufend[name] = download
            datei = await download.value
            laufend[name] = nil
        }
        if datei != nil, index[schluessel] != name {
            index[schluessel] = name
            speichereIndex()
        }
        return datei
    }

    private func ziel(_ name: String) -> URL {
        ordner.appendingPathComponent(name)
    }

    private func vorhanden(_ url: URL) -> URL? {
        FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    private func speichereIndex() {
        guard let daten = try? JSONEncoder().encode(index) else { return }
        try? FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
        try? daten.write(to: ordner.appendingPathComponent("index.json"), options: .atomic)
    }

    /// Der Pfad enthaelt Schraegstriche und Studio-IDs -- als Dateiname
    /// taugt nur sein Hash.
    private static func dateiname(_ pfad: String, endung: String) -> String {
        SHA256.hash(data: Data(pfad.utf8)).map { String(format: "%02x", $0) }.joined() + "." + endung
    }
}
