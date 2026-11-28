# gymodo — Designsystem M1

**Stand:** 30. August 2026
**Status:** abgestimmt, Grundlage für die Member-App-Implementierung
**Verhältnis zur M1-Spec:** untergeordnet. `2026-08-28-fitness-retrofit-m1-design.md` bestimmt, *was* die Screens tun; dieses Dokument bestimmt, *wie* sie aussehen und sich anfühlen. Bei Widerspruch gilt die M1-Spec.
**Design-Canvas:** https://claude.ai/code/artifact/4f6035c6-7612-42ed-9791-cf0794713bdd — 27 Artboards. Die Canvas zeigt es, dieses Dokument macht es zitierbar.

---

## 1. Richtung

**Hallenboden.** Nahezu schwarz, ein einziger Signalakzent, übergroße Ziffern.

Die Entscheidung folgt aus dem Nutzungskontext, nicht aus Geschmack: Gerätebereiche liegen häufig im Keller und sind schummrig beleuchtet, die App wird einhändig bedient, während die andere Hand am Gerät liegt, oft mit feuchten Händen, und sie wird zwischen zwei Sätzen für drei Sekunden angesehen. Daraus folgt alles Weitere — große Zahlen, große Trefferflächen, wenig Farbe, keine Dekoration.

Verworfene Alternativen: eine helle, instrumentenhafte Richtung (präziser, aber im dunklen Raum blendend) und eine Beschilderungs-Richtung in warmem Off-White (charaktervoll, aber derselbe Blendungseinwand).

---

## 2. Farbe

| Token | Wert | Verwendung |
| --- | --- | --- |
| `bg` | `#0A0B0D` | Grundfläche |
| `surface` | `#14161A` | Karten, Blöcke, Listen |
| `surface-raised` | `#1D2026` | Sheets, Stepper-Tasten, aktive Zeile |
| `line` | `#2A2E36` | Trennlinien, Umrisse, Gitterlinien |
| `text` | `#F2F4F7` | Fließtext, Werte |
| `text-muted` | `#9BA3AF` | Labels, Sekundärtext |
| `text-faint` | `#5C636E` | Fußnoten, deaktivierte Zustände, Achsenbeschriftung |
| `accent` | `#D4FF3F` | Hauptaktion, aktiver Wert, Verlaufskurve |
| `accent-pressed` | `#A8CC2A` | gedrückte Hauptaktion |
| `on-accent` | `#0A0B0D` | Schrift **auf** dem Akzent |
| `accent-muted` | `#2E3716` | Fläche der Hauptaktion, solange sie nicht auslösbar ist |
| `accent-dim` | `#819B2A` | Schrift auf `accent-muted`; Platzhalter in Eingabefeldern |
| `warn` | `#FFB020` | Problemmeldung |
| `danger` | `#FF5A4E` | Offline, Fehler, Abmelden |

**Kontrast gegen `bg`:** `accent` 17,4 : 1 · `text` 17,9 : 1 · `text-muted` 7,4 : 1 · `text-faint` 3,6 : 1. `text-faint` ist damit nur für Text ≥ 15 pt oder nicht-tragende Information zulässig — nie für etwas, das gelesen werden muss.

`accent-dim` trägt 4,4 : 1 auf `accent-muted` und 6,3 : 1 auf `surface` — für die 19-pt-Black-Schrift der Hauptaktion und für Platzhalter reicht beides. Die beiden gedeckten Töne sind **keine** dritte Akzentfläche im Sinn von Regel 1: sie sitzen genau dort, wo der Akzent ohnehin sitzt, nur heruntergedreht.

### Zwei Regeln, die nicht verhandelbar sind

1. **Genau eine Akzentfläche je Screen.** Der Akzent markiert die eine Hauptaktion und den aktiven Wert. Flächig als Dekor eingesetzt verliert er die Signalwirkung, für die er gewählt wurde — und der Nutzer verliert die Fähigkeit, im Halbdunkel in einer Sekunde zu erkennen, wo er hinfassen muss.

   In den Kalendern trägt „heute" den Akzent deshalb als 1,5-pt-Ring — eine Linie, keine Fläche —, und die Auswahl ist weiß (`text`); ist heute zugleich ausgewählt, sitzt die weiße Füllung um 4 pt eingezogen im Ring, damit zwischen beiden ein Streifen Hintergrund bleibt und der Ring sichtbar ist. So bleibt die eine Akzentfläche des Screens für die Hauptaktion frei: auf Home die Flamme, im Kursplan der Umschalter „Angemeldet/Alle Kurse". Zwei Aussagen an derselben Zelle vertragen sich nur, wenn sie verschiedene Kanäle benutzen.
