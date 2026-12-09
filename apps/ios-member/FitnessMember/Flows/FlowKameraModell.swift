import Foundation
import Koerperbild
import Observation
import QuartzCore

/// Was die Kamera in einem Schritt tut: nichts, nur das Bild zeigen oder zaehlen.
enum FlowKameraArt: Equatable { case keine, bild, zaehlen }

/// Was die Kamera in einem Flow-Zustand tun soll.
enum FlowKameraSoll: Equatable {
    case aus
    /// Die Kamera laeuft schon fuer den kommenden Schritt, gezaehlt wird noch nicht.
    case vorlauf(Int)
    /// Arbeitsphase eines Kamera-Schritts.
    case zaehlen(Int)
    /// Arbeitsphase eines Schritts ohne Zaehlung: die Kamera zeigt nur das Bild.
    case bild(Int)
}

/// Eine Zeile im Fertig-Bildschirm: "Liegestütze 14" oder "Plank 32 s gehalten".
struct FlowFertigZeile: Equatable, Identifiable {
    let schrittIndex: Int
    let name: String
    let messwert: FlowMesswert
    var id: Int { schrittIndex }
}

/// Reine Entscheidungen rund um die Kamera des Flows, ohne Kamera und Uhr.
enum FlowKameraPlan {
    /// .kamera -> .zaehlen, .video -> .bild, .ring -> .keine
    static func art(_ ansicht: FlowSchrittAnsicht) -> FlowKameraArt {
        switch ansicht {
        case .kamera: .zaehlen
        case .video: .bild
        case .ring: .keine
        }
    }

    /// Der Countdown ist der Vorlauf vor Schritt 1; er ist kuerzer als der Vorlauf.
    static func soll(_ zustand: FlowZustand, art: (Int) -> FlowKameraArt) -> FlowKameraSoll {
        switch zustand {
        case .countdown(let rest):
            return art(0) != .keine && rest <= FlowKameraModell.vorlaufS ? .vorlauf(0) : .aus
        case .pause(let naechster, let rest):
            return art(naechster) != .keine && rest <= FlowKameraModell.vorlaufS ? .vorlauf(naechster) : .aus
        case .arbeit(let schritt, _):
            switch art(schritt) {
            case .zaehlen: return .zaehlen(schritt)
            case .bild: return .bild(schritt)
            case .keine: return .aus
            }
        case .fertig:
            return .aus
        }
    }

    /// Die gemessenen Schritte in Schrittfolge; Schritte ohne Messung fehlen.
    static func fertigZeilen(schritte: [FlowSchritt], gemessen: [Int: FlowMesswert]) -> [FlowFertigZeile] {
        gemessen.keys.sorted().compactMap { i in
            guard schritte.indices.contains(i), let m = gemessen[i] else { return nil }
            return FlowFertigZeile(schrittIndex: i, name: schritte[i].name, messwert: m)
        }
    }
}

/// Die Kamera eines Flows: einmal Aufstellen vor dem Start, dann je Schritt mit Uebung Kamera an
/// (5 s vor Ende der Pause); in zaehlbaren Schritten zaehlt sie in der Arbeitsphase, in Video-Schritten
/// zeigt sie nur das Bild. Die Flow-Uhr bestimmt alles; das Modell
/// folgt nur ihrem Zustand (`folge`) und wartet nie. Ein Kamerafehler setzt hoechstens `hinweis`.
@MainActor @Observable
final class FlowKameraModell {
    enum Start: Equatable { case aufstellen, erlaubnisFehlt, kameraFehlt, bereit, ohneKamera }

    /// So viele Sekunden vor Ende der Pause startet die Kamera.
    nonisolated static let vorlaufS = 5
    static let hinweisText = "Kamera sieht dich gerade nicht"
    /// Kommt so lange kein Bild, speist der Leerlauf ein leeres Bild ein (Welle und Hinweis laufen weiter).
    static let bildluecke: TimeInterval = 0.5
    /// Die Aufstellpruefung: stehend, Schulter, Huefte, Knie und Fuss einer Seite.
    static let aufstellVorgabe = Kameravorgabe(profil: .ganzkoerperStehend, signal: .knie, seite: .beide)!

