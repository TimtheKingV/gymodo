import Koerperbild
import Sensorik
import SwiftUI

/// Was die Kamera-Phase vom Zaehler zeigt; als Wert, damit die Vorschau keine Kamera braucht.
struct FlowKameraAnzeige {
    let welle: Sollwelle
    let tempo: Uebungstempo
    let sollzeit: TimeInterval
    let spur: [KameraSatzAblauf.Spurpunkt]
    let wiederholungen: Int

    /// Ohne Zaehler (der Wechsel in die Arbeitsphase ist noch nicht verarbeitet): stehende Welle, 0 Wdh.
    init(zaehler: FlowZaehler?, start: KameraStart) {
        welle = zaehler?.welle ?? Sollwelle(vorgabe: start.tempo.vorgabe)
        tempo = start.tempo
        sollzeit = zaehler?.sollzeit ?? 0
        spur = zaehler?.spur ?? []
        wiederholungen = zaehler?.wiederholungen ?? 0
    }

    init(welle: Sollwelle, tempo: Uebungstempo, sollzeit: TimeInterval, spur: [KameraSatzAblauf.Spurpunkt],
         wiederholungen: Int) {
        self.welle = welle; self.tempo = tempo; self.sollzeit = sollzeit; self.spur = spur
        self.wiederholungen = wiederholungen
    }
}

/// Im Fertig-Bildschirm: die gezaehlten Wiederholungen je Kamera-Schritt ("Liegestütze 14"); leer: nichts.
struct FlowGezaehltListe: View {
    let zeilen: [FlowFertigZeile]

    var body: some View {
        if !zeilen.isEmpty {
            VStack(spacing: DesignSystem.Spacing.s8) {
                ForEach(zeilen) { zeile in
                    HStack {
                        Text(zeile.name)
                            .foregroundStyle(DesignSystem.Color.text)
                        Spacer(minLength: DesignSystem.Spacing.s16)
                        Text("\(zeile.wiederholungen)")
                            .font(.system(size: 17, weight: .heavy).monospacedDigit())
                            .foregroundStyle(DesignSystem.Color.accent)
                    }
                    .font(DesignSystem.Typography.fliesstext)
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: 320)
            .padding(.top, DesignSystem.Spacing.s8)
        }
    }
}

#if DEBUG
#Preview("Fertig: gezaehlte Schritte") {
    FlowGezaehltListe(zeilen: [FlowFertigZeile(schrittIndex: 1, name: "Kniebeuge", wiederholungen: 18),
                               FlowFertigZeile(schrittIndex: 11, name: "Liegestütze", wiederholungen: 14)])
        .padding(20)
        .background(DesignSystem.Color.bg)
}
#endif
