import Koerperbild
import Sensorik
import SwiftUI

/// Was die Kamera-Phase vom Zaehler zeigt; als Wert, damit die Vorschau keine Kamera braucht.
struct FlowKameraAnzeige {
    let welle: Sollwelle
    let tempo: Uebungstempo
    let sollzeit: TimeInterval
    let spur: [KameraSatzAblauf.Spurpunkt]
    /// Wiederholungen oder (Haltungs-Signal) gehaltene Sekunden.
    let messwert: FlowMesswert

    /// Beim Halten keine Welle: sie und die Spur sagen dort nichts.
    var istHalten: Bool {
        if case .gehalten = messwert { return true }
        return false
    }

    /// Ohne Zaehler (der Wechsel in die Arbeitsphase ist noch nicht verarbeitet): stehende Welle, 0 Wdh.
    /// bzw. 0 s bei einer Haltungs-Vorgabe.
    init(zaehler: FlowZaehler?, start: KameraStart) {
        welle = zaehler?.welle ?? Sollwelle(vorgabe: start.tempo.vorgabe)
        tempo = start.tempo
        sollzeit = zaehler?.sollzeit ?? 0
        spur = zaehler?.spur ?? []
        let halten = start.vorgabe.signal?.istHaltung == true
        messwert = zaehler?.messwert ?? (halten ? .gehalten(sekunden: 0) : .wiederholungen(0))
    }

    init(welle: Sollwelle, tempo: Uebungstempo, sollzeit: TimeInterval, spur: [KameraSatzAblauf.Spurpunkt],
         messwert: FlowMesswert) {
        self.welle = welle; self.tempo = tempo; self.sollzeit = sollzeit; self.spur = spur
        self.messwert = messwert
    }

    /// Die grosse Zahl der Fernsicht: "14" oder "32 s".
    static func zahlText(_ messwert: FlowMesswert) -> String {
        switch messwert {
        case .wiederholungen(let n): "\(n)"
        case .gehalten(let sekunden): "\(sekunden) s"
        }
    }

    static func zahlBeschreibung(_ messwert: FlowMesswert) -> String {
        switch messwert {
        case .wiederholungen(let n): "\(n) Wiederholungen"
        case .gehalten(let sekunden): "\(sekunden) Sekunden gehalten"
        }
    }
}

/// Im Fertig-Bildschirm: der Messwert je Kamera-Schritt ("Liegestütze 14", "Plank 32 s gehalten"); leer: nichts.
struct FlowGezaehltListe: View {
    let zeilen: [FlowFertigZeile]

    static func text(_ messwert: FlowMesswert) -> String {
        switch messwert {
        case .wiederholungen(let n): "\(n)"
        case .gehalten(let sekunden): "\(sekunden) s gehalten"
        }
    }

    var body: some View {
        if !zeilen.isEmpty {
            VStack(spacing: DesignSystem.Spacing.s8) {
                ForEach(zeilen) { zeile in
                    HStack {
                        Text(zeile.name)
                            .foregroundStyle(DesignSystem.Color.text)
                        Spacer(minLength: DesignSystem.Spacing.s16)
                        Text(Self.text(zeile.messwert))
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
    FlowGezaehltListe(zeilen: [FlowFertigZeile(schrittIndex: 1, name: "Kniebeuge", messwert: .wiederholungen(18)),
                               FlowFertigZeile(schrittIndex: 3, name: "Plank", messwert: .gehalten(sekunden: 32)),
                               FlowFertigZeile(schrittIndex: 11, name: "Liegestütze", messwert: .wiederholungen(14))])
        .padding(20)
        .background(DesignSystem.Color.bg)
}
#endif