    private(set) var start: Start
    /// Aufstellen oder sein Hinweis steht noch an; der Lauf hat nicht begonnen.
    var vorDemStart: Bool {
        switch start {
        case .aufstellen, .erlaubnisFehlt, .kameraFehlt: true
        case .bereit, .ohneKamera: false
        }
    }
    /// false nach "Ohne Kamera starten", ohne Erlaubnis und bei Flows ohne Zaehlschritt.
    var mitKamera: Bool { hatKameraSchritt && start == .bereit }
    /// Nur waehrend der Arbeitsphase eines Kamera-Schritts.
    private(set) var zaehler: FlowZaehler?
    private(set) var letztesSkelett: Skelett?
    var ziel: Livebildziel {
        Livebildziel(ebene: aktiveQuelle?.anzeige, gespiegelt: aktiveQuelle is FrontkameraQuelle)
    }
    private(set) var hinweis: String?
    /// Schritt-Index (0-basiert) -> Wiederholungen oder gehaltene Sekunden; nur Schritte, in denen die
    /// Kamera Bilder lieferte.
    private(set) var gemessen: [Int: FlowMesswert] = [:]
    /// Wie `gemessen`, dazu der laufende Kamera-Schritt, sobald er Bilder hatte. Der Lauf wird beim Wechsel
    /// nach .fertig (oder beim Abbrechen) gemeldet, bevor `folge` den letzten Schritt in `gemessen` ablegt;
    /// auch nach `schliessen()` bleibt der Stand.
    var messwerte: [Int: FlowMesswert] {
        var alle = gemessen
        if let k = aktiverSchritt, let z = zaehler, bilderImSchritt { alle[k] = z.messwert }
        return alle
    }

    private enum Einsatz: Equatable { case aufstellen, schritt(Int) }

    private let schritte: [FlowSchritt]
    /// Je Schritt der Kamera-Start; nil nur bei Schritten ohne Uebung.
    private let kameraStarts: [KameraStart?]
    private let arten: [FlowKameraArt]
    /// Der Flow hat mindestens einen Zaehlschritt (nur dann braucht er die Kamera).
    private let hatKameraSchritt: Bool
    private let quellenFabrik: @MainActor (KameraStart) -> any Bildquelle
    private let erlaubnis: () -> Kameraerlaubnis
    private let anfragen: () async -> Kameraerlaubnis
    private let uhr: () -> TimeInterval
    private let leerlaufTakt: Duration?
    /// Nur Debug: schreibt die Gelenkpunkte je Kamera-Schritt mit (`FlowMitschnittDateien`).
    @ObservationIgnored private let mitschnitt: FlowMitschnitt?

    private var aktiveQuelle: (any Bildquelle)?
    /// Die zuletzt gebaute Quelle und fuer welche Uebung: dieselbe Uebung (Aufstellen und erster Schritt,
    /// wiederholte Uebungen) nimmt dieselbe Quelle, deren Stopp und Start dann sicher hintereinander laufen.
    @ObservationIgnored private var letzteQuelle: (exerciseId: String, quelle: any Bildquelle)?
    private var einsatz: Einsatz?
    private var kameraLaeuft = false
    /// Zaehlt Starts und Stopps; ein Start, der nach einem Stopp zurueckkehrt, gilt nicht mehr.
    @ObservationIgnored private var startNummer = 0
    /// Bildzeit -> Modelluhr, gemessen am ersten Bild nach jedem Start.
    @ObservationIgnored private var versatz: TimeInterval?
    @ObservationIgnored private var letzterBildEmpfang: TimeInterval?
    @ObservationIgnored private var pruefung = Erkennungspruefung(vorgabe: FlowKameraModell.aufstellVorgabe)

