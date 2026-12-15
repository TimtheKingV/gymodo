import SwiftUI

/// Texte rund um einen Flow, gemeinsam fuer Liste, Detail und Lauf.
enum FlowAnzeige {
    /// "20 min"; mindestens eine Minute.
    static func minuten(_ dauerS: Int) -> String {
        "\(gerundeteMinuten(dauerS)) min"
    }

    /// Auf ganze Minuten gerundet, mindestens eine; Anzeige und Dauerfilter teilen sie.
    static func gerundeteMinuten(_ dauerS: Int) -> Int {
        max(1, Int((Double(dauerS) / 60).rounded()))
    }

    static func level(_ level: String?) -> String? {
        switch level {
        case "einsteiger": "Einsteiger"
        case "mittel": "Mittel"
        case "fortgeschritten": "Fortgeschritten"
        default: nil
        }
    }

    /// "Kraft", "HIIT", ...; nil bei fehlender oder unbekannter Art.
    static func art(_ art: String?) -> String? {
        switch art {
        case "kraft": "Kraft"
        case "hiit": "HIIT"
        case "cardio": "Cardio"
        case "core": "Core"
        case "mobility": "Mobility"
        default: nil
        }
    }

    /// "ohne Equipment" oder "Kurzhantel + Bank".
    static func equipment(_ equipment: [String]) -> String {
        let namen = equipment.map { wert -> String in
            switch wert {
            case "kurzhantel": "Kurzhantel"
            case "kettlebell": "Kettlebell"
            case "miniband": "Miniband"
            case "bank": "Bank"
            default: wert.capitalized
            }
        }
        return namen.isEmpty ? "ohne Equipment" : namen.joined(separator: " + ")
    }

    /// "HIIT · 20 min · ohne Equipment · Einsteiger". Ohne Art sind die Merkmale
    /// unbekannt (alte API, noch nicht eingeordnet): dann weder Art noch Equipment,
    /// sonst stuende dort faelschlich "ohne Equipment".
    static func meta(_ flow: Flow) -> String {
        let bekannt = flow.art != nil
        return [bekannt ? art(flow.art) : nil, minuten(flow.dauerS),
                bekannt ? equipment(flow.equipment) : nil, level(flow.level)]
            .compactMap { $0 }.joined(separator: " · ")
    }

    /// 1 bis 3 gefuellte Balken; nil ohne (oder mit unbekanntem) Level.
    static func levelStufe(_ level: String?) -> Int? {
        switch level {
        case "einsteiger": 1
        case "mittel": 2
        case "fortgeschritten": 3
        default: nil
        }
    }

    /// "Kraft · Kettlebell" oder "HIIT · ohne Gerät" auf der Karte; ohne Art "".
    static func kartenMeta(_ flow: Flow) -> String {
        guard let artName = art(flow.art) else { return "" }
        return "\(artName) · \(geraete(flow))"
    }

    /// Was VoiceOver von der Karte liest: "Titel, 12 min, Mittel, Kraft, Kettlebell".
    /// Fehlendes entfaellt; ohne Art stehen weder Art noch Geraet da.
    static func gesprochen(_ flow: Flow) -> String {
        let artName = art(flow.art)
        return [flow.titel, minuten(flow.dauerS), level(flow.level), artName,
                artName == nil ? nil : geraete(flow)]
            .compactMap { $0 }.joined(separator: ", ")
    }

    private static func geraete(_ flow: Flow) -> String {
        flow.equipment.isEmpty ? "ohne Gerät" : equipment(flow.equipment)
    }

    /// "m:ss"
    static func uhr(_ sekunden: Int) -> String {
        String(format: "%d:%02d", sekunden / 60, sekunden % 60)
    }

    /// "0:14": Restzeit in der Pille oben rechts.
    static func uhrKurz(_ s: Int) -> String {
        uhr(max(0, s))
    }

    /// Die Zeile im Angehalten-Blatt: "Jumping Jacks · 3 / 20"; in Pause und Countdown nur der Name.
    static func angehaltenZeile(seite: FlowSeite) -> String {
        guard let zaehler = seite.zaehler else { return seite.name }
        return "\(seite.name) · \(zaehler)"
    }
}

/// Welcher Text die Liste ersetzt, solange es keine Flows gibt.
enum FlowListeInhalt: Equatable {
    case flows, laedt, fehler, leer, keinTreffer

