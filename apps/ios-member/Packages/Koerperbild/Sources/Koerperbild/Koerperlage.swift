import Foundation
import Sensorik

/// Eine gezaehlte Wiederholung: Beginn am unteren Umkehrpunkt (Startposition), Umkehr am oberen, Ende am unteren.
public struct Koerperwiederholung: Sendable, Equatable {
    public let beginn: TimeInterval
    public let umkehr: TimeInterval
    public let ende: TimeInterval

    public init(beginn: TimeInterval, umkehr: TimeInterval, ende: TimeInterval) {
        self.beginn = beginn; self.umkehr = umkehr; self.ende = ende
    }

    public var dauerHin: TimeInterval { umkehr - beginn }
    public var dauerRueck: TimeInterval { ende - umkehr }
}

/// Macht aus einer Folge erkannter Skelette die Lage (0...1) im Bewegungsumfang
/// eines Signals (Gelenkwinkel oder Lagegroesse) und zaehlt die Wiederholungen.
public struct Koerperlage: Sendable {
    /// Glaettung des Winkels in Sekunden (exponentiell).
    static let glaettung = 0.08
    /// Nach einer Luecke ueber dieser Zeit wird ohne Glaettung neu angesetzt.
    static let lueckeNeuAnsetzen: TimeInterval = 0.5
    /// Ruhig: Schwankung des geglaetteten Winkels ueber `ruheFenster` hoechstens so gross.
    static let ruheFenster: TimeInterval = 0.5
    static let ruheSchwankung = 5.0
    /// Eine Wiederholung zaehlt, sobald die Lage nach dem oberen Umkehrpunkt auf diesen Wert faellt.
    static let rueckkehrLage = 0.15
    /// Zeiten der Wiederholung: Messwerte, die hoechstens so viele Grad ueber dem Talminimum liegen, zaehlen als im Tal.
    static let talband = 1.5
    static let grundSchwelle = 15.0
    static let schwelleAnteil = 0.35
    static let mindestMassstab = 40.0
    static let hubZuKleinUnter = 20.0
    static let maxAenderungJeWiederholung = 0.10
    static let seitenGleichstand = 0.25
    static let startFenster: TimeInterval = 0.5

    private enum Phase { case ruhe, oben, unten, warteNaehe }

    private struct Seitenstand {
        var wert: Double?
        var tWert: TimeInterval?
        var verlauf: [(t: TimeInterval, w: Double)] = []
        var sicherheitSumme = 0.0
        var sicherheitAnzahl = 0
        var start: Double?
        var vorzeichen = 0.0
        var phase = Phase.ruhe
        var ausschlag = 0.0
        var zuletztNah = 0.0
        var tief = (u: 0.0, t: 0.0)
        var hoch = (u: 0.0, t: 0.0)
        var tiefVorher = 0.0
        var beginn = 0.0
        /// Oberer Umkehrpunkt der offenen Wiederholung.
        var umkehr: (u: Double, t: Double)?
        /// Die offene Wiederholung ist schon gezaehlt.
        var gezaehlt = false
        /// Richtung im Tal-Abschnitt: `.rueck` bis das Tal durchschritten ist und der Winkel wieder ansteigt.
        var talRichtung = Wegrichtung.hin
        /// Messwerte (Zeit, u) seit dem oberen Umkehrpunkt bzw. seit dem Tal.
        var rueckweg: [(t: TimeInterval, u: Double)] = []
        var letztesEnde = 0.0

        var mittlereSicherheit: Double { sicherheitAnzahl == 0 ? 0 : sicherheitSumme / Double(sicherheitAnzahl) }
        /// fuss_luecke: seit wann der Fuss dieser Seite fehlt, und das letzte Bild, in dem er fehlte.
        var lueckeSeit: TimeInterval?
        var lueckeZuletzt: TimeInterval?
    }

    /// fuss_luecke: so lange muss der Fuss fehlen, bevor der Ausschlag gilt. Fussgelenke flackern; ein Einzelbild
    /// ohne Fuss (oder Gegenlicht, das ueber beide Fuesse wandert) zaehlte sonst als Kick. In Tims Aufnahme
    /// (29.11.2026) fehlt der Fuss je Kick 0,3-0,7 s.
    static let fussLueckeMindestens: TimeInterval = 0.2
    /// fuss_luecke: Bilder ohne Wert (Huefte kurz unsicher, kein Skelett) bis zu dieser Dauer unterbrechen die Luecke
    /// nicht; laengere beginnen sie neu. Mitten im Kick fehlt in Tims Aufnahme oft kurz die Huefte; ein harter Neubeginn
    /// zerlegte einen Kick in zwei (14 statt 10).
    static let fussLueckeUeberbruecken: TimeInterval = 0.25

