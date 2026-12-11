# Ein Trainingssystem: Plan und Flows nach Equipment

Status: Entwurf zur Freigabe · 9.12.2026 · Grundlage: `origin/master` c1620750 (Migrationen bis 0081)

## 1. Absicht

Das Mitglied sagt einmal, **womit** es trainiert und **was** es will. Danach gibt die App die Woche vor: Kraft-Einheiten und Flows. Es soll sich keine Gedanken machen müssen. Anpassen bleibt möglich, ist aber nie nötig.

Heute sind das zwei getrennte Welten:

- **Trainingsplan:** Onboarding → Generator (`packages/domain/src/trainingsplan-generator.ts`, Regeln 1.5.0) → Woche mit „so oft pro Woche“, Reserve-Abfrage, Gewichtsprogression (`plangewicht.ts`). Equipment ist kein Eingang.
- **Flows:** 59 Follow-along-Trainings mit 115 Übungen (62 Eigengewicht, 30 Kurzhantel, 17 Kettlebell, 6 Miniband). Eigene Liste, eigene Läufe (`flow_runs`), keine Verbindung zu Woche, Serie, Historie.

## 2. Ziele, Nicht-Ziele, Anti-Ziele

**Ziele**
- Ein Equipment-Profil je Mitglied steuert, welche Übungen und Flows vorgeschlagen werden.
- Ein Wochenplan enthält Kraft-Einheiten und Flows.
- An genau einer Stelle steht, was heute dran ist, mit Alternativen.
- Alles, was das Mitglied macht, zählt für die Woche, auch frei Gewähltes.
- Heim-Training hat echte Progression.

**Nicht-Ziele (bewusst später)**
- Studio-Inventar als Filter, Trainer-Zuweisung von Plänen.
- Automatische Rotation der Kraft-Übungen (F14 bleibt; eigenes Paket).
- „Heute ohne Geräte“ als Tageswechsel zwischen zwei Equipment-Sätzen.
- Flows nach Wiederholungen statt nach Zeit.
- Freigabe der Kamera-Zählung für Mitglieder (läuft in eigenem Strang).

**Anti-Ziele**
- Das Mitglied muss etwas zuordnen, bestätigen oder planen, damit ein Training zählt.
- Die App schlägt eine Übung vor, für die das Equipment fehlt.
- Der Plan hängt von einer Kamera-Zahl ab. Ohne Messwert zählt die Uhr.
- Eine Information („was ist dran“) steht mehrfach unter verschiedenen Namen.
- Die App sagt dem Mitglied, etwas sei zu wenig gewesen. Jede gemachte Einheit zählt, auch fünf Minuten. Wie intensiv jemand trainiert, zeigt der Fortschritt, nicht das Wochenziel.

## 3. Entscheidungen

Von Tim (9.12.):
1. Ein Plan führt. Kraft-Einheiten werden nach Equipment gebaut, auch mit Kurzhantel, Kettlebell, Eigengewicht, jeweils mit Progression. Flows sind eine zweite Art von Einheit.
2. Keine Studio-Abhängigkeit. Die App funktioniert für alle gleich. „Studio-Zugang“ ist eine Equipment-Angabe und heißt: alle Geräte im Katalog plus Kurzhantel, Kettlebell, Miniband. Heim-Equipment gibt das Mitglied einzeln an. Wo trainiert wird, ist egal: ein Profil, ein Plan.
3. Studio-Integration bleibt möglich, wird aber nicht vorausgesetzt.
4. Annahme: Die Zählung funktioniert für alle Übungen.
5. Heute-Block als „Empfehlung + Alternativen“.
6. Für das Wochenziel zählt jede gemachte Einheit voll, egal wie kurz: jeder abgeschlossene Flow und auch eine auf halbem Weg abgebrochene Kraft-Einheit. Die App motiviert und wertet nie ab.
7. Fortschritt zeigt die Intensität: bei Kraft über Gewicht und Wiederholungen, bei Flows über mehr Wiederholungen, wenn man denselben Flow später wieder macht.

