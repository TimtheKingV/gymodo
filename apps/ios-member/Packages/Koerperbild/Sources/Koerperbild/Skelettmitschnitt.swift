import Foundation

/// Die Gelenkpunkte eines Kamera-Schritts im Flow, wie die App sie gesehen hat (Debug-Mitschnitt, keine Bilder),
/// mit Vorgabe, Tempo, Startzeit und dem angezeigten Ergebnis. `nachzaehlen()` spielt die Bilder durch einen
/// neuen `FlowZaehler`, damit ein Geraetetest ohne Bildschirmaufnahme nachgerechnet werden kann.
///
/// JSON wie `Skelettfolge` (Gelenkname -> [x, y, sicherheit], vier Nachkommastellen, Schluessel sortiert),
/// dazu je Bild `t` (Sekunden auf der Flow-Uhr der App, ebenfalls vier Nachkommastellen). Das Seitenverhaeltnis
/// steht einmal oben und gilt fuer alle Bilder (eine Kamera je Schritt).
/// Anhalten und Fortsetzen des Flows stehen nicht im Mitschnitt; in angehaltener Zeit kamen keine Bilder.
public struct Skelettmitschnitt: Sendable, Equatable {
    public struct Bild: Sendable, Equatable {
        public let t: TimeInterval
        public let skelett: Skelett?
        public init(t: TimeInterval, skelett: Skelett?) {
            self.t = t
            self.skelett = skelett
        }
    }

    /// Katalogschluessel der Uebung.
    public let key: String
    public let vorgabe: Kameravorgabe
    public let tempo: Uebungstempo
    /// `t` von `FlowZaehler.start`; nil = der Schritt hat nie begonnen (nur Vorlauf).
    public let start: TimeInterval?
    /// Inklusive Vorlauf, aufsteigend nach `t`.
    public var bilder: [Bild]
    /// Was die App angezeigt hat; nil = nichts gemessen (keine Bilder im Schritt).
    public var ergebnis: FlowMesswert?

    public init(key: String, vorgabe: Kameravorgabe, tempo: Uebungstempo, start: TimeInterval?,
                bilder: [Bild], ergebnis: FlowMesswert?) {
        self.key = key
        self.vorgabe = vorgabe
        self.tempo = tempo
        self.start = start
        self.bilder = bilder
        self.ergebnis = ergebnis
    }

    /// Spielt `bilder` durch einen neuen `FlowZaehler`; `start` faellt zwischen das letzte Bild davor und das
    /// erste ab `start`. Ohne `start` wird nichts gezaehlt (Messwert 0).
    public func nachzaehlen() -> FlowMesswert {
        var z = FlowZaehler(vorgabe: vorgabe, tempo: tempo)
        guard let start else { return z.messwert }
        var begonnen = false
        for bild in bilder {
            if !begonnen, bild.t >= start {
                z.start(t: start)
                begonnen = true
            }
            z.bild(t: bild.t, skelett: bild.skelett)
        }
        if !begonnen { z.start(t: start) }
        return z.messwert
    }

    // MARK: Datei

    private struct Datei: Codable {
        struct Vorgabe: Codable { var profil: String; var signal: String?; var seite: String }
        struct Tempo: Codable { var senken: Double; var halten: Double; var heben: Double; var beginntMit: String }
        struct Messwert: Codable { var wiederholungen: Int?; var gehalten: Int? }
        struct Eintrag: Codable { var t: Double; var punkte: [String: [Double]]? }

        var key: String
        var vorgabe: Vorgabe
        var tempo: Tempo
        var start: Double?
        var ergebnis: Messwert?
        var seitenverhaeltnis: Double
        var bilder: [Eintrag]
    }

    private static func gerundet(_ z: Double) -> Double { (z * 10_000).rounded() / 10_000 }

    private static func kaputt(_ text: String) -> DecodingError {
        DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: text))
    }

    /// Liest den Mitschnitt; unbekannte Gelenknamen werden uebergangen.
    public init(daten: Data) throws {
        let datei = try JSONDecoder().decode(Datei.self, from: daten)
        guard let profil = Kameraprofil(rawValue: datei.vorgabe.profil),
              let seite = Seitenwahl(rawValue: datei.vorgabe.seite) else {
            throw Self.kaputt("Vorgabe unbekannt: \(datei.vorgabe.profil)/\(datei.vorgabe.seite)")
        }
        var signal: Signal?
        if let name = datei.vorgabe.signal {
            guard let s = Signal(rawValue: name) else { throw Self.kaputt("Signal unbekannt: \(name)") }
            signal = s
        }
        guard let vorgabe = Kameravorgabe(profil: profil, signal: signal, seite: seite) else {
            throw Self.kaputt("Vorgabe ungueltig")
        }
        guard let beginntMit = Tempophase(rawValue: datei.tempo.beginntMit),
              beginntMit == .senken || beginntMit == .heben else {
            throw Self.kaputt("Tempo beginntMit: \(datei.tempo.beginntMit)")
        }
        let tempo = Uebungstempo(senken: datei.tempo.senken, halten: datei.tempo.halten,
                                 heben: datei.tempo.heben, beginntMit: beginntMit)
        var ergebnis: FlowMesswert?
        if let m = datei.ergebnis {
            if let w = m.wiederholungen { ergebnis = .wiederholungen(w) }
            else if let s = m.gehalten { ergebnis = .gehalten(sekunden: s) }
        }
        var bilder: [Bild] = []
        for eintrag in datei.bilder {
            guard let roh = eintrag.punkte else { bilder.append(Bild(t: eintrag.t, skelett: nil)); continue }
            var punkte: [Gelenk: Punkt] = [:]
            for (name, werte) in roh {
                guard let gelenk = Gelenk(rawValue: name) else { continue }
                guard werte.count == 3 else { throw Self.kaputt("Gelenk \(name): erwartet [x, y, sicherheit]") }
                punkte[gelenk] = Punkt(x: werte[0], y: werte[1], sicherheit: werte[2])
            }
            bilder.append(Bild(t: eintrag.t, skelett: Skelett(punkte: punkte, seitenverhaeltnis: datei.seitenverhaeltnis)))
        }
        self.init(key: datei.key, vorgabe: vorgabe, tempo: tempo, start: datei.start, bilder: bilder, ergebnis: ergebnis)
    }

    public func daten() throws -> Data {
        let g = Self.gerundet
        let eintraege = bilder.map { bild in
            Datei.Eintrag(t: g(bild.t), punkte: bild.skelett.map { s in
                Dictionary(uniqueKeysWithValues: s.punkte.map {
                    ($0.key.rawValue, [g($0.value.x), g($0.value.y), g($0.value.sicherheit)])
                })
            })
        }
        let messwert: Datei.Messwert? = ergebnis.map {
            switch $0 {
            case .wiederholungen(let n): Datei.Messwert(wiederholungen: n, gehalten: nil)
            case .gehalten(let s): Datei.Messwert(wiederholungen: nil, gehalten: s)
            }
        }
        let datei = Datei(
            key: key,
            vorgabe: .init(profil: vorgabe.profil.rawValue, signal: vorgabe.signal?.rawValue, seite: vorgabe.seite.rawValue),
            tempo: .init(senken: tempo.senken, halten: tempo.halten, heben: tempo.heben, beginntMit: tempo.beginntMit.rawValue),
            start: start.map(g), ergebnis: messwert,
            seitenverhaeltnis: bilder.lazy.compactMap(\.skelett).first?.seitenverhaeltnis ?? 1,
            bilder: eintraege)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(datei)
    }
}