    private enum Ereignis {
        case oberer
        case fertig(Koerperwiederholung, ausschlag: Double)
        case endeKorrigiert(TimeInterval)
    }

    private let signal: Signal
    private let wahl: Seitenwahl
    private let gemerkterHub: Double?
    /// Wurde ein gueltiger gemerkter Hub uebergeben? Fuer `Satzrueckblick.init(welle:hubWarGemerkt:)`.
    public let hubWarGemerkt: Bool
    private var seiten = [Seitenstand(), Seitenstand()]   // 0 = links, 1 = rechts
    private var gelost = false
    private var losAusstehend = false
    private var letzteZeit: TimeInterval?
    private var letzteLage = 0.0
    /// Bei `Seitenwahl.jede` je Seite (0 = links, 1 = rechts), sonst nur Platz 0.
    private var massstaebe: [Double?] = [nil, nil]
    /// Gezaehlte Wiederholungen je Platz wie `massstaebe`.
    private var seitenWiederholungen: [[Koerperwiederholung]] = [[], []]

    /// Bei `Seitenwahl.jede` die zeitlich sortierte Vereinigung beider Seiten.
    public private(set) var wiederholungen: [Koerperwiederholung] = []
    public private(set) var fuehrendeSeite: Koerperseite?

    public init(vorgabe: Kameravorgabe, gemerkterHub: Double?) {
        precondition(vorgabe.signal != nil, "Koerperlage braucht eine Vorgabe mit Signal")
        precondition(!vorgabe.signal!.istHaltung, "Haltungs-Signale gehoeren in den Haltezaehler")
        self.signal = vorgabe.signal!
        self.wahl = vorgabe.seite
        // Ein nicht endlicher oder zu kleiner Hub (unter `hubZuKleinUnter`) gilt als nicht gemerkt.
        let gueltig = gemerkterHub.flatMap { $0.isFinite && $0 >= Self.hubZuKleinUnter ? $0 : nil }
        self.gemerkterHub = gueltig
        self.hubWarGemerkt = gueltig != nil
        self.massstaebe = [gueltig, gueltig]
        switch vorgabe.seite {
        case .links: fuehrendeSeite = .links
        case .rechts: fuehrendeSeite = .rechts
        case .beide, .jede: fuehrendeSeite = nil
        }
    }

    // MARK: Abfragen

    /// Hub in Grad (bzw. Signaleinheiten), sobald bekannt: gemerkt von Anfang an, sonst nach zwei
    /// gezaehlten Wiederholungen. Bei `Seitenwahl.jede` das Mittel der bekannten Seiten.
    public var hubGrad: Double? {
        let bekannt = plaetze.filter(hubBekannt).compactMap { massstaebe[$0] }
        return bekannt.isEmpty ? nil : bekannt.reduce(0, +) / Double(bekannt.count)
    }

    public var hubZuKlein: Bool {
        plaetze.contains { p in
            guard seitenWiederholungen[p].count >= 2, let h = massstaebe[p] else { return false }
            return h < Self.hubZuKleinUnter
        }
    }

    public var istRuhig: Bool {
        let werte = kandidaten.compactMap { schwankung(seiten[$0], dauer: Self.ruheFenster) }
        return !werte.isEmpty && werte.allSatisfy { $0 <= Self.ruheSchwankung }
    }

    private func hubBekannt(_ platz: Int) -> Bool { gemerkterHub != nil || seitenWiederholungen[platz].count >= 2 }

    /// Platz in `massstaebe`/`seitenWiederholungen`: bei `jede` die Seite, sonst gemeinsam 0.
    private func platz(_ i: Int) -> Int { wahl == .jede ? i : 0 }
    private var plaetze: [Int] { wahl == .jede ? [0, 1] : [0] }

    private var erlaubt: [Int] {
        switch wahl { case .links: [0]; case .rechts: [1]; case .beide, .jede: [0, 1] }
    }
    private var kandidaten: [Int] {
        if let f = fuehrendeSeite { return [Self.index(f)] }
        return erlaubt
    }
    private static func index(_ s: Koerperseite) -> Int { s == .links ? 0 : 1 }
    private static func seite(_ i: Int) -> Koerperseite { i == 0 ? .links : .rechts }

