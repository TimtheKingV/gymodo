import Foundation
import Koerperbild

/// Nimmt die Gelenkpunkte jedes Schritts mit Kamera eines Flows mit (auch der Uhr-Schritte, in denen sie nur das Bild zeigt) (Debug-Mitschnitt), damit ein Geraetetest
/// ohne Bildschirmaufnahme nachgerechnet werden kann. `FlowKameraModell` ruft das nur, wenn ein Mitschnitt
/// gesetzt ist; gebaut wird er nur im Debug-Build. Nichts hier darf den Flow aufhalten oder etwas werfen.
@MainActor protocol FlowMitschnitt: AnyObject {
    /// Ein Bild im Vorlauf eines kommenden Schritts. `zaehlt` false: Uhr-Schritt, `start.vorgabe` ist nur die
    /// Aufstell-Vorgabe.
    func vorlaufBild(schritt: Int, start: KameraStart, t: TimeInterval, skelett: Skelett?, zaehlt: Bool)
    /// Die Arbeitsphase beginnt (bei Zaehlschritten `FlowZaehler.start` bei `t`).
    func schrittBegonnen(schritt: Int, start: KameraStart, t: TimeInterval, zaehlt: Bool)
    /// Der Flow haelt an bzw. laeuft weiter (`FlowZaehler.anhalten`/`fortsetzen` bei `t`).
    func angehalten(t: TimeInterval)
    func fortgesetzt(t: TimeInterval)
    /// Ein Bild an den Zaehler des laufenden Schritts, auch die leeren des Leerlaufs.
    func bild(t: TimeInterval, skelett: Skelett?)
    /// Der Stand, den die App jetzt zeigt (nil: noch kein Bild im Schritt oder nur Vorlauf). Schreibt die Datei; kommen danach
    /// weitere Bilder desselben Schritts (Rueckkehr aus dem Hintergrund), schreibt der naechste Aufruf sie neu.
    func schrittBeendet(messwert: FlowMesswert?)
}

#if DEBUG
import os

/// Schreibt je Kamera-Schritt eine Datei
/// `<wurzel>/<yyyy-MM-dd-HHmmss>/<NN>-<key>.mitschnitt.json` (`Skelettmitschnitt`, NN = Schritt ab 01).
/// Der Zeitstempel-Ordner gilt fuer einen Flow-Lauf (eine Instanz); gibt es ihn schon (zweiter Lauf in derselben
/// Sekunde), bekommt der Lauf `-2`, `-3`, ... angehaengt. Fehler landen nur im Log.
@MainActor
final class FlowMitschnittDateien: FlowMitschnitt {
    private static let log = Logger(subsystem: "de.gymtaro.member", category: "flow")

    /// Unter `Documents`, damit die Dateien-App sie zeigt (`UIFileSharingEnabled` im Debug-Build).
    static var standardWurzel: URL { URL.documentsDirectory.appendingPathComponent("Flowaufnahmen") }

    private struct Laufend {
        let schritt: Int
        var mitschnitt: Skelettmitschnitt
        /// Seit dem letzten Schreiben kamen neue Bilder oder ein neuer Stand.
        var ungeschrieben: Bool
    }

    private let wurzel: URL
    private let stempel: String
    /// Beim ersten Schreiben gewaehlt, damit kein anderer Lauf ueberschrieben wird.
    private var ordner: URL?
    private var laufend: Laufend?

    init(wurzel: URL = FlowMitschnittDateien.standardWurzel, jetzt: Date = Date()) {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd-HHmmss"
        self.wurzel = wurzel
        stempel = format.string(from: jetzt)
    }

    /// Katalogschluessel der Uebung: der der Abspielquelle (Testprofile), sonst ueber den Namen aus der
    /// Flow-Zuordnung bzw. den Testprofilen, sonst die Uebungs-ID.
    static func key(_ start: KameraStart) -> String {
        start.katalogKey ?? KameraTestprofile.flowKatalogKey(name: start.name)
            ?? KameraTestprofile.katalogKey(name: start.name) ?? start.exerciseId
    }

