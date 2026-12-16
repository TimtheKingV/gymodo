import SwiftUI

@main
struct FitnessMemberApp: App {
    @State private var sessionStore: SessionStore
    @State private var catalogStore: CatalogStore
    @State private var workoutStore = WorkoutSessionStore()
    /// Neben workoutStore: der Planablauf gibt es schon vor dem ersten Satz.
    @State private var planAblauf: TrainingsplanAblaufStore
    @State private var kurseStore: KurseStore
    /// Cardio-Haken fuer Plan-Tab und Home (Marken der Streak-Woche).
    @State private var cardioChecks = CardioChecksStore()
    @State private var verlaufStore: VerlaufStore
    /// Follow-along-Flows: Katalog-Cache und offene Runs, ein Store fuer die App.
    @State private var flowStore: FlowStore
    /// Titelbilder der Flow-Karten, ein Speicher fuer alle Regale und Listen.
    @State private var flowBilder = FlowBilder()
    /// Standbilder der Uebungen fuer die Schrittliste eines Flows.
    @State private var schrittBilder = SchrittBilder()
    @State private var netzwerkMonitor: NetzwerkMonitor
    @State private var pendingTagStore = PendingTagStore()
    /// Die Uebungsvideos fuer Training UND Home: die Fortschrittszeilen auf
    /// Home zeigen sie seit der Testnotiz 11.10. (#2) ebenfalls. Ein Vorrat
    /// fuer beide, damit ein Video nicht zweimal geladen wird.
    @State private var videoVorrat: UebungsVideoVorrat
    #if DEBUG
    /// Eine Instanz fuer die ganze App: die Verbindung ueberlebt den Wechsel
    /// zwischen Geraeten (Spec Sensor-Anbindung 5.3). Der CBCentralManager
    /// entsteht erst beim Tap auf "Sensor verbinden". Aufnahme und Zaehler
    /// hoeren auf dieselbe Quelle, jeder mit eigenem Strom.
    @State private var sensorAufnahme: SensorAufnahmeKoordinator
    @State private var satzZaehler: ZaehlerKoordinator
    #endif
    private let apiClient: APIClient

    init() {
        // Vor allem anderen: UINavigationBar.appearance() wirkt nur auf
        // Leisten, die danach entstehen.
        Navigationsleiste.einrichten()
        // Vor dem ersten Video: die Kategorie gilt erst fuer Spieler, die
        // danach anlaufen. Scheitert sie, bleibt die App benutzbar.
        try? AudioSitzung.einrichten()

        #if DEBUG
        let quelle = BluetoothSensorQuelle()
        _sensorAufnahme = State(initialValue: SensorAufnahmeKoordinator(
            quelle: quelle,
            wurzel: URL.documentsDirectory.appendingPathComponent("Sensoraufnahmen"),
            geraet: .init(
                model: Laufzeitkontext.modellkennung(),
                os: "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)",
                appBuild: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "")))
        _satzZaehler = State(initialValue: ZaehlerKoordinator(quelle: quelle))
        #endif

        let netz = NetzwerkMonitor()
        _netzwerkMonitor = State(initialValue: netz)
        _videoVorrat = State(initialValue: UebungsVideoVorrat(istOnline: { netz.istOnline }))
        let session = SessionStore(backend: SupabaseAuthBackend())
        let client = APIClient(baseURL: AppConfig.apiBaseURL, istOnline: { await netz.istOnline }) {
            await session.currentAccessToken()
        }
        _sessionStore = State(initialValue: session)
        let katalog = CatalogStore(loader: client, pendingWriteStore: PendingWriteStore(), bootstrapFileStore: BootstrapFileStore())
        let ablauf = TrainingsplanAblaufStore()
        // Nur nach einem frisch geladenen Bootstrap, nie nach dem aus dem
        // Cache: nur der frische kann eine eben beendete Einheit schon kennen.
        // Seine Plaene zeigen, ob der Server sie schon gezaehlt hat; der
        // Katalog setzt `bootstrap` vor dem Aufruf.
        katalog.nachFrischemBootstrap = { [weak ablauf, weak katalog] offene in
            ablauf?.nachBootstrap(offeneSchreibvorgaenge: offene, plaene: katalog?.bootstrap?.member.plans ?? [])
        }
        _catalogStore = State(initialValue: katalog)
        _planAblauf = State(initialValue: ablauf)
        _kurseStore = State(initialValue: KurseStore(loader: client, fileStore: KurseFileStore()))
        _flowStore = State(initialValue: FlowStore(loader: client, dateiStore: FlowFileStore()))
        _verlaufStore = State(initialValue: VerlaufStore(loader: client, fileStore: VerlaufFileStore()))
        apiClient = client
        // Vor der ersten View: so ist die Muskelgeometrie fertig dekodiert,
        // bevor eine Einweisung sie braucht.
        MuskelModell.vorwaermen()
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if let demo = KameraDemoAnsicht.name {
                KameraDemoAnsicht(name: demo).environment(videoVorrat)
            } else {
                hauptansicht
            }
            #else
            hauptansicht
            #endif
        }
    }

    private var hauptansicht: some View {
            RootView(apiClient: apiClient)
                .testnotizInstallieren(netz: netzwerkMonitor, katalog: catalogStore, session: sessionStore)
                .environment(sessionStore)
                .environment(catalogStore)
                .environment(workoutStore)
                .environment(planAblauf)
                .environment(kurseStore)
                .environment(cardioChecks)
                .environment(verlaufStore)
                .environment(flowStore)
                .environment(flowBilder)
                .environment(schrittBilder)
                .environment(netzwerkMonitor)
                .environment(pendingTagStore)
                .environment(videoVorrat)
                #if DEBUG
                .sensorInstallieren(sensorAufnahme, zaehler: satzZaehler)
                #endif
                .task {
                    await sessionStore.restoreSession()
                    // Der bisher fehlende Ausloeser der Schreib-Warteschlange.
                    netzwerkMonitor.start {
                        Task { await catalogStore.flushPending() }
                        Task { await flowStore.offeneRunsSenden() }
                    }
                    await catalogStore.flushPending()
                }
                .onOpenURL { url in
                    // Nicht mehr still verwerfen (so war es bis M1): das
                    // Entitlement laesst nur /t/* in die App, jede URL hier
                    // IST ein Tag-Link. Wird sie abgelehnt, gehoert das dem
                    // Mitglied gesagt -- sonst startet die App wortlos auf
                    // dem Home-Tab und der Aufkleber wirkt kaputt.
                    TagProtokoll.log.info("Link empfangen: \(url.absoluteString, privacy: .public)")
                    if let token = TagLink.token(from: url) {
                        pendingTagStore.capture(token)
                    } else {
                        TagProtokoll.log.error("Link abgelehnt: kein gueltiger Tag-Link")
                        pendingTagStore.captureUngueltig()
                    }
                }
    }
}

private extension View {
    #if DEBUG
    func sensorInstallieren(_ koordinator: SensorAufnahmeKoordinator, zaehler: ZaehlerKoordinator) -> some View {
        environment(koordinator).environment(zaehler).task {
            zaehler.beiKeinerBefestigung = { [weak koordinator] kontext in
                koordinator?.protokollieren("Keine Befestigung: \(kontext.station.label) / \(kontext.exerciseId)")
            }
            // Zaehler zuerst: verbindet der Aufnahme-Koordinator beim Start
            // den gemerkten Sensor, soll der Zaehler die Kante schon hoeren.
            zaehler.starten()
            koordinator.starten()
        }
    }
    #endif
}
