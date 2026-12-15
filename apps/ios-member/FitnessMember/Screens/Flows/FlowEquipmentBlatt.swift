import SwiftUI

/// Das Blatt "Mein Equipment": Schalter "Nur ohne Gerät" und die vier Geräte
/// zum Abhaken. Jede Änderung wird sofort im Speicher abgelegt.
struct FlowEquipmentBlatt: View {
    @Binding var wahl: EquipmentAuswahl
    @Environment(\.dismiss) private var dismiss

    private static let namen: [String: String] = [
        "kurzhantel": "Kurzhantel", "kettlebell": "Kettlebell", "miniband": "Miniband", "bank": "Bank",
    ]

    private var nurOhne: Bool { wahl == .nurOhne }

    private var gewaehlteGeraete: Set<String> {
        if case .geraete(let geraete) = wahl { return geraete }
        return []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.s16) {
            HStack {
                Text("Mein Equipment")
                    .font(DesignSystem.Typography.uebungsname)
                    .foregroundStyle(DesignSystem.Color.text)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: DesignSystem.Spacing.s8)
                Button("Fertig") { dismiss() }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(DesignSystem.Color.text)
                    .frame(minHeight: 44)
            }
            Toggle(isOn: Binding(
                get: { nurOhne },
                set: { setzen($0 ? .nurOhne : .alle) }
            )) {
                Text("Nur ohne Gerät")
                    .font(DesignSystem.Typography.fliesstext)
                    .foregroundStyle(DesignSystem.Color.text)
            }
            .frame(minHeight: 44)
            VStack(spacing: 0) {
                ForEach(EquipmentAuswahl.waehlbar, id: \.self) { geraet in
                    zeile(geraet)
                }
            }
            .opacity(nurOhne ? 0.4 : 1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, DesignSystem.Spacing.s16)
        .background(DesignSystem.Color.bg)
    }

    private func zeile(_ geraet: String) -> some View {
        let gewaehlt = gewaehlteGeraete.contains(geraet)
        return Button {
            var geraete = gewaehlteGeraete
            if gewaehlt { geraete.remove(geraet) } else { geraete.insert(geraet) }
            setzen(.aus(geraete))
        } label: {
            HStack {
                Text(Self.namen[geraet] ?? geraet.capitalized)
                    .font(DesignSystem.Typography.fliesstext)
                    .foregroundStyle(DesignSystem.Color.text)
                Spacer(minLength: DesignSystem.Spacing.s8)
                Image(systemName: gewaehlt ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(gewaehlt ? DesignSystem.Color.text : DesignSystem.Color.textMuted)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressButtonStyle())
        .disabled(nurOhne)
        .accessibilityAddTraits(gewaehlt ? .isSelected : [])
    }

    private func setzen(_ neu: EquipmentAuswahl) {
        wahl = neu
        FlowEquipmentSpeicher.schreiben(neu)
    }
}

#if DEBUG
#Preview {
    @Previewable @State var wahl = EquipmentAuswahl.geraete(["kettlebell"])
    FlowEquipmentBlatt(wahl: $wahl)
}
#endif
