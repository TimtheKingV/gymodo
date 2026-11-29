import Foundation
import Testing
import Koerperbild
@testable import FitnessMember

@Suite("Uebung: Kameraprofil und Tempo")
struct UebungKameraTests {
    private func dekodiere(_ json: String) throws -> BootstrapResponse.Exercise {
        try JSONDecoder().decode(BootstrapResponse.Exercise.self, from: Data(json.utf8))
    }

    @Test func alterServerOhneFelder() throws {
        let u = try dekodiere(#"{"id":"e1","name":"Curl","volumeKind":"reps","targetMin":8,"targetMax":12}"#)
        #expect(u.kamera == nil)
        #expect(u.kameravorgabe == nil)
        #expect(u.uebungstempo == nil)
    }

    @Test func kniebeugeMitTempo() throws {
        let u = try dekodiere(#"{"id":"e1","name":"Kniebeuge","volumeKind":"reps","targetMin":8,"targetMax":12,"kamera":{"profil":"ganzkoerper_stehend","signal":"knie","seite":"beide","beginntMit":"senken"},"tempo":{"senkenS":3,"haltenS":1,"hebenS":2}}"#)
        #expect(u.kameravorgabe == Kameravorgabe(profil: .ganzkoerperStehend, signal: .knie, seite: .beide))
        #expect(u.uebungstempo == Uebungstempo(senken: 3, halten: 1, heben: 2, beginntMit: .senken))
    }

    @Test func ohneTempoGiltDerStandard() throws {
        let u = try dekodiere(#"{"id":"e1","name":"Curl","volumeKind":"reps","targetMin":8,"targetMax":12,"kamera":{"profil":"ohne_kamera","signal":null,"seite":null,"beginntMit":"heben"}}"#)
        #expect(u.kameravorgabe?.profil == .ohneKamera)
        #expect(u.kameravorgabe?.seite == .beide)
        #expect(u.uebungstempo == .standard(beginntMit: .heben))
    }

    @Test func unbekanntesProfilVomNeuerenServer() throws {
        let u = try dekodiere(#"{"id":"e1","name":"X","volumeKind":"reps","targetMin":8,"targetMax":12,"kamera":{"profil":"kopfstand","signal":"knie","seite":"beide","beginntMit":"heben"}}"#)
        #expect(u.kameravorgabe == nil)
        #expect(u.uebungstempo == nil)
    }

    @Test func kaputtesKameraObjektLaesstDieUebungLeben() throws {
        let u = try dekodiere(#"{"id":"e1","name":"X","volumeKind":"reps","targetMin":8,"targetMax":12,"kamera":{"profil":7}}"#)
        #expect(u.name == "X")
        #expect(u.kamera == nil)
    }

    @Test func sekundenUebungHatNieEineVorgabe() throws {
        let u = try dekodiere(#"{"id":"e1","name":"Plank","volumeKind":"seconds","targetMin":30,"targetMax":60,"kamera":{"profil":"ohne_kamera","signal":null,"seite":null,"beginntMit":"heben"}}"#)
        #expect(u.kameravorgabe == nil)
    }

    @Test func kameraprofilOhneSignalGiltNicht() throws {
        let u = try dekodiere(#"{"id":"e1","name":"X","volumeKind":"reps","targetMin":8,"targetMax":12,"kamera":{"profil":"oberkoerper","signal":null,"seite":"links","beginntMit":"heben"}}"#)
        #expect(u.kameravorgabe == nil)
    }

    @Test func unbekanntesBeginntMitSturztNicht() throws {
        let u = try dekodiere(#"{"id":"e1","name":"X","volumeKind":"reps","targetMin":8,"targetMax":12,"kamera":{"profil":"ohne_kamera","signal":null,"seite":null,"beginntMit":"halten"}}"#)
        #expect(u.kameravorgabe == nil)
        #expect(u.uebungstempo == nil)
    }

    // MARK: Im Flow (Spec 5.1a)

    @Test func flowErlaubtSekundenUebungMitHaltung() throws {
        let u = try dekodiere(#"{"id":"e1","name":"Plank","volumeKind":"seconds","targetMin":30,"targetMax":60,"kamera":{"profil":"stuetz_boden","signal":"haltung_plank","seite":"beide","beginntMit":"senken"},"tempo":{"senkenS":1,"haltenS":0,"hebenS":1}}"#)
        #expect(u.kameravorgabe(imFlow: true) == Kameravorgabe(profil: .stuetzBoden, signal: .haltungPlank, seite: .beide))
        #expect(u.kameravorgabe == nil)
        #expect(u.kameraStart(satzZiel: 1, sollWiederholungen: nil, imFlow: true)?.vorgabe.signal == .haltungPlank)
        #expect(u.kameraStart(satzZiel: 1, sollWiederholungen: nil) == nil)
    }

    @Test func flowLiestSeiteJedeUndNeueSignale() throws {
        let u = try dekodiere(#"{"id":"e1","name":"Mountain Climber","volumeKind":"seconds","targetMin":30,"targetMax":45,"kamera":{"profil":"stuetz_boden","signal":"knie_zu_schulter","seite":"jede","beginntMit":"senken"}}"#)
        let vorgabe = u.kameravorgabe(imFlow: true)
        #expect(vorgabe?.seite == .jede)
        #expect(vorgabe?.signal == .knieZuSchulter)
        #expect(u.kameravorgabe == nil)
    }

    @Test func flowLiestFrontalesProfil() throws {
        let u = try dekodiere(#"{"id":"e1","name":"Skater","volumeKind":"reps","targetMin":10,"targetMax":20,"kamera":{"profil":"ganzkoerper_frontal","signal":"fuss_hoehe","seite":"jede","beginntMit":"heben"}}"#)
        #expect(u.kameravorgabe(imFlow: true) == Kameravorgabe(profil: .ganzkoerperFrontal, signal: .fussHoehe, seite: .jede))
        #expect(u.kameravorgabe == nil)
        #expect(u.uebungstempo == nil)
        #expect(u.kameraStart(satzZiel: 1, sollWiederholungen: nil, imFlow: true)?.tempo == .standard(beginntMit: .heben))
    }

    @Test func normalesTrainingLehntNeueSignaleAb() throws {
        let u = try dekodiere(#"{"id":"e1","name":"Burpee","volumeKind":"reps","targetMin":8,"targetMax":12,"kamera":{"profil":"ganzkoerper_stehend","signal":"hand_hoehe","seite":"beide","beginntMit":"senken"}}"#)
        #expect(u.kameravorgabe == nil)
        #expect(u.kameravorgabe(imFlow: true)?.signal == .handHoehe)
    }

    @Test func flowUnbekanntesSignalBleibtNil() throws {
        let u = try dekodiere(#"{"id":"e1","name":"X","volumeKind":"seconds","targetMin":30,"targetMax":60,"kamera":{"profil":"stuetz_boden","signal":"ohrwackeln","seite":"beide","beginntMit":"senken"}}"#)
        #expect(u.kameravorgabe(imFlow: true) == nil)
    }

    @Test func flowMeterUebungBleibtOhne() throws {
        let u = try dekodiere(#"{"id":"e1","name":"Lauf","volumeKind":"meters","targetMin":100,"targetMax":200,"kamera":{"profil":"ganzkoerper_stehend","signal":"knie","seite":"beide","beginntMit":"senken"}}"#)
        #expect(u.kameravorgabe(imFlow: true) == nil)
    }

    /// `frontal_kopf` (Handy vor der Matte) gilt nur im Flow, wie `ganzkoerper_frontal`.
    @Test func frontalKopfNurImFlow() throws {
        let u = try dekodiere(#"{"id":"e1","name":"Klappmesser","volumeKind":"reps","targetMin":10,"targetMax":20,"kamera":{"profil":"frontal_kopf","signal":"kopf_hoehe","seite":"beide","beginntMit":"heben"}}"#)
        #expect(u.kameravorgabe(imFlow: false) == nil)
        #expect(u.kameravorgabe(imFlow: true) == Kameravorgabe(profil: .frontalKopf, signal: .kopfHoehe, seite: .beide))
    }
}