    /// Der Schritt, fuer den die Kamera gerade laufen soll (Vorlauf oder Arbeit).
    private var zielSchritt: Int?
    /// In diesem Schritt ist die Kamera gescheitert; erst der naechste Kamera-Schritt versucht es neu.
    private var fehlerSchritt: Int?
    private var aktiverSchritt: Int?
    /// Der Zaehler des kommenden Schritts sieht schon im Vorlauf Bilder (Startlage), zaehlt aber nicht.
    @ObservationIgnored private var vorbereitet: (schritt: Int, zaehler: FlowZaehler)?
    @ObservationIgnored private var bilderImSchritt = false
    /// Der laufende Uhr-Schritt, dessen Bilder in den Mitschnitt gehen (nur mit Mitschnitt gesetzt).
    @ObservationIgnored private var bildSchritt: Int?
    @ObservationIgnored private var bildAngehalten = false
    @ObservationIgnored private var angehalten = false
    @ObservationIgnored private var flowPausiert = false
    @ObservationIgnored private var leerlauf: Task<Void, Never>?
    /// scenePhase != .active: keine Kamerastarts, keine Fehlersperre.
    @ObservationIgnored private var nichtAktiv = false

    /// `uhr` muss dieselbe Zeitbasis wie die Bilder haben oder wird ueber `versatz` angeglichen;
    /// `leerlaufTakt` nil schaltet den Leerlauf-Takt ab (Tests rufen `leerlaufPruefen()` selbst).
    init(flow: Flow, uebungen: FlowUebungen,
         quelle: @escaping @MainActor (KameraStart) -> any Bildquelle = Bildquellen.fuer,
         erlaubnis: @escaping () -> Kameraerlaubnis = { .aktuell },
         anfragen: @escaping () async -> Kameraerlaubnis = Kameraerlaubnis.anfragen,
         uhr: @escaping () -> TimeInterval = CACurrentMediaTime,
         leerlaufTakt: Duration? = .milliseconds(250),
         mitschnitt: FlowMitschnitt? = nil) {
        schritte = flow.schritte
        let ansichten = flow.schritte.map { uebungen.ansicht($0, mitKamera: true) }
        arten = ansichten.map(FlowKameraPlan.art)
        kameraStarts = zip(flow.schritte, ansichten).map { schritt, ansicht in
            switch ansicht {
            case .kamera(let start): return start
            case .video(let exerciseId): return Self.bildStart(exerciseId: exerciseId, name: schritt.name)
            case .ring: return nil
            }
        }
        hatKameraSchritt = arten.contains(.zaehlen)
        start = hatKameraSchritt ? .aufstellen : .bereit
        quellenFabrik = quelle
        self.erlaubnis = erlaubnis
        self.anfragen = anfragen
        self.uhr = uhr
        self.leerlaufTakt = leerlaufTakt
        self.mitschnitt = mitschnitt
    }

    // MARK: Vor dem Start

    /// Fragt die Erlaubnis, startet die Kamera und prueft `ganzkoerper_stehend`; bestanden -> `.bereit`.
    /// Wiederholbar (Rueckkehr aus den Einstellungen oder dem Hintergrund).
    func aufstellenBeginnen() async {
        guard hatKameraSchritt, start != .bereit, start != .ohneKamera else { return }
        if kameraLaeuft, einsatz == .aufstellen { return }
        var stand = erlaubnis()
        if stand == .offen {
            stand = await anfragen()
            // Waehrend der Frage kann "Ohne Kamera starten" gekommen sein.
            guard start != .bereit, start != .ohneKamera, !kameraLaeuft else { return }
        }
        guard stand == .erlaubt else {
            start = .erlaubnisFehlt
            return
        }
        start = .aufstellen
        pruefung = Erkennungspruefung(vorgabe: Self.aufstellVorgabe)
        await kameraAn(.aufstellen, start: aufstellStart())
    }

    func ohneKameraStarten() {
        kameraAus()
        start = .ohneKamera
    }

    /// Fuer die Bildquelle (im Debug-Build spielt sie das Video dieser Uebung ab) mit der Aufstellvorgabe.
    private func aufstellStart() -> KameraStart {
        let erster = zip(arten, kameraStarts).first { $0.0 == .zaehlen }?.1
        return Self.aufstellStart(exerciseId: erster?.exerciseId ?? "aufstellen", name: erster?.name ?? "Aufstellen",
                                  vorlage: erster)
    }

