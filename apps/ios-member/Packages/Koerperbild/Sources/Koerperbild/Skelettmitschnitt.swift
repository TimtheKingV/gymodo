import Foundation

/// Die Gelenkpunkte eines Kamera-Schritts im Flow, wie die App sie gesehen hat (Debug-Mitschnitt, keine Bilder),
/// mit Vorgabe, Tempo, Startzeit und dem angezeigten Ergebnis. `nachzaehlen()` spielt die Bilder durch einen
/// neuen `FlowZaehler`, damit ein Geraetetest ohne Bildschirmaufnahme nachgerechnet werden kann.
///
/// JSON wie `Skelettfolge` (Gelenkname -> [x, y, sicherheit], vier Nachkommastellen, Schluessel sortiert),
/// dazu je Bild `t` (Sekunden auf der Flow-Uhr der App, ebenfalls vier Nachkommastellen). Das Seitenverhaeltnis
/// steht einmal oben und gilt fuer alle Bilder (eine Kamera je Schritt).
/// `marken` halten fest, an welcher Stelle der Bildfolge die App `start`, `anhalten` und `fortsetzen` gerufen hat:
/// Die Bildzeit kann gegen die Uhr der App versetzt sein, die Reihenfolge allein ist verlaesslich.
public struct Skelettmitschnitt: Sendable, Equatable {
    public struct Bild: Sendable, Equatable {
        public let t: TimeInterval
        public let skelett: Skelett?
        public init(t: TimeInterval, skelett: Skelett?) {
            self.t = t
            self.skelett = skelett
        }
    }

    /// Ein Aufruf am Zaehler zwischen den Bildern: nach `nachBildern` Bildern mit Zeit `t`.
    public struct Marke: Sendable, Equatable {
        public enum Art: String, Sendable { case start, anhalten, fortsetzen }
        public let art: Art
        public let t: TimeInterval
        public let nachBildern: Int
        public init(art: Art, t: TimeInterval, nachBildern: Int) {
            self.art = art
            self.t = t
            self.nachBildern = nachBildern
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
    /// In der Reihenfolge der Aufrufe. Ohne Start-Marke gilt `start` nach der Zeit der Bilder.
    public var marken: [Marke]
    /// false = der Schritt lief mit der Uhr; `vorgabe` ist dann nur die Aufstell-Vorgabe der Kamera, und
    /// `nachzaehlen(vorgabe:tempo:)` zaehlt mit der Vorgabe, die man pruefen will.
    public let zaehlt: Bool

    public init(key: String, vorgabe: Kameravorgabe, tempo: Uebungstempo, start: TimeInterval?,
                bilder: [Bild], ergebnis: FlowMesswert?, marken: [Marke] = [], zaehlt: Bool = true) {
        self.key = key
        self.vorgabe = vorgabe
        self.tempo = tempo
        self.start = start
        self.bilder = bilder
        self.ergebnis = ergebnis
        self.marken = marken
        self.zaehlt = zaehlt
    }

    /// Spielt `bilder` und `marken` in ihrer Reihenfolge durch einen neuen `FlowZaehler`. Ohne Start-Marke faellt
    /// `start` zwischen das letzte Bild davor und das erste ab `start`. Ohne `start` wird nichts gezaehlt (0).
    public func nachzaehlen() -> FlowMesswert {
        nachzaehlen(vorgabe: vorgabe, tempo: tempo)
    }

    /// Wie `nachzaehlen()`, aber mit einem Zaehler fuer `vorgabe` und `tempo` statt der gespeicherten.
    public func nachzaehlen(vorgabe: Kameravorgabe, tempo: Uebungstempo) -> FlowMesswert {
        var z = FlowZaehler(vorgabe: vorgabe, tempo: tempo)
        guard let start else { return z.messwert }
        var folge = marken
        if !folge.contains(where: { $0.art == .start }) {
            let vorher = bilder.firstIndex { $0.t >= start } ?? bilder.count
            folge.insert(Marke(art: .start, t: start, nachBildern: vorher), at: 0)
        }
        // Stabil nach Stelle sortiert: Marken an derselben Stelle behalten ihre Reihenfolge.
        folge = folge.enumerated().sorted { ($0.element.nachBildern, $0.offset) < ($1.element.nachBildern, $1.offset) }
            .map(\.element)
        var naechste = 0
        func markenBis(_ i: Int) {
            while naechste < folge.count, folge[naechste].nachBildern <= i {
                let m = folge[naechste]
                switch m.art {
                case .start: z.start(t: m.t)
                case .anhalten: z.anhalten(t: m.t)
                case .fortsetzen: z.fortsetzen(t: m.t)
                }
                naechste += 1
            }
        }
        for (i, bild) in bilder.enumerated() {
            markenBis(i)
            z.bild(t: bild.t, skelett: bild.skelett)
        }
        markenBis(Int.max)
        return z.messwert
    }

    // MARK: Datei

    private struct Datei: Codable {
        struct Vorgabe: Codable { var profil: String; var signal: String?; var seite: String }
        struct Tempo: Codable { var senken: Double; var halten: Double; var heben: Double; var beginntMit: String }
        struct Messwert: Codable { var wiederholungen: Int?; var gehalten: Int? }
        struct Eintrag: Codable { var t: Double; var punkte: [String: [Double]]? }
        struct MarkeDatei: Codable { var art: String; var t: Double; var nachBildern: Int }

        var key: String
        var vorgabe: Vorgabe
        var tempo: Tempo
        var start: Double?
        var ergebnis: Messwert?
        var seitenverhaeltnis: Double
        var bilder: [Eintrag]
        var marken: [MarkeDatei]?
        /// Nur geschrieben, wenn false; fehlt es, gilt true (Dateien aus der Zeit davor).
        var zaehlt: Bool?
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
        let marken = try (datei.marken ?? []).map { m in
            guard let art = Marke.Art(rawValue: m.art) else { throw Self.kaputt("Marke unbekannt: \(m.art)") }
            return Marke(art: art, t: m.t, nachBildern: m.nachBildern)
        }
        self.init(key: datei.key, vorgabe: vorgabe, tempo: tempo, start: datei.start, bilder: bilder, ergebnis: ergebnis,
                  marken: marken, zaehlt: datei.zaehlt ?? true)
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
            bilder: eintraege,
            marken: marken.map { Datei.MarkeDatei(art: $0.art.rawValue, t: g($0.t), nachBildern: $0.nachBildern) },
            zaehlt: zaehlt ? nil : false)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(datei)
    }
}
