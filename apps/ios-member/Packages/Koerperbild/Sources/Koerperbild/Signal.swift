import Foundation

/// Die Groesse, an der eine Wiederholung abgelesen wird: einer der vier Gelenkwinkel
/// (Grad) oder eine Lagegroesse, normiert auf Rumpflaenge bzw. Schulterbreite (x 100).
public enum Signal: String, CaseIterable, Sendable {
    case ellbogen, schulter, huefte, knie
    /// (Fuss.y - Huefte.y) / Rumpf x 100, je Seite.
    case hueftHoehe = "hueft_hoehe"
    /// Abstand Knie-Schulter / Rumpf x 100, je Seite.
    case knieZuSchulter = "knie_zu_schulter"
    /// Abstand Fuss-Schulter / Rumpf x 100, je Seite.
    case fussZuSchulter = "fuss_zu_schulter"
    /// (Fuss.y - Hand.y) / Rumpf x 100, je Seite: positiv, solange die Hand ueber der Fusslinie ist,
    /// negativ, wenn sie darunter ist (z. B. beim Aufstuetzen auf dem Boden).
    case handHoehe = "hand_hoehe"
    /// (Huefte.y - Fuss.y) / Rumpf x 100, je Seite (Fuss dieser Seite). Ist Huefte oder Schulter dieser Seite
    /// unsicher, gilt die der Gegenseite (Seitenansicht, ferne Seite verdeckt).
    case fussHoehe = "fuss_hoehe"
    /// v = (Handmitte.x - Schultermitte.x) / Schulterbreite x 100; links max(0, -v), rechts max(0, v).
    /// Bezug Schultermitte statt Hueftmitte: sitzend (Russian Twist) verdecken die Beine die Huefte.
    case haendeSeitlich = "haende_seitlich"
    /// Von vorn (Russian Twist): v = (Nase.x - Schultermitte.x) / Schulterbreite x 100; links max(0, -v),
    /// rechts max(0, v). Die Haende sind sitzend von vorn oft unsicher, Nase und Schultern fast immer sicher;
    /// in Tims Aufnahme (29.11.2026) Ausschlag +-60 bis +-130 je Drehung, in Ruhe +-5.
    case kopfSeitlich = "kopf_seitlich"
    /// Von vorn (Klappmesser, Fuesse zur Kamera): -Nase.y / Schulterbreite x 100, groesser = Kopf hoeher.
    /// Der Nullpunkt ist egal (gezaehlt wird gegen die Startlage), der Bezug macht den Wert unabhaengig vom
    /// Abstand. Beide Seiten liefern denselben Wert. Huefte und Beine sind dort verdeckt.
    case kopfHoehe = "kopf_hoehe"
    /// Von vorn (High Kicks), Hypothese aus Tims Aufnahme (29.11.2026): Das Kickbein kommt auf die Kamera zu,
    /// die Lage im Bild aendert sich kaum, aber Vision verliert den Fuss dieses Beins fuer 0,3-0,7 s. Je Seite 100,
    /// wenn der eigene Fuss unsicher und der andere sicher ist, sonst 0; nil ohne sichere Hueften oder ohne Fuesse.
    case fussLuecke = "fuss_luecke"
    /// Rueckenlage (Bruecke): Hoehe des Beckens ueber der Linie Schulter-Fuss / (halbe Laenge Schulter-Fuss) x 100,
    /// groesser = Becken hoeher. In Rueckenlage meldet Vision die Huefte meist nur mit 0,1-0,3 (bw_glute_bridge:
    /// sicher in 0-19 % der Bilder), ihre Lage stimmt aber; deshalb gilt hier fuer das Becken die
    /// `Skelett.beckenMindestSicherheit`. Huefte und Schulter nur von dieser Seite: Ein Wechsel zur anderen Huefte
    /// springt (bw_side_plank_knee: 73 Scheinwiederholungen beim Halten). Der Fuss zur Not von der Gegenseite,
    /// in der Bruecke stehen beide Fuesse nebeneinander (band_glute_bridge: naher Fuss nur in 53 % sicher).
    /// Nicht "der tiefere Fuss": der wechselt, wenn beide am Boden stehen oder einer flackert
    /// (bw_glute_bridge_single: 81 statt 14). Die einbeinige Bruecke mit angehobenem nahem Bein zaehlt deshalb nicht.
    /// Pflicht fuer die Erkennung ist nur die Schulter.
    case beckenHoehe = "becken_hoehe"
    /// Winkel Schulter-Knie-Fuss in Grad (0...180), ohne Huefte: gestrecktes Bein in Rueckenlage (Dead Bug)
    /// oeffnet ihn, angezogenes Knie schliesst ihn. Kein Gelenkwinkel, Schulter steht fuer die Huefte.
    case schulterKnieFuss = "schulter_knie_fuss"
    /// Nur fuer den Haltezaehler.
    case haltungPlank = "haltung_plank"
    case haltungCrunch = "haltung_crunch"
    /// Plank von vorn (Handy vor der Matte): nur Oberkoerper, Huefte und Beine sind verdeckt.
    case haltungPlankFrontal = "haltung_plank_frontal"

