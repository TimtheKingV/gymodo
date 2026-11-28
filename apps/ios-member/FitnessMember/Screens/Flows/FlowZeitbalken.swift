import SwiftUI

/// Fortschritt der Phase als Balken; `anteil` 0...1. Die Uhr sagt die Zeit an,
/// der Balken ist nur Anschauung.
struct FlowZeitbalken: View {
    let anteil: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(DesignSystem.Color.line)
                Capsule()
                    .fill(DesignSystem.Color.accent)
                    .frame(width: geo.size.width * min(1, max(0, anteil)))
                    .animation(.linear(duration: 0.25), value: anteil)
            }
        }
        .frame(height: 16)
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Zeitbalken") {
    VStack(spacing: DesignSystem.Spacing.s16) {
        FlowZeitbalken(anteil: 0)
        FlowZeitbalken(anteil: 0.4)
        FlowZeitbalken(anteil: 1)
    }
    .padding()
    .background(DesignSystem.Color.bg)
}
#endif
