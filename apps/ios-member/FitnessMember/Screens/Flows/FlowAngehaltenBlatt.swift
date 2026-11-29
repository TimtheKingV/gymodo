import SwiftUI

/// Inhalt des Blatts, das beim Tippen auf die Uhr aufgeht: Flow ist angehalten.
/// Reine Ansicht; Anhalten und Fortsetzen steuert der Aufrufer.
struct FlowAngehaltenBlatt: View {
    let restS: Int
    /// "Jumping Jacks · 3 / 20"; in Pause und Countdown nur der Name.
    let zeile: String
    let beiWeiter: () -> Void
    let beiBeenden: () -> Void

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.s16) {
            Text("ANGEHALTEN")
                .font(DesignSystem.Typography.fernLabel)
                .tracking(2)
                .foregroundStyle(DesignSystem.Color.accent)
            Text(FlowAnzeige.uhrKurz(restS))
                .font(DesignSystem.Typography.fernUhrGross)
                .foregroundStyle(DesignSystem.Color.text)
            Text(zeile)
                .font(DesignSystem.Typography.fernHinweis)
                .foregroundStyle(DesignSystem.Color.textMuted)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
                .padding(.bottom, DesignSystem.Spacing.s8)

            Button(action: beiWeiter) {
                HStack(spacing: DesignSystem.Spacing.s12) {
                    Image(systemName: "play.fill")
                    Text("Weiter")
                }
                .font(DesignSystem.Typography.fernKnopf)
                .foregroundStyle(DesignSystem.Color.onAccent)
                .frame(maxWidth: .infinity)
                .frame(height: 84)
                .background(DesignSystem.Color.accent,
                            in: RoundedRectangle(cornerRadius: DesignSystem.Radius.fernKnopf))
                .contentShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.fernKnopf))
            }
            .buttonStyle(PressButtonStyle())

            Button(action: beiBeenden) {
                Text("Flow beenden")
                    .font(DesignSystem.Typography.fernHinweis)
                    .foregroundStyle(DesignSystem.Color.danger)
                    .frame(maxWidth: .infinity)
                    .frame(height: 68)
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.fernKnopf)
                            .strokeBorder(DesignSystem.Color.danger, lineWidth: 2)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.fernKnopf))
            }
            .buttonStyle(PressButtonStyle())
        }
        .padding(.horizontal, DesignSystem.Spacing.s24)
        .padding(.vertical, DesignSystem.Spacing.s24)
        .frame(maxWidth: .infinity)
        .background(DesignSystem.Color.surface)
    }
}

#if DEBUG
#Preview("Angehalten") {
    FlowAngehaltenBlatt(restS: 27, zeile: "Jumping Jacks · 3 / 20",
                        beiWeiter: {}, beiBeenden: {})
}

#Preview("Angehalten, langer Name") {
    FlowAngehaltenBlatt(restS: 27, zeile: "Kniebeuge mit Bodenberührung · 15 / 20",
                        beiWeiter: {}, beiBeenden: {})
}
#endif