Von Claude festgelegt (bitte prüfen):
- a. Flows wechseln je Termin, kehren aber aus einem kleinen Kreis wieder (siehe 7.3), damit der Vergleich aus Entscheidung 7 entsteht. Kraft-Übungen bleiben fest.
- f. Ein abgebrochener Flow zählt, wenn mindestens die Hälfte der Schritte gemacht ist (entsprechend der halben Kraft-Einheit).
- g. „Bank“ ist eine eigene Equipment-Angabe (Studio schließt sie ein). Stufe oder Stuhl (Step-up, Box-Kniebeuge, Bank-Dips) gilt als ohne Equipment machbar. Die Frage dazu blieb unbeantwortet.
- h. Vorhandene Gewichte zu Hause werden nicht erfasst. Das Mitglied trägt wie heute ein, womit es trainiert hat; der Vorschlag nennt die nächste Katalogstufe, das Mitglied nimmt das nächstliegende Gewicht.
- i. Wer `studio` angibt, bekommt unter Regeln 1.6.0 denselben Plan wie unter 1.5.0. Heim-Übungen stehen im Rang hinter den bisherigen Studio-Übungen.
- j. Rang und Freigabe (`plan_vorschlag`) für die Heim-Übungen schlägt der Umsetzer als prüfbare Liste vor; Tim nimmt sie ab, bevor sie in den Katalog geht.
- b. Bestandsnutzer starten mit „Studio-Zugang“ und sehen einmal die Karte „Womit trainierst du?“.
- c. Ein Kraft-Flow anstelle einer Kraft-Einheit zählt für das Wochenziel Kraft, schiebt die Folge A→B aber nicht weiter (wie freies Training heute).
- d. Mobility-Flows zählen als Bonus, nicht für ein Wochenziel.
- e. Es gibt kein eigenes Wochenziel „Flow“. Flows füllen Kraft oder Cardio.

## 4. Ansätze

- **A – Ein Plan, zwei Arten von Einheit (gewählt).** Generator bekommt Equipment als Eingang, die Woche kennt Flows, reine Funktionen wählen aus. Nutzt Planversionen, Progression und Wochenlogik weiter.
- **B – Zu Hause nur Flows.** Schneller, aber ohne Geräte keine echte Progression. Verworfen.
- **C – Flows als Bibliothek mit Empfehlung.** Kleinster Umbau, das Mitglied wählt weiter selbst. Verworfen.

## 5. Kritik am Bestand

1. „Nicht vorhanden“ existiert (`plan_merkliste`, 0067), gilt aber je Studio. Muss am Mitglied hängen.
2. Kandidaten werden nach UUID sortiert (`trainingsplan-kandidaten.ts:118`); die Auswahl im Baustein ist faktisch Zufall.
3. `plangewicht.ts` kennt nur Gewichtsstufen. Eigengewicht und Miniband brauchen eine andere Steigerung.
4. Flows haben weder Art noch Equipment, Schwerpunkt oder gespeicherte Dauer. Alle 115 Flow-Übungen stehen auf `review: draft`, 65 haben Plan-Merkmale.
5. Flow-Läufe zählen nicht in Woche, Serie, Historie; keine Rückmeldung.
6. Cardio setzt Geräte voraus.
7. Das Onboarding hat 13 Schritte.
8. `wochenraster`, `kraft_tage`, `cardio_tage` werden geschrieben, aber nicht gelesen.
9. Die nächste Einheit steht an fünf Stellen unter drei Namen; „Training starten“ wechselt nur den Tab; eine andere Einheit ist aus Home und Plan-Tab nicht startbar; bei erfüllter Woche widersprechen sich Home und Plan-Tab.

## 6. Daten

### 6.1 Equipment
Werte: `studio`, `kurzhantel`, `kettlebell`, `miniband`, `bank`. Eigengewicht ist immer verfügbar. `studio` schließt alle anderen ein.

