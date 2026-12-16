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
        let bekannt = flow.istEingeordnet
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

/// Die Übersicht der Follow-along-Flows im Training-Tab: Regale je Kategorie,
/// darüber Kategorie-Chips und die Filterzeile. Der FlowStore (Cache, offene
/// Runs) gehört der App und kommt über die Umgebung.
struct FlowListeView: View {
    @Environment(FlowStore.self) private var store
    @State private var kategorie: FlowKategorie?
    /// Gilt nur für die Sitzung der Liste; das Equipment kommt schon im init aus dem Speicher.
    @State private var gewaehlt: FlowFilter
    @State private var zeigtEquipment = false

    init(start: FlowKategorie? = nil) {
        _kategorie = State(initialValue: start)
        var anfang = FlowFilter()
        anfang.equipment = FlowEquipmentSpeicher.lesen()
        _gewaehlt = State(initialValue: anfang)
    }

    private var zeigtLeiste: Bool { FlowFilter.zeigtLeiste(fuer: store.flows) }

    /// Ohne eingeordnete Flows gibt es keine Leiste und damit keinen Filter.
    private var filter: FlowFilter { zeigtLeiste ? gewaehlt : FlowFilter() }

    private var eigene: [FlowKategorie] { FlowRegale.eigene(store.flows) }

    /// Eine Kategorie ohne eigenes Regal (etwa in Ganzkörper aufgegangen) zeigt die Regale.
    private var aktiveKategorie: FlowKategorie? {
        guard let kategorie, eigene.contains(kategorie) else { return nil }
        return kategorie
    }

    private var gefiltert: [Flow] { filter.filtern(store.flows) }

    private var regale: [FlowRegal] { FlowRegale.bauen(store.flows, gefiltert: gefiltert) }

    /// Die Flows des gewählten Regals, schon gefiltert.
    private var kategorieFlows: [Flow] {
        guard let aktiveKategorie else { return [] }
        return regale.first { $0.kategorie == aktiveKategorie }?.flows ?? []
    }

