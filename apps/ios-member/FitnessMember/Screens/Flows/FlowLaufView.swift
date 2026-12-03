import AVFoundation
import SwiftUI

/// Der Follow-along-Lauf: Countdown, Arbeit, Pause, Fertig. Die View liest
/// nur `FlowLauf.zustand` im Takt einer TimelineView; die Zeit selbst steckt
/// in der Wanduhr-Rechnung des FlowLauf, nicht im Takt.
struct FlowLaufView: View {
    let flow: Flow
    let store: FlowStore
    let uebungen: FlowUebungen
    let videos: UebungsVideoVorrat
    /// Die Ansicht je Schritt (mit Kamera), einmal berechnet statt je Takt.
    private let ansichtenMitKamera: [FlowSchrittAnsicht]

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var szenenphase
    @State private var lauf: FlowLauf
    /// Aufstellen vor dem Start und die Kamera-Phase; die Uhr wartet nie darauf.
    @State private var kamera: FlowKameraModell
    /// Das Angehalten-Blatt ist offen; solange steht die Uhr.
    @State private var angehalten = false
    /// Der Run wird genau einmal gemeldet.
    @State private var beendet = false
    /// Die vorbereiteten Videos; fehlt eines, bleibt der Ring.
    @State private var videoStand: FlowVideoStand
    /// Die laufende Phase, fuer das Nachladen der Videos bei jedem Wechsel.
    @State private var aktuellePhase = FlowPhase.countdown

    /// `vorgeladen`: schon fertige Videos je Uebungs-ID (aus der Detailansicht),
    /// damit der Countdown sein Video von Anfang an zeigen kann.
    init(flow: Flow, store: FlowStore, uebungen: FlowUebungen, videos: UebungsVideoVorrat,
         vorgeladen: [String: AVAsset] = [:]) {
        self.flow = flow
        self.store = store
        self.uebungen = uebungen
        self.videos = videos
        ansichtenMitKamera = flow.schritte.map { uebungen.ansicht($0, mitKamera: true) }
        _videoStand = State(initialValue: FlowVideoStand(vorgeladen: vorgeladen))
        _lauf = State(initialValue: FlowLauf(flow: flow))
        #if DEBUG
        // Debug: Gelenkpunkte je Kamera-Schritt nach Documents/Flowaufnahmen (data/koerperbild/LIESMICH.md).
        let mitschnitt: FlowMitschnitt? = FlowMitschnittDateien()
        #else
        let mitschnitt: FlowMitschnitt? = nil
        #endif
        _kamera = State(initialValue: FlowKameraModell(flow: flow, uebungen: uebungen, mitschnitt: mitschnitt))
    }

    /// Was die Kamera-Phase ausloest: jeder Zustand (also jede Sekunde) und Anhalten/Weiter.
    private struct KameraAnlass: Equatable {
        let zustand: FlowZustand
        let pausiert: Bool
    }

