import Foundation
import Testing
import UIKit
@testable import FitnessMember

@MainActor
struct SchrittBilderTests {

    private actor Zaehler {
        var abrufe = 0
        func zaehle() { abrufe += 1 }
    }

    private func ordner() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("schrittbilder-\(UUID().uuidString)")
    }

    private nonisolated static func rot() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { ctx in
            UIColor.red.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
    }

    private let video = URL(fileURLWithPath: "/tmp/abc123.mp4")

    @Test func ohneVideoKeinBildUndKeinStandbild() async {
        let zaehler = Zaehler()
        let dir = ordner()
        let bilder = SchrittBilder(ordner: dir, standbild: { _ in await zaehler.zaehle(); return Self.rot() })
        #expect(await bilder.bild(exerciseId: "u1", video: { nil }) == nil)
        #expect(await zaehler.abrufe == 0)
    }

    @Test func zweiterAbrufKommtAusDemSpeicher() async {
        let zaehler = Zaehler()
        let dir = ordner()
        defer { try? FileManager.default.removeItem(at: dir) }
        let bilder = SchrittBilder(ordner: dir, standbild: { _ in await zaehler.zaehle(); return Self.rot() })
        let video = video
        #expect(await bilder.bild(exerciseId: "u1", video: { video }) != nil)
        #expect(await bilder.bild(exerciseId: "u1", video: { video }) != nil)
        #expect(await zaehler.abrufe == 1)
    }

    @Test func neueInstanzLiestVonDerPlatte() async {
        let zaehler = Zaehler()
        let dir = ordner()
        defer { try? FileManager.default.removeItem(at: dir) }
        let video = video
        let erste = SchrittBilder(ordner: dir, standbild: { _ in await zaehler.zaehle(); return Self.rot() })
        #expect(await erste.bild(exerciseId: "u1", video: { video }) != nil)
        #expect(FileManager.default.fileExists(atPath: dir.appendingPathComponent("abc123.jpg").path))
        let zweite = SchrittBilder(ordner: dir, standbild: { _ in await zaehler.zaehle(); return nil })
        #expect(await zweite.bild(exerciseId: "u1", video: { video }) != nil)
        #expect(await zaehler.abrufe == 1)
    }

    @Test func gleichzeitigeAnfragenErzeugenEinStandbild() async {
        let zaehler = Zaehler()
        let dir = ordner()
        defer { try? FileManager.default.removeItem(at: dir) }
        let video = video
        let bilder = SchrittBilder(ordner: dir, standbild: { _ in
            await zaehler.zaehle()
            try? await Task.sleep(for: .milliseconds(50))
            return Self.rot()
        })
        async let a = bilder.bild(exerciseId: "u1", video: { video })
        async let b = bilder.bild(exerciseId: "u1", video: { video })
        let (eins, zwei) = await (a, b)
        #expect(eins != nil && zwei != nil)
        #expect(await zaehler.abrufe == 1)
    }

    @Test func fehlschlagWirdNichtGemerkt() async {
        let zaehler = Zaehler()
        let dir = ordner()
        defer { try? FileManager.default.removeItem(at: dir) }
        let video = video
        let bilder = SchrittBilder(ordner: dir, standbild: { _ in
            await zaehler.zaehle()
            return await zaehler.abrufe == 1 ? nil : Self.rot()
        })
        #expect(await bilder.bild(exerciseId: "u1", video: { video }) == nil)
        #expect(await bilder.bild(exerciseId: "u1", video: { video }) != nil)
        #expect(await zaehler.abrufe == 2)
    }
}