    private var filterTrifftNichts: Bool {
        aktiveKategorie == nil ? gefiltert.isEmpty : kategorieFlows.isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.s12) {
                kopf.padding(.horizontal, 20)
                if zeigtLeiste {
                    kategorieChips
                    filterZeile
                }
                inhalt
            }
            .padding(.vertical, DesignSystem.Spacing.s16)
        }
        .background(DesignSystem.Color.bg)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $zeigtEquipment) {
            FlowEquipmentBlatt(wahl: $gewaehlt.equipment)
                .presentationDetents([.medium])
        }
        .task {
            // Alte Runs sendet schon die App (Start, Aktivwerden, Netz); hier
            // genügt der Katalog.
            await store.laden()
        }
    }

    // MARK: - Abschnitte

    private var kopf: some View {
        Text("FLOWS")
            .font(DesignSystem.Typography.screentitel)
            .tracking(-1)
            .foregroundStyle(DesignSystem.Color.text)
            .accessibilityAddTraits(.isHeader)
    }

    private var kategorieChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignSystem.Spacing.s8) {
                kategorieChip(titel: "Alle", wert: nil)
                ForEach(eigene, id: \.self) { kategorieChip(titel: $0.titel, wert: $0) }
            }
        }
        .contentMargins(.horizontal, 20, for: .scrollContent)
    }

    private func kategorieChip(titel: String, wert: FlowKategorie?) -> some View {
        let aktiv = aktiveKategorie == wert
        return Button { kategorie = wert } label: {
            Chip(text: titel, isActive: aktiv, innenabstand: DesignSystem.Spacing.s16, gefuellt: true)
                .fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(PressButtonStyle())
        .accessibilityAddTraits(aktiv ? .isSelected : [])
    }

    private var filterZeile: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignSystem.Spacing.s8) {
                Button { zeigtEquipment = true } label: {
                    Chip(text: "Mein Equipment", isActive: gewaehlt.equipment != .alle,
                         innenabstand: DesignSystem.Spacing.s16)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .buttonStyle(PressButtonStyle())
                levelMenue
                dauerMenue
            }
        }
        .contentMargins(.horizontal, 20, for: .scrollContent)
    }

    private var levelMenue: some View {
        Menu {
            ForEach(FlowFilter.levelOptionen, id: \.self) { option in
                Button { gewaehlt.level = option } label: {
                    if gewaehlt.level == option {
                        Label(FlowAnzeige.level(option) ?? "Alle", systemImage: "checkmark")
                    } else {
                        Text(FlowAnzeige.level(option) ?? "Alle")
                    }
                }
            }
        } label: {
            Chip(text: FlowAnzeige.level(gewaehlt.level) ?? "Level", isActive: gewaehlt.level != nil,
                 innenabstand: DesignSystem.Spacing.s16, gefuellt: true)
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    private var dauerMenue: some View {
        Menu {
            ForEach(DauerWahl.allCases, id: \.self) { option in
                Button { gewaehlt.dauer = option } label: {
                    if gewaehlt.dauer == option {
                        Label(option.titel, systemImage: "checkmark")
                    } else {
                        Text(option.titel)
                    }
                }
            }
        } label: {
            Chip(text: gewaehlt.dauer == .alle ? "Dauer" : gewaehlt.dauer.titel, isActive: gewaehlt.dauer != .alle,
                 innenabstand: DesignSystem.Spacing.s16, gefuellt: true)
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    @ViewBuilder
    private var inhalt: some View {
        switch FlowListeInhalt.von(flowsLeer: store.flows.isEmpty, ladeZustand: store.ladeZustand,
                                   filterTrifftNichts: filterTrifftNichts) {
        case .laedt:
            HStack(spacing: DesignSystem.Spacing.s8) {
                ProgressView().tint(DesignSystem.Color.accent)
                Text("Lädt …")
                    .font(DesignSystem.Typography.fliesstext)
                    .foregroundStyle(DesignSystem.Color.textMuted)
            }
            .padding(.horizontal, 20)
        case .fehler:
            hinweis("Flows konnten nicht geladen werden. Bitte Verbindung prüfen.")
        case .leer:
            hinweis("Noch keine Flows verfügbar.")
        case .keinTreffer:
            hinweis("Kein Flow passt zu deinem Filter.")
            Button {
                gewaehlt = FlowFilter()
                FlowEquipmentSpeicher.schreiben(.alle)
            } label: {
                Chip(text: "Filter zurücksetzen", isActive: true, innenabstand: DesignSystem.Spacing.s16)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .buttonStyle(PressButtonStyle())
            .padding(.horizontal, 20)
        case .flows:
            if !zeigtLeiste { unsortierteListe }
            else if aktiveKategorie == nil { regalListe } else { kategorieListe }
        }
    }

    private func hinweis(_ text: String) -> some View {
        Text(text)
            .font(DesignSystem.Typography.fliesstext)
            .foregroundStyle(DesignSystem.Color.textMuted)
            .padding(.horizontal, 20)
    }

    private var regalListe: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.s16) {
            ForEach(regale) { regal in
                FlowRegalView(regal: regal, anzahlGesamt: regal.flows.count,
                              beiAlle: regal.kategorie.map { neu in { kategorie = neu } },
                              ziel: { FlowDetailView(flow: $0, store: store) })
            }
        }
    }

    /// Noch kein Flow eingeordnet (alte API): eine einfache Liste ohne Regal.
    private var unsortierteListe: some View { flowListe(FlowRegale.sortiert(store.flows)) }

    private var kategorieListe: some View { flowListe(kategorieFlows) }

    private func flowListe(_ flows: [Flow]) -> some View {
        VStack(spacing: DesignSystem.Spacing.s8) {
            ForEach(flows) { flow in
                NavigationLink {
                    FlowDetailView(flow: flow, store: store)
                } label: {
                    FlowKarte(flow: flow, form: .liste)
                }
                .buttonStyle(PressButtonStyle())
            }
        }
        .padding(.horizontal, 20)
    }
}
