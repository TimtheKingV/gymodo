import Foundation
import Testing
@testable import FitnessMember

/// Der Lauf-Zustand: Uhr-basiert (jetzt - start - pausiert), nicht tick-basiert.
@MainActor
struct FlowLaufTests {

    /// Steuerbare Uhr.
    private final class Uhr: @unchecked Sendable {
        var jetzt = Date(timeIntervalSince1970: 1_800_000_000)
        func weiter(_ s: Double) { jetzt = jetzt.addingTimeInterval(s) }
    }

    /// Drei Schritte 40/20, 40/20, 40/0 -- 160 s plus 3 s Countdown.
    private func flow() -> Flow {
        func schritt(_ n: Int, rest: Int) -> FlowSchritt {
            FlowSchritt(position: n, name: "S\(n)", beschreibung: nil, workS: 40, restS: rest, istWarmup: false)
        }
        return Flow(id: "flow-1", studioId: "st", key: "k", titel: "T", beschreibung: nil, level: nil,
                    schritte: [schritt(1, rest: 20), schritt(2, rest: 20), schritt(3, rest: 0)], dauerS: 160)
    }

    private func lauf(_ uhr: Uhr) -> FlowLauf {
        FlowLauf(flow: flow(), jetzt: { uhr.jetzt })
    }

    @Test func startBeginntMitCountdown() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        #expect(l.zustand == .countdown(restS: 3))
    }

    @Test func nachFuenfSekundenArbeitIstSchrittEins() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        uhr.weiter(5)
        #expect(l.zustand == .arbeit(schritt: 0, restS: 38))
    }

    @Test func pauseUndFortsetzenLaesstRestzeitUnveraendert() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        uhr.weiter(5)
        l.pausieren()
        uhr.weiter(10)
        #expect(l.zustand == .arbeit(schritt: 0, restS: 38))
        l.fortsetzen()
        #expect(l.zustand == .arbeit(schritt: 0, restS: 38))
        uhr.weiter(8)
        #expect(l.zustand == .arbeit(schritt: 0, restS: 30))
    }

    @Test func abbrechenImCountdownLiefertNil() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        uhr.weiter(1)
        #expect(l.abbrechen() == nil)
    }

    @Test func abbrechenInSchrittDreiLiefertAbgebrochenMitLetztemSchritt() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        uhr.weiter(3 + 40 + 20 + 40 + 20 + 5) // Schritt 3 beginnt bei 123 s
        let run = l.abbrechen()
        #expect(run?.outcome == "aborted")
        #expect(run?.lastStep == 3)
        #expect(run?.flowId == "flow-1")
    }

    @Test func abbrechenInDerPauseZaehltDenBeendetenSchritt() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        uhr.weiter(3 + 40 + 5) // Pause nach Schritt 1
        #expect(l.abbrechen()?.lastStep == 1)
    }

    @Test func alleSchritteVorbeiLiefertFinished() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        #expect(l.abgeschlossenerRun() == nil)
        uhr.weiter(163)
        #expect(l.zustand == .fertig)
        let run = l.abgeschlossenerRun()
        #expect(run?.outcome == "finished")
        #expect(run?.lastStep == 3)
    }

    @Test func uhrSpringtFuenfMinutenVorLiefertFertigOhneAbsturz() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        uhr.weiter(5)
        uhr.weiter(300)
        #expect(l.zustand == .fertig)
        #expect(l.abgeschlossenerRun()?.lastStep == 3)
    }

    @Test func abbrechenImLetztenSchrittLiefertAbgebrochenMitSchrittAnzahl() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        uhr.weiter(3 + 40 + 20 + 40 + 20 + 39) // Schritt 3, eine Sekunde vor Schluss
        #expect(l.zustand == .arbeit(schritt: 2, restS: 1))
        let run = l.abbrechen()
        #expect(run?.outcome == "aborted")
        #expect(run?.lastStep == flow().schritte.count)
    }

    @Test func pauseImCountdownFriertDieUhrEinUndFortsetzenLaeuftWeiter() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        uhr.weiter(1)
        #expect(l.zustand == .countdown(restS: 2))
        l.pausieren()
        uhr.weiter(30)
        #expect(l.zustand == .countdown(restS: 2))
        l.fortsetzen()
        #expect(l.zustand == .countdown(restS: 2))
        uhr.weiter(2)
        #expect(l.zustand == .arbeit(schritt: 0, restS: 40))
    }

    @Test func abbrechenWaehrendPauseNutztAbbruchzeitUndLetztenSchritt() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        let start = uhr.jetzt
        uhr.weiter(3 + 40 + 5) // Pause nach Schritt 1
        l.pausieren()
        uhr.weiter(100)
        let run = l.abbrechen()
        #expect(run?.outcome == "aborted")
        #expect(run?.lastStep == 1)
        let format = ISO8601DateFormatter()
        #expect(run?.startedAt == format.string(from: start))
        // Ende = Zeitpunkt des Abbruchs (148 s nach Start), nicht der Pausenbeginn (48 s).
        #expect(run?.endedAt == format.string(from: start.addingTimeInterval(148)))
    }

    // MARK: Messwerte

    /// Acht Schritte 30/10 (Schritt n hat workS 30 + n), Messwerte per Schritt-Index (0-basiert).
    private func langerFlow() -> Flow {
        let schritte = (1...8).map { n in
            FlowSchritt(position: n, name: "S\(n)", beschreibung: nil, workS: 30 + n, restS: n == 8 ? 0 : 10,
                        istWarmup: false)
        }
        return Flow(id: "flow-8", studioId: "st", key: "k8", titel: "Acht", beschreibung: nil, level: nil,
                    schritte: schritte, dauerS: 8 * 30 + 36 + 7 * 10)
    }

    @Test func abgeschlossenerLaufTraegtDieMesswerteMitPositionUndArbeitsdauer() {
        let uhr = Uhr()
        let l = FlowLauf(flow: langerFlow(), jetzt: { uhr.jetzt })
        l.starten()
        uhr.weiter(1000)
        #expect(l.zustand == .fertig)
        let run = l.abgeschlossenerRun(messwerte: [2: .wiederholungen(14), 7: .gehalten(sekunden: 32)],
                                       katalogKeys: [2: "bw_push_up"])
        #expect(run?.schritte == [
            FlowRunSchritt(position: 3, exerciseKey: "bw_push_up", workS: 33, wiederholungen: 14, gehaltenS: nil),
            FlowRunSchritt(position: 8, exerciseKey: nil, workS: 38, wiederholungen: nil, gehaltenS: 32),
        ])
    }

    @Test func ohneMesswerteFehlenDieSchritteGanz() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        uhr.weiter(163)
        #expect(l.abgeschlossenerRun()?.schritte == nil)
        #expect(l.abgeschlossenerRun(messwerte: [:])?.schritte == nil)
    }

    @Test func abbruchTraegtDieBisherigenMesswerteUndVerwirftIndizesAusserhalbDesFlows() {
        let uhr = Uhr()
        let l = lauf(uhr)
        l.starten()
        uhr.weiter(3 + 40 + 20 + 10)
        let run = l.abbrechen(messwerte: [0: .wiederholungen(0), 1: .wiederholungen(5), 9: .wiederholungen(3)])
        #expect(run?.outcome == "aborted")
        #expect(run?.schritte?.map(\.position) == [1, 2])
        #expect(run?.schritte?.first == FlowRunSchritt(position: 1, exerciseKey: nil, workS: 40, wiederholungen: 0,
                                                       gehaltenS: nil))
    }
}
