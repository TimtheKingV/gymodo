import Foundation

/// Welche Koerperpartie die Kamera sehen muss.
public enum Kameraprofil: String, CaseIterable, Sendable {
    case ganzkoerperStehend = "ganzkoerper_stehend"
    /// Ganzer Koerper von vorn (z.B. Hampelmann, Knieheben); Pflichtgelenke wie `ganzkoerperStehend`.
    case ganzkoerperFrontal = "ganzkoerper_frontal"
    case oberkoerper = "oberkoerper"
    case stuetzBoden = "stuetz_boden"
    case liegend = "liegend"
    case zugHaengend = "zug_haengend"
    /// Von vorn, Handy vor der Matte (nur im Flow): Huefte, Knie und Fuesse sind am Boden oft verdeckt
    /// (Tims Aufnahmen 29.11.2026: Plank 0 %, Liegestuetz 9 %, Klappmesser 0 % sichere Huefte), Nase und
    /// Schultern meist zu sehen. Pflicht ist nur die Nase, alles Weitere bringt das Signal mit (Klappmesser:
    /// Schultern nur in ~45 % der Bilder sicher, die Nase in 63 %).
    case frontalKopf = "frontal_kopf"
    case ohneKamera = "ohne_kamera"
}

/// `beide`: die Seite mit dem groesseren Ausschlag fuehrt und zaehlt allein.
/// `jede`: beide Seiten zaehlen ihre eigenen Wiederholungen (z.B. Knieheben im Wechsel), die Summe gilt.
public enum Seitenwahl: String, Sendable { case links, rechts, beide, jede }

/// Kameravorgabe einer Uebung: Profil, Signal und Koerperseite.
public struct Kameravorgabe: Sendable, Equatable {
    public let profil: Kameraprofil
    public let signal: Signal?
    public let seite: Seitenwahl

    /// Ohne Signal gibt es nur das Profil `ohneKamera`; dort wird ein Signal verworfen.
    /// Haltungs-Signale sind erlaubt (Haltezaehler); `Koerperlage` nimmt sie nicht.
    public init?(profil: Kameraprofil, signal: Signal?, seite: Seitenwahl) {
        if profil == .ohneKamera {
            self.signal = nil
        } else {
            guard let signal else { return nil }
            self.signal = signal
        }
        self.profil = profil
        self.seite = seite
    }

    /// Gelenke, die auf dieser Seite sicher im Bild sein muessen.
    public func pflichtgelenke(_ seite: Koerperseite) -> Set<Gelenk> {
        var menge = Set<Gelenk>()
        let l = seite == .links
        let schulter: Gelenk = l ? .schulterL : .schulterR
        let ellbogen: Gelenk = l ? .ellbogenL : .ellbogenR
        let hand: Gelenk = l ? .handL : .handR
        let huefte: Gelenk = l ? .hueftL : .hueftR
        let knie: Gelenk = l ? .knieL : .knieR
        let fuss: Gelenk = l ? .fussL : .fussR
        switch profil {
        case .ganzkoerperStehend, .ganzkoerperFrontal: menge = [schulter, huefte, knie, fuss]
        case .oberkoerper, .zugHaengend: menge = [schulter, ellbogen, hand]
        case .stuetzBoden: menge = [schulter, ellbogen, hand, huefte]
        case .frontalKopf: menge = [.nase]
        case .liegend, .ohneKamera: break
        }
        if let signal { menge.formUnion(signal.gelenke(seite)) }
        return menge
    }
}

/// Gelenkgruppen, in denen der Nutzer fehlende Gelenke gemeldet bekommt.
public enum Gelenkgruppe: CaseIterable, Sendable {
    case schultern, arme, hueftenKnie, fuesse

    public func gelenke(_ seite: Koerperseite) -> Set<Gelenk> {
        let l = seite == .links
        switch self {
        case .schultern: return [l ? .schulterL : .schulterR]
        case .arme: return l ? [.ellbogenL, .handL] : [.ellbogenR, .handR]
        case .hueftenKnie: return l ? [.hueftL, .knieL] : [.hueftR, .knieR]
        case .fuesse: return [l ? .fussL : .fussR]
        }
    }
}
