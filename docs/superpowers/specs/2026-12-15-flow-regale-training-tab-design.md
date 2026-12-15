# Flow-Übersicht als Regale und einheitlicher Training-Tab

Stand: 15.12.2026 · Grundlage: `origin/master` (621e3185) · Größe: Projekt, drei Teile

## 1. Absicht

Wer im Training-Tab auf „Flows“ geht, sieht heute eine flache Liste aus 59 Titeln mit
einer grauen Textzeile. Darunter kann sich niemand etwas vorstellen. Tim will, dass man
Flows nach dem findet, worauf man Lust hat (Beine, Bauch, Cardio …), nach dem Gerät, das
man hat, und nach der Intensität – und dass man mit einem Bild sieht, was einen erwartet.

Zweitens sehen die Einträge im Training-Tab selbst uneinheitlich aus: die Einheiten-Karte,
die Liste „Auch im Plan“ mit „Starten“-Pille, „Freies Training“ und „Flows“ als reine
Umrisszeilen. Das soll eine Formensprache werden.

## 2. Ziele, Nicht-Ziele, Fehlschläge

**Ziele**

- Die Flow-Übersicht zeigt Regale je Kategorie mit Bildkarten; man erkennt ohne Lesen
  Dauer, Intensität, Art und Gerät.
- Ein Filter für Equipment, Level und Dauer in einer Zeile.
- Der Training-Tab benutzt eine Zeilenform für Plan-Einheiten, Cardio und Freies Training
  und zeigt Flows als Regal mit denselben Bildkarten.
- Jeder Flow hat ein Vorschaubild.

**Nicht-Ziele**

- Kein Umbau von Flow-Detail, Flow-Lauf oder Kamera.
- Keine neuen Flows, keine Änderung an Art/Fokus/Level der bestehenden.
- Keine persönliche Empfehlung aus Verlauf oder Profil (siehe 6, „Mein Equipment“).
- Keine Änderung an Plan-Tab oder Home.

**Fehlschläge, auch wenn es technisch läuft**

- Eine Karte ohne Bild sieht kaputt aus (grauer Kasten). Der Platzhalter muss gewollt
  aussehen.
- Der Training-Tab bekommt eine zweite Akzentfläche. „Training starten“ bleibt die einzige.
- Die Übersicht ruckelt beim Wischen, weil 59 Bilder auf einmal geladen werden.
- Ein Flow taucht in keiner Kategorie auf.

## 3. Was heute da ist

- `Screens/Flows/FlowListeView.swift`: drei Chip-Reihen (Art, Equipment, Dauer) über
  `FlowFilter` (`Flows/FlowFilter.swift`), darunter Zeilen aus Titel und
  `FlowAnzeige.meta`. Kein Filter nach Fokus oder Level.
- `Networking/DTOs/Flow.swift`: `level`, `art`, `fokus` (höchstens zwei), `equipment`,
  `dauerS`, `schritte` mit `exerciseId`. Ein Bild gibt es nicht.
- `Screens/Training/TrainingAuswahlView.swift`: `EinheitKarte` + `PrimaryButton`, die
  Liste „AUCH IM PLAN“ (`optionZeile` mit „Starten“-Pille), `freiesTraining` und
  `FlowsEinstiegZeile` als Umrisszeilen. `FlowsEinstiegZeile` steht außerdem in
  `TrainingRootView` über der Geräteliste (ohne Plan / freies Training).
- Daten: alle 59 Flows in `tools/flow-import/flows/` haben Art und Level; 46 haben einen
  Fokus, 13 keinen (Ganzkörper, Cardio). Das Equipment eines Flows steht nicht in den
  Dateien; der Import errechnet es aus den Übungen, die API liefert es.
- Das Mitglieds-Equipment und die Erfahrung kommen in der App nicht an (weder im
  Bootstrap noch im Profil-DTO).

## 4. Wege

1. **Regale je Kategorie (gewählt).** Waagerecht wischbare Reihen mit Bildkarten, „Alle“
   führt in die volle Liste der Kategorie. Man sieht auf der ersten Seite sofort echte
   Flows aus jeder Kategorie. Kostet: Bilder sind Pflicht, sonst wirkt es leer.
2. **Kategorie-Kacheln, dann Liste.** Sechs Kacheln, erst nach dem Tipp eine Liste.
   Ruhiger und ohne Bilder machbar, aber die erste Seite zeigt keinen einzigen Flow –
   genau das Problem von heute, nur eine Ebene tiefer.