    /// Ein Schritt ohne Zaehlung: eigene Quelle je Uebung, Vorgabe wie beim Aufstellen.
    private static func bildStart(exerciseId: String, name: String) -> KameraStart {
        aufstellStart(exerciseId: exerciseId, name: name, vorlage: nil)
    }

    private static func aufstellStart(exerciseId: String, name: String, vorlage: KameraStart?) -> KameraStart {
        KameraStart(exerciseId: exerciseId, name: name, geraet: nil, vorgabe: aufstellVorgabe,
                    tempo: vorlage?.tempo ?? .standard(beginntMit: .senken),
                    sollWiederholungen: nil, satzZiel: 1, katalogKey: vorlage?.katalogKey)
    }

    // MARK: Waehrend des Flows

    /// Bei jedem Wechsel des Flow-Zustands und bei Anhalten/Weiter aufrufen.
    func folge(_ zustand: FlowZustand, pausiert: Bool) async {
        let soll = mitKamera
            ? FlowKameraPlan.soll(zustand) { [arten] in arten.indices.contains($0) ? arten[$0] : .keine }
            : .aus
        flowPausiert = pausiert
        if let aktiv = aktiverSchritt, soll != .zaehlen(aktiv) { schrittAbschliessen() }
        if let b = bildSchritt, soll != .bild(b) { bildSchrittAbschliessen() }
        switch soll {
        case .aus:
            zielSchritt = nil
            vorbereitet = nil
            kameraAus()
            hinweisAktualisieren()
        case .vorlauf(let n):
            zielSchritt = n
            if arten[n] == .zaehlen, vorbereitet?.schritt != n, let start = kameraStarts[n] {
                vorbereitet = (n, FlowZaehler(vorgabe: start.vorgabe, tempo: start.tempo))
            }
            hinweisAktualisieren()
            await schrittKameraAn(n)
        case .zaehlen(let k):
            zielSchritt = k
            if aktiverSchritt != k { schrittBeginnen(k) } else if leerlauf == nil { leerlaufStarten() }
            anhaltenAnwenden(pausiert)
            hinweisAktualisieren()
            await schrittKameraAn(k)
        case .bild(let k):
            zielSchritt = k
            vorbereitet = nil
            if bildSchritt != k { bildSchrittBeginnen(k) }
            bildAnhaltenAnwenden(pausiert)
            hinweisAktualisieren()
            await schrittKameraAn(k)
        }
    }

    /// scenePhase != .active: Kamera aus und zu, auch wenn die Uhr in `.inactive` weiter `folge` ruft;
    /// ein Ausfall in dieser Zeit sperrt keinen Schritt. Zurueck in `.active` darf `folge` sie wieder starten.
    func szeneAktiv(_ aktiv: Bool) {
        nichtAktiv = !aktiv
        if !aktiv {
            kameraAus()
            mitschnittSichern()
        }
    }

    /// Kamera aus und Leerlauf-Takt beendet (Abbrechen, Fertig, Verlassen); der Stand der Zaehlung bleibt,
    /// der Idle-Timer unberuehrt. Ein spaeteres `folge` in einer Arbeitsphase startet beides wieder.
    func schliessen() {
        kameraAus()
        mitschnittSichern()
        leerlauf?.cancel()
        leerlauf = nil
    }

    /// Ob der Leerlauf-Takt laeuft (fuer Tests).
    var leerlaufLaeuft: Bool { leerlauf != nil }

    /// Ohne Bilder (Kamera aus, gescheitert, Bildrate eingebrochen) bekommt der Zaehler die Uhr als leeres Bild:
    /// so laufen Welle und Hinweis weiter. Ruft der Leerlauf-Takt auf.
    func leerlaufPruefen() {
        guard var z = zaehler, !angehalten else { return }
        let jetzt = uhr()
        if kameraLaeuft, let letzter = letzterBildEmpfang, jetzt - letzter < Self.bildluecke { return }
        z.bild(t: jetzt, skelett: nil)
        zaehler = z
        mitschnitt?.bild(t: jetzt, skelett: nil)
        letztesSkelett = nil
        hinweisAktualisieren()
    }

