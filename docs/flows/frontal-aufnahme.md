# Frontal-Aufnahmen für die Flow-Zählung

Wie man eine Flow-Übung frontal aufnimmt und in die Kamera-Zählung bringt. Hintergrund: `docs/superpowers/specs/2026-11-29-flow-frontal-design.md`. Stand der Prüfung: `docs/flows/hiit-20-min-frontal-bericht.md`.

## Aufnehmen

- iPhone **hochkant**, auf dem Boden oder knapp darüber, **vor der Matte**. Abstand so, dass der ganze Körper im Bild ist, etwa **2 m**.
- **Kein Fenster im Rücken.** Gegenlicht macht Hände und Arme unsicher.
- **Lage auf der Matte:** so, dass man die Kamera sieht.
  - Bauch und Stütz (Liegestütz, Plank, Mountain Climber, Rückenstrecken): **Kopf zur Kamera**.
  - Rücken (Klappmesser, Beinheben, Crunch-Halten, Scissor und Flutter Kicks): **Füße zur Kamera**.
  - Sitzend und stehend: **Gesicht zur Kamera**.
- Je Übung **30–40 s** in normalem Tempo. Vorher und nachher ein paar Sekunden ruhig in der Startlage.
- Dateiname egal; beim Einspielen wird er auf den Katalogschlüssel gelegt.
- Die Videos bleiben auf dem Mac. **Nie ins Repo**, auch keine Einzelbilder.

## Noch aufzunehmen (HIIT 20 Minuten)

`bw_burpee_slow`, `bw_jumping_jack`, `bw_scissor_kicks`, `bw_squat_pulse`, `bw_back_extension_floor`, `bw_reverse_lunge`, `bw_leg_raise_lying`, `bw_squat_jump`, `bw_squat_floor_touch`, `bw_mountain_climber`, `bw_flutter_kicks`, `bw_skater_jump`, `bw_crunch_hold`, `bw_burpee_jump`

## Einspielen

1. Ordner im Scratchpad mit einem Symlink je Video, benannt nach dem Schlüssel:
   ```bash
   ln -s "/pfad/zu/Kniebeuge.MOV" <ordner>/bw_squat_floor_touch.mov
   ```
2. Skelette rechnen (nimmt `.mp4` und `.mov`, dreht Hochformat selbst auf):
   ```bash
   cd apps/ios-member/Packages/Koerperbild
   swift run -c release skelette-rechnen <ordner> ../../../../data/koerperbild/frontal
   ```
3. **Wahrheit von Hand zählen**, unabhängig vom Zähler: Kontaktbogen mit 3–4 Bildern je Sekunde, z. B.
   ```bash
   ffmpeg -ss 2 -t 16 -i <video> -vf "fps=4,scale=140:-1,tile=8x8" -frames:v 1 bogen.jpg
   ```
   Eintrag in `data/koerperbild/frontal/wahrheit.json` anlegen:
   - Prüfabschnitt: ab der Startlage bis zum Ende der Übung
   - Wiederholungen bzw. gehaltene Sekunden
   - Zeitpunkte der Hoch- bzw. Tiefpunkte
   - wie gezählt wurde
   - Gegenproben, falls die Aufnahme Lagen enthält, in denen ein Signal nichts zählen darf
4. Fall in `FlowFrontalAbspielTests.faelle` eintragen. Signal wählen: bestehende Winkel, die Lagegrößen oder die frontalen Signale (`kopf_seitlich`, `kopf_hoehe`, `fuss_luecke`, `haltung_plank_frontal`). Am Boden meist Profil `frontal_kopf`, stehend auch `ganzkoerper_frontal` oder `oberkoerper`.
5. `swift test --filter FlowFrontalAbspielTests` laufen lassen.
   - **Besteht** die Übung: Eintrag in `data/koerperbild/flow-zuordnung.json` (Profil, Signal, Seite, beginnt mit, Tempo 1 / 0 / 1, Grund), danach aus der Repo-Wurzel `python3 tools/kamera-zuordnung/testprofile.py`.
   - **Besteht sie nicht**, bleibt sie mit der Uhr. Den Grund in `docs/flows/hiit-20-min-frontal-bericht.md` eintragen.
6. Bericht nachführen und das ganze Package testen (`swift test`).
