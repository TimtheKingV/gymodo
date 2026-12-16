import AVFoundation
import Koerperbild
import Testing
@testable import FitnessMember

struct FlowAnzeigeTests {
    @Test func uhrKurzZeigtMinutenUndSekunden() {
        #expect(FlowAnzeige.uhrKurz(14) == "0:14")
        #expect(FlowAnzeige.uhrKurz(75) == "1:15")
        #expect(FlowAnzeige.uhrKurz(0) == "0:00")
    }

    @Test func angehaltenZeileArbeitUndPause() {
        func seite(zaehler: String?) -> FlowSeite {
            FlowSeite(schrittIndex: 2, flaeche: .ring, pille: zaehler == nil ? "PAUSE" : nil, zaehler: zaehler,
                      restS: 12, anteil: 0.5, name: "Jumping Jacks", alsNaechstes: zaehler == nil, blickzeile: nil)
        }
        #expect(FlowAnzeige.angehaltenZeile(seite: seite(zaehler: "3 / 20")) == "Jumping Jacks · 3 / 20")
        #expect(FlowAnzeige.angehaltenZeile(seite: seite(zaehler: nil)) == "Jumping Jacks")
    }

    private func flow(art: String? = nil, equipment: [String] = [], level: String? = nil) -> Flow {
        Flow(id: "f", studioId: "s", key: "k", titel: "Titel", beschreibung: nil, level: level,
             schritte: [], dauerS: 720, art: art, fokus: [], bereiche: [], equipment: equipment)
    }

    @Test func metaZeigtOhneEinordnungWederArtNochEquipment() {
        #expect(FlowAnzeige.meta(flow(art: "yoga", level: "mittel")) == "12 min · Mittel")
    }

    @Test func levelStufen() {
        #expect(FlowAnzeige.levelStufe("einsteiger") == 1)
        #expect(FlowAnzeige.levelStufe("mittel") == 2)
        #expect(FlowAnzeige.levelStufe("fortgeschritten") == 3)
        #expect(FlowAnzeige.levelStufe(nil) == nil)
        #expect(FlowAnzeige.levelStufe("unbekannt") == nil)
    }

    @Test func kartenMetaNenntArtUndGeraet() {
        #expect(FlowAnzeige.kartenMeta(flow(art: "kraft", equipment: ["kettlebell", "bank"])) == "Kraft · Kettlebell + Bank")
        #expect(FlowAnzeige.kartenMeta(flow(art: "hiit")) == "HIIT · ohne Gerät")
        #expect(FlowAnzeige.kartenMeta(flow(art: nil, equipment: ["bank"])) == "")
    }

    @Test func gesprochenNenntLevelAlsWort() {
        #expect(FlowAnzeige.gesprochen(flow(art: "kraft", equipment: ["kettlebell"], level: "mittel"))
            == "Titel, 12 min, Mittel, Kraft, Kettlebell")
        #expect(FlowAnzeige.gesprochen(flow()) == "Titel, 12 min")
        #expect(FlowAnzeige.gesprochen(flow(art: "hiit")) == "Titel, 12 min, HIIT, ohne Gerät")
    }
}

private func schritte(_ n: Int) -> [FlowSchritt] {
    (0..<n).map { FlowSchritt(position: $0 + 1, name: "S\($0 + 1)", beschreibung: nil, workS: 40, restS: 20,
                              istWarmup: false, exerciseId: "e\($0)") }
}

struct FlowVideoPlanTests {
    @Test func benoetigteSchritteSindGezeigterUndFolgender() {
        #expect(FlowVideoPlan.benoetigteSchritte(phase: .countdown, anzahl: 3) == [0, 1])
        #expect(FlowVideoPlan.benoetigteSchritte(phase: .arbeit(1), anzahl: 3) == [1, 2])
        #expect(FlowVideoPlan.benoetigteSchritte(phase: .pause(2), anzahl: 3) == [2])
        #expect(FlowVideoPlan.benoetigteSchritte(phase: .fertig, anzahl: 3).isEmpty)
    }

    @Test func eintreffenInLaufenderPhaseGiltErstSpaeter() {
        let asset = AVURLAsset(url: URL(fileURLWithPath: "/x.mp4"))
        var stand = FlowVideoStand()
        stand.eingetroffen("e0", asset: asset, in: .arbeit(0))
        #expect(stand.asset(fuer: "e0", in: .arbeit(0)) == nil)
        #expect(stand.asset(fuer: "e0", in: .pause(1)) === asset)
        #expect(stand.asset(fuer: "e9", in: .pause(1)) == nil)
        #expect(stand.asset(fuer: nil, in: .pause(1)) == nil)
    }

    @Test func vorgeladenesVideoGiltSofort() {
        let asset = AVURLAsset(url: URL(fileURLWithPath: "/x.mp4"))
        let stand = FlowVideoStand(vorgeladen: ["e0": asset])
        #expect(stand.asset(fuer: "e0", in: .countdown) === asset)
    }

    @Test func fehlendeNurFuerGebrauchteSchritteMitVideo() {
        let s = schritte(3)
        let ansichten: [FlowSchrittAnsicht] = [.video(exerciseId: "e0"), .ring, .video(exerciseId: "e2")]
        let asset = AVURLAsset(url: URL(fileURLWithPath: "/x.mp4"))
        #expect(FlowVideoStand.fehlende(schritte: s, ansichten: ansichten, phase: .countdown, stand: FlowVideoStand())
            == ["e0"])
        #expect(FlowVideoStand.fehlende(schritte: s, ansichten: ansichten, phase: .arbeit(1), stand: FlowVideoStand())
            == ["e2"])
        #expect(FlowVideoStand.fehlende(schritte: s, ansichten: ansichten, phase: .countdown,
                                        stand: FlowVideoStand(vorgeladen: ["e0": asset])).isEmpty)
    }
}
