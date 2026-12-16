import SwiftUI

/// Ein Regal der Uebersicht: Ueberschrift mit "Alle n", darunter die Karten
/// waagerecht. Das Ziel der Karten liefert der Aufrufer.
struct FlowRegalView<Ziel: View>: View {
    let regal: FlowRegal
    /// Fuer "Alle 16".
    let anzahlGesamt: Int
    /// nil: kein "Alle"-Knopf (etwa beim Regal "Weitere").
    let beiAlle: (() -> Void)?
    let ziel: (Flow) -> Ziel

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.s8) {
            HStack {
                Text(regal.titel.uppercased())
                    .font(DesignSystem.Typography.label)
                    .tracking(1.5)
                    .foregroundStyle(DesignSystem.Color.textMuted)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: DesignSystem.Spacing.s8)
                if let beiAlle {
                    Button(action: beiAlle) {
                        Text("Alle \(anzahlGesamt)")
                            .font(.system(size: 13))
                            .foregroundStyle(DesignSystem.Color.textMuted)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressButtonStyle())
                    .accessibilityLabel("Alle \(anzahlGesamt) in \(regal.titel)")
                }
            }
            .padding(.horizontal, 20)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: DesignSystem.Spacing.s8) {
                    ForEach(regal.flows) { flow in
                        NavigationLink {
                            ziel(flow)
                        } label: {
                            FlowKarte(flow: flow)
                        }
                        .buttonStyle(PressButtonStyle())
                    }
                }
                // Die Reihe nimmt die Hoehe der hoechsten Karte; die anderen ziehen nach.
                .fixedSize(horizontal: false, vertical: true)
            }
            .contentMargins(.horizontal, 20, for: .scrollContent)
        }
    }
}

#if DEBUG
#Preview {
    let flows = (1...4).map { i in
        Flow(id: "\(i)", studioId: "s", key: "k\(i)", titel: i == 3 ? "Ein sehr langer Titel über zwei Zeilen" : "Flow \(i)",
             beschreibung: nil, level: i == 2 ? nil : "mittel", schritte: [], dauerS: 900,
             art: "kraft", fokus: [], bereiche: [], equipment: i == 1 ? [] : ["kettlebell"])
    }
    NavigationStack {
        FlowRegalView(regal: FlowRegal(kategorie: .ganzkoerper, flows: flows), anzahlGesamt: 16,
                      beiAlle: {}, ziel: { Text($0.titel) })
            .background(DesignSystem.Color.bg)
    }
}
#endif