    // MARK: Steuerung

    /// Legt die Startposition fest: Mittel des geglaetteten Winkels der letzten 0,5 s.
    /// Ein geteiltes Signal (`Signal.istGeteilt`) ruht dagegen je Seite im Nullpunkt der Aufteilung:
    /// eine Seite, die beim Los schon ausgelenkt ist (Start am Rand), wartet erst auf die Rueckkehr
    /// zur Mitte; so zaehlt weder die Rueckkehr aus der Anfangslage noch die Gegenseite als Wiederholung.
    public mutating func los(t: TimeInterval) {
        gelost = true
        for i in erlaubt {
            let fenster = seiten[i].verlauf.filter { $0.t >= t - Self.startFenster && $0.t <= t }
            seiten[i].phase = .ruhe
            seiten[i].vorzeichen = 0
            seiten[i].ausschlag = 0
            seiten[i].umkehr = nil
            seiten[i].zuletztNah = t
            if signal.istGeteilt {
                seiten[i].start = 0
                seiten[i].vorzeichen = 1
                seiten[i].phase = .warteNaehe
            } else if fenster.isEmpty {
                seiten[i].start = nil
                losAusstehend = true
            } else {
                seiten[i].start = fenster.map(\.w).reduce(0, +) / Double(fenster.count)
            }
        }
    }

    /// Eine angefangene Wiederholung faellt weg, gezaehlte bleiben. Die naechste beginnt
    /// mit der naechsten Bewegung aus der Naehe der Startposition.
    public mutating func unterbrechen() {
        for i in erlaubt where seiten[i].start != nil {
            seiten[i].umkehr = nil
            seiten[i].gezaehlt = false
            seiten[i].rueckweg = []
            // Der Ausschlag ist die Basis des vorlaeufigen Massstabs; eine neue Bewegung beginnt von vorn.
            seiten[i].ausschlag = 0
            seiten[i].phase = seiten[i].vorzeichen == 0 ? .ruhe : .warteNaehe
        }
    }

    public mutating func verarbeite(t: TimeInterval, skelett: Skelett?) -> Lage {
        letzteZeit = t
        if let skelett {
            for i in erlaubt {
                let seite = Self.seite(i)
                if var roh = skelett.wert(signal, seite: seite) {
                    if signal == .fussLuecke {
                        if roh > 0 {
                            if let zuletzt = seiten[i].lueckeZuletzt, t - zuletzt > Self.fussLueckeUeberbruecken {
                                seiten[i].lueckeSeit = nil
                            }
                            let seit = seiten[i].lueckeSeit ?? t
                            seiten[i].lueckeSeit = seit
                            seiten[i].lueckeZuletzt = t
                            if t - seit < Self.fussLueckeMindestens { roh = 0 }
                        } else {
                            seiten[i].lueckeSeit = nil
                            seiten[i].lueckeZuletzt = nil
                        }
                    }
                    aufnehmen(i, t: t, roh: roh)
                    let gelenke = signal.gelenke(seite)
                    let summe = gelenke.sorted { $0.rawValue < $1.rawValue }
                        .compactMap { skelett.punkte[$0]?.sicherheit }.reduce(0, +)
                    seiten[i].sicherheitSumme += summe / Double(gelenke.count)
                    seiten[i].sicherheitAnzahl += 1
                }
            }
        }
        if gelost { folgen(t: t) }
        return lage(t: t)
    }

    // MARK: Winkel aufnehmen

    private mutating func aufnehmen(_ i: Int, t: TimeInterval, roh: Double) {
        var r = roh
        let wert: Double
        if let alt = seiten[i].wert, let tAlt = seiten[i].tWert {
            // Fortlaufend fuehren: der Sprung von 180 auf -180 ist keiner (nur bei Winkeln).
            if signal.istWinkel { r += 360 * ((alt - r) / 360).rounded() }
            if t - tAlt > Self.lueckeNeuAnsetzen {
                wert = r
            } else {
                let a = 1 - exp(-(t - tAlt) / Self.glaettung)
                wert = alt + a * (r - alt)
            }
        } else {
            wert = r
        }
        seiten[i].wert = wert
        seiten[i].tWert = t
        seiten[i].verlauf.append((t, wert))
        seiten[i].verlauf.removeAll { $0.t < t - 2.0 }
        if losAusstehend, gelost, seiten[i].start == nil { seiten[i].start = wert }
        if seiten[i].start != nil { losAusstehend = erlaubt.contains { seiten[$0].start == nil } }
    }