    var body: some View {
        Group {
            if kamera.vorDemStart {
                FlowAufstellView(start: kamera.start, ziel: kamera.ziel, skelett: kamera.letztesSkelett,
                                 beiOhneKamera: { kamera.ohneKameraStarten() }, beiAbbrechen: { dismiss() })
            } else {
                laufInhalt
            }
        }
        .background(DesignSystem.Color.bg)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            startenWennBereit()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            kamera.schliessen()
        }
        .task { await kamera.aufstellenBeginnen() }
        .onChange(of: kamera.start) { _, _ in startenWennBereit() }
        .onChange(of: szenenphase) { _, neu in szeneGewechselt(aktiv: neu == .active) }
        .task(id: aktuellePhase) { await videosLaden(aktuellePhase) }
        .onChange(of: angehalten) { _, offen in
            // Jedes Schliessen des Blatts (Weiter, Herunterziehen, Tippen daneben) setzt fort.
            if !offen && !beendet { lauf.fortsetzen() }
        }
        .sheet(isPresented: $angehalten, onDismiss: {
            // Nach "Flow beenden" schliesst sich mit dem Blatt auch der Lauf; beim Fertig-Bildschirm ist das Blatt zu.
            if beendet { dismiss() }
        }) { angehaltenBlatt }
    }

    private var angehaltenBlatt: some View {
        let seite = seitenplan(lauf.zustand)
        return FlowAngehaltenBlatt(
            restS: seite?.restS ?? 0,
            zeile: seite.map { FlowAnzeige.angehaltenZeile(seite: $0) } ?? flow.titel,
            beiWeiter: { angehalten = false },
            beiBeenden: {
                kamera.schliessen()
                abschliessen(lauf.abbrechen(messwerte: kamera.messwerte))
                angehalten = false
            })
            .presentationDetents([.height(520)])
            .presentationDragIndicator(.visible)
            .presentationBackground(DesignSystem.Color.surface)
    }

    private var laufInhalt: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { _ in
            let zustand = lauf.zustand
            let phase = FlowPhase(zustand)
            VStack(spacing: 0) {
                if let seite = seitenplan(zustand) {
                    FlowFernSchritt(seite: seite, kamera: kamera, video: video(fuer: seite, phase),
                                    ring: phasenRing(zustand, kante: 240), beiUhr: uhrGetippt)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    fertigInhalt
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.horizontal, 20)
                    PrimaryButton(title: "Fertig") { dismiss() }
                        .padding(.horizontal, 20)
                        .padding(.vertical, DesignSystem.Spacing.s16)
                }
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: phase)
            .onChange(of: phase) { _, neu in
                aktuellePhase = neu
                if neu == .fertig {
                    kamera.schliessen()
                    abschliessen(lauf.abgeschlossenerRun(messwerte: kamera.messwerte))
                }
            }
            .onChange(of: KameraAnlass(zustand: zustand, pausiert: lauf.istPausiert), initial: true) { _, anlass in
                Task { await kamera.folge(anlass.zustand, pausiert: anlass.pausiert) }
            }
        }
    }

    // MARK: - Kamera

    private func startenWennBereit() {
        if !kamera.vorDemStart { lauf.starten() }
    }

    /// Im Hintergrund ist die Kamera aus; zurueck geht es mit dem aktuellen Zustand weiter.
    private func szeneGewechselt(aktiv: Bool) {
        kamera.szeneAktiv(aktiv)
        guard aktiv else { return }
        if kamera.vorDemStart {
            Task { await kamera.aufstellenBeginnen() }
        } else if !beendet {
            let zustand = lauf.zustand, pausiert = lauf.istPausiert
            Task { await kamera.folge(zustand, pausiert: pausiert) }
        }
    }

    private func seitenplan(_ zustand: FlowZustand) -> FlowSeite? {
        FlowSeitenPlan.seite(zustand: zustand, schritte: flow.schritte, ansichten: ansichtenMitKamera,
                             mitKamera: kamera.mitKamera)
    }

    // MARK: - Phasen

    /// Das Video der Seite, wenn es beim Beginn der Phase schon bereit war; sonst nil (Ring als Ersatz).
    private func video(fuer seite: FlowSeite, _ phase: FlowPhase) -> AVAsset? {
        switch seite.flaeche {
        case .video, .kameraBild:
            videoStand.asset(fuer: flow.schritte[seite.schrittIndex].exerciseId, in: phase)
        case .kameraZaehlt, .ring:
            nil
        }
    }

    /// Ein Tipp auf die Uhr haelt an und oeffnet das Blatt.
    private func uhrGetippt() {
        lauf.pausieren()
        angehalten = true
    }

    /// Der Ring, der zur Phase passt (Ersatz, falls das Video ausfaellt).
    private func phasenRing(_ zustand: FlowZustand, kante: CGFloat) -> FlowRing {
        switch zustand {
        case .countdown(let rest): countdownRing(rest: rest, kante: kante)
        case .arbeit(let index, let rest): arbeitRing(rest: rest, schritt: flow.schritte[min(index, flow.schritte.count - 1)], kante: kante)
        case .pause(let naechster, let rest): pauseRing(rest: rest, naechster: naechster, kante: kante)
        case .fertig: FlowRing(rest: 0, beschriftung: "", ziffer: "", kante: kante)
        }
    }

    private func countdownRing(rest: Int, kante: CGFloat) -> FlowRing {
        FlowRing(rest: Double(rest) / Double(FlowAblauf.countdownS), beschriftung: "START IN",
                 ziffer: "\(rest)", kante: kante)
    }

    private func arbeitRing(rest: Int, schritt: FlowSchritt, kante: CGFloat) -> FlowRing {
        FlowRing(rest: Double(rest) / Double(max(1, schritt.workS)), beschriftung: "ARBEIT",
                 ziffer: "\(rest)", kante: kante)
    }

    /// Die Pause gehoert zum Schritt davor; `naechster` ist der kommende.
    private func pauseRing(rest: Int, naechster: Int, kante: CGFloat) -> FlowRing {
        let davor = flow.schritte[max(0, min(naechster, flow.schritte.count) - 1)]
        return FlowRing(rest: Double(rest) / Double(max(1, davor.restS)), beschriftung: "PAUSE",
                        ziffer: "\(rest)", kante: kante)
    }

    private var fertigInhalt: some View {
        VStack(spacing: DesignSystem.Spacing.s16) {
            ueberschrift("GESCHAFFT")
            Text(flow.titel)
                .font(DesignSystem.Typography.detailScreentitel)
                .foregroundStyle(DesignSystem.Color.text)
                .multilineTextAlignment(.center)
            Text(FlowAnzeige.uhr(flow.dauerS))
                .font(DesignSystem.Typography.wertHeld)
                .foregroundStyle(DesignSystem.Color.accent)
            Text("\(flow.schritte.count) Schritte absolviert")
                .font(DesignSystem.Typography.fliesstext)
                .foregroundStyle(DesignSystem.Color.textMuted)
            FlowGezaehltListe(zeilen: FlowKameraPlan.fertigZeilen(schritte: flow.schritte, gemessen: kamera.gemessen))
        }
    }

    /// Holt bei jedem Phasenwechsel die fehlenden Videos des gezeigten und des
    /// folgenden Schritts, den gezeigten zuerst; ein frueherer Fehlschlag wird so
    /// wiederholt. Endet mit der Phase und mit dem Schliessen der Ansicht.
    private func videosLaden(_ phase: FlowPhase) async {
        for id in FlowVideoStand.fehlende(schritte: flow.schritte, ansichten: ansichtenMitKamera, phase: phase,
                                          stand: videoStand) {
            if Task.isCancelled { return }
            guard let asset = await FlowVideoStand.laden(exerciseId: id, videos: videos),
                  !Task.isCancelled else { continue }
            // Die Phase dieses Ladevorgangs, nicht @State: der wird erst nach dem Body der neuen Phase gesetzt.
            videoStand.eingetroffen(id, asset: asset, in: phase)
        }
    }

    private func ueberschrift(_ text: String) -> some View {
        Text(text)
            .font(DesignSystem.Typography.label)
            .tracking(1.5)
            .foregroundStyle(DesignSystem.Color.textMuted)
    }

    // MARK: - Abschluss

    /// Meldet den Run genau einmal; der Store sichert ihn vor dem Senden.
    private func abschliessen(_ run: FlowRunEingabe?) {
        guard !beendet else { return }
        beendet = true
        UIApplication.shared.isIdleTimerDisabled = false
        guard let run else { return }
        let store = store
        Task { await store.runAbschliessen(run) }
    }
}
