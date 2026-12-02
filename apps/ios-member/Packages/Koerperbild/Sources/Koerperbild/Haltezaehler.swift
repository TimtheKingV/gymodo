import Foundation

/// Misst, wie lange eine Haltung (Plank, Crunch-Halten) gehalten wird, als reine Zustandsmaschine.
/// Die Zeit laeuft von Bild zu Bild, solange die Haltung erkannt ist. Faellt die Erkennung aus (kein Skelett,
/// noetige Punkte unsicher), ruht die Zeit; kommt die Haltung innerhalb von `aussetzerToleranz` zurueck,
/// zaehlt die Luecke mit (kurzer Aussetzer), sonst nicht. Ist die Person dagegen sicher zu sehen und die
/// Haltung nicht erfuellt (abgelegt, Huefte hoch), endet die Haltung sofort: diese Luecke zaehlt nie mit.
/// Sind beide Seiten sicher, muessen beide die Lage zeigen; eine sicher abgelegte Seite beendet die Haltung.
/// Beim Crunch-Halten muss die Lage zudem ruhig sein, sonst zaehlten Crunch-Wiederholungen, die durch dieselbe
/// Lage gehen: in `ruheFenster` liegen mindestens `ruheAnteil` der Hueftwinkel im Band `ruheSpanne` um ihren
/// Median (einzelne Ausreisser stoeren nicht). Ein Aussetzer bis `aussetzerToleranz` leert diesen Verlauf nicht,
/// das letzte Bild davor bleibt als Anker. Angehaltene Zeit (`anhalten` bis `fortsetzen`) zaehlt nie.
public struct Haltezaehler: Sendable {
    /// Kuerzere Luecken der Erkennung unterbrechen nicht.
    public static let aussetzerToleranz: TimeInterval = 1.0
    /// Crunch-Halten: so lange muss der Hueftwinkel einer Seite schon ruhig sein, bevor die Zeit laeuft.
    /// Die ersten 1,5 s jeder Haltung zaehlen deshalb nicht. Am Skelett `bw_crunch` (Wiederholungen,
    /// 2,7 s je Crunch): mit 1,0 s blieben 1,8 s "gehalten", ab 1,5 s 0.
    public static let ruheFenster: TimeInterval = 1.5
    /// Crunch-Halten: Breite (Grad) des Bandes um den Median des Hueftwinkels in `ruheFenster`.
    public static let ruheSpanne = 8.0
    /// Crunch-Halten: mindestens dieser Anteil der Bilder im Fenster liegt im Band um den Median.
    /// Einzelne Ausreisser (bw_crunch_hold: Vision verrutscht die Schulter fuer 1-3 Bilder, Hueftwinkel
    /// 110-114 statt 122 Grad) brechen die Ruhe so nicht. Crunch-Wiederholungen (bw_crunch) bleiben bei 0,
    /// am Skelett auch noch mit 0,75; ab 0,7 liesse es dort Sekunden durch.
    public static let ruheAnteil = 0.8

    private let signal: Signal
    public private(set) var gehalten: TimeInterval = 0
    /// Zeit des letzten Bildes mit Haltung; nil vor dem ersten, nach sichtbarem Ablegen und nach dem Anhalten.
    private var letzteHaltung: TimeInterval?
    private var letzteZeit: TimeInterval?
    private var angehalten = false
    /// Hueftwinkel je Seite in den letzten `ruheFenster` Sekunden (nur Bilder, in denen die Seite sicher ist),
    /// dazu das letzte aeltere Bild, wenn die Luecke danach hoechstens `aussetzerToleranz` lang ist.
    private var verlaufLinks: [(t: TimeInterval, winkel: Double)] = []
    private var verlaufRechts: [(t: TimeInterval, winkel: Double)] = []

    public init(signal: Signal) {
        precondition(signal.istHaltung, "Haltezaehler nur fuer Haltungs-Signale")
        self.signal = signal
    }

    /// true, solange die Haltung im letzten Bild erkannt war oder die Luecke noch unter der Toleranz liegt.
    public var inHaltung: Bool {
        guard !angehalten, let h = letzteHaltung, let t = letzteZeit else { return false }
        return t - h <= Self.aussetzerToleranz
    }