- `training_profiles.equipment text[]` (Vorbelegung für Bestand: `{studio}`).
- `exercises.equipment_bedarf text[]`: was die Übung braucht, leer = Eigengewicht. Abgeleitet aus dem **Modellschlüssel** im Katalog, nicht aus `equipment_group` (die kennt keine Kurzhantel: `dumbbell`, `barbell`, `ez_bar` sind alle `freihantel`): `dumbbell` → `kurzhantel`, `kettlebell` → `kettlebell`, `miniband`/`gummiband` → `miniband`, `bodyweight` → leer, alles andere (Geräte, Kabelzug, Cardio, Langhantel, EZ) → `studio`. Bank-Übungen tragen zusätzlich `bank` (von Hand im Katalog gepflegt).
- Eine Übung ist verfügbar, wenn das Profil `studio` enthält oder jeden Eintrag ihres Bedarfs.

### 6.2 Rangfolge
`exercises.plan_rang int` (klein = bevorzugt), gepflegt im Katalog. Ersetzt die Sortierung nach UUID. Gleichstand: nach `catalog_key`.

**Nachtrag 11.12.2026:** Der Rang allein darf in Etappe 2 nicht entscheiden. Zuerst nach Passung zum Equipment-Profil sortieren (Studio-Profil: Studio-Übungen zuerst; Heim-Profil: eigenes Gerät vor Körpergewicht), dann nach Rang, dann nach `catalog_key`. Sonst stünden Heim-Ränge 10–30 vor Studio-Rang 100 und änderten bestehende Studio-Pläne.

### 6.3 Flow-Merkmale
- `flows.art`: `kraft` | `hiit` | `cardio` | `core` | `mobility`.
- `flows.fokus text[]`: Schwerpunkt, höchstens zwei Werte aus brust, ruecken, schultern, arme, po, beine, bauch (wie der Schwerpunkt im Profil); leer = Ganzkörper. Von Hand in der Flow-Datei gepflegt.
  **Nachtrag 11.12.2026:** `fokus` wird berechnet (`tools/flow-import/fokus.ts`) und nur über eine Ausnahmenliste überschrieben, nicht von Hand gepflegt. `bereiche` als reine Vereinigung wird schnell zu „alle fünf“, und Übungen ohne Plan-Daten tragen nichts bei (Cardio-Flows haben keine belasteten Bereiche). Etappe 3 braucht deshalb eine Schwelle nach Anteil der Arbeitszeit und Plan-Daten für Sprung- und Cardio-Übungen, bevor der Beschwerden-Filter sich darauf verlässt.
- `flows.bereiche text[]`: belastete Bereiche für die Beschwerden-Prüfung, gleiche Werte wie `exercises.plan_bereiche`; beim Import aus den Übungen der Schritte abgeleitet.
- `flows.equipment text[]`: Vereinigung des Bedarfs aller Schritte, beim Import berechnet.
- `flows.dauer_min int`: beim Import mit der Logik aus `flows.ts:77` berechnet.
- Zählt für: `kraft`, `core` → Kraft; `hiit`, `cardio` → Cardio; `mobility` → Bonus.

### 6.4 Flow-Läufe in der Woche
- `flow_runs.zaehlt_als` (`kraft` | `cardio` | `bonus`), beim Speichern aus `flows.art` gesetzt (Schnappschuss).
- `flow_runs.rueckmeldung` (`zu_leicht` | `passt` | `zu_hart` | null).
- Wochenrechnung, Serie und Historie lesen `workout_sessions` und `flow_runs` gemeinsam.
- Ein Flow zählt voll, wenn er abgeschlossen ist oder mindestens die Hälfte der Schritte gemacht wurde, **unabhängig von der Dauer**. Es gibt keine Mindestdauer und keinen Hinweis „zu kurz“.
- Kraft: unverändert. Eine Einheit zählt, sobald mindestens eine Position erledigt ist (`einheitZaehlt`); damit zählt auch die halb abgebrochene Einheit.
- Cardio-Ziel: ein Cardio/HIIT-Flow erfüllt einen Cardio-Platz unabhängig von `cardio_minuten`.

