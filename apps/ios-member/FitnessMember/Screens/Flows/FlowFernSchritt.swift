import AVFoundation
import Koerperbild
import Sensorik
import SwiftUI

/// Eine Phase des Flow-Laufs im Fernsicht-Aufbau: Livebild oder Video ueber den ganzen Bildschirm,
/// oben links die Pille oder der Zaehler, oben rechts die Uhr, unten ein dunkles Feld mit Zeitbalken
/// und Name (beim Zaehlen auch Wiederholungen und Welle). Reine Ansicht.
struct FlowFernSchritt: View {
    let seite: FlowSeite
    /// Livebild; nil ohne Kamera.
    let kamera: FlowKameraModell?
    /// Das Video der Flaeche (gross) bzw. das kleine Video im Nur-Bild-Schritt; nil: fehlt (noch).
    let video: AVAsset?
    /// Ersatz, wenn `flaeche == .ring` oder das grosse Video fehlt.
    let ring: FlowRing
    let beiUhr: () -> Void

    var body: some View {
        ZStack {
            hintergrund
            VStack(spacing: 0) {
                kopf
                Spacer(minLength: 0)
                if let hinweis {
                    Text(hinweis)
                        .font(DesignSystem.Typography.fernHinweis)
                        .foregroundStyle(DesignSystem.Color.warn)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, DesignSystem.Spacing.s16)
                        .padding(.vertical, DesignSystem.Spacing.s8)
                        .background(DesignSystem.Color.bg.opacity(0.82), in: Capsule())
                        .padding(.bottom, DesignSystem.Spacing.s8)
                }
                feld
            }
        }
        .background(DesignSystem.Color.bg)
    }

    // MARK: - Hintergrund

    @ViewBuilder
    private var hintergrund: some View {
        switch seite.flaeche {
        case .kameraZaehlt(let start):
            kameraBild(profil: start.vorgabe.profil)
        case .kameraBild:
            kameraBild(profil: .ganzkoerperStehend)
        case .video(let id):
            if let video {
                // Dieselbe Identitaet ueber Pause und Arbeit: das Video baut sich nicht neu auf.
                Schleifenvideo(asset: video, ganz: true)
                    .id(id)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(DesignSystem.Color.surfaceRaised)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            } else {
                ringMitte
            }
        case .ring:
            ringMitte
        }
    }

    private func kameraBild(profil: Kameraprofil) -> some View {
        KameraBildflaeche(ziel: kamera?.ziel ?? .leer, skelett: kamera?.letztesSkelett, profil: profil,
                          dezent: false, mitRahmen: false)
    }

    private var ringMitte: some View {
        ring
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(DesignSystem.Color.bg)
    }

    // MARK: - Kopf

    private var kopf: some View {
        HStack(alignment: .top) {
            if let pille = seite.pille {
                Text(pille)
                    .font(DesignSystem.Typography.fernZaehler)
                    .foregroundStyle(DesignSystem.Color.onAccent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, DesignSystem.Spacing.s16)
                    .padding(.vertical, DesignSystem.Spacing.s8)
                    .background(DesignSystem.Color.accent, in: Capsule())
            } else if let zaehler = seite.zaehler {
                Text(zaehler)
                    .font(DesignSystem.Typography.fernZaehler)
                    .foregroundStyle(DesignSystem.Color.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, DesignSystem.Spacing.s16)
                    .padding(.vertical, DesignSystem.Spacing.s8)
                    .background(DesignSystem.Color.bg.opacity(0.78), in: Capsule())
            }
            Spacer(minLength: DesignSystem.Spacing.s8)
            FlowUhrKnopf(restS: seite.restS, aktion: beiUhr)
        }
        .padding(.horizontal, DesignSystem.Spacing.s16)
        .padding(.top, DesignSystem.Spacing.s8)
    }

    // MARK: - Feld unten

    private var feld: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.s12) {
            // Neue Phase, neuer Balken: er springt auf voll, statt rueckwaerts zu laufen.
            FlowZeitbalken(anteil: seite.anteil)
                .id("\(seite.schrittIndex)-\(seite.pille ?? "arbeit")")
            inhalt
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DesignSystem.Color.bg.opacity(0.86).ignoresSafeArea(edges: .bottom))
    }

    @ViewBuilder
    private var inhalt: some View {
        if seite.alsNaechstes {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.s4) {
                Text("ALS NÄCHSTES")
                    .font(DesignSystem.Typography.fernLabel)
                    .tracking(2)
                    .foregroundStyle(DesignSystem.Color.accent)
                name(DesignSystem.Typography.fernNameGross)
                if let blickzeile = seite.blickzeile {
                    HStack(spacing: DesignSystem.Spacing.s8) {
                        Image(systemName: "camera")
                            .foregroundStyle(DesignSystem.Color.accent)
                        Text(blickzeile)
                            .foregroundStyle(DesignSystem.Color.text)
                    }
                    .font(DesignSystem.Typography.fernHinweis)
                }
            }
        } else {
            switch seite.flaeche {
            case .kameraZaehlt(let start):
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.s8) {
                    name(DesignSystem.Typography.fernName)
                    zaehlzeile(start: start)
                }
            case .kameraBild:
                HStack(spacing: DesignSystem.Spacing.s16) {
                    kleinesVideo
                    name(DesignSystem.Typography.fernName)
                }
            case .video, .ring:
                name(DesignSystem.Typography.fernName)
            }
        }
    }

    private func name(_ schrift: Font) -> some View {
        Text(seite.name)
            .font(schrift)
            .textCase(.uppercase)
            .foregroundStyle(DesignSystem.Color.text)
            .lineLimit(2)
            .minimumScaleFactor(0.6)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func zaehlzeile(start: KameraStart) -> some View {
        let anzeige = FlowKameraAnzeige(zaehler: kamera?.zaehler, start: start)
        return HStack(spacing: DesignSystem.Spacing.s16) {
            Text(FlowKameraAnzeige.zahlText(anzeige.messwert))
                .font(DesignSystem.Typography.fernZahl)
                .foregroundStyle(DesignSystem.Color.accent)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityLabel(FlowKameraAnzeige.zahlBeschreibung(anzeige.messwert))
            // Beim Halten sagen Welle und Spur nichts: nur die Sekunden.
            if !anzeige.istHalten {
                wellenband(anzeige)
            }
        }
    }

    private func wellenband(_ anzeige: FlowKameraAnzeige) -> some View {
        Wellenband(welle: anzeige.welle, tempo: anzeige.tempo, sollzeit: anzeige.sollzeit, spur: anzeige.spur,
                   punkt: anzeige.spur.last?.lage, wartend: hinweis != nil,
                   punktSicher: anzeige.spur.last?.sicher ?? true)
            .frame(height: 100)
    }

    @ViewBuilder
    private var kleinesVideo: some View {
        if let video, case .kameraBild(let id) = seite.flaeche {
            Schleifenvideo(asset: video, ganz: true)
                .id(id)
                .frame(width: 104, height: 138)
                .background(DesignSystem.Color.surfaceRaised)
                .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.haupt))
                .accessibilityHidden(true)
        }
    }

    /// Nur beim Zaehlen; in Pause und Nur-Bild-Schritten setzt das Modell keinen.
    private var hinweis: String? {
        guard case .kameraZaehlt = seite.flaeche else { return nil }
        return kamera?.hinweis
    }
}