    public mutating func bild(t: TimeInterval, skelett: Skelett?) {
        guard !angehalten else { return }
        letzteZeit = t
        guard let skelett else { return }
        var gesehen = false
        var gehaltenJetzt = false
        // Sind beide Seiten sicher, muessen beide die Lage zeigen: eine sicher abgelegte Seite entscheidet.
        // bw_crunch unten: rechts liegt die Schulter unter der Huefte, links zeigt Vision (Seiten vertauscht)
        // trotzdem die Crunch-Lage; ohne diese Regel liefe beim stillen Liegen die Zeit.
        var abgelegt = false
        for seite in [Koerperseite.links, .rechts] {
            guard let befund = skelett.haltungSeite(signal, seite: seite) else { continue }
            gesehen = true
            let ruhigJetzt = ruhig(seite, t: t, winkel: befund.huefte)
            if !befund.inLage { abgelegt = true }
            if befund.inLage && ruhigJetzt { gehaltenJetzt = true }
        }
        if abgelegt { gehaltenJetzt = false }
        // Keine Seite sicher: Aussetzer der Erkennung, die Zeit ruht.
        guard gesehen else { return }
        if gehaltenJetzt {
            if let h = letzteHaltung, t > h, t - h <= Self.aussetzerToleranz { gehalten += t - h }
            letzteHaltung = t
        } else {
            letzteHaltung = nil
        }
    }

    /// Ab hier bis `fortsetzen` werden Bilder verworfen.
    public mutating func anhalten(t: TimeInterval) {
        guard !angehalten else { return }
        angehalten = true
        letzteZeit = t
    }

    /// Die angehaltene Zeit wird nie ueberbrueckt: die Haltung muss im naechsten Bild neu erkannt werden.
    public mutating func fortsetzen(t: TimeInterval) {
        guard angehalten else { return }
        angehalten = false
        letzteHaltung = nil
        letzteZeit = t
        verlaufLinks = []
        verlaufRechts = []
    }

    /// Nimmt den Hueftwinkel in den Verlauf der Seite auf. Plank: immer ruhig. Crunch-Halten: ruhig, wenn der
    /// Verlauf schon `ruheFenster` umfasst (ein Bild Spiel) und mindestens `ruheAnteil` der Winkel im Band
    /// `ruheSpanne` um ihren Median liegen. Ein kurzer Aussetzer der Erkennung (bis `aussetzerToleranz`) leert
    /// den Verlauf nicht: das letzte Bild davor bleibt als Anker, sonst begaenne die Ruhezeit nach jeder
    /// Luecke von vorn (bw_crunch_hold: die Huefte ist in knapp der Haelfte der Bilder knapp unsicher).
    private mutating func ruhig(_ seite: Koerperseite, t: TimeInterval, winkel: Double) -> Bool {
        var verlauf = seite == .links ? verlaufLinks : verlaufRechts
        verlauf.append((t, winkel))
        let grenze = t - Self.ruheFenster - 1e-6
        if let k = verlauf.lastIndex(where: { $0.t < grenze }) {
            let naechstes = verlauf[k + 1].t
            let anker = naechstes - verlauf[k].t <= Self.aussetzerToleranz ? k : k + 1
            verlauf.removeFirst(anker)
        }
        if seite == .links { verlaufLinks = verlauf } else { verlaufRechts = verlauf }
        guard signal == .haltungCrunch else { return true }
        guard let erstes = verlauf.first, t - erstes.t >= Self.ruheFenster - 0.1 else { return false }
        let sortiert = verlauf.map(\.winkel).sorted()
        let median = sortiert[sortiert.count / 2]
        let imBand = sortiert.filter { abs($0 - median) <= Self.ruheSpanne / 2 }.count
        return Double(imBand) >= Self.ruheAnteil * Double(sortiert.count)
    }
}

/// Messwert eines Flow-Schritts.
public enum FlowMesswert: Equatable, Sendable {
    case wiederholungen(Int)
    /// Abgerundet auf ganze Sekunden.
    case gehalten(sekunden: Int)
}

extension Skelett {
    /// Plank: Winkel Schulter-Huefte-Knie (Betrag) mindestens so gross.
    static let plankLinieMindest = 150.0
    /// Plank: Rumpf (Schulter -> Huefte) hoechstens so steil gegen die Waagerechte (Grad).
    static let plankRumpfHoechstens = 30.0
    /// Plank: Hand mindestens so weit (je Rumpflaenge dieser Seite) unter der Schulter, d.h. der Oberkoerper
    /// ist aufgestuetzt. Trennt den Plank vom flachen Liegen, das Linie und Neigung ebenso erfuellt.
    /// Am Skelett: bw_plank 0,54 (links) / 1,06 (rechts); flach liegend hoechstens 0,34 (bw_leg_raise_lying),
    /// bw_back_extension_floor bis 0,12. Grenze dazwischen; der Oberarm ist etwa 0,6 Rumpflaengen lang.
    static let plankHandUnterSchulter = 0.45
    /// Crunch-Halten: Hueftwinkel (Betrag) in diesem Bereich (Grad).
    static let crunchHuefte = 60.0...130.0
    /// Crunch-Halten: Schulter mindestens so viel hoeher als die Huefte, je Rumpflaenge dieser Seite.
    /// Am Skelett bw_crunch_hold (Video 29.11.2026, still oben) 0,06-0,15; flach liegend um 0.
    static let crunchSchulterHoch = 0.05
    /// Crunch-Halten: Fuss und Huefte hoechstens so weit (je Rumpflaenge) auseinander in der Hoehe, d.h. liegend.
    /// Am Skelett: bw_crunch_hold (Video 29.11.2026) 0,04-0,12, bw_crunch bis 0,21; die Hocke (bw_squat_floor_touch) ab 0,89.
    static let crunchFussHoechstens = 0.3
    /// Plank von vorn: Hand mindestens so weit (je Schulterbreite) unter der Schulter, d.h. aufgestuetzt.
    /// Tims Aufnahme (29.11.2026): Unterarmstuetz 0,92-1,10; Klappmesser (Arme nach oben) -2,45 bis -0,68.
    static let plankFrontalHandUnterSchulter = 0.6
    /// Plank von vorn: Nase hoechstens so weit (je Schulterbreite) ueber der Schultermitte. Im Stuetz liegt der Kopf
    /// fast auf Schulterhoehe (0,13-0,21), stehend (High Kicks) 0,41-0,80, sitzend (Russian Twist) Median 0,56.
    static let plankFrontalKopfUeberSchulter = 0.35

