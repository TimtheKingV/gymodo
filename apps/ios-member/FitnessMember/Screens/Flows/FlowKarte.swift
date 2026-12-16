import SwiftUI

/// Drei Kapseln; so viele gefuellt, wie das Level Stufen hat.
struct FlowLevelBalken: View {
    let stufe: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...3, id: \.self) { i in
                Capsule()
                    .fill(i <= stufe ? DesignSystem.Color.accent : DesignSystem.Color.line)
                    .frame(width: 3, height: 10)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Eine Flow-Karte: im Regal 150 pt breit mit Bild oben, in der Liste volle
/// Breite mit dem Bild links. Ohne Bild (und bis es geladen ist) steht das Symbol der Kategorie da.
struct FlowKarte: View {
    enum Form { case regal, liste }

    let flow: Flow
    var form: Form = .regal

    /// Optional, damit Vorschauen und Ansichten ohne Einspeisung nicht abstuerzen.
    @Environment(FlowBilder.self) private var bilder: FlowBilder?
    @State private var titelbild: UIImage?

    /// Id der Ladeaufgabe: der Pfad immer, die signierte Adresse nur solange kein Bild steht.
    /// So holt eine neue Adresse ein fehlgeschlagenes Bild nach, ein gezeigtes wird nie neu geladen.
    struct BildAnfrage: Equatable {
        let pfad: String?
        let adresse: String?
    }

    /// Kartenbreite im Regal und Kantenlaenge des quadratischen Bildes dort.
    private static let regalBreite: CGFloat = 150
    private static let listenBild: CGFloat = 96

    var body: some View {
        Group {
            switch form {
            case .regal:
                VStack(alignment: .leading, spacing: 0) {
                    bild.frame(width: Self.regalBreite, height: Self.regalBreite)
                    texte.padding(DesignSystem.Spacing.s12)
                }
                .frame(width: Self.regalBreite)
                .frame(maxHeight: .infinity, alignment: .top)
            case .liste:
                HStack(alignment: .top, spacing: 0) {
                    bild.frame(width: Self.listenBild, height: Self.listenBild)
                    texte.padding(DesignSystem.Spacing.s12)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .background(DesignSystem.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.card)
                .stroke(DesignSystem.Color.line, lineWidth: 1))
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(FlowAnzeige.gesprochen(flow))
    }

    private var bild: some View {
        ZStack(alignment: .bottomTrailing) {
            DesignSystem.Color.surfaceRaised
            if let titelbild {
                // Die Flaeche ist fest; das Bild fuellt sie und wird beschnitten. Als Overlay,
                // damit seine Ideal-Groesse die Karte nicht aufblaeht.
                Color.clear
                    .overlay { Image(uiImage: titelbild).resizable().scaledToFill() }
                    .clipped()
            } else {
                Image(systemName: FlowKategorie.von(flow)?.symbol ?? "play.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(DesignSystem.Color.textFaint)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Text(FlowAnzeige.minuten(flow.dauerS))
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(DesignSystem.Color.text)
                .padding(.horizontal, DesignSystem.Spacing.s8)
                .padding(.vertical, DesignSystem.Spacing.s4)
                .background(DesignSystem.Color.bg)
                .clipShape(Capsule())
                .padding(DesignSystem.Spacing.s8)
        }
        .task(id: BildAnfrage(pfad: flow.bildPfad, adresse: titelbild == nil ? flow.bildUrl : nil)) {
            let geladen = await bilder?.bild(fuer: flow)
            if !Task.isCancelled { titelbild = geladen }
        }
    }

    private var texte: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.s4) {
            Text(flow.titel)
                .font(DesignSystem.Typography.uebungsname)
                .foregroundStyle(DesignSystem.Color.text)
                .lineLimit(2, reservesSpace: true)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            let meta = FlowAnzeige.kartenMeta(flow)
            let stufe = FlowAnzeige.levelStufe(flow.level)
            if stufe != nil || !meta.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    if let stufe { FlowLevelBalken(stufe: stufe) }
                    if !meta.isEmpty {
                        Text(meta)
                            .font(.system(size: 13))
                            .foregroundStyle(DesignSystem.Color.textMuted)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

#if DEBUG
private func vorschauFlow(_ titel: String, level: String?, art: String? = "kraft", equipment: [String] = []) -> Flow {
    Flow(id: titel, studioId: "s", key: titel, titel: titel, beschreibung: nil, level: level,
         schritte: [], dauerS: 1200, art: art, fokus: [], bereiche: [], equipment: equipment)
}

private let vorschauFlows = [
    vorschauFlow("Ganzkörper Start", level: "einsteiger", equipment: ["kettlebell"]),
    vorschauFlow("Ohne Level", level: nil, art: "hiit"),
    vorschauFlow("Ein sehr langer Titel, der über zwei Zeilen läuft", level: "fortgeschritten"),
]

#Preview("Regal-Form") {
    ScrollView(.horizontal) {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.s8) {
            ForEach(vorschauFlows) { FlowKarte(flow: $0) }
        }
        .padding(20)
    }
    .background(DesignSystem.Color.bg)
}

#Preview("Listen-Form") {
    VStack(spacing: DesignSystem.Spacing.s8) {
        ForEach(vorschauFlows) { FlowKarte(flow: $0, form: .liste) }
    }
    .padding(20)
    .background(DesignSystem.Color.bg)
}
#endif