#if DEBUG
@MainActor private enum FlowFernVorschau {
    static let tempo = Uebungstempo(senken: 1, halten: 0, heben: 1, beginntMit: .senken)

    static func start(_ name: String = "Liegestütze") -> KameraStart {
        let vorgabe = Kameravorgabe(profil: .ganzkoerperStehend, signal: .knie, seite: .beide)!
        return KameraStart(exerciseId: "x", name: name, geraet: nil, vorgabe: vorgabe, tempo: tempo,
                           sollWiederholungen: nil, satzZiel: 1)
    }

    static func halteStart() -> KameraStart {
        let vorgabe = Kameravorgabe(profil: .stuetzBoden, signal: .haltungPlank, seite: .beide)!
        return KameraStart(exerciseId: "p", name: "Plank", geraet: nil, vorgabe: vorgabe, tempo: tempo,
                           sollWiederholungen: nil, satzZiel: 1)
    }

    static let ring = FlowRing(rest: 0.6, beschriftung: "ARBEIT", ziffer: "31", kante: 240)
    static let videoDatei = AVURLAsset(url: URL(fileURLWithPath: "/nicht/da.mp4"))

    static func seite(_ flaeche: FlowFlaeche, name: String = "Liegestütze", pille: String? = nil,
                      zaehler: String? = "3 / 20", alsNaechstes: Bool = false, blickzeile: String? = nil) -> FlowSeite {
        FlowSeite(schrittIndex: 2, flaeche: flaeche, pille: pille, zaehler: zaehler, restS: 27, anteil: 0.6,
                  name: name, alsNaechstes: alsNaechstes, blickzeile: blickzeile)
    }