3. **Liste behalten, Zeilen aufwerten.** Bild und Balken in die bestehende Zeile, vierte
   Chip-Reihe für den Fokus. Am billigsten, aber 59 Zeilen bleiben 59 Zeilen.

Tim hat am 15.12. Weg 1 gewählt.

## 5. Kategorien

Eine Achse statt Art und Fokus getrennt. Jeder Flow gehört in genau eine Kategorie, in
dieser Reihenfolge geprüft:

| # | Kategorie | Regel | Flows |
|---|---|---|---|
| 1 | Cardio und HIIT | `art` ist `cardio` oder `hiit` | 9 |
| 2 | Mobility | `art` ist `mobility` | 1 |
| 3 | Bauch und Core | `art` ist `core`, oder erster Fokus `bauch` | 13 |
| 4 | Beine und Po | erster Fokus `po` oder `beine` | 16 |
| 5 | Oberkörper | erster Fokus `brust`, `ruecken`, `schultern`, `arme` | 11 |
| 6 | Ganzkörper | alles Übrige mit `art` | 9 |

- Reihenfolge der Regale auf dem Screen: Ganzkörper, Beine und Po, Bauch und Core,
  Oberkörper, Cardio und HIIT.
- Eine Kategorie mit weniger als drei Flows bekommt kein eigenes Regal; ihre Flows
  wandern nach Ganzkörper (trifft heute Mobility; Ganzkörper zeigt damit 10).
- Flows ohne `art` (alte API) stehen in einem Regal „Weitere“ am Ende, ohne Filter.
- Die Zuordnung ist reine Logik in der App (`FlowKategorie`), mit Tests gegen alle 59
  Flow-Dateien: jeder Flow landet in genau einer Kategorie.

## 6. Flow-Übersicht

Von oben nach unten:

1. **Titel** „FLOWS“ im Stil der anderen Tabs.
2. **Kategorie-Chips** „Alle · Ganzkörper · Beine und Po · …“, waagerecht wischbar. „Alle“
   zeigt die Regale; eine Kategorie zeigt deren volle Liste (wie „Alle 16“ am Regal).
3. **Filterzeile** mit drei Chips:
   - „Mein Equipment“ – öffnet ein Blatt mit Mehrfachauswahl Kurzhantel, Kettlebell,
     Miniband, Bank. Ist etwas gewählt, erscheinen nur Flows, deren Equipment
     vollständig darin liegt (Flows ohne Gerät immer). Oben im Blatt steht der Schalter
     „Nur ohne Gerät“; er schließt die Geräteauswahl aus und ersetzt den heutigen Chip
     „Ohne Equipment“. Ist etwas gesetzt, trägt der Chip den Akzentton.
     **Meine Entscheidung:** die Auswahl wird am Gerät gemerkt (UserDefaults), weil das
     Profil sie nicht liefert. Kommt sie später aus dem Profil, ersetzt das den Speicher.
   - „Level“ – Menü Alle / Einsteiger / Mittel / Fortgeschritten.
   - „Dauer“ – Menü wie heute (`DauerWahl`).
4. **Regale**: Überschrift im Label-Stil, rechts „Alle 16“. Karten 150 pt breit, etwa
   2,3 Karten sichtbar, damit das Wischen sich ankündigt. Ein Regal, das der Filter
   leert, verschwindet; bleibt nichts übrig, steht der bestehende Text „Kein Flow passt
   zu deinem Filter.“ mit „Filter zurücksetzen“.
5. **Liste einer Kategorie**: dieselbe Karte in voller Breite, Bild links (96 pt).

**Die Flow-Karte**

- Bild quadratisch oben (die Übungsvideos sind 640 × 640; **meine Entscheidung**
  gegen 16:10, weil der Zuschnitt bei stehenden Übungen Kopf oder Füße kostet), Dauer als dunkle Pille unten rechts auf dem Bild.
- Titel (`uebungsname`, höchstens zwei Zeilen).
- Meta-Zeile: Level als drei Balken, dann „Kraft · Kettlebell“ bzw. „ohne Gerät“.
  Balken: 1 Einsteiger, 2 Mittel, 3 Fortgeschritten; gefüllt im Akzentton, leer in
  `line`. Für VoiceOver das Wort, nicht die Balken. Fehlt das Level, keine Balken.
- Ohne Bild: Fläche in `surfaceRaised` mit dem Symbol der Kategorie in `textFaint`.
- Tipp öffnet `FlowDetailView` wie bisher.