    static func von(flowsLeer: Bool, ladeZustand: FlowLadeZustand,
                    filterTrifftNichts: Bool = false) -> FlowListeInhalt {
        guard flowsLeer else { return filterTrifftNichts ? .keinTreffer : .flows }
        switch ladeZustand {
        case .idle, .laedt: return .laedt
        case .fehler: return .fehler
        case .geladen: return .leer
        }
    }
}

/// Die Liste der Follow-along-Flows im Training-Tab. Der FlowStore (Cache,
/// offene Runs) gehoert der App und kommt ueber die Umgebung.
struct FlowListeView: View {
    @Environment(FlowStore.self) private var store
    /// Gilt nur fuer die Sitzung der Liste.
    @State private var gewaehlt = FlowFilter()

    /// Ohne eingeordnete Flows gibt es keine Leiste und damit keinen Filter.
    private var filter: FlowFilter {
        FlowFilter.zeigtLeiste(fuer: store.flows) ? gewaehlt : FlowFilter()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.s12) {
                if FlowFilter.zeigtLeiste(fuer: store.flows) { filterLeiste }
                switch FlowListeInhalt.von(flowsLeer: store.flows.isEmpty, ladeZustand: store.ladeZustand,
                                           filterTrifftNichts: gefiltert.isEmpty) {
                case .laedt:
                    HStack(spacing: DesignSystem.Spacing.s8) {
                        ProgressView().tint(DesignSystem.Color.accent)
                        Text("Lädt …")
                            .font(DesignSystem.Typography.fliesstext)
                            .foregroundStyle(DesignSystem.Color.textMuted)
                    }
                case .fehler:
                    Text("Flows konnten nicht geladen werden. Bitte Verbindung prüfen.")
                        .font(DesignSystem.Typography.fliesstext)
                        .foregroundStyle(DesignSystem.Color.textMuted)
                case .leer:
                    Text("Noch keine Flows verfügbar.")
                        .font(DesignSystem.Typography.fliesstext)
                        .foregroundStyle(DesignSystem.Color.textMuted)
                case .keinTreffer:
                    Text("Kein Flow passt zu deinem Filter.")
                        .font(DesignSystem.Typography.fliesstext)
                        .foregroundStyle(DesignSystem.Color.textMuted)
                    Button {
                        gewaehlt = FlowFilter()
                    } label: {
                        Chip(text: "Filter zurücksetzen", isActive: true, innenabstand: DesignSystem.Spacing.s16)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .buttonStyle(PressButtonStyle())
                case .flows:
                    ForEach(gefiltert) { flow in
                        NavigationLink {
                            FlowDetailView(flow: flow, store: store)
                        } label: {
                            zeile(flow)
                        }
                        .buttonStyle(PressButtonStyle())
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, DesignSystem.Spacing.s16)
        }
        .background(DesignSystem.Color.bg)
        .navigationTitle("Flows")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            // Alte Runs sendet schon die App (Start, Aktivwerden, Netz); hier
            // genuegt der Katalog.
            await store.laden()
        }
    }

    private var gefiltert: [Flow] { filter.filtern(store.flows) }

    /// Zwischenstand bis zum Umbau: nur die Dauer-Reihe, Einfachauswahl mit "Alle" zuerst.
    private var filterLeiste: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.s8) {
            chipReihe(DauerWahl.allCases, titel: \.titel, gewaehlt: gewaehlt.dauer) { gewaehlt.dauer = $0 }
        }
    }

    private func chipReihe<W: Hashable>(
        _ optionen: [W], titel: @escaping (W) -> String, gewaehlt: W, setzen: @escaping (W) -> Void
    ) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignSystem.Spacing.s8) {
                ForEach(optionen, id: \.self) { option in
                    let aktiv = option == gewaehlt
                    Button { setzen(option) } label: {
                        Chip(text: titel(option), isActive: aktiv, innenabstand: DesignSystem.Spacing.s16)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .buttonStyle(PressButtonStyle())
                    .accessibilityAddTraits(aktiv ? .isSelected : [])
                }
            }
        }
    }

    private func zeile(_ flow: Flow) -> some View {
        HStack(spacing: DesignSystem.Spacing.s12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(flow.titel)
                    .font(DesignSystem.Typography.uebungsname)
                    .foregroundStyle(DesignSystem.Color.text)
                    .fixedSize(horizontal: false, vertical: true)
                Text(FlowAnzeige.meta(flow))
                    .font(.system(size: 13))
                    .foregroundStyle(DesignSystem.Color.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(DesignSystem.Color.textFaint)
        }
        .padding(DesignSystem.Spacing.s16)
        .background(DesignSystem.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.card)
                .stroke(DesignSystem.Color.line, lineWidth: 1))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
