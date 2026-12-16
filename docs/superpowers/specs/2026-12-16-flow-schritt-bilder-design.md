# Vorschaubilder in der Schrittliste eines Flows

**Warum:** In der Schrittliste eines Flows stehen nur Nummer und Name ("1 Kniebeuge"). Tim will dort
sehen, welche Bewegung kommt.

**Ziel:** Jede Zeile zeigt links neben dem Namen ein kleines quadratisches Bild der Übung (48 pt).
**Nicht-Ziel:** Bilder an anderen Stellen (Übungsliste, Lauf). Keine Änderung an Server oder Datenbank.

## Wege

1. **Standbild auf dem Gerät aus dem Übungsvideo (gewählt, Tim 16.12.).** Übungen haben kein Bild, nur
   ein Video (ca. 0,3 MB), das der Lauf ohnehin lädt. Kein Server, keine Prod-Arbeit. Preis: beim
   ersten Öffnen erscheinen die Bilder nacheinander.
2. Fertige Bilder je Übung vom Server (wie die Titelbilder): sofort da, braucht aber Spalte, API und
   Upload von rund 87 Bildern. Erst, wenn Weg 1 zu träge wirkt.

## Entwurf

- `SchrittBilder` (`Flows/SchrittBilder.swift`, `@MainActor @Observable`, eine Instanz an der App-Wurzel):
  Speicher → Platte (`Caches/schrittbilder/<Name der Videodatei>.jpg`) → Videodatei aus dem
  `UebungsVideoVorrat` → Standbild aus der Mitte des Videos, 192 px. Gleichzeitige Anfragen derselben
  Übung teilen einen Vorgang. Der Dateiname hängt an der Videodatei: ein neues Video ergibt ein neues Bild.
- `FlowSchrittBild` (in `FlowDetailView.swift`): 48 pt, Platzhalter `Uebungsbild`, bis das Bild da ist
  und für Schritte ohne Übung oder Video. Für VoiceOver verborgen.
- Zeile: Nummer, Bild, Name und Zeiten.

## Tests

`SchrittBilderTests`: ohne Videodatei kein Bild; zweiter Abruf ohne erneutes Standbild (Speicher);
neue Instanz liest von der Platte; zwei gleichzeitige Anfragen erzeugen ein Standbild; Fehlschlag wird
nicht gemerkt. Sichtprüfung im Simulator.