    /// Haltung erkannt, wenn mindestens eine Seite mit sicheren Punkten die Lage zeigt und keine sichere Seite
    /// dagegen spricht (wie im `Haltezaehler`, ohne die Ruhe, die er beim Crunch-Halten zusaetzlich verlangt).
    /// Fuer andere Signale false.
    public func inHaltung(_ s: Signal) -> Bool {
        let befunde = [Koerperseite.links, .rechts].compactMap { haltungSeite(s, seite: $0) }
        return !befunde.isEmpty && befunde.allSatisfy(\.inLage)
    }

    /// nil, wenn ein noetiger Punkt dieser Seite unsicher ist (Plank: Schulter, Huefte, Knie, Hand;
    /// Crunch-Halten: Schulter, Huefte, Knie, Fuss), der Rumpf zu kurz ist oder das Signal keine Haltung.
    /// Sonst, ob die Lage erfuellt ist, und der Hueftwinkel (Betrag, Grad).
    func haltungSeite(_ s: Signal, seite: Koerperseite) -> (inLage: Bool, huefte: Double)? {
        guard s.istHaltung else { return nil }
        let l = seite == .links
        if s == .haltungPlankFrontal {
            // Ohne Huefte: Stuetz heisst beide Haende deutlich unter ihrer Schulter und Kopf etwa auf Schulterhoehe.
            // Beide Haende muessen sicher sein: in der tiefen Drehung des Russian Twist sinkt der Kopf, und mit nur
            // einer sicheren Hand liefen dort 0,3 s Plank-Zeit. Kein Hueftwinkel (keine Ruheregel), daher 0.
            guard let schulter = sicher(l ? .schulterL : .schulterR), sicher(l ? .ellbogenL : .ellbogenR) != nil,
                  let hand = sicher(l ? .handL : .handR), let nase = sicher(.nase),
                  let andere = sicher(l ? .schulterR : .schulterL),
                  let andereHand = sicher(l ? .handR : .handL) else { return nil }
            let breite = hypot((schulter.x - andere.x) * seitenverhaeltnis, schulter.y - andere.y)
            guard breite >= Self.mindestBezug else { return nil }
            let mitteY = (schulter.y + andere.y) / 2
            let grenze = Self.plankFrontalHandUnterSchulter * breite
            let inLage = hand.y - schulter.y >= grenze && andereHand.y - andere.y >= grenze
                && mitteY - nase.y <= Self.plankFrontalKopfUeberSchulter * breite
            return (inLage, 0)
        }
        guard let schulter = sicher(l ? .schulterL : .schulterR),
              let huefte = sicher(l ? .hueftL : .hueftR),
              let winkel = winkel(.huefte, seite: seite).map(abs) else { return nil }
        let dx = (schulter.x - huefte.x) * seitenverhaeltnis
        let dy = schulter.y - huefte.y
        let rumpf = hypot(dx, dy)
        guard rumpf >= Self.mindestBezug else { return nil }
        // y waechst nach unten: hoeher heisst kleineres y.
        if s == .haltungPlank {
            guard let hand = sicher(l ? .handL : .handR) else { return nil }
            let neigung = atan2(abs(dy), abs(dx)) * 180 / .pi
            let inLage = winkel >= Self.plankLinieMindest && neigung <= Self.plankRumpfHoechstens
                && hand.y - schulter.y >= Self.plankHandUnterSchulter * rumpf
            return (inLage, winkel)
        }
        guard let fuss = sicher(l ? .fussL : .fussR) else { return nil }
        let inLage = Self.crunchHuefte.contains(winkel)
            && huefte.y - schulter.y >= Self.crunchSchulterHoch * rumpf
            && abs(fuss.y - huefte.y) <= Self.crunchFussHoechstens * rumpf
        return (inLage, winkel)
    }
}