Sortierung in Regal und Liste: nach Level (Einsteiger zuerst), dann Dauer, dann Titel.

Bewegung: Regale scrollen mit dem System-Schwung, ohne Einrasten. Chips und Karten
reagieren auf den Fingerdruck (`PressButtonStyle`). Kein Einblenden einzelner Karten.

## 7. Training-Tab

`TrainingAuswahlView`, von oben nach unten:

1. Kopf wie heute.
2. **ALS NÄCHSTES** – `EinheitKarte` und „Training starten“, unverändert.
3. **AUCH IM PLAN** – je Eintrag eine eigene Zeile in der neuen Form, 8 pt Abstand statt
   Trennlinien. Die „Starten“-Pille entfällt; der Tipp auf die Zeile tut, was die Pille
   tat (nächste Einheit starten, sonst Vorziehen-Blatt, Cardio).
4. **FLOWS** – ein Regal mit bis zu acht Karten und „Alle 59“. Auswahl: passend zum
   gemerkten Equipment, je Kategorie reihum eine Karte, Einsteiger zuerst. Ohne geladene
   Flows fällt der Abschnitt auf die heutige Einstiegszeile in der neuen Form zurück.
   Der Tab muss die Flows selbst laden; heute ruft nur `FlowListeView` `FlowStore.laden()`.
5. **OHNE PLAN** – „Freies Training“ in der neuen Form.

**Die neue Zeilenform** (`TrainingZeile`, ersetzt `optionZeile`, `freiesTraining` und
`FlowsEinstiegZeile`): Fläche `surface`, Radius `card`, links 48 pt Symbolfeld in
`surfaceRaised`, Titel + Meta, rechts Pfeil. Symbole: Hantel (Einheit), Läufer (Cardio),
QR/Raster (Freies Training), Wiedergabe (Flows).

Die Geräteliste ohne Plan (`TrainingRootView`) bekommt statt der Einstiegszeile dasselbe
Flow-Regal.

## 8. Vorschaubilder

- Ein Standbild je Flow aus dem Video einer Hauptübung (kein Aufwärmen). Die erste
  Hauptübung allein ergäbe nur 39 verschiedene Bilder für 59 Flows (Kniebeuge siebenmal).
  **Meine Entscheidung:** das Werkzeug geht die Flows je Kategorie durch und nimmt die
  erste Hauptübung, deren Bild in dieser Kategorie noch frei ist; ist keine frei, die am
  seltensten benutzte. Ein Feld `titelUebung` in der Flow-Datei übersteuert die Wahl.
- Ein Werkzeug unter `tools/flow-import/` zieht das Bild (Bild aus der zeitlichen Mitte
  des Videos, quadratisch 640 px, JPEG, nicht vergrößert) und legt es unter dem
  Flow-Schlüssel ab.
- `flows` bekommt eine Spalte für den Bildpfad (Migration), die API liefert eine signierte
  `bildUrl` am Flow und daneben den festen Pfad (Flows liegen im Cache auf der Platte,
  die signierte Adresse läuft nach 15 Minuten ab). Das DTO dekodiert beides nachsichtig
  (fehlt es, Platzhalter).
- Die App lädt Bilder erst, wenn die Karte erscheint, und hält sie im Speicher wie die
  Gerätefotos (`VorschauLader` als Vorbild).
- Migration und Hochladen auf Prod brauchen Tims ausdrückliche Freigabe.

## 9. Etappen

1. **Übersicht ohne Bilder**: Kategorien, Regale, Karte mit Platzhalter, Filterzeile.
2. **Training-Tab**: Zeilenform, Flow-Regal, Geräteliste ohne Plan.
3. **Bilder**: Werkzeug, Migration, API, DTO, Laden in der Karte.

Jede Etappe ist für sich auslieferbar.

## 10. Dem Bau überlassen

- Symbolnamen, genaue Abstände und Kartenhöhen im Rahmen des Designsystems.
- Wo der Bildpfad liegt (Bucket, Spaltenname) – nach dem Muster der Übungsvideos.
- Ob die Liste einer Kategorie ein eigener Screen oder ein Zustand der Übersicht ist.
- Tests: `FlowKategorie`, erweiterter `FlowFilter` (Equipment-Mehrfachauswahl, Level),
  Auswahl fürs Regal im Training-Tab, DTO mit und ohne `bildUrl`.