    private func schrittBeginnen(_ k: Int) {
        guard let start = kameraStarts[k] else { return }
        var z = FlowZaehler(vorgabe: start.vorgabe, tempo: start.tempo)
        if let v = vorbereitet, v.schritt == k { z = v.zaehler }
        vorbereitet = nil
        let jetzt = uhr()
        z.start(t: jetzt)
        mitschnitt?.schrittBegonnen(schritt: k, start: start, t: jetzt, zaehlt: true)
        zaehler = z
        aktiverSchritt = k
        bilderImSchritt = false
        angehalten = false
        leerlaufStarten()
    }

    /// Der angefangene Schritt kommt in die Datei, mit dem Stand, den die App gerade zeigt.
    /// Auch ein Schritt, der nur im Vorlauf war (Abbruch im Countdown oder in der Pause).
    private func mitschnittSichern() {
        mitschnitt?.schrittBeendet(messwert: aktiverSchritt.flatMap { messwerte[$0] })
    }

    private func schrittAbschliessen() {
        if let k = aktiverSchritt, let z = zaehler, bilderImSchritt { gemessen[k] = z.messwert }
        mitschnittSichern()
        leerlauf?.cancel()
        leerlauf = nil
        zaehler = nil
        aktiverSchritt = nil
        bilderImSchritt = false
        angehalten = false
    }

    /// Uhr-Schritt: nichts wird gezaehlt, nur der Mitschnitt bekommt Start, Bilder und Pausen.
    private func bildSchrittBeginnen(_ k: Int) {
        guard let mitschnitt, let start = kameraStarts[k] else { return }
        mitschnitt.schrittBegonnen(schritt: k, start: start, t: uhr(), zaehlt: false)
        bildSchritt = k
        bildAngehalten = false
    }

    private func bildSchrittAbschliessen() {
        mitschnitt?.schrittBeendet(messwert: nil)
        bildSchritt = nil
        bildAngehalten = false
    }

    private func bildAnhaltenAnwenden(_ pausiert: Bool) {
        guard bildSchritt != nil, pausiert != bildAngehalten else { return }
        let jetzt = uhr()
        if pausiert { mitschnitt?.angehalten(t: jetzt) } else { mitschnitt?.fortgesetzt(t: jetzt) }
        bildAngehalten = pausiert
    }

    private func anhaltenAnwenden(_ pausiert: Bool) {
        guard var z = zaehler, pausiert != angehalten else { return }
        let jetzt = uhr()
        if pausiert {
            z.anhalten(t: jetzt)
            mitschnitt?.angehalten(t: jetzt)
        } else {
            z.fortsetzen(t: jetzt)
            mitschnitt?.fortgesetzt(t: jetzt)
        }
        zaehler = z
        angehalten = pausiert
    }