    func vorlaufBild(schritt: Int, start: KameraStart, t: TimeInterval, skelett: Skelett?, zaehlt: Bool) {
        oeffnen(schritt: schritt, start: start, zaehlt: zaehlt)
        laufend?.mitschnitt.bilder.append(.init(t: t, skelett: skelett))
        laufend?.ungeschrieben = true
    }

    func schrittBegonnen(schritt: Int, start: KameraStart, t: TimeInterval, zaehlt: Bool) {
        oeffnen(schritt: schritt, start: start, zaehlt: zaehlt)
        guard let m = laufend?.mitschnitt, m.start == nil else { return }
        laufend?.mitschnitt = Skelettmitschnitt(key: m.key, vorgabe: m.vorgabe, tempo: m.tempo, start: t,
                                                bilder: m.bilder, ergebnis: m.ergebnis, marken: m.marken,
                                                zaehlt: m.zaehlt)
        marke(.start, t: t)
    }

    func angehalten(t: TimeInterval) { marke(.anhalten, t: t) }
    func fortgesetzt(t: TimeInterval) { marke(.fortsetzen, t: t) }

    private func marke(_ art: Skelettmitschnitt.Marke.Art, t: TimeInterval) {
        guard let n = laufend?.mitschnitt.bilder.count else { return }
        laufend?.mitschnitt.marken.append(.init(art: art, t: t, nachBildern: n))
        laufend?.ungeschrieben = true
    }

    func bild(t: TimeInterval, skelett: Skelett?) {
        guard laufend != nil else { return }
        laufend?.mitschnitt.bilder.append(.init(t: t, skelett: skelett))
        laufend?.ungeschrieben = true
    }

    func schrittBeendet(messwert: FlowMesswert?) {
        guard var l = laufend else { return }
        l.mitschnitt.ergebnis = messwert
        l.ungeschrieben = true
        laufend = l
        schreiben()
    }

    /// Ein anderer Schritt beginnt: den bisherigen (z. B. nur Vorlauf) noch schreiben, dann neu anfangen.
    private func oeffnen(schritt: Int, start: KameraStart, zaehlt: Bool) {
        guard laufend?.schritt != schritt else { return }
        schreiben()
        laufend = Laufend(schritt: schritt,
                          mitschnitt: Skelettmitschnitt(key: Self.key(start), vorgabe: start.vorgabe, tempo: start.tempo,
                                                        start: nil, bilder: [], ergebnis: nil, zaehlt: zaehlt),
                          ungeschrieben: true)
    }

    private func schreiben() {
        guard let l = laufend, l.ungeschrieben else { return }
        laufend?.ungeschrieben = false
        let name = String(format: "%02d-", l.schritt + 1) + Self.dateiname(l.mitschnitt.key) + ".mitschnitt.json"
        do {
            let ordner = try ordnerAnlegen()
            try l.mitschnitt.daten().write(to: ordner.appendingPathComponent(name), options: .atomic)
        } catch {
            Self.log.error("Flow-Mitschnitt \(name, privacy: .public) nicht geschrieben: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func ordnerAnlegen() throws -> URL {
        if let ordner { return ordner }
        let fm = FileManager.default
        try fm.createDirectory(at: wurzel, withIntermediateDirectories: true)
        var nummer = 1
        while true {
            let name = nummer == 1 ? stempel : "\(stempel)-\(nummer)"
            let kandidat = wurzel.appendingPathComponent(name)
            if !fm.fileExists(atPath: kandidat.path) {
                try fm.createDirectory(at: kandidat, withIntermediateDirectories: false)
                ordner = kandidat
                return kandidat
            }
            nummer += 1
        }
    }

    /// Nur Buchstaben, Ziffern, `_` und `-` im Dateinamen.
    private static func dateiname(_ key: String) -> String {
        let erlaubt = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "_-"))
        let teile = key.unicodeScalars.map { erlaubt.contains($0) ? String($0) : "_" }
        return teile.isEmpty ? "uebung" : teile.joined()
    }
}
#endif
