import SwiftUI

/// Die Restzeit der Phase oben rechts; ein Tipp haelt den Flow an.
/// Reine Ansicht: die Sekunden kommen vom Aufrufer (aus FlowLauf.zustand).
struct FlowUhrKnopf: View {
    let restS: Int
    let aktion: () -> Void

    var body: some View {
        let uhr = FlowAnzeige.uhrKurz(restS)
        Button(action: aktion) {
            HStack(spacing: DesignSystem.Spacing.s8) {
                Image(systemName: "pause.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(DesignSystem.Color.accent)
                Text(uhr)
                    .font(DesignSystem.Typography.wertHeld)
                    .foregroundStyle(DesignSystem.Color.text)
                    .fixedSize()
            }
            .padding(.horizontal, DesignSystem.Spacing.s16)
            .padding(.vertical, DesignSystem.Spacing.s8)
            .frame(minHeight: 44)
            .background(DesignSystem.Color.bg.opacity(0.82), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(PressButtonStyle())
        .layoutPriority(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Restzeit \(uhr), anhalten")
    }
}

#if DEBUG
#Preview("Uhrknopf") {
    FlowUhrKnopf(restS: 27) {}
        .padding()
        .background(DesignSystem.Color.surface)
}
#endif