    private func leerlaufStarten() {
        leerlauf?.cancel()
        guard let takt = leerlaufTakt else { return }
        leerlauf = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: takt)
                guard !Task.isCancelled, let self else { return }
                self.leerlaufPruefen()
            }
        }
    }

    private func hinweisAktualisieren() {
        // Nur Zaehlschritte melden einen Kameraausfall; ein Nur-Bild-Schritt bleibt still.
        var gescheitert = false
        if let ziel = zielSchritt, fehlerSchritt == ziel, arten[ziel] == .zaehlen { gescheitert = true }
        let neu = gescheitert || zaehler?.erkannt == false ? Self.hinweisText : nil
        if hinweis != neu { hinweis = neu }
    }

    // MARK: Kamera

    private func schrittKameraAn(_ i: Int) async {
        guard let start = kameraStarts[i], fehlerSchritt != i else { return }
        await kameraAn(.schritt(i), start: start)
    }

    /// Eine andere Uebung bekommt eine eigene Quelle (die Abspielquelle zeigt die Uebung des Schritts).
    private func kameraAn(_ neu: Einsatz, start: KameraStart) async {
        if kameraLaeuft, einsatz == neu { return }
        guard !nichtAktiv else { return }
        kameraAus()
        startNummer += 1
        let nummer = startNummer
        let quelle: any Bildquelle
        if let letzte = letzteQuelle, letzte.exerciseId == start.exerciseId {
            quelle = letzte.quelle
        } else {
            quelle = quellenFabrik(start)
            letzteQuelle = (start.exerciseId, quelle)
        }
        aktiveQuelle = quelle
        einsatz = neu
        kameraLaeuft = true
        versatz = nil
        letzterBildEmpfang = nil
        quelle.beiFehler = { [weak self] in self?.kameraAusgefallen(nummer: nummer) }
        do {
            try await quelle.starten { [weak self] bild in self?.bildEmpfangen(bild, nummer: nummer) }
            // Ein Stopp kam dazwischen und hat eine andere Quelle hinterlassen: diese wieder aus.
            if nummer != startNummer, aktiveQuelle !== quelle { quelle.stoppen() }
        } catch {
            guard nummer == startNummer else { return }
            kameraAus()
            gescheitert(neu, nichtErlaubt: (error as? BildquellenFehler) == .nichtErlaubt)
        }
    }

    private func kameraAus() {
        startNummer += 1
        kameraLaeuft = false
        aktiveQuelle?.stoppen()
        aktiveQuelle = nil
        einsatz = nil
        letztesSkelett = nil
    }

    /// Kann fuer einen Ausfall zweimal kommen; das zweite Mal ist wirkungslos.
    private func kameraAusgefallen(nummer: Int) {
        guard nummer == startNummer, kameraLaeuft, let betroffen = einsatz else { return }
        kameraAus()
        gescheitert(betroffen, nichtErlaubt: false)
    }

    private func gescheitert(_ betroffen: Einsatz, nichtErlaubt: Bool) {
        // Ausserhalb von .active beendet das System die Kamera; das ist kein Fehler des Schritts.
        guard !nichtAktiv else { return }
        switch betroffen {
        case .aufstellen:
            if start == .aufstellen { start = nichtErlaubt ? .erlaubnisFehlt : .kameraFehlt }
        case .schritt(let i):
            fehlerSchritt = i
            hinweisAktualisieren()
        }
    }

    // MARK: Bilder

    private func bildEmpfangen(_ bild: Kamerabild, nummer: Int) {
        guard nummer == startNummer, kameraLaeuft, let einsatz else { return }
        let jetzt = uhr()
        let versatz = self.versatz ?? jetzt - bild.t
        self.versatz = versatz
        let t = bild.t + versatz
        letzterBildEmpfang = jetzt
        letztesSkelett = bild.skelett
        switch einsatz {
        case .aufstellen:
            pruefung.eingabe(t: t, skelett: bild.skelett)
            if pruefung.bestanden, start == .aufstellen {
                kameraAus()
                start = .bereit
            }
        case .schritt(let i):
            guard !flowPausiert else { return }
            if i == aktiverSchritt, var z = zaehler {
                z.bild(t: t, skelett: bild.skelett)
                zaehler = z
                mitschnitt?.bild(t: t, skelett: bild.skelett)
                bilderImSchritt = true
                hinweisAktualisieren()
            } else if var v = vorbereitet, v.schritt == i {
                v.zaehler.bild(t: t, skelett: bild.skelett)
                vorbereitet = v
                if let start = kameraStarts[i] {
                    mitschnitt?.vorlaufBild(schritt: i, start: start, t: t, skelett: bild.skelett, zaehlt: true)
                }
            } else if i == bildSchritt {
                mitschnitt?.bild(t: t, skelett: bild.skelett)
            } else if arten[i] == .bild, zielSchritt == i, let start = kameraStarts[i] {
                // Vorlauf eines Uhr-Schritts: kein Zaehler, nur der Mitschnitt.
                mitschnitt?.vorlaufBild(schritt: i, start: start, t: t, skelett: bild.skelett, zaehlt: false)
            }
        }
    }
}