    /// Die vier Winkel-Faelle, sonst nil.
    public var gelenkwinkel: Gelenkwinkel? { Gelenkwinkel(rawValue: rawValue) }
    public var istWinkel: Bool { gelenkwinkel != nil }
    public var istHaltung: Bool { self == .haltungPlank || self == .haltungCrunch || self == .haltungPlankFrontal }
    /// Je Seite nur der Ausschlag zu dieser Seite (Werte ab 0, 0 = Mitte): `Koerperlage` nimmt den
    /// Nullpunkt der Aufteilung als Ruhelage statt der Startlage beim Los.
    public var istGeteilt: Bool { self == .haendeSeitlich || self == .kopfSeitlich || self == .fussLuecke }

    /// Pflichtgelenke des Signals auf dieser Seite.
    public func gelenke(_ seite: Koerperseite) -> Set<Gelenk> {
        if let w = gelenkwinkel {
            let (a, b, c) = w.gelenke(seite)
            return [a, b, c]
        }
        let l = seite == .links
        let schulter: Gelenk = l ? .schulterL : .schulterR
        let huefte: Gelenk = l ? .hueftL : .hueftR
        let knie: Gelenk = l ? .knieL : .knieR
        let fuss: Gelenk = l ? .fussL : .fussR
        let hand: Gelenk = l ? .handL : .handR
        switch self {
        case .hueftHoehe, .fussHoehe, .fussZuSchulter: return [schulter, huefte, fuss]
        case .knieZuSchulter: return [schulter, huefte, knie]
        case .beckenHoehe: return [schulter]
        case .schulterKnieFuss: return [schulter, knie, fuss]
        case .handHoehe: return [schulter, huefte, hand, fuss]
        case .haendeSeitlich: return [.schulterL, .schulterR, .handL, .handR]
        case .kopfSeitlich: return [.nase, .schulterL, .schulterR]
        case .kopfHoehe: return [.nase]
        case .fussLuecke: return [.hueftL, .hueftR]
        case .haltungPlank: return [schulter, huefte, knie, hand]
        case .haltungCrunch: return [schulter, huefte, knie, fuss]
        case .haltungPlankFrontal: return [schulter, l ? .ellbogenL : .ellbogenR, hand]
        case .ellbogen, .schulter, .huefte, .knie: return []   // oben behandelt
        }
    }
}

extension Skelett {
    /// Unter dieser Rumpflaenge bzw. Schulterbreite (Bildhoehen) gibt es keinen Wert.
    static let mindestBezug = 0.02
    /// kopf_hoehe: Bildhoehen x 500. In Tims Klappmesser-Aufnahme (29.11.2026, ~2 m) steigt die Nase je
    /// Wiederholung um etwa 0,19 Bildhoehen (y 0,63 -> 0,44), also um ~95; Ruhe schwankt um wenige Einheiten.
    /// Kein Bezug auf die Schulterbreite: die Schultern sind dort nur in ~45 % der Bilder sicher, die Nase in 63 %.
    static let kopfHoeheMassstab = 500.0
    /// becken_hoehe: Mindestsicherheit fuer das Becken (Huefte oder Wurzel). Darunter springt der Punkt
    /// (bw_glute_bridge: bei Sicherheit 0 liegt die Wurzel 1,3 Laengen neben der Linie).
    static let beckenMindestSicherheit = 0.1

