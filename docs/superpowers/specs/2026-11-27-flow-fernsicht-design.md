# Flow mit Kamera: Ansicht aus der Ferne

Stand 27.11.2026. Kurzes Design, baut auf `2026-11-26-flow-mit-kamera-design.md` auf.
Entwürfe: https://claude.ai/artifact/3355NFDL1X8V78rT5paz9W (privat bei Tim), maßgeblich sind
„Übung A – Bild voll“, „Übung ohne Zählung“, „Pause A – Video voll“ und „Uhr angetippt“.

## Warum

Tim hat den HIIT-Flow am iPhone getestet. Für die Kamera steht man zwei bis drei Meter vom Handy
entfernt. Aus dieser Entfernung ist die Uhr zu klein, der Beschreibungstext nicht lesbar, und die
Knöpfe unten sind nicht erreichbar und damit überflüssig. Außerdem erwartet Tim in jeder Übung sein
eigenes Kamerabild mit Strichfigur, nicht nur in den Schritten, in denen gezählt wird.

## Ziele

1. Alles, was man während des Flows braucht, ist aus zwei bis drei Metern erkennbar.
2. In jeder Arbeitsphase läuft das eigene Kamerabild mit Strichfigur, sobald der Flow mit Kamera läuft.
3. Der Bildschirm kommt ohne Knöpfe aus; die Uhr ist der einzige Bedienpunkt.

## Nicht-Ziele

- Neue Kameraprofile oder Zählung für weitere Übungen (Burpee, Klappmesser usw. zählen weiter nicht).
- Kamera-Zählung im Release-Build; die Flow-Testprofile bleiben Debug.
- Änderungen am Aufstellen vor dem Start, am Fertig-Bildschirm und an Detail- und Listenansicht.

## Was auf keinen Fall passieren darf

- Die Flow-Uhr wartet auf die Kamera oder hängt an ihr. Sie läuft wie bisher allein.
- Text unter etwa 20 pt trägt eine Information, die man während der Übung braucht.

## Wege, die zur Wahl standen

Für die Übung: A „Bild voll“ (Kamerabild über den ganzen Bildschirm, Werte liegen darüber),
B „Zwei Zahlen“ (Bild oben, Wiederholungen und Sekunden gleich groß darunter), C „Zeitbalken“
(Balken oben, Wiederholungen am größten, Video klein in der Ecke). Für die Pause: A „Video voll“,
B „Countdown groß“, C „Balken“. Tim hat am 27.11. **Übung A und Pause A** gewählt: Die Uhr sitzt in
beiden Phasen an derselben Stelle, Kamerabild und Video sind so groß wie möglich. Aus C kommt der
Zeitbalken dazu (Vorschlag von Claude, in den Entwürfen eingesetzt).

## Das Design

### Gemeinsam für alle Phasen

- **Uhr oben rechts:** Pille mit Pausezeichen (Akzent) und Restzeit in 64 pt Black, tabellarische
  Ziffern, Format wie bisher (`0:27`). Die ganze Pille ist ein Knopf.
- **Zeitbalken:** 16 pt hoch, läuft von voll nach leer über die Dauer der Phase.
- **Kein Beschreibungstext**, keine Zeile „Als Nächstes: …“ in der Arbeitsphase, keine Knöpfe unten.
- **Übungsname** in Versalien, Black, 34 pt in der Übung, 44 pt in der Pause; höchstens zwei Zeilen,
  danach verkleinern statt abschneiden.

### Arbeitsphase mit Kamera

- Livebild über den ganzen Bildschirm, Strichfigur kräftig in Akzent (nicht mehr „dezent“).
- Oben links „3 / 20“ (26 pt), oben rechts die Uhr.
- Unten ein dunkles Feld: Zeitbalken, Name, darunter links die Wiederholungszahl (136 pt, Akzent),
  rechts daneben die Tempo-Welle (100 pt hoch).
- Der Hinweis „Kamera sieht dich gerade nicht“ bleibt, in Warnfarbe und mindestens 22 pt, über dem Feld.

### Arbeitsphase ohne Zählung (bisher Video)

- Dasselbe Livebild mit Strichfigur, oben wie eben.
- Im Feld unten statt Zahl und Welle: links das Übungsvideo klein (etwa 104 × 138 pt, Schleife),
  rechts Name (40 pt) und Zeitbalken.
- Die Kamera läuft hier nur für Bild und Strichfigur. Es wird nichts gezählt, im Fertig-Bildschirm
  taucht der Schritt nicht auf, und es gibt keinen „sieht dich nicht“-Hinweis.

### Pause und Countdown

- Übungsvideo des kommenden Schritts über den ganzen Bildschirm.
- Oben links eine Akzent-Pille „PAUSE“ (28 pt), im Countdown vor Schritt 1 „START“; oben rechts die Uhr.
- Unten ein dunkles Feld: Zeitbalken, „ALS NÄCHSTES“ (20 pt, Akzent), Name (44 pt).
- Zählt der kommende Schritt mit Kamera: Kamerazeichen und die bestehende Aufstellzeile
  („Stell dich seitlich zur Kamera“ / „Schau zur Kamera“) in 24 pt. Annahme von Claude; Tim hat
  offengelassen, ob die Zeile bleibt.
- Die Kamera startet wie bisher 5 s vor Ende der Pause, jetzt vor jedem Schritt mit Übung.

### Uhr angetippt

- Der Flow hält sofort an (wie bisher „Anhalten“), das Bild wird abgedunkelt.
- Blatt von unten: „ANGEHALTEN“, Restzeit groß, „Name · 3 / 20“, Knopf **Weiter** (Akzent, 84 pt hoch)
  und **Flow beenden** (Umriss in Gefahrenfarbe, 68 pt).
- „Flow beenden“ beendet ohne weitere Rückfrage; das Blatt ist die Rückfrage. Der bisherige Dialog
  „Flow abbrechen?“ entfällt. Tippen neben das Blatt oder Herunterziehen heißt „Weiter“.

### Ohne Kamera

Startet der Flow ohne Kamera (kein Zählschritt, „Ohne Kamera starten“, keine Erlaubnis), zeigt die
Arbeitsphase wie bisher das Übungsvideo, im neuen Aufbau: Video über den ganzen Bildschirm, Uhr,
„3 / 20“, unten Zeitbalken und Name. Fehlt das Video, bleibt der Ring, mit derselben Uhr oben.

## Bedingungen

- Die Kamera kommt nur ins Spiel, wenn der Flow mindestens einen Zählschritt hat und das Aufstellen
  bestanden ist (wie bisher). Dann läuft sie in jeder Arbeitsphase eines Schritts mit Übung.
- Schritte ohne Übung (reiner Ring) bleiben ohne Kamera.
- Hochkant, dunkles Design, Farben und Abstände aus `DesignSystem`. Die großen Schriftgrößen sind
  neu; sie kommen als benannte Rollen ins Designsystem, nicht als lose Zahlen.

## Dem Bauenden überlassen

- Wie `FlowKameraModell` den Betrieb „nur Bild“ abbildet (eigener Soll-Zustand neben `zaehlen`).
- Welches Profil die Strichfigur in Schritten ohne Kameraangaben zeichnet (Vorschlag: Ganzkörper).
- Verhalten auf kleinen Geräten (iPhone SE): Größen stufenweise verkleinern, Reihenfolge bleibt.
- Bedienungshilfen: Uhr als Knopf mit Ansage „Restzeit …, anhalten“.