    static func ansicht(_ seite: FlowSeite, video: AVAsset? = nil) -> some View {
        FlowFernSchritt(seite: seite, kamera: nil, video: video, ring: ring, beiUhr: {})
    }
}

#Preview("Zaehlschritt") {
    FlowFernVorschau.ansicht(FlowFernVorschau.seite(.kameraZaehlt(FlowFernVorschau.start())))
}

#Preview("Zaehlschritt, langer Name") {
    FlowFernVorschau.ansicht(FlowFernVorschau.seite(.kameraZaehlt(FlowFernVorschau.start("Kniebeuge mit Bodenberührung")),
                                                    name: "Kniebeuge mit Bodenberührung"))
}

#Preview("Zaehlschritt, iPhone SE") {
    FlowFernVorschau.ansicht(FlowFernVorschau.seite(.kameraZaehlt(FlowFernVorschau.start("Kniebeuge mit Bodenberührung")),
                                                    name: "Kniebeuge mit Bodenberührung"))
        .frame(width: 375, height: 667)
}

#Preview("Halteschritt") {
    FlowFernVorschau.ansicht(FlowFernVorschau.seite(.kameraZaehlt(FlowFernVorschau.halteStart()), name: "Plank"))
}

#Preview("Nur Bild") {
    FlowFernVorschau.ansicht(FlowFernVorschau.seite(.kameraBild(exerciseId: "x")), video: FlowFernVorschau.videoDatei)
}

#Preview("Nur Bild, langer Name") {
    FlowFernVorschau.ansicht(FlowFernVorschau.seite(.kameraBild(exerciseId: "x"), name: "Kniebeuge mit Bodenberührung"),
                             video: FlowFernVorschau.videoDatei)
}

#Preview("Nur Bild, langer Name, iPhone SE") {
    FlowFernVorschau.ansicht(FlowFernVorschau.seite(.kameraBild(exerciseId: "x"), name: "Rückenstrecken – liegend"),
                             video: FlowFernVorschau.videoDatei)
        .frame(width: 375, height: 667)
}

#Preview("Pause mit Blickzeile") {
    FlowFernVorschau.ansicht(FlowFernVorschau.seite(.video(exerciseId: "x"), pille: "PAUSE", zaehler: nil,
                                                    alsNaechstes: true, blickzeile: "Handy vor die Matte – schau zur Kamera"),
                             video: FlowFernVorschau.videoDatei)
}

#Preview("Pause ohne Blickzeile") {
    FlowFernVorschau.ansicht(FlowFernVorschau.seite(.video(exerciseId: "x"), pille: "PAUSE", zaehler: nil,
                                                    alsNaechstes: true),
                             video: FlowFernVorschau.videoDatei)
}

#Preview("Pause, langer Name, iPhone SE") {
    FlowFernVorschau.ansicht(FlowFernVorschau.seite(.video(exerciseId: "x"), name: "Kniebeuge mit Bodenberührung",
                                                    pille: "START", zaehler: nil, alsNaechstes: true,
                                                    blickzeile: "Handy vor die Matte – schau zur Kamera"),
                             video: FlowFernVorschau.videoDatei)
        .frame(width: 375, height: 667)
}

#Preview("Video-Arbeit") {
    FlowFernVorschau.ansicht(FlowFernVorschau.seite(.video(exerciseId: "x")), video: FlowFernVorschau.videoDatei)
}

#Preview("Ring") {
    FlowFernVorschau.ansicht(FlowFernVorschau.seite(.ring))
}
#endif
