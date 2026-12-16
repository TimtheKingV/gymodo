import Foundation
import Testing
import UIKit
@testable import FitnessMember

@MainActor
struct FlowBilderTests {

    private actor Zaehler {
        var abrufe = 0
        func zaehle() { abrufe += 1 }
    }

    private func ordner() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("flowbilder-\(UUID().uuidString)")
    }

    private func jpeg() -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8))
        return renderer.jpegData(withCompressionQuality: 0.8) { ctx in
            UIColor.red.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
    }

    private func flow(pfad: String?, url: String?) -> Flow {
        Flow(id: "f", studioId: "s", key: "k", titel: "T", beschreibung: nil, level: nil,
             schritte: [], dauerS: 60, bildPfad: pfad, bildUrl: url)
    }

    private let pfad = "11111111-2222/flow-bilder/k.jpg"

    @Test func ohnePfadKeinBildUndKeinAbruf() async {
        let zaehler = Zaehler()
        let bilder = FlowBilder(ablage: Medienablage(ordner: ordner(), endung: "jpg",
                                                    laden: { _ in await zaehler.zaehle(); return nil }))
        #expect(await bilder.bild(fuer: flow(pfad: nil, url: "https://example.test/a.jpg")) == nil)
        #expect(await zaehler.abrufe == 0)
    }

    @Test func ladenLegtAbUndZweiterAbrufBrauchtKeinNetz() async {
        let daten = jpeg()
        let dir = ordner()
        let erste = FlowBilder(ablage: Medienablage(ordner: dir, endung: "jpg", laden: { _ in daten }))
        let f = flow(pfad: pfad, url: "https://example.test/a.jpg?token=1")
        #expect(await erste.bild(fuer: f) != nil)
        // Frische Instanz (leerer Speicher) mit totem Netz: das Bild liegt auf der Platte.
        let zweite = FlowBilder(ablage: Medienablage(ordner: dir, endung: "jpg", laden: { _ in nil }))
        #expect(await zweite.bild(fuer: f) != nil)
        // Und im Speicher: gleiche Instanz, auch ohne Platte.
        #expect(await erste.bild(fuer: f) != nil)
    }

    @Test func fehlschlagLiefertNilUndVersuchtSpaeterWieder() async {
        let daten = jpeg()
        let zaehler = Zaehler()
        let dir = ordner()
        let bilder = FlowBilder(ablage: Medienablage(ordner: dir, endung: "jpg", laden: { _ in
            await zaehler.zaehle()
            return await zaehler.abrufe == 1 ? nil : daten
        }))
        let f = flow(pfad: pfad, url: "https://example.test/a.jpg")
        #expect(await bilder.bild(fuer: f) == nil)
        #expect(await bilder.bild(fuer: f) != nil)
        #expect(await zaehler.abrufe == 2)
    }

    @Test func abgelaufeneAdresseAberDateiAufDerPlatte() async {
        let daten = jpeg()
        let dir = ordner()
        let erste = FlowBilder(ablage: Medienablage(ordner: dir, endung: "jpg", laden: { _ in daten }))
        _ = await erste.bild(fuer: flow(pfad: pfad, url: "https://example.test/a.jpg?token=alt"))
        let zaehler = Zaehler()
        let zweite = FlowBilder(ablage: Medienablage(ordner: dir, endung: "jpg",
                                                    laden: { _ in await zaehler.zaehle(); return nil }))
        #expect(await zweite.bild(fuer: flow(pfad: pfad, url: "https://example.test/a.jpg?token=neu")) != nil)
        #expect(await zaehler.abrufe == 0)
    }

    @Test func hoechstensEinigeDownloadsZugleich() async {
        let daten = jpeg()
        let zaehler = Gleichzeitig()
        let bilder = FlowBilder(ablage: Medienablage(ordner: ordner(), endung: "jpg", laden: { _ in
            await zaehler.start()
            try? await Task.sleep(for: .milliseconds(20))
            await zaehler.ende()
            return daten
        }), maxGleichzeitig: 2)
        await withTaskGroup(of: Void.self) { gruppe in
            for i in 0..<8 {
                gruppe.addTask { _ = await bilder.bild(fuer: await self.flow(pfad: "s/flow-bilder/\(i).jpg", url: "https://example.test/\(i).jpg")) }
            }
        }
        #expect(await zaehler.spitze <= 2)
        #expect(await zaehler.spitze >= 1)
    }

    private actor Gleichzeitig {
        var aktiv = 0
        var spitze = 0
        func start() { aktiv += 1; spitze = max(spitze, aktiv) }
        func ende() { aktiv -= 1 }
    }
}