2. **Kein reines Schwarz.** `#000000` lässt keinen Raum für Ebenen und schmiert beim Scrollen auf OLED.

`warn` erscheint ausschließlich als **Umriss**, nie als Fläche: eine Problemmeldung ist Feedback des Nutzers, kein Systemfehler. Eine warngelbe Fläche würde sie als Fehlverhalten lesen lassen.

---

## 3. Typografie

**Schrift: SF Pro (System).** Kein Webfont, keine externe Abhängigkeit. Dynamic Type und VoiceOver funktionieren mit der Systemschrift zuverlässig, und die erste externe Abhängigkeit löst laut M1-Spec Abschnitt 9 die Anlage des Privacy Manifests aus. Der Signage-Charakter entsteht aus **Gewicht und Laufweite**, nicht aus einer gekauften Schrift.

*Die Canvas rendert Archivo, weil SF Pro auf Windows nicht verfügbar ist. Die Proportionen entsprechen sich; wo Archivo enger läuft, entspricht dem ein Tracking von −2 % auf SF Pro Black.*

| Rolle | Größe / Gewicht | Besonderheit |
| --- | --- | --- |
| Gerätename | 30–34 pt / Black | Versalien, Tracking −2,5 % |
| Screentitel | 32 pt / Black | Versalien, Tracking −3 % |
| Übungsname | 16–17 pt / Semibold | `text-muted` |
| **Wert (Held)** | 64–72 pt / Black | tabellarisch, Akzent-Unterstrich 4 pt |
| Wert (sekundär) | 17–21 pt / Black | tabellarisch |
| Fließtext | 15–17 pt / Regular | Zeilenhöhe 1,45–1,5 |
| Label | 11 pt / Extrabold | Versalien, Tracking +14 % |
| Fern-Zahl | 136 pt / Black | tabellarisch, Wiederholungen im Flow (Fernsicht) |
| Fern-Uhr groß | 96 pt / Black | tabellarisch, Angehalten-Blatt |
| Fern-Name groß | 44 pt / Black | nächste Übung in der Pause |
| Fern-Name | 34 pt / Black | Übungsname im Lauf |
| Fern-Knopf | 30 pt / Black | „Weiter“ |
| Fern-Zähler | 26 pt / Heavy | tabellarisch, „3 / 20“, PAUSE-Pille |
| Fern-Hinweis | 24 pt / Heavy | Blickzeile, Hinweis, „Flow beenden“ |
| Fern-Label | 20 pt / Heavy | Versalien, Tracking 2 pt am Aufrufer |

*Die acht Fern-Rollen gelten für den Flow-Lauf aus 2–3 m Abstand; Herleitung in `docs/superpowers/specs/2026-11-27-flow-fernsicht-design.md`. Die Uhr nutzt weiter „Wert (Held)“. Radius `fernKnopf` 20 für die großen Flow-Knöpfe.*

**Alle Ziffern tabellarisch** (`.monospacedDigit()`). Ohne das springt der Resttimer bei jeder Sekunde und die Satzliste flimmert beim Scrollen.

**Zahlformat:** Dezimalkomma, immer mit einer Nachkommastelle bei Gewichten (`80,0 kg`, nie `80 kg`) — sonst wirkt ein Wechsel von `80` auf `82,5` wie ein Formatfehler statt wie eine Steigerung. Einheit immer sichtbar, immer Kilogramm.

---

## 4. Maße

- **Abstandsskala:** 4 · 8 · 12 · 16 · 24 · 32 · 48
- **Radius:** 12 (Karte) · 14 (Nebenaktion, Stepper) · 16 (Hauptaktion) · Pille (Chips)
- **Trefferflächen:** ≥ 44 pt. **Hauptaktion 64 pt hoch**, Nebenaktion 46–52 pt, Radzeile 44 pt.
- **Seitenrand:** 20 pt im Content, 28 pt auf Login-Screens.
- Alles Bedienbare liegt im **unteren Drittel**.

---

## 5. Zustände

Fünf Stile, einmal definiert, überall gleich:

