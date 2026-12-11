import XCTest
@testable import Koerperbild

/// Suchlauf (nur auf Abruf): Spielt die Skelette der Uebungsvideos aller Flows fuer jede Kombination aus
/// Profil, Signal, Seite und Beginn 40 s lang durch den `FlowZaehler`, wie `FlowZaehlerAbspielTests`.
/// Laeuft nur mit `FLOW_SUCHLAUF=<liste.txt>` (je Zeile ein Katalogschluessel) und schreibt eine TSV nach
/// `FLOW_SUCHLAUF_AUS`. Erwartet ist nichts: ausgewertet wird die Tabelle.
final class FlowSuchlaufTests: XCTestCase {
    private let wurzel: String = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().path

    static let profile: [Kameraprofil] = [.ganzkoerperStehend, .ganzkoerperFrontal, .oberkoerper, .stuetzBoden, .liegend]
    static let signale: [Signal] = [.ellbogen, .schulter, .huefte, .knie, .hueftHoehe, .knieZuSchulter,
                                    .fussZuSchulter, .handHoehe, .fussHoehe, .haendeSeitlich, .beckenHoehe, .schulterKnieFuss]

    func testSuchlauf() throws {
        let env = ProcessInfo.processInfo.environment
        guard let liste = env["FLOW_SUCHLAUF"], let aus = env["FLOW_SUCHLAUF_AUS"] else {
            throw XCTSkip("nur mit FLOW_SUCHLAUF")
        }
        let keys = try String(contentsOfFile: liste, encoding: .utf8)
            .split(separator: "\n").map(String.init).filter { !$0.isEmpty }
        var zeilen = ["key\tprofil\tsignal\tseite\tbeginnt\tdurchlaeufe\tgezaehlt\terkannt\tskelett"]
        for key in keys {
            let folge = try Skelettfolge(daten: Data(contentsOf: URL(
                fileURLWithPath: wurzel + "/data/koerperbild/skelette/\(key).skelett.json")))
            let skelett = Double(folge.bilder.filter { $0 != nil }.count) / Double(folge.bilder.count)
            for profil in Self.profile {
                for signal in Self.signale {
                    for seite in [Seitenwahl.beide, .jede] {
                        for beginnt in [Tempophase.senken, .heben] {
                            guard let vorgabe = Kameravorgabe(profil: profil, signal: signal, seite: seite) else { continue }
                            var z = FlowZaehler(vorgabe: vorgabe,
                                                tempo: Uebungstempo(senken: 1, halten: 0, heben: 1, beginntMit: beginnt))
                            var bilder = 0, erkannt = 0, durchlaeufe = 0
                            z.start(t: 0)
                            while Double(bilder) / folge.bildrate < 40 {
                                for bild in folge.bilder {
                                    z.bild(t: Double(bilder) / folge.bildrate, skelett: bild)
                                    bilder += 1
                                    if z.erkannt { erkannt += 1 }
                                }
                                durchlaeufe += 1
                            }
                            zeilen.append([key, profil.rawValue, signal.rawValue, seite.rawValue, beginnt.rawValue,
                                           "\(durchlaeufe)", "\(z.wiederholungen)",
                                           String(format: "%.3f", Double(erkannt) / Double(bilder)),
                                           String(format: "%.3f", skelett)].joined(separator: "\t"))
                        }
                    }
                }
            }
        }
        try (zeilen.joined(separator: "\n") + "\n").write(toFile: aus, atomically: true, encoding: .utf8)
    }
}