    /// Wert des Signals: Winkel bit-gleich zu `winkel`, Lagegroessen normiert (x 100).
    /// nil, wenn ein noetiger Punkt fehlt oder unsicher ist oder der Bezug zu klein.
    public func wert(_ s: Signal, seite: Koerperseite) -> Double? {
        if let w = s.gelenkwinkel { return winkel(w, seite: seite) }
        let l = seite == .links
        switch s {
        case .handHoehe:
            guard let rumpf = rumpf(),
                  let hand = sicher(l ? .handL : .handR),
                  let fuss = sicher(l ? .fussL : .fussR) else { return nil }
            return (fuss.y - hand.y) / rumpf * 100
        case .hueftHoehe, .fussHoehe, .knieZuSchulter, .fussZuSchulter:
            // fussHoehe: Bezug (Schulter, Huefte) zur Not von der Gegenseite. In der Seitenansicht ist die
            // ferne Huefte fast nie sicher (bw_scissor_kicks 5 %, bw_flutter_kicks 3 % der Bilder), beide
            // Hueften liegen dort aber fast am selben Punkt. Der Fuss bleibt der eigene.
            let gegenseite = s == .fussHoehe
            guard let rumpf = rumpf(),
                  let schulter = sicher(l ? .schulterL : .schulterR) ?? (gegenseite ? sicher(l ? .schulterR : .schulterL) : nil),
                  let huefte = sicher(l ? .hueftL : .hueftR) ?? (gegenseite ? sicher(l ? .hueftR : .hueftL) : nil)
            else { return nil }
            switch s {
            case .knieZuSchulter:
                guard let knie = sicher(l ? .knieL : .knieR) else { return nil }
                return abstand(knie, schulter) / rumpf * 100
            default:
                guard let fuss = sicher(l ? .fussL : .fussR) else { return nil }
                if s == .fussZuSchulter { return abstand(fuss, schulter) / rumpf * 100 }
                let v = (fuss.y - huefte.y) / rumpf * 100
                return s == .hueftHoehe ? v : -v
            }
        case .beckenHoehe:
            guard let schulter = sicher(l ? .schulterL : .schulterR),
                  let fuss = sicher(l ? .fussL : .fussR) ?? sicher(l ? .fussR : .fussL),
                  let becken = punkte[l ? .hueftL : .hueftR], becken.sicherheit >= Self.beckenMindestSicherheit
            else { return nil }
            let laenge = abstand(schulter, fuss)
            guard laenge >= 2 * Self.mindestBezug else { return nil }
            let dx = (fuss.x - schulter.x) * seitenverhaeltnis, dy = fuss.y - schulter.y
            // Kreuzprodukt: Abstand von der Linie, Vorzeichen so, dass "oben im Bild" positiv ist,
            // egal ob der Kopf links oder rechts liegt.
            let kreuz = dx * (becken.y - schulter.y) - dy * (becken.x - schulter.x) * seitenverhaeltnis
            let hoehe = (dx >= 0 ? -kreuz : kreuz) / laenge
            return hoehe / (laenge / 2) * 100
        case .schulterKnieFuss:
            guard let schulter = sicher(l ? .schulterL : .schulterR),
                  let knie = sicher(l ? .knieL : .knieR),
                  let fuss = sicher(l ? .fussL : .fussR) else { return nil }
            let a = atan2(schulter.y - knie.y, (schulter.x - knie.x) * seitenverhaeltnis)
            let b = atan2(fuss.y - knie.y, (fuss.x - knie.x) * seitenverhaeltnis)
            var w = abs(a - b) * 180 / .pi
            if w > 180 { w = 360 - w }
            return w
        case .haendeSeitlich:
            guard let breite = schulterbreite(), let schulterX = mitteX(.schulterL, .schulterR),
                  let handX = mitteX(.handL, .handR) else { return nil }
            let v = (handX - schulterX) * seitenverhaeltnis / breite * 100
            return l ? max(0, -v) : max(0, v)
        case .kopfSeitlich:
            guard let breite = schulterbreite(), let schulterX = mitteX(.schulterL, .schulterR),
                  let nase = sicher(.nase) else { return nil }
            let v = (nase.x - schulterX) * seitenverhaeltnis / breite * 100
            return l ? max(0, -v) : max(0, v)
        case .kopfHoehe:
            guard let nase = sicher(.nase) else { return nil }
            return -nase.y * Self.kopfHoeheMassstab
        case .fussLuecke:
            guard sicher(.hueftL) != nil, sicher(.hueftR) != nil else { return nil }
            let eigener = sicher(l ? .fussL : .fussR) != nil
            let anderer = sicher(l ? .fussR : .fussL) != nil
            guard eigener || anderer else { return nil }
            return !eigener && anderer ? 100 : 0
        case .haltungPlank, .haltungCrunch, .haltungPlankFrontal, .ellbogen, .schulter, .huefte, .knie:
            return nil
        }
    }

    /// Abstand im Bild in Bildhoehen (x seitenverhaeltnis-korrigiert wie in `winkel`).
    private func abstand(_ a: Punkt, _ b: Punkt) -> Double {
        hypot((a.x - b.x) * seitenverhaeltnis, a.y - b.y)
    }

    /// Mittel der verfuegbaren Abstaende Schulter-Huefte beider Seiten.
    private func rumpf() -> Double? {
        let werte = [(Gelenk.schulterL, Gelenk.hueftL), (.schulterR, .hueftR)].compactMap { s, h -> Double? in
            guard let ps = sicher(s), let ph = sicher(h) else { return nil }
            return abstand(ps, ph)
        }
        guard !werte.isEmpty else { return nil }
        let r = werte.reduce(0, +) / Double(werte.count)
        return r >= Self.mindestBezug ? r : nil
    }

    private func schulterbreite() -> Double? {
        guard let l = sicher(.schulterL), let r = sicher(.schulterR) else { return nil }
        let b = abstand(l, r)
        return b >= Self.mindestBezug ? b : nil
    }

    private func mitteX(_ a: Gelenk, _ b: Gelenk) -> Double? {
        guard let pa = sicher(a), let pb = sicher(b) else { return nil }
        return (pa.x + pb.x) / 2
    }
}
