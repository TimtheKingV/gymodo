import Foundation
import Koerperbild

/// Nimmt die Gelenkpunkte jedes Kamera-Schritts eines Flows mit (Debug-Mitschnitt), damit ein Geraetetest
/// ohne Bildschirmaufnahme nachgerechnet werden kann. `FlowKameraModell` ruft das nur, wenn ein Mitschnitt
/// gesetzt ist; gebaut wird er nur im Debug-Build. Nichts hier darf den Flow aufhalten oder etwas werfen.
@MainActor protocol FlowMitschnitt: AnyObject {
    /// Ein Bild, das der vorbereitete Zaehler eines kommenden Schritts im Vorlauf sieht.
    func vorlaufBild(schritt: Int, start: KameraStart, t: TimeInterval, skelett: Skelett?)
    /// Die Arbeitsphase beginnt (`FlowZaehler.start` bei `t`).
    func schrittBegonnen(schritt: Int, start: KameraStart, t: TimeInterval)
    /// Ein Bild an den Zaehler des laufenden Schritts, auch die leeren des Leerlaufs.
    func bild(t: TimeInterval, skelett: Skelett?)
    /// Der Stand, den die App jetzt zeigt (nil: noch kein Bild im Schritt). Schreibt die Datei; kommen danach
    /// weitere Bilder desselben Schritts (Rueckkehr aus dem Hintergrund), schreibt der naechste Aufruf sie neu.
    func schrittBeendet(messwert: FlowMesswert?)
}

#if DEBUG
import os

/// Schreibt je Kamera-Schritt eine Datei
/// `<wurzel>/<yyyy-MM-dd-HHmm>/<NN>-<key>.mitschnitt.json` (`Skelettmitschnitt`, NN = Schritt ab 01).
/// Der Zeitstempel-Ordner gilt fuer einen Flow-Lauf (eine Instanz). Fehler landen nur im Log.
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

    private let ordner: URL
    private var laufend: Laufend?

    init(wurzel: URL = FlowMitschnittDateien.standardWurzel, jetzt: Date = Date()) {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd-HHmm"
        ordner = wurzel.appendingPathComponent(format.string(from: jetzt))
    }

    /// Katalogschluessel der Uebung: der der Abspielquelle (Testprofile), sonst ueber den Namen aus der
    /// Flow-Zuordnung bzw. den Testprofilen, sonst die Uebungs-ID.
    static func key(_ start: KameraStart) -> String {
        start.katalogKey ?? KameraTestprofile.flowKatalogKey(name: start.name)
            ?? KameraTestprofile.katalogKey(name: start.name) ?? start.exerciseId
    }

    func vorlaufBild(schritt: Int, start: KameraStart, t: TimeInterval, skelett: Skelett?) {
        oeffnen(schritt: schritt, start: start)
        laufend?.mitschnitt.bilder.append(.init(t: t, skelett: skelett))
        laufend?.ungeschrieben = true
    }

    func schrittBegonnen(schritt: Int, start: KameraStart, t: TimeInterval) {
        if let l = laufend, l.schritt == schritt, l.mitschnitt.start == nil {
            let m = l.mitschnitt
            laufend?.mitschnitt = Skelettmitschnitt(key: m.key, vorgabe: m.vorgabe, tempo: m.tempo, start: t,
                                                    bilder: m.bilder, ergebnis: m.ergebnis)
        } else if laufend?.schritt != schritt {
            oeffnen(schritt: schritt, start: start, beginn: t)
        }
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
    private func oeffnen(schritt: Int, start: KameraStart, beginn: TimeInterval? = nil) {
        guard laufend?.schritt != schritt else { return }
        schreiben()
        laufend = Laufend(schritt: schritt,
                          mitschnitt: Skelettmitschnitt(key: Self.key(start), vorgabe: start.vorgabe, tempo: start.tempo,
                                                        start: beginn, bilder: [], ergebnis: nil),
                          ungeschrieben: true)
    }

    private func schreiben() {
        guard let l = laufend, l.ungeschrieben else { return }
        laufend?.ungeschrieben = false
        let name = String(format: "%02d-", l.schritt + 1) + Self.dateiname(l.mitschnitt.key) + ".mitschnitt.json"
        do {
            try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
            try l.mitschnitt.daten().write(to: ordner.appendingPathComponent(name), options: .atomic)
        } catch {
            Self.log.error("Flow-Mitschnitt \(name, privacy: .public) nicht geschrieben: \(error.localizedDescription, privacy: .public)")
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
