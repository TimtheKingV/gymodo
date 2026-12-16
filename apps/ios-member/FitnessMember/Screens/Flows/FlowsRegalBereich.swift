import SwiftUI

/// Der Flow-Bereich im Training-Tab: ein Regal mit passenden Flows, "Alle n" zur Uebersicht.
/// Ohne passende, eingeordnete Flows (alte API, Filter, noch nicht geladen) steht die
/// Einstiegszeile da. Geteilt von der Plan-Auswahl und der Geraeteliste.
struct FlowsRegalBereich: View {
    @Environment(FlowStore.self) private var store
    // UserDefaults wird nicht beobachtet: beim Zurueckkommen aus der Uebersicht neu lesen.
    @State private var equipment = FlowEquipmentSpeicher.lesen()

    private var auswahl: [Flow] {
        FlowRegalAuswahl.fuerTrainingTab(store.flows, equipment: equipment)
    }

    var body: some View {
        let karten = auswahl
        Group {
            switch FlowsBereichInhalt.von(auswahlLeer: karten.isEmpty) {
            case .regal: regal(karten)
            case .zeile: zeile
            }
        }
        .onAppear { equipment = FlowEquipmentSpeicher.lesen() }
        .task { await store.laden() }
    }

    private var zeile: some View {
        NavigationLink {
            FlowListeView()
        } label: {
            TrainingZeile(symbol: "play.rectangle.fill", titel: "Flows",
                          meta: "Angeleitete Workouts zum Mitmachen")
        }
        .buttonStyle(PressButtonStyle())
        .accessibilityHint("Öffnet die Liste der Flows")
    }

    private func regal(_ karten: [Flow]) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.s8) {
            HStack {
                Text("FLOWS")
                    .font(DesignSystem.Typography.label)
                    .tracking(1.5)
                    .foregroundStyle(DesignSystem.Color.textMuted)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: DesignSystem.Spacing.s8)
                NavigationLink {
                    FlowListeView()
                } label: {
                    Text("Alle \(store.flows.count)")
                        .font(.system(size: 13))
                        .foregroundStyle(DesignSystem.Color.textMuted)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressButtonStyle())
                .accessibilityLabel("Alle \(store.flows.count) Flows")
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: DesignSystem.Spacing.s8) {
                    ForEach(karten) { flow in
                        NavigationLink {
                            FlowDetailView(flow: flow, store: store)
                        } label: {
                            FlowKarte(flow: flow, form: .regal)
                        }
                        .buttonStyle(PressButtonStyle())
                    }
                }
                // Die Reihe nimmt die Hoehe der hoechsten Karte; die anderen ziehen nach.
                .fixedSize(horizontal: false, vertical: true)
            }
            // Der Bereich liegt schon im 20-pt-Rand des Tabs; die Karten laufen bis zum Bildrand.
            .padding(.horizontal, -20)
            .contentMargins(.horizontal, 20, for: .scrollContent)
        }
    }
}