| Zustand | Aussehen | Regel |
| --- | --- | --- |
| **Skelett** | `surface-raised`-Blöcke ohne Animationspflicht | Nur für **Medien**. Werte kommen aus dem Prefetch und sind sofort da — ein Skelett über einer Gewichtszahl wäre eine Lüge über die Architektur. |
| **Leer** | Überschrift + nächster Schritt | Erklärt, was zu tun ist. Nie eine leere Statistik mit Nullen. |
| **Offline** | `danger`-Umriss, 10 % `danger`-Fläche | Formulierung immer „gespeichert, wird gesendet" — **nie** „fehlgeschlagen". Der Satz ist lokal sicher; das muss die Sprache tragen. |
| **Fehler** | `danger`-Umriss, voller Kontrast | Sagt, was falsch ist **und** was gilt („Gewicht liegt über dem Gerätemaximum"), nie nur „ungültig". |
| **Deaktiviert** | `accent-muted` auf `accent-dim` für die Hauptaktion, sonst `surface-raised` auf `text-faint` | Nie stumm — daneben steht, was fehlt. |

**Warum die Hauptaktion beim Deaktiviert-Stil aus der Reihe tanzt:** Ein grauer Knopf unter einem leeren Formular sah aus wie jede andere tote Fläche im Screen — oder wie etwas Kaputtes. Er ist aber weder das eine noch das andere: er ist der richtige Knopf, nur noch nicht dran. Die gedeckte Variante derselben Farbe sagt genau das, und der Blick bleibt beim Ziel, während man tippt. Bei den Steuerelementen, die am Anschlag deaktivieren — Stepper, Radzeilen —, bleibt es bei `surface-raised`/`text-faint`: die tragen den Akzent auch im aktiven Zustand nicht, sie dürfen ihn im inaktiven nicht erben.

---

## 6. Bewegung

- **Resttimer als Rad, kein Spinner.** Ein Bogen, der sich füllt, mit der Restdauer in seiner Mitte: determiniert, zeigt Restdauer statt Beschäftigung. Bis zum Satzpfad-Feinschliff war es ein linearer 4-pt-Balken über dem Screen — der Grund ist derselbe geblieben, die Form hat sich geändert, weil die Pause den Screen inzwischen ganz übernimmt statt als Band über ihm zu liegen. Auf einer leeren Fläche ist ein Kreis mit Ziffern aus zwei Metern Abstand lesbar, ein 4-pt-Balken nicht.
- **Reduce Motion** ersetzt jede Animation durch einen Zustandswechsel, nie durch Weglassen der Information. Der Bogen springt dann sekundenweise statt zu laufen.
- **Haptik nie als einzige Rückmeldung** (M1-Spec 5.9). Jede Bestätigung ist zusätzlich sichtbar.

---

## 7. Wertwahl — scrollen, dann sichern

Gewicht und Wiederholungen stehen **nackt auf der Fläche**: große Zahl, darunter eine Linie. Kein Kasten, kein Rahmen, kein Eingabefeld. **Beide Räder sind immer aktiv** — gescrollt wird sofort, ohne Tap, ohne Tastatur, mit dem Daumen der Hand, die das Handy hält. (Bis Schnitt 3 öffnete ein Tap auf eine der Zahlen beide Räder; der Tap ist gefallen, Sammelstelle Punkt 11.)

**Der Kniff: die Linie bleibt liegen, die Zahlen ziehen daran vorbei.** Es braucht keinen Auswahlbalken und keine Umrandung — die Unterstreichung markiert den aktiven Wert und ist zugleich die Rastmarke.

**Sie unterstreicht, sie streicht nicht durch.** Die Linie liegt eine halbe Versalhöhe unter der Zeilenmitte, nicht auf ihr — aus der Schriftgröße gerechnet, weil dasselbe Rad in zwei Größen läuft. Eine Linie mitten durch die Ziffern markiert nicht, sie durchstreicht.

**Der Wert wird nie gekürzt.** `10,5` oder `100,5` als `1…` zu zeigen, nimmt dem Rad seine einzige Aufgabe. Die Gewichtsspalte bekommt deshalb die Restbreite und die Wiederholungsspalte eine feste — Wiederholungen sind strukturell zweistellig, Gewichte nicht. Wo es trotzdem eng wird (Gerät ohne Obergrenze, große Dynamic-Type-Stufen), skaliert die Ziffer, statt zu kürzen.

**Es gibt keine ± Tasten.** Sie belegten je 56–62 pt links und rechts vom Wert und lösten nichts, was das Rad nicht schneller löst.

**Aussehen:** Wert 64 pt (Gewicht) bzw. 44 pt (Wiederholungen), **darunter** 4 pt bzw. 3 pt `accent`. Je Richtung ein Nachbar, 30 pt in `text-faint`, nach oben und unten in `bg` ausgeblendet; auf dem Satzpfad drei Zeilen, in Onboarding und Gewichtseintrag fünf (zwei Nachbarn, der äußere 26 pt in `line`). Unter der Linie der Kontext: `Schritt 2,5 kg · 5,0 – 150,0` bzw. `Ziel 8 – 12`. **Rückblick und Vorschlag** („Zuletzt 77,5 kg × 11“, „Vorschlag · +2,5“) stehen nicht unter dem Rad, sondern in einem Drawer, der beim Öffnen des Geräts von unten kommt — nur vor dem ersten Satz eines Geräteblocks, beim ersten Mal an einem Gerät gar nicht. (Die alte Zeile „3 pt `line` (Wiederholungen)“ war schon vor diesem Schnitt falsch: `RastRad` zeichnet beide Linien in `accent`.)

**Die Rastung kommt aus dem Gerät, nicht aus dem Entwurf:** `equipment_models.weight_step_kg`. Dieselbe Daumenstrecke deckt an einer Beinpresse mit 2,5-kg-Platten eine andere Spanne ab als an einem Beinbeuger mit 5-kg-Platten. Wiederholungen rasten immer auf 1.

> **Nachtrag (Cardio-Geräte, Oktober 2026):** Seit Migration 0046 heißt die Spalte `equipment_models.load_step` (mit `load_min`/`load_max`), und die Rastung gilt für jede Belastungseinheit — kg, W, Level, km/h, %, U/min. Das zweite Rad liest seine Werteliste aus der Umfangsart der Übung: Wiederholungen 1–40, Zeit 0:30–90:00 in halben Minuten, Strecke 100–20 000 m. Der Grundsatz „die Rastung kommt aus dem Gerät" bleibt wörtlich. Siehe `2026-09-21-cardio-geraete-design.md` §8.1 und `../plans/2026-09-22-cardio-schnitt3-ios.md`.

Das Rad ersetzt keinen Wert, es **zeigt die Nachbarn**: wer 80,0 sieht, sieht auch, dass der nächste Schritt 82,5 ist und nicht 81. Die Plattenabstufung des Geräts steht damit in der Bedienung statt in einer Fußnote — der häufigste Fehler beim Eintippen, ein Wert den das Gerät gar nicht kann, wird strukturell unmöglich.

**VoiceOver:** jedes Rad ist ein Bereichsregler (`adjustable`). Auf und Ab gehen genau einen Geräteschritt und sagen den neuen Wert mit Einheit an.

---

## 8. Einstieg nach dem Tap

Nach dem Tap entscheidet die **eigene Historie am Gerät**, wo das Mitglied landet:

| Besuche an diesem Gerät | Genutzte Übungen | Ziel |
| --- | --- | --- |
| 0 — Erstkontakt | – | Gerät erkannt → Einweisung → Kalibrierung → erste Werte → Satz |
| genau 1 | beliebig | Gerät erkannt (die Optionen bleiben sichtbar) |
| ab 2 | mehrere | Gerät erkannt, zuletzt genutzte Übung oben |
| ab 2 | immer dieselbe | **direkt zum Satz** |

**Der Erkennungs-Screen zeigt das Gerätefoto.** Es bestätigt in einer Sekunde, dass man am richtigen Gerät steht — das ist bei zwei baugleichen Stationen nebeneinander der eigentliche Nutzen, nicht Dekoration. Ein Tap auf eine Übung führt direkt zum Satz; es gibt keinen Bestätigungsknopf. *(Seit Schnitt 4: ohne laufendes Training folgt der Screen „Training starten“ — sein Knopf startet die Einheit, er bestätigt keine Übung. Mitten im Training führt der Tap weiterhin direkt zum Satz.)*

**Das weicht von Spec §5.7 ab.** Dort wurde die Auswahl schon übersprungen, sobald ein Gerät nur eine Übung trägt. Jetzt entscheidet die **Gewohnheit des Mitglieds**, nicht der Katalog des Studios: Wer erst einmal hier war, sieht weiterhin, was es sonst noch gäbe. Das kostet in genau einem Fall einen Tap ohne Wahlmöglichkeit — zweiter Besuch an einem Gerät mit nur einer Übung — und kauft dafür, dass niemand eine Übung nie findet, weil die App zu früh optimiert hat.

**Der Erstkontakt ist ein modaler Dreischritt** (Einweisung · Kalibrierung · erste Werte) ohne Tab-Leiste. Er läuft genau einmal je Gerät und Übung.

**Beim ersten Mal schlägt gymodo kein Gewicht vor.** Es hat keine Historie, und ein Vorschlag ohne Daten wäre eine Trainingsempfehlung — genau das, was die Produktgrenze ausschließt. Das Rad startet am Gerätminimum, das Mitglied stellt selbst ein. Ab dem zweiten Mal entfällt der Schritt: die Werte stehen direkt auf dem Geräte-Screen, und dort werden sie auch geändert.

Die Kalibrierungswerte (Sitz, Lehne, Winkel) bleiben ± Stepper statt Räder — ihre Wertebereiche sind einstellig, ein Rad wäre dort mehr Mechanik als Nutzen.

---

## 9. Das Interaktionsbudget

> Ein normaler Satz lässt sich mit höchstens **zwei** Interaktionen bestätigen. (Blueprint §5.6)

Im Normalfall ist es **eine**: Gewicht steht (Vorschlag übernommen), Wiederholungen stehen (letzter Wert), ein Tap auf „Satz N sichern". Wer abweicht, scrollt — die Räder sind immer aktiv, ein Tap kommt nicht dazu. Damit bleibt auch der Abweichungsfall bei zwei Interaktionen: scrollen, sichern.

Diese Zahl ist eine Abnahmebedingung, kein Ziel. Ein Entwurf, der drei Interaktionen braucht, wird neu entworfen — nicht abgewogen.

Daraus folgt direkt:

- **Kein Keyboard, nirgends im Satzpfad.** Gewicht und Wiederholungen sind Räder mit der Schrittweite des Gerätemodells (Abschnitt 7), nicht Textfelder.
- **Übungsauswahl kostet im Normalfall keinen Tap** (M1-Spec 5.7): eine Übung → übersprungen; Historie vorhanden → vorausgewählt.
- **Keine RIR-Abfrage im Satzpfad.** Sie war bis zum Satzpfad-Feinschliff eine optionale, im Profil abschaltbare Zeile aus fünf Knöpfen. Sie ist ganz gefallen: wie viele Wiederholungen jemand geschafft hat, steht schon im zweiten Rad, und eine geschätzte Reserve daneben ist ein zweiter Satz derselben Aussage. Die Spalte `workout_sets.rir` bleibt nullable und trägt Altdaten; die Progression fällt ohne sie auf ihre Regel „zweimal am oberen Ende des Korridors" zurück (`packages/domain/src/progression.ts`).
- **Das Satzziel steht im Profil** (Vorgabe 3, je Gerät und Übung). Es gibt keinen Trainingsplan in den Daten — `exercises` kennt nur einen Wiederholungskorridor. Eine Vorgabe, die das Mitglied selbst verschiebt, ist ehrlicher als eine erfundene Zahl vom Server. Nach dem letzten geplanten Satz kommt keine Pause, sondern die Frage: **Gerät abschließen** oder **Weiterer Satz**.
- **Die Pause ist ein Zustand, kein Band.** Solange sie läuft, zeigt der Geräte-Screen nur Gerät, Übung und das Rad — keine Wertwahl, keine Hauptaktion. Ein Screen, auf dem man während der Pause den nächsten Satz sichern kann, startet die Pause, die er gerade zeigt, sofort neu.

---

## 10. Texte

- **Durchgehend Deutsch**, Du-Form, keine Ausrufezeichen, kein Motivationston. Die App ist ein Werkzeug am Gerät, kein Coach.
- **Zeitangaben** in der Studio-Zeitzone (`studios.timezone`), Datum ausgeschrieben („Mi, 27. August").
- **Kein Freitext zu Schmerzen, Verletzungen oder Gesundheit** — nirgendwo. Die Problemmeldung ist ein Boolean plus feste Liste (`schmerz`, `geraet_passt_nicht`, `zu_schwer`, `sonstiges`). Textfelder gibt es ausschließlich beim Login (E-Mail, Code).
- **Produktgrenze im Klartext**, sichtbar auf Geräte-Screen und Profil (Wortlaut seit 10. Oktober 2026, Teilprojekt B §3.2; der alte Wortlaut steht darunter durchgestrichen):

  > Gymtavo speichert nur, was du bestätigst. Mit Sensor zählt Gymtavo deine Wiederholungen mit — du siehst die Zahl und entscheidest. Einweisungsvideos und Einstellhinweise sind Inhalte deines Studios, keine Trainings- oder Gesundheitsempfehlung von Gymtavo.

  ~~gymodo misst nichts. Angezeigt wird ausschließlich, was du selbst bestätigt hast. Einweisungsvideos und Einstellhinweise sind Inhalte deines Studios, keine Trainings- oder Gesundheitsempfehlung von gymodo.~~

- **Vorschläge sind eine Rechnung, keine Empfehlung.** Formulierung: „Vorschlag +2,5 kg", nie „Du solltest".
- **Geräte werden stillgelegt, nie gelöscht.** Ein Gerät, das je einen Tag getragen hat, hat keinen Löschpfad — die Sprache muss das tragen.

---

## 11. Navigation

Vier Tabs: **Home · Training · Kurse · Profil**. Der Geräte-Screen ist kein Tab — er wird als Push **innerhalb** von Training geöffnet und behält die Tab-Leiste; „Zurück zum Training" bleibt zusätzlich als expliziter Ausstieg für Zirkeltrainierende.

**Plan** (M3) ist in der Struktur reserviert, erscheint aber **nicht** in der Tab-Leiste, solange er keinen Inhalt hat. Ein leerer Tab ist ein Versprechen ohne Gegenwert; in der Canvas steht er nur auf dem Fundament-Artboard als Platzhalter.

**Kurse ist seit Phase 4 gebaut** (Migrationen `0035`–`0038`, `packages/domain/src/courses.ts`, die beiden Endpoints `/api/v1/me/courses` und `/api/v1/course-sessions/[sessionId]/booking`) — dieser Absatz behauptete bis zur Richtigstellung am 2026-09-08 fälschlich das Gegenteil. Die Artboards bleiben trotzdem Entwurf, kein Versprechen: nicht jede gestaltete Zeile hat schon einen Screen. Das gilt besonders für den Satz auf „Meine Kurse", der beim Nachrücken von der Warteliste eine Nachricht ankündigt: Benachrichtigungen existieren nicht, und bis sie existieren darf der Satz nicht in die App.

**Scan-Zugang** ist ein Button im Training-Tab, kein Element der Tab-Leiste. NFC und QR stehen im Scan-Sheet gleichwertig nebeneinander — fällt der Trefferquoten-Test aus M0 Task 8 durch, kostet der Schwenk auf QR-first nur Text.

---

## 12. VoiceOver

Beschriftungen je Kernelement — Wert und Einheit gehören in **ein** Label, sonst liest VoiceOver „achtzig, Komma, null, k, g" als vier Elemente:

| Element | Label | Wert / Hinweis |
| --- | --- | --- |
| Wertanzeige | „Gewicht" | „80,0 Kilogramm" |
| Rad | „Gewicht" bzw. „Wiederholungen" | `adjustable`: Auf/Ab ändert um einen Geräteschritt, angesagt wird der neue Wert mit Einheit; am Anschlag zusätzlich „Maximum des Geräts erreicht" |
| Hauptaktion | „Satz 2 sichern, 80,0 Kilogramm" | eine Zeichenkette, kein zusammengesetztes Element |
| Resttimer | „Pause, noch 1 Minute 12 Sekunden" | als Live-Region, Aktualisierung höchstens alle 15 s |
| Blockzeile | „Beinpresse, Beidbeinig, 3 Sätze, 80,0 Kilogramm" | Aktion: „Öffnet das Gerät" |
| Problemmeldung | „Problem melden" | Hinweis: „Verhindert einen Steigerungsvorschlag" |
| Verlaufsdiagramm | „Gewichtsverlauf Beinpresse, Beidbeinig" | Audio Graph oder Wertetabelle als Alternative |

**Dynamic Type bis XXL ist Abnahmebedingung.** Die Wertzeile ist ein vertikaler Stack, der ab XL umbricht statt zu skalieren. Bricht sie bei XXL ins Layout, ist das Layout falsch — nicht die Einstellung des Nutzers.

---

## 13. Diagramme

Ein Diagramm in M1: der Gewichtsverlauf je Übung (Swift Charts, keine externe Abhängigkeit).

- **Eine Serie, eine Farbe** (`accent`) — keine Legende nötig, der Titel benennt sie.
- **Linie 2 pt**, Messpunkte ≥ 8 pt, Gitter in `line`, Achsenbeschriftung in `text-faint`.
- **Direkte Beschriftung nur an Anfang und Ende**, nie an jedem Punkt.
- **Text trägt Textfarben, nie die Serienfarbe.**
- Die Achse beginnt **nicht** bei null — Trainingsgewichte bewegen sich in einem schmalen Band; eine Nullachse macht jeden Fortschritt unsichtbar. Der Achsenbereich wird stattdessen sichtbar beschriftet.
- **Unter dem Diagramm stehen die Rohwerte** der letzten Einheiten. Die Kurve ist eine Zusammenfassung; sie muss nachprüfbar bleiben, weil nur Bestätigtes gespeichert wird.

**Ausnahme: Trendzeile „Übungsfortschritt“ auf Home** (Testnotiz 11.10., #4). Jede Zeile trägt rechts eine Minikurve ohne Achsen (64 × 20 pt) und darunter die Veränderung seit Start mit Pfeil. Kurve, Pfeil und Zahl tragen die Farbe des Trends: steigend `accent`, fallend `warn`, unverändert `text-faint`. Das weicht bewusst von §2 (ein Akzent je Screen, `warn` nur für Probleme) und von „Text trägt nie die Serienfarbe“ ab, auf ausdrücklichen Wunsch. `warn` bleibt auch hier Linie und Schrift, nie Fläche. Die Ausnahme gilt nur für diese Zeile.

### 13.1 Muskelkarte (Einweisung)

Schematische Körperfigur, Vorder- und Rückseite, in der Einweisung unter „Beanspruchte Muskeln“. Sie zeigt weder Aktivierungsstärke noch EMG, nur welche Muskeln eine Übung beansprucht und in welcher Rolle. Die Werte sind aus dem abgenommenen Entwurf übernommen.

| Token | Hex | Verwendung |
|---|---|---|
| Hauptmuskel | `#D4FF3F` | = `DesignSystem.Color.accent` |
| Unterstützend 1 | `#A8CC2A` | erster unterstützender Muskel der Übung |
| Unterstützend 2 | `#819B2A` | zweiter |
| Unterstützend 3 | `#5E7220` | dritter; ab dem vierten bleibt es `#5E7220` |
| Nicht angesprochen | `#383D47` | alle übrigen Muskeln |
| Körperfläche | `#1A1D22` | Silhouette |
| Körper- und Detaillinie | `#3A404A` | Umriss und Binnenzeichnung |
| Muskelkante | `#14161A` | Trennlinie zwischen Muskeln |

- **Rollenstufen:** `primary` nimmt `accent`. `secondary` läuft nach Reihenfolge in der Übung durch die drei Töne und bleibt am letzten stehen.
- **Linienstärken** (SVG-Einheiten, skalieren mit der Karte): Körper 2,3 · Detail 1,1 · Muskelkante 3,2.
- **Texte:** Überschrift „Beanspruchte Muskeln“ im Label-Stil (11 pt, Heavy, Versalien, Tracking 1,5). Rollen „Hauptmuskel“ und „Unterstützend“. Unter dem Modell „Vorderseite“ und „Rückseite“.
- **Kein Modell ohne Hervorhebung.** Sind alle Muskeln einer Übung nicht darstellbar, entfällt das Bild; unbekannte Schlüssel bleiben in der Legende, nur ohne Fläche.

---

## 14. Offen

- **Wortmarke und App-Icon.** In der Canvas steht „gymodo" gesetzt mit einem Akzentpunkt — ein Platzhalter, kein Logo.
- **Gerätefotos und Einweisungsvideos** sind in allen Artboards Platzhalter. Echte Inhalte kommen aus dem Trainerportal.
- **Betreiber-Dashboard** hat keine Gestaltung. Eigene Designrunde. *(Das Trainerportal hat seine inzwischen — Abschnitt 15.)*
- **Hell-Modus.** Bewusst nicht gebaut. Wird er nachgerüstet, ist Abschnitt 5 (Zustände) die teure Stelle, nicht die Farbtabelle.

---

## 15. Schreibtischebene (Trainerportal)

*Nachtrag vom 17. September 2026. Anlass: `2026-09-17-web-ux-challenge.md`, Befunde 14 bis 17 und 19.*

Abschnitt 1 begründet die Richtung mit dem Nutzungskontext der Member-App: Keller, schummriges Licht, einhändig, feuchte Hände, drei Sekunden Blick. Daraus folgt „wenig Farbe, keine Dekoration". Das Trainerportal hat diesen Kontext nicht — Tageslicht, Maus, zwei Hände, Minuten bis Stunden am Stück — hatte aber alle Farbregeln geerbt. Es zog daraus zwei zusätzliche **Grau**stufen (`well`, `surface-hover`); die Farbebene wurde nie übersetzt. Ergebnis: sechs Graustufen, drei Textgraus, drei Signalfarben und keine einzige Farbe, die etwas *beschreibt*.

### 15.1 Akzentfläche und Wertfarbe

Regel 1 aus Abschnitt 2 bleibt für die Member-App wörtlich gültig. Für das Portal wird sie **präzisiert, nicht gelockert**: *genau eine Akzent**aktion** je Bildschirm*. Der Akzent als Aktionsfläche bleibt einmalig; als Wertfarbe zählt er nicht mit — was Abschnitt 2 in der Tabelle selbst schon sagt („Hauptaktion, aktiver Wert, Verlaufskurve") und was die Konvention `background` (Aktion) gegen `background-color` (Wert) im Code seit Beginn trennt.

### 15.2 Neu: `daten` — ein Name, keine neue Farbe

| Token | Wert | Verwendung |
| --- | --- | --- |
| `daten` | `accent` | Der eine Wert eines Bildschirms, hinter dem eine Handlung steht: der Anteilsbalken |
| `daten-leise` | `accent-pressed` | Die vielen kleinen Werte daneben: Balken einer Rangliste |

Bis hierher kannte das System drei Farben, und alle drei sind Signale: `accent` die Hauptaktion, `warn` die Problemmeldung, `danger` den Fehler. Eine Rangliste hatte damit nur die Wahl zwischen einem missbrauchten Signal und Grau — und wurde überall Grau.

**Verworfen: eine eigene Datenfarbe.** Die erste Fassung dieses Abschnitts führte ein geprüftes Blau (`#3987E5`) ein — sauber validiert, aber eine zweite Farbfamilie, die Aufmerksamkeit zieht, ohne eine zweite Aussage zu tragen. Das Portal hat eine Primärfarbe; ein Wert ist darin kein Fremdkörper. Rückgängig gemacht am 17. September, noch am Tag der Einführung.

**Warum die Tokens trotzdem bestehen bleiben und nicht einfach `accent` heißen:** Sie trennen zwei Rollen, die dieselbe Farbe haben dürfen, aber nicht dasselbe bedeuten — `accent` wird *gedrückt*, `daten` wird *gelesen*. Wer die Marke ändert, ändert beide; wer die Wertdarstellung ändert, nur diese Zeile. Ohne die Trennung wäre Regel 15.1 („genau eine Akzent**aktion**") im Code nicht mehr prüfbar: jede `var(--accent)`-Fundstelle müsste einzeln gelesen werden, um zu wissen, ob sie eine Fläche zum Drücken ist.

**Zwei Stufen, eine Farbe.** Der Anteil oben trägt die helle Stufe, die vier Balken der Rangliste die dunklere. Vier gleich helle Balken neben der Hauptfigur wären vier gleich laute Stimmen; die Reihe ist Zusammenhang, nicht Aufforderung. Eine Farbe in zwei Helligkeiten ist genau die Ordnung, die eine sequenzielle Darstellung verlangt — und keine Farbe mehr im System als vorher.

**Käme je eine kategoriale Reihe** (mehrere Serien, die auseinandergehalten werden müssen), braucht sie eigene Hues und wird als Reihe validiert, bevor sie hier steht. Einzeln dazuerfundene Farben gibt es nicht.

### 15.3 Wo ein Balken erlaubt ist

Nicht überall — der Überblick sagt, **ob** das Studio benutzt wird, nicht wie weit es von etwas entfernt ist. Ein Balken setzt ein Ziel voraus:

- **Ja** bei „9 von 12 Geräten erreichbar": das Ziel ist die Zahl der Geräte im Raum, und zwischen 9 und 12 liegt eine Handlung.
- **Ja** in einer Rangliste, relativ zum größten Wert: die Länge trägt den Vergleich, der der Zweck der Liste ist.
- **Nein** bei aktiven Mitgliedern, erfassten Sätzen, gemeldeten Problemen. Dort gibt es kein Ziel, und ein Balken erfände eines.

### 15.4 Plastik

Auf nahezu schwarzem Grund trägt ein Schlagschatten wenig; was Ebenen trennt, ist die hellere Oberkante.

| Token | Wert | Verwendung |
| --- | --- | --- |
| `karte-glanz` | `inset 0 1px 0 rgba(255,255,255,0.05)` | Oberkante einer Karte |
| `karte-schatten` | `0 1px 2px rgba(0,0,0,0.45), 0 14px 28px -18px rgba(0,0,0,0.9)` | Abstand zum Grund |

Karten und Kacheln tragen beides. Ein Eingabefeld trägt keines — es ist eine Mulde in der Karte, keine weitere Karte darauf.

**Druckgefühl.** Jede Knopfart bekommt `:active { transform: translateY(1px) }` mit 80 ms Übergang. Bis hierher gab es im ganzen Portal keinen `:active`-Zustand: ein Knopf sah gedrückt aus wie ungedrückt, und die erste Rückmeldung kam, wenn der Server geantwortet hatte. Die Verschiebung ist ein Zustand, keine Bewegung — sie bleibt auch unter `prefers-reduced-motion`, der Übergang nicht.