### 6.5 Merkliste
`plan_merkliste.nicht_vorhanden` gilt künftig je Mitglied, nicht je Studio. Bestehende Einträge werden übernommen (Vereinigung über Studios).

## 7. Regeln

### 7.1 Generator (Regeln 1.6.0)
- Kandidaten = Plan-Übungen mit `plan_vorschlag`, verfügbar nach 6.1, nicht auf der Merkliste, nicht `meiden`.
- Reihenfolge im Baustein nach `plan_rang`.
- Fehlt für einen Baustein jede verfügbare Übung, entfällt er; der Grund steht in `gruende[]`, verbunden mit einem Tipp, welches Equipment ihn füllen würde. Das gilt auch für Pflicht-Bausteine. „Vollständig“ heißt: jeder Baustein, für den es eine verfügbare Übung gibt, ist belegt. Für `ziehen` ohne Equipment reichen die Eigengewicht-Zugübungen (`bw_prone_row`, `bw_prone_lat_pull`).
- Voraussetzung aus Etappe 1: Heute stehen alle Eigengewicht- und Kettlebell-Planübungen sowie Kurzhantel für Beine auf `vorschlag: false`, die 6 Miniband-Übungen haben keine Plan-Merkmale. Ohne die Freigabe-Liste (Festlegung j) wäre der Heim-Plan leer.
- Profil mit `studio`: Ergebnis identisch zu 1.5.0 (Bestandstest `trainingsplan-generator.bestand.json` bleibt grün).
- Cardio-Position in der Einheit nur, wenn `studio` im Profil ist.
- Gleiche Eingabe ergibt den gleichen Plan.

### 7.2 Progression
- Gewicht (Geräte, Kurzhantel, Kettlebell): wie heute, Stufe aus dem Equipment-Typ.
- Eigengewicht: Wiederholungen steigen bis `wdhBis + 5`; danach Hinweis „schwerere Variante?“ mit Tauschvorschlag (nächster Rang im selben Baustein). Kein automatischer Tausch.
- Miniband: Stufe statt Kilogramm, sonst gleiche Regel wie Gewicht.
- Reserve-Abfrage bleibt für alle Wiederholungsübungen.

### 7.3 `waehleFlow` (rein)
Eingabe: gewünschte Arten, Minutenrahmen, Level, Equipment, Schwerpunkt, Beschwerden, letzte Läufe.
1. Filter: Equipment verfügbar, Art passt, keine Übung in einem `meiden`-Bereich.
2. Level ist ein Rangkriterium, kein Filter: Wunschlevel aus `experience`; nach zwei „zu leicht“ in Folge eine Stufe hoch, nach einem „zu hart“ eine runter. Ausgeschlossen ist nur, was mehr als eine Stufe über dem Wunschlevel liegt.
3. Kreis: Je Art bilden die drei bestplatzierten Flows (Level-Nähe, Dauer nahe am Rahmen, Schwerpunkt-Treffer) einen Kreis. Gewählt wird daraus der am längsten nicht gemachte. So wechselt der Flow je Termin und kehrt doch nach wenigen Wochen wieder, was den Wiederholungs-Vergleich möglich macht.
4. Gibt es nur einen passenden Flow, darf er sich wiederholen. Ergebnis ist nur dann „nichts“, wenn kein Flow den Filter aus 1 besteht (dann zeigt die Oberfläche die Bibliothek).

Inhaltslücke: Es gibt heute etwa 6 Cardio/HIIT-Flows und einen einzigen Mobility-Flow. Die Regeln funktionieren damit, die Abwechslung ist aber dünn; weitere Flows dieser Arten sind Inhaltsarbeit außerhalb dieser Spec.

### 7.4 `heuteVorschlag` (rein, im Bootstrap ausgeliefert)