    /// Spanne der geglaetteten Winkel in den letzten `dauer` Sekunden; nil, wenn die Seite
    /// nicht aktuell ist oder das Fenster noch nicht gefuellt.
    private func schwankung(_ s: Seitenstand, dauer: TimeInterval) -> Double? {
        guard let tw = s.tWert, let letzte = letzteZeit, tw >= letzte - 0.2,
              let erster = s.verlauf.first, erster.t <= tw - dauer + 0.1 else { return nil }
        let w = s.verlauf.filter { $0.t >= tw - dauer }.map(\.w)
        guard let lo = w.min(), let hi = w.max() else { return nil }
        return hi - lo
    }

    // MARK: Massstab und Schwelle

    private func massstab(_ i: Int, _ s: Seitenstand) -> Double {
        massstaebe[platz(i)] ?? max(Self.mindestMassstab, s.ausschlag)
    }
    private func schwelle(_ i: Int, _ s: Seitenstand) -> Double {
        max(Self.grundSchwelle, Self.schwelleAnteil * massstab(i, s))
    }

    private mutating func wiederholungGezaehlt(_ i: Int, _ w: Koerperwiederholung, ausschlag: Double) {
        let p = platz(i)
        seitenWiederholungen[p].append(w)
        let anzahl = seitenWiederholungen[p].count
        let g = Self.maxAenderungJeWiederholung
        if let alt = massstaebe[p], gemerkterHub != nil || anzahl >= 3 {
            massstaebe[p] = min(max(ausschlag, alt * (1 - g)), alt * (1 + g))
        } else if let alt = massstaebe[p] {
            massstaebe[p] = (alt + ausschlag) / 2
        } else {
            massstaebe[p] = ausschlag
        }
        wiederholungenZusammenfuehren()
    }

    private mutating func wiederholungenZusammenfuehren() {
        wiederholungen = wahl == .jede
            ? (seitenWiederholungen[0] + seitenWiederholungen[1]).sorted { $0.beginn < $1.beginn }
            : seitenWiederholungen[0]
    }

    /// Bei `jede` zaehlt jede Seite fuer sich, sonst nur die fuehrende.
    private func zaehlt(_ i: Int) -> Bool { wahl == .jede || fuehrendeSeite == Self.seite(i) }

    // MARK: Umkehrpunkte

    private mutating func folgen(t: TimeInterval) {
        for i in kandidaten where seiten[i].tWert == t {
            let ereignisse = schritt(i, t: t)
            for e in ereignisse {
                switch e {
                case .oberer:
                    if wahl == .beide, fuehrendeSeite == nil { fuehrendeSeite = waehleSeite() }
                case .fertig(let w, let ausschlag):
                    if zaehlt(i) { wiederholungGezaehlt(i, w, ausschlag: ausschlag) }
                case .endeKorrigiert(let ende):
                    let p = platz(i)
                    if zaehlt(i), let l = seitenWiederholungen[p].last {
                        seitenWiederholungen[p][seitenWiederholungen[p].count - 1] =
                            Koerperwiederholung(beginn: l.beginn, umkehr: l.umkehr, ende: ende)
                        wiederholungenZusammenfuehren()
                    }
                }
            }
        }
    }

    /// Seite bei `Seitenwahl.beide`: groesserer Ausschlag; bei Gleichstand (25 %) die sicherere.
    private func waehleSeite() -> Koerperseite {
        let a0 = seiten[0].ausschlag, a1 = seiten[1].ausschlag
        let gross = max(a0, a1), klein = min(a0, a1)
        let groessere: Koerperseite = a1 > a0 ? .rechts : .links
        if gross > 0, (gross - klein) / gross <= Self.seitenGleichstand {
            let s0 = seiten[0].mittlereSicherheit, s1 = seiten[1].mittlereSicherheit
            if s0 != s1 { return s1 > s0 ? .rechts : .links }
        }
        return groessere
    }

