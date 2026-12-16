import SwiftUI

/// Die eine Zeilenform des Training-Tabs: Symbolfeld links, Titel mit Meta, Chevron rechts.
/// Reine Anzeige; der Aufrufer legt `Button` oder `NavigationLink` darum.
struct TrainingZeile: View {
    let symbol: String
    let titel: String
    /// Leer: keine zweite Zeile.
    let meta: String

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.s12) {
            Image(systemName: symbol)
                .font(.system(size: 20))
                .foregroundStyle(DesignSystem.Color.textMuted)
                .frame(width: 48, height: 48)
                .background(DesignSystem.Color.surfaceRaised)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(titel)
                    .font(DesignSystem.Typography.uebungsname)
                    .foregroundStyle(DesignSystem.Color.text)
                    .fixedSize(horizontal: false, vertical: true)
                if !meta.isEmpty {
                    Text(meta)
                        .font(.system(size: 13))
                        .foregroundStyle(DesignSystem.Color.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(DesignSystem.Color.textFaint)
                .accessibilityHidden(true)
        }
        .padding(DesignSystem.Spacing.s12)
        .background(DesignSystem.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.card))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