| Lage | Hauptkarte | Alternativen (höchstens 2) |
|---|---|---|
| Training läuft | „Weiter trainieren“ mit Stand | keine |
| Kurs heute gebucht | Kurs mit Uhrzeit | wie in der passenden Zeile darunter |
| Kraft und Cardio offen, letzte Einheit nicht Kraft | Kraft-Einheit (Folge A→B) | Cardio/HIIT-Flow, kurzer Kraft-Flow |
| Kraft und Cardio offen, letzte Einheit Kraft (gestern/heute) | Cardio: mit Studio Cardio-Gerät, sonst Flow | Flow bzw. Cardio-Gerät, nächste Kraft-Einheit |
| Nur Kraft offen | Kraft-Einheit | kurzer Kraft-Flow |
| Nur Cardio offen | Cardio wie oben | Mobility-Flow |
| Woche erfüllt | „Woche geschafft“, kein Startknopf | Mobility-Flow, nächste Kraft-Einheit „extra“ |
| Kein Plan | „Plan einrichten“ | Flows ansehen |

„Kurz“ heißt: höchstens die Hälfte von `minutes`, mindestens 10.

## 8. Oberfläche

**Grundsatz:** Die Woche ist ein Zähler, kein Fahrplan.

### 8.1 Heute-Block
Ein Baustein, gleich auf Home und oben im Training-Tab. Ersetzt `NaechsteEinheitKarte` und „ALS NÄCHSTES“ in `TrainingAuswahlView`.

```
HEUTE
┌──────────────────────────────┐
│ KRAFT · Ganzkörper A         │
│ 6 Übungen · ca. 50 min       │
│ [    Training starten    ]   │
└──────────────────────────────┘
ODER HEUTE LIEBER
 ▸ HIIT-Flow · 20 min · ohne Equipment · zählt als Cardio
 ▸ Kraft-Flow · 15 min · Kurzhantel · zählt als Kraft
 Alles ansehen ›

DIESE WOCHE  Kraft 1/2 · Cardio 0/1
```

Der Hauptknopf startet wirklich: Kraft öffnet die Einheit mit der ersten Übung, Flow öffnet die Aufstellung.

### 8.2 Tabs
- **Home = Heute:** Serie, Heute-Block, Wochenzähler, Ziele, Fortschritt.
- **Training = machen und stöbern:** Heute-Block, darunter „ALLES“ mit den übrigen Plan-Einheiten, Flows als eigener Bereich mit Filter (Art, Dauer, Equipment; vorbelegt mit dem eigenen Equipment), Freies Training.
- **Plan = Woche und Rückblick:** Wochenkarten wie heute. Offene Cardio-Karte: „Flow starten“ neben „Abhaken“. Erledigte Flows als Karten mit Dauer. Jede Einheit direkt startbar.

### 8.3 Frei wählen
- Jede Kraft-Einheit ist von überall startbar. `TrainingVorziehenSheet` entfällt; in der Einheit steht „Danach geht es mit B weiter“.
- Jeder Flow zählt automatisch nach 6.3.

### 8.4 Abschluss
Gemeinsam für Flow und Kraft: was gemacht wurde, eine Rückmeldefrage (Flow: zu leicht / passt / zu hart; Kraft: Reserve wie heute je Übung), Wochenstand, Ausblick „Als Nächstes: …“. „Fertig“ führt nach Home.

Ton: immer anerkennend, auch nach fünf Minuten oder einem Abbruch („Gezählt. Kraft 1/2“). Kein Text, der die Einheit als zu kurz oder unvollständig bewertet.

Fortschritt im Abschluss: bei einem Flow, den das Mitglied schon einmal gemacht hat, der Vergleich je Übung und gesamt („Letztes Mal 142 Wiederholungen, heute 151“). Ohne Messwert entfällt die Zeile; es gibt nie eine geschätzte Zahl. Derselbe Vergleich steht im Home-Bereich „FORTSCHRITT“.