    private mutating func schritt(_ i: Int, t: TimeInterval) -> [Ereignis] {
        guard let w = seiten[i].wert, let start = seiten[i].start else { return [] }
        var s = seiten[i]
        defer { seiten[i] = s }
        let dev = w - start
        s.ausschlag = max(s.ausschlag, abs(dev))
        let sw = schwelle(i, s)
        let u = s.vorzeichen * dev
        var ereignisse: [Ereignis] = []

        switch s.phase {
        case .ruhe:
            if abs(dev) <= Self.talband { s.zuletztNah = t }
            if abs(dev) >= sw {
                s.vorzeichen = dev > 0 ? 1 : -1
                s.phase = .oben
                s.hoch = (abs(dev), t)
                s.tiefVorher = 0
                s.beginn = s.zuletztNah
                s.umkehr = nil
                s.gezaehlt = false
            }
        case .oben:
            if u > s.hoch.u { s.hoch = (u, t) }
            if u <= s.hoch.u - sw {
                s.umkehr = s.hoch
                s.phase = .unten
                s.tief = (u, t)
                s.rueckweg = [(t, u)]
                s.gezaehlt = false
                s.talRichtung = .rueck
                ereignisse.append(.oberer)
            }
        case .unten:
            s.rueckweg.append((t, u))
            if u < s.tief.u { s.tief = (u, t) }
            // Kleine Totzone gegen Zittern: erst ein Anstieg ueber das Talband kehrt die Richtung um.
            if s.umkehr != nil, u > s.tief.u + Self.talband { s.talRichtung = .hin }
            let steigt = u >= s.tief.u + sw
            if !s.gezaehlt, let um = s.umkehr, steigt || u <= Self.rueckkehrLage * massstab(i, s) {
                s.letztesEnde = ende(s)
                ereignisse.append(.fertig(Koerperwiederholung(beginn: s.beginn, umkehr: um.t, ende: s.letztesEnde),
                                          ausschlag: um.u - s.tiefVorher))
                s.gezaehlt = true
            } else if s.gezaehlt, s.umkehr != nil {
                let e = ende(s)
                if e != s.letztesEnde { s.letztesEnde = e; ereignisse.append(.endeKorrigiert(e)) }
            }
            if steigt {
                s.beginn = s.rueckweg.last { $0.u <= s.tief.u + Self.talband }?.t ?? s.tief.t
                s.tiefVorher = s.tief.u
                s.phase = .oben
                s.hoch = (u, t)
                s.umkehr = nil
                s.gezaehlt = false
                s.rueckweg = []
            }
        case .warteNaehe:
            if abs(dev) < sw {
                s.phase = .unten
                s.tief = (u, t)
                s.tiefVorher = u
                s.beginn = t
                s.umkehr = nil
                s.gezaehlt = false
                s.rueckweg = [(t, u)]
            }
        }
        return ereignisse
    }

    /// Fruehester Messwert des Rueckwegs, der hoechstens `talband` ueber dem bisherigen Talminimum liegt.
    private func ende(_ s: Seitenstand) -> TimeInterval {
        let minimum = s.rueckweg.map(\.u).min() ?? s.tief.u
        return s.rueckweg.first { $0.u <= minimum + Self.talband }?.t ?? s.tief.t
    }

    // MARK: Lage

    private mutating func lage(t: TimeInterval) -> Lage {
        let aktuell = kandidaten.filter { seiten[$0].tWert == t }
        // Vor der Festlegung kommt die Lage aus der Seite mit dem bisher groesseren Ausschlag.
        let aktiv = aktuell.max { a, b in
            seiten[a].ausschlag != seiten[b].ausschlag ? seiten[a].ausschlag < seiten[b].ausschlag : a > b
        }
        guard let i = aktiv, let w = seiten[i].wert else {
            return Lage(t: t, lage: letzteLage, richtung: .unbekannt, sicher: false)
        }
        let s = seiten[i]
        let sicher = hubBekannt(platz(i))
        guard let start = s.start else {
            return Lage(t: t, lage: 0, richtung: .unbekannt, sicher: sicher)
        }
        let dev = w - start
        let vz = s.vorzeichen != 0 ? s.vorzeichen : (dev >= 0 ? 1 : -1)
        let lage = vz * dev / massstab(i, s)
        letzteLage = lage
        let richtung: Wegrichtung
        switch s.phase {
        case .ruhe, .warteNaehe: richtung = .unbekannt
        case .oben: richtung = .hin
        case .unten: richtung = s.umkehr == nil ? .hin : s.talRichtung
        }
        return Lage(t: t, lage: lage, richtung: richtung, sicher: sicher)
    }
}