### 8.5 Einrichtung
- Onboarding-Schritt „Womit trainierst du?“: Kacheln Studio · Kurzhantel · Kettlebell · Miniband · Bank · nichts davon. „Studio“ wählt alles. Der Schritt steht im Plan-Block vor „Minuten“.
- Profil: „Mein Equipment“. Eine Änderung zeigt „Plan anpassen?“ mit Vorschau; erst die Bestätigung erzeugt eine neue Planversion.
- Bestand: einmalige Karte auf Home.

### 8.6 Begriffe
„HEUTE“ für die Empfehlung, „DIESE WOCHE“ für den Zähler, „Danach“ nur innerhalb einer Einheit. „NÄCHSTE EINHEIT“ und „ALS NÄCHSTES“ entfallen.

## 9. Etappen

Je Etappe eigener Zweig von master, eigener PR, Tests zuerst in `packages/domain`.

1. **Katalog-Fundament:** Migration (6.1 Bedarf, 6.2, 6.3), Flow-Import, 59 Flows mit Art und Bereichen, Liste mit Rang und Freigabe der Heim-Übungen zur Abnahme durch Tim (Festlegung j), Plan-Merkmale für Miniband ergänzen, Filter in `FlowListeView`. Die Freigabe (`plan.vorschlag = true`) selbst wird erst in Etappe 2 zusammen mit dem Equipment-Filter geschaltet: solange der Generator nicht nach Equipment filtert, würden freigegebene Heim-Übungen sofort in bestehenden Studio-Plänen landen. (`review: draft` wird nirgends gelesen und ist keine Hürde.)
2. **Equipment im Plan:** Profilspalte, Merkliste (6.5), Generator 1.6.0 (7.1), Progression (7.2), Onboarding-Schritt, Profil, Bestandskarte.
3. **Flows in der Woche:** 6.4, `waehleFlow`, `heuteVorschlag`, Heute-Block, Training-Tab, Plan-Tab, Abschluss. Teilbar in 3a (Zählen, Plan-Tab) und 3b (Heute-Block, Training-Tab).
4. **Rückmeldung:** Frage nach dem Flow, Level-Steuerung, Wiederholungs-Vergleich „letztes Mal 12, heute 14“.
5. **Aufräumen:** ungelesene Spalten und Studio-Reste im Planpfad, sobald keine alte App mehr schreibt.

## 10. Randbedingungen

- Die iOS-App rechnet keine Pläne; Regeln liegen in `packages/domain`.
- Jede Planänderung ist eine neue Version; ein aktiver Plan je Mitglied.
- Alte App-Versionen müssen gegen die neue API weiterlaufen (neue Felder optional, Vorbelegung `studio`).
- Katalog-Import darf Produktfotos nicht entfernen.
- Migrationen auf Prod nur nach Tims Freigabe je Migration.
- iOS-Tests laufen nicht in CI, also lokal.

## 11. Dem Umsetzer überlassen

- Spaltentypen und Checks im Detail, Namen der RPCs.
- Aufbau des Bootstrap-Felds für `heuteVorschlag`.
- Gestaltung des Heute-Blocks im Rahmen der UX-Spec vom 5.11. (ein Hauptknopf, eine Einheit sieht überall gleich aus).
- Ob 3 in 3a/3b geteilt wird.

## 12. Prüfung

- `pnpm test`, `pnpm typecheck`, `pnpm test:integration`; `xcodebuild test -scheme FitnessMember -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`.
- Generator: je Equipment-Profil (nichts, Kurzhantel, Kettlebell, Studio) × Ziel ein vollständiger Plan ohne unpassende Übung.
- `waehleFlow`, `heuteVorschlag`: Tabellentests je Regel und Lage.
- Simulator: Onboarding „nichts davon“ → Woche aus Eigengewicht-Kraft und Flows; Flow abschließen → Woche, Serie, Historie zählen ihn; höchstens 2 Taps von App-Start bis zur ersten Übung bzw. Flow-Aufstellung.
