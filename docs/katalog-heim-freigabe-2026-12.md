# Heim-Übungen für Pläne – Vorschlag zur Abnahme

Stand 11.12.2026. Vorschlag von Claude für alle 171 Übungen an den Gerätetypen Körpergewicht, Kurzhantel,
Kettlebell und Miniband (Spec „Ein Trainingssystem“, Festlegung j). Nach Tims Ja werden **jetzt** in
`catalog/gymtavo.json` gespeichert: `bank`, `plan.rang` und die mit „(neu)“ markierten Plan-Merkmale
(`vorschlag: false`). **In dieser Etappe wird nichts für den Plan-Generator freigegeben.** Die Spalte
„Freigabe ab Etappe 2“ ist ein Vorschlag und wird erst in Etappe 2 zusammen mit dem Equipment-Filter
geschaltet. Rückmeldung bitte als „Zeile nennen, neuer Wert“.

## Regeln

- **Bank:** `ja` für Übungen, die eine Hantelbank brauchen (Liegen, Lehne, Schrägbank, Scottbank).
  Stufe, Stuhl oder Sofa ist keine Bank (Step-up, Box-Kniebeuge, Bank-Dips, Hip Thrust, Bulgarian Split Squat).
  Bank kommt nur bei Kurzhantel vor; Eigengewicht-Übungen bekommen nie `bank`.
- **Rang:** Studio-Übungen bleiben bei 100. Heim-Übungen: 10 = Grundübung des Bausteins für dieses Gerät,
  einsteigertauglich; 20 = gute Alternative; 30 = speziell oder anspruchsvoll. Übungen ohne Plan-Merkmale
  bekommen keinen Rang.
- **Freigabe:** `ja` für Übungen, die sicher und ohne Trainer lernbar sind; technisch anspruchsvolle
  bekommen `nein` und bleiben frei wählbar. „ja (schon heute)“ = 32 Kurzhantel-Übungen, die schon heute
  `vorschlag: true` haben und in Studio-Plänen laufen; sie bleiben so.
- **Keine Plan-Merkmale** bekommen wie bisher Halteübungen in Sekunden sowie Aufwärm-, Cardio-, Sprung- und
  Mobility-Bewegungen. Ausnahme: `band_lateral_walk` (siehe „Bitte ansehen“).

## Überblick

171 Übungen: 132 mit Plan-Merkmalen (davon 19 neu), 39 ohne. Freigabe ab Etappe 2: 107 ja, 25 nein.
14 Kurzhantel-Übungen bekommen `bank`.

| Gerät | Übungen | mit Plan-Merkmalen | davon neu | Freigabe ja | Bank |
|---|---|---|---|---|---|
| Eigengewicht | 79 | 45 | 3 | 39 | 0 |
| Kurzhantel | 59 | 57 | 6 | 52 | 14 |
| Kettlebell | 27 | 24 | 4 | 11 | 0 |
| Miniband | 6 | 6 | 6 | 5 | 0 |

### Freigegebene Übungen je Profil und Baustein

Anzahl der Übungen mit Freigabe `ja`, die das Profil machen kann (Eigengewicht ist in jedem Profil dabei);
in Klammern: davon mit dem Gerät des Profils. Pflicht-Bausteine sind mit * markiert.

| Profil | beine_knie* | beine_huefte* | druecken* | ziehen* | schulter | arme | rumpf | beine_ergaenzung | gesamt |
|---|---|---|---|---|---|---|---|---|---|
| ohne Equipment | 7 | 5 | 5 | **2** | 3 | **0** | 11 | 6 | 39 |
| Kurzhantel | 16 (9) | 9 (4) | 9 (3) | 4 (2) | 8 (5) | 9 (9) | 14 (3) | 9 (3) | 78 |
| Kurzhantel + Bank | 16 (9) | 9 (4) | 15 (7) | 6 (3) | 9 (6) | 13 (13) | 14 (3) | 9 (3) | 91 |
| Kettlebell | 9 (2) | 7 (2) | 7 (2) | 4 (2) | 4 (1) | 2 (2) | 11 (0) | 6 (0) | 50 |
| Miniband | 8 (1) | 6 (1) | 5 **(0)** | 2 **(0)** | 4 (1) | **0** | 11 (0) | 8 (2) | 44 |

- **Kein Pflicht-Baustein ist in einem Profil leer.** Jeder hat in jedem Profil eine Übung mit Rang 10 und
  `mehrgelenk` (bei druecken, ziehen und beine_knie verlangt). Nur die Isolationsübungen `db_floor_fly`,
  `db_flat_fly`, `db_incline_fly` (druecken) und `db_pullover` (ziehen) zählen dort nicht.
- **ziehen ohne Equipment** hängt an zwei Übungen ohne echten Widerstand (`bw_prone_row`, `bw_prone_lat_pull`).
- **Miniband** bringt für druecken und ziehen nichts mit; dort trägt nur Eigengewicht. `band_pull_apart` ist schulter/Isolation.
- Rang 10 mit dem Gerät des Profils: Kurzhantel und Kettlebell in allen vier Pflicht-Bausteinen, Miniband nur in beine_knie und beine_huefte.
- arme ohne Equipment und mit Miniband: keine Übung (kein Pflicht-Baustein).

## Bitte ansehen

1. **Rang wirkt über alle Geräte hinweg – Widerspruch zur Spec.** Der Generator sortiert im Baustein nur nach
   `plan_rang`, bei Gleichstand nach Schlüssel (Spec 6.2). Damit
   - stehen Heim-Übungen (10–30) **vor** den Studio-Übungen (100). Festlegung i sagt das Gegenteil
     („Heim-Übungen stehen im Rang hinter den bisherigen Studio-Übungen“). Betroffen sind sofort die 32
     Kurzhantel-Übungen, die schon heute in Studio-Plänen laufen (z. B. `db_bench_press` Rang 10 vor der Brustpresse).
   - gewinnt bei gleichem Rang `bw_` vor `db_` und `kb_`: Wer eine Kurzhantel hat, bekommt bei beine_knie
     zuerst `bw_squat`, nicht `db_goblet_squat`, bei druecken zuerst `bw_pushup_knee`.
   Der Rang in dieser Liste ist deshalb **je Gerät** gedacht. Mögliche Lösung für Etappe 2: der Generator
   sortiert zuerst nach Gerät (Studio, dann Heim-Gerät, dann Eigengewicht) und erst dann nach Rang.
2. **Bank bei einarmig abgestütztem Rudern und Kickback.** `db_row_supported`, `db_kickback_supported`,
   `kb_row_supported` bekommen keine Bank: Abstützen geht auf Stuhl, Sofa oder Bett, wie beim Bulgarian
   Split Squat. Die Katalogbeschreibung sagt „auf der Bank abstützen“. Mit Bank hätte Kurzhantel ohne Bank als
   Zug-Grundübung nur `db_row_bent` (belastet den unteren Rücken) und Kettlebell nur `kb_row_bent_single`.
3. **Weitere Bank-Grenzfälle.** `db_shoulder_press_seated` bekommt Bank (steile Lehne nötig);
   `db_lateral_seated`, `db_concentration`, `db_calf_seated` nicht (Stuhl reicht). `db_preacher` braucht
   eigentlich ein Scottpult; mit `bank` ist das nicht abgebildet.
4. **Kettlebell-Swing nicht freigegeben.** `kb_swing` ist die Grundübung der Kettlebell, aber ohne Anleitung
   ein Rückenrisiko; Rang 20, Freigabe nein. Grundübung beine_huefte ist `kb_deadlift`. Ebenfalls nein:
   Clean, Snatch, Swing einarmig, Turkish Get-up, Windmill, Push Press, Thruster, High Pull.
5. **Zwei Kettlebells.** `kb_front_squat`, `kb_row_bent`, `kb_floor_press` brauchen zwei Kettlebells; das
   Profil kennt nur „Kettlebell“. Daher nein. Die einarmigen Varianten `kb_floor_press_single` und
   `kb_row_bent_single` bekommen neu Plan-Merkmale und tragen druecken und ziehen.
6. **Anspruchsvolles Eigengewicht.** Nein: `bw_pike_pushup` (Vorstufe Handstand), `bw_bench_dip` (Schulter in
   Endstellung), `bw_single_leg_box_squat` (Vorstufe Pistol Squat), `bw_v_up` (Klappmesser),
   `bw_leg_drop_pull`, `bw_tibialis_raise`. Ja, aber Rang 30: `bw_bulgarian_split_squat`, `bw_pushup_decline`,
   `bw_leg_raise_lying`, `bw_plank_shoulder_tap`, `bw_single_leg_rdl`, `bw_calf_raise_single`.
7. **Halteübungen ohne Plan.** Plank, Seitstütz, Hollow Hold, Wandsitzen, Farmer's Walk und Carries zählen
   Sekunden und bekommen wie bisher keine Plan-Merkmale; sie kommen im Plan also nie vor.
8. **`band_lateral_walk` zählt Sekunden.** Der Plan (Task 6) verlangt Plan-Merkmale für alle 6 Miniband-Übungen.
   Vorschlag: beine_ergaenzung/Isolation, Freigabe nein. Es wäre die erste Kraftübung in Sekunden mit
   Plan-Merkmalen (bisher nur Cardio-Geräte); ob Generator und Progression das tragen, ist in Etappe 2 zu prüfen.
   Alternative: auf Wiederholungen (Schritte je Seite) umstellen.
9. **Cardio-/HIIT-Bewegungen ohne Plan.** 34 Eigengewicht-Übungen bleiben ohne Plan-Merkmale, darunter auch
   `bw_squat_pulse` und `bw_squat_floor_touch` (Varianten der Kniebeuge aus Flows). Folge für Flows: Sprünge und
   Burpees tragen keine belasteten Bereiche bei (siehe `docs/flows/flow-merkmale-2026-12.md`, Punkt 13).
10. **Bleiben nein wie heute:** `db_decline_press` (Negativbank), `db_external_rotation_side`, `db_wrist_curl`,
    `db_wrist_extension`, `db_russian_twist` (Rotation mit Last); ebenso `kb_russian_twist`.
11. **Neue Plan-Merkmale (19)**, alle aus vorhandenen Bausteinen abgeleitet: `bw_supine_heel_tap`,
    `bw_leg_drop_pull`, `bw_donkey_kick`, `db_glute_bridge`, `db_floor_press`, `db_floor_fly`,
    `db_triceps_extension_floor`, `db_crunch_chest_loaded`, `db_wood_chop_high_low`, `kb_row_bent_single`,
    `kb_floor_press_single`, `kb_goblet_curl`, `kb_triceps_extension_overhead` und die 6 Miniband-Übungen.
12. **Zwei Rang-10-Übungen in druecken (Kurzhantel):** `db_bench_press` (mit Bank) und `db_floor_press` (ohne).
    Wer eine Bank hat, bekommt bei Gleichstand das Bankdrücken (Schlüssel `db_b…` vor `db_f…`).

## Alle Heim-Übungen

Sortiert nach Baustein, dann Rang; Übungen ohne Plan-Merkmale am Ende. „(neu)“ = heute ohne Plan-Merkmale,
Vorschlag von Claude. Bereiche: Knie, Hüfte, unt. Rücken, Schulter, Ellenb./Handg.

### Eigengewicht (79)

| Schlüssel | Name | Baustein | Typ | Bereiche | Bank | Rang | Freigabe ab Etappe 2 | Bemerkung |
|---|---|---|---|---|---|---|---|---|
| `bw_squat` | Kniebeuge | beine_knie | mehrgelenk | Knie, Hüfte | – | 10 | ja |  |
| `bw_box_squat` | Kniebeuge – auf Bank absetzen | beine_knie | mehrgelenk | Knie, Hüfte | – | 20 | ja | Stuhl oder Sofa reicht; leichter als die Kniebeuge |
| `bw_forward_lunge` | Ausfallschritt – vorwärts | beine_knie | mehrgelenk | Knie, Hüfte | – | 20 | ja |  |
| `bw_lateral_lunge` | Ausfallschritt – seitlich | beine_knie | mehrgelenk | Knie, Hüfte | – | 20 | ja |  |
| `bw_reverse_lunge` | Ausfallschritt – rückwärts | beine_knie | mehrgelenk | Knie, Hüfte | – | 20 | ja |  |
| `bw_step_up` | Step-up | beine_knie | mehrgelenk | Knie, Hüfte | – | 20 | ja | feste Stufe nötig, keine Bank |
| `bw_bulgarian_split_squat` | Bulgarian Split Squat | beine_knie | mehrgelenk | Knie, Hüfte | – | 30 | ja | Fuß auf Stuhl oder Sofa; Balance anspruchsvoll |
| `bw_single_leg_box_squat` | Kniebeuge – einbeinig | beine_knie | mehrgelenk | Knie, Hüfte | – | 30 | nein | einbeinig, Vorstufe der Pistol Squat |
| `bw_glute_bridge` | Glute Bridge | beine_huefte | mehrgelenk | Hüfte, unt. Rücken | – | 10 | ja |  |
| `bw_glute_bridge_long` | Glute Bridge – Fersen weit vorn | beine_huefte | mehrgelenk | Hüfte, unt. Rücken | – | 20 | ja |  |
| `bw_glute_bridge_single` | Glute Bridge – einbeinig | beine_huefte | mehrgelenk | Hüfte, unt. Rücken | – | 20 | ja |  |
| `bw_hip_thrust` | Hip Thrust | beine_huefte | mehrgelenk | Hüfte, unt. Rücken | – | 20 | ja | Schultern auf Sofa oder Stufe; keine Bank im Sinne des Profils |
| `bw_single_leg_rdl` | Rumänisches Kreuzheben – einbeinig | beine_huefte | mehrgelenk | Hüfte, unt. Rücken | – | 30 | ja | Balance |
| `bw_pushup_knee` | Liegestütz – kniend | druecken | mehrgelenk | Schulter, Ellenb./Handg. | – | 10 | ja |  |
| `bw_pushup` | Liegestütz | druecken | mehrgelenk | Schulter, Ellenb./Handg. | – | 20 | ja |  |
| `bw_pushup_close` | Liegestütz – eng | druecken | mehrgelenk | Schulter, Ellenb./Handg. | – | 20 | ja |  |
| `bw_pushup_incline` | Liegestütz – erhöht | druecken | mehrgelenk | Schulter, Ellenb./Handg. | – | 20 | ja | Hände auf Tisch, Stufe oder Sofa |
| `bw_bench_dip` | Dips – Bank | druecken | mehrgelenk | Schulter, Ellenb./Handg. | – | 30 | nein | Schulter in Endstellung stark belastet; Stuhl reicht |
| `bw_pike_pushup` | Pike Push-up | druecken | mehrgelenk | Schulter, Ellenb./Handg. | – | 30 | nein | Vorstufe Handstand-Drücken, hohe Schulterlast |
| `bw_pushup_decline` | Liegestütz – Füße erhöht | druecken | mehrgelenk | Schulter, Ellenb./Handg. | – | 30 | ja | Füße auf Stufe oder Sofa |
| `bw_prone_row` | Rudern – Bauchlage | ziehen | mehrgelenk | Schulter, unt. Rücken | – | 10 | ja | ohne echten Widerstand |
| `bw_prone_lat_pull` | Latzug – Bauchlage | ziehen | mehrgelenk | Schulter, unt. Rücken | – | 20 | ja | ohne echten Widerstand |
| `bw_y_raise_prone` | Y-Heben – Bauchlage | schulter | isolation | Schulter | – | 10 | ja |  |
| `bw_reverse_fly_prone` | Reverse Flys – Bauchlage | schulter | isolation | Schulter | – | 20 | ja |  |
| `bw_scapula_pushup` | Schulterblatt-Liegestütz | schulter | isolation | Schulter, Ellenb./Handg. | – | 20 | ja |  |
| `bw_dead_bug` | Dead Bug | rumpf | isolation | unt. Rücken | – | 10 | ja |  |
| `bw_back_extension_floor` | Rückenstrecken – liegend | rumpf | isolation | unt. Rücken | – | 20 | ja |  |
| `bw_bicycle_crunch` | Bicycle Crunch | rumpf | isolation | unt. Rücken | – | 20 | ja |  |
| `bw_bird_dog` | Bird Dog | rumpf | isolation | unt. Rücken | – | 20 | ja |  |
| `bw_crunch` | Crunch | rumpf | isolation | unt. Rücken | – | 20 | ja |  |
| `bw_reverse_crunch` | Reverse Crunch | rumpf | isolation | unt. Rücken | – | 20 | ja |  |
| `bw_russian_twist` | Russian Twist | rumpf | isolation | unt. Rücken | – | 20 | ja |  |
| `bw_side_plank_hip_dip` | Seitstütz – Hüftheben | rumpf | isolation | unt. Rücken, Schulter | – | 20 | ja |  |
| `bw_supine_heel_tap` | Fersentippen aus Tischposition | rumpf (neu) | isolation (neu) | unt. Rücken (neu) | – | 20 | ja |  |
| `bw_leg_drop_pull` | Leg Drop & Pull | rumpf (neu) | isolation (neu) | unt. Rücken, Hüfte (neu) | – | 30 | nein | aus einem HIIT-Video; anspruchsvoll für die Lendenwirbelsäule |
| `bw_leg_raise_lying` | Beinheben – liegend | rumpf | isolation | unt. Rücken, Hüfte | – | 30 | ja | Hohlkreuz-Gefahr bei schwachem Bauch |
| `bw_plank_shoulder_tap` | Plank – Schultertippen | rumpf | isolation | unt. Rücken, Schulter, Ellenb./Handg. | – | 30 | ja |  |
| `bw_v_up` | Klappmesser | rumpf | isolation | unt. Rücken, Hüfte | – | 30 | nein | Klappmesser: anspruchsvoll, Lendenwirbelsäule |
| `bw_calf_raise` | Wadenheben – stehend | beine_ergaenzung | isolation | – | – | 10 | ja |  |
| `bw_clamshell` | Clamshell | beine_ergaenzung | isolation | Hüfte | – | 20 | ja |  |
| `bw_donkey_kick` | Donkey Kick | beine_ergaenzung (neu) | isolation (neu) | Hüfte (neu) | – | 20 | ja |  |
| `bw_side_adduction` | Hüftadduktion – Seitlage | beine_ergaenzung | isolation | Hüfte | – | 20 | ja |  |
| `bw_side_leg_raise` | Hüftabduktion – Seitlage | beine_ergaenzung | isolation | Hüfte | – | 20 | ja |  |
| `bw_calf_raise_single` | Wadenheben – einbeinig | beine_ergaenzung | isolation | – | – | 30 | ja |  |
| `bw_tibialis_raise` | Schienbeinheben – an der Wand | beine_ergaenzung | isolation | – | – | 30 | nein | speziell (Schienbein) |
| `bw_broad_jump_touch` | Weitsprung mit Bodenberührung | – | – | – | – | – | – | Keine Plan-Merkmale: Sprung, HIIT |
| `bw_burpee_jump` | Burpee mit Strecksprung | – | – | – | – | – | – | Keine Plan-Merkmale: Sprung, HIIT |
| `bw_burpee_slow` | Burpee | – | – | – | – | – | – | Keine Plan-Merkmale: Cardio-/HIIT-Bewegung |
| `bw_butt_kicks` | Fersen zum Gesäß im Wechsel | – | – | – | – | – | – | Keine Plan-Merkmale: Cardio im Stand |
| `bw_child_pose` | Kindhaltung | – | – | – | – | – | – | Keine Plan-Merkmale: Dehnung |
| `bw_crunch_hold` | Crunch-Halten | – | – | – | – | – | – | Keine Plan-Merkmale: Halteübung (Sekunden) |
| `bw_flutter_kicks` | Flutter Kicks | – | – | – | – | – | – | Keine Plan-Merkmale: Sekunden, Flow-Übung |
| `bw_glute_bridge_march` | Brückenmarsch | – | – | – | – | – | – | Keine Plan-Merkmale: Sekunden, Flow-Übung |
| `bw_high_kicks` | High Kicks | – | – | – | – | – | – | Keine Plan-Merkmale: Aufwärm-/Cardio-Bewegung |
| `bw_hip_90_90_hold` | 90/90-Hüftsitz | – | – | – | – | – | – | Keine Plan-Merkmale: Mobility |
| `bw_hollow_hold` | Hollow Hold | – | – | – | – | – | – | Keine Plan-Merkmale: Halteübung (Sekunden) |
| `bw_inchworm` | Handlauf in den Stütz | – | – | – | – | – | – | Keine Plan-Merkmale: Aufwärmen/Mobility |
| `bw_jumping_jack` | Jumping Jack | – | – | – | – | – | – | Keine Plan-Merkmale: Cardio-Bewegung |
| `bw_lunge_kick` | Ausfallschritt mit Kick | – | – | – | – | – | – | Keine Plan-Merkmale: dynamische HIIT-Bewegung |
| `bw_march_in_place` | Marschieren am Platz | – | – | – | – | – | – | Keine Plan-Merkmale: Cardio im Stand |
| `bw_mountain_climber` | Mountain Climber | – | – | – | – | – | – | Keine Plan-Merkmale: Cardio-Bewegung (Sekunden) |
| `bw_plank` | Plank | – | – | – | – | – | – | Keine Plan-Merkmale: Halteübung (Sekunden) |
| `bw_plank_knee` | Plank – kniend | – | – | – | – | – | – | Keine Plan-Merkmale: Halteübung (Sekunden) |
| `bw_scissor_kicks` | Mini Scissor Kicks | – | – | – | – | – | – | Keine Plan-Merkmale: Sekunden, Flow-Übung |
| `bw_side_plank` | Seitstütz | – | – | – | – | – | – | Keine Plan-Merkmale: Halteübung (Sekunden) |
| `bw_side_plank_knee` | Seitstütz – kniend | – | – | – | – | – | – | Keine Plan-Merkmale: Halteübung (Sekunden) |
| `bw_skater_jump` | Skater Jump | – | – | – | – | – | – | Keine Plan-Merkmale: Sprung, HIIT |
| `bw_squat_floor_touch` | Kniebeuge mit Bodenberührung | – | – | – | – | – | – | Keine Plan-Merkmale: HIIT-/Aufwärm-Variante der Kniebeuge |
| `bw_squat_hold` | Kniebeugen-Halt | – | – | – | – | – | – | Keine Plan-Merkmale: Halteübung (Sekunden) |
| `bw_squat_jump` | Strecksprung | – | – | – | – | – | – | Keine Plan-Merkmale: Sprung, HIIT |
| `bw_squat_pulse` | Squat-Pulse | – | – | – | – | – | – | Keine Plan-Merkmale: HIIT-Variante der Kniebeuge |
| `bw_standing_cross_knee` | Diagonales Knieheben | – | – | – | – | – | – | Keine Plan-Merkmale: Cardio im Stand (Sekunden) |
| `bw_standing_knee_raise` | Knieheben im Stand | – | – | – | – | – | – | Keine Plan-Merkmale: Cardio im Stand |
| `bw_step_jack` | Step Jack | – | – | – | – | – | – | Keine Plan-Merkmale: Cardio im Stand |
| `bw_step_touch` | Step Touch | – | – | – | – | – | – | Keine Plan-Merkmale: Cardio im Stand |
| `bw_straight_punch` | Gerade Boxstöße im Stand | – | – | – | – | – | – | Keine Plan-Merkmale: Cardio im Stand |
| `bw_thread_the_needle` | Brustwirbelsäulenrotation im Vierfüßler | – | – | – | – | – | – | Keine Plan-Merkmale: Mobility |
| `bw_toe_tap_forward` | Zehentippen nach vorn | – | – | – | – | – | – | Keine Plan-Merkmale: Cardio im Stand |
| `bw_wall_sit` | Wandsitzen | – | – | – | – | – | – | Keine Plan-Merkmale: Halteübung (Sekunden) |

### Kurzhantel (59)

| Schlüssel | Name | Baustein | Typ | Bereiche | Bank | Rang | Freigabe ab Etappe 2 | Bemerkung |
|---|---|---|---|---|---|---|---|---|
| `db_goblet_squat` | Goblet Squat | beine_knie | mehrgelenk | Knie, Hüfte | – | 10 | ja |  |
| `db_forward_lunge` | Ausfallschritt – vorwärts | beine_knie | mehrgelenk | Knie, Hüfte | – | 20 | ja |  |
| `db_lateral_lunge` | Ausfallschritt – seitlich | beine_knie | mehrgelenk | Knie, Hüfte | – | 20 | ja |  |
| `db_reverse_lunge` | Ausfallschritt – rückwärts | beine_knie | mehrgelenk | Knie, Hüfte | – | 20 | ja |  |
| `db_squat_sides` | Kniebeuge | beine_knie | mehrgelenk | Knie, Hüfte | – | 20 | ja |  |
| `db_step_up` | Step-up | beine_knie | mehrgelenk | Knie, Hüfte | – | 20 | ja | feste Stufe nötig, keine Bank |
| `db_sumo_squat` | Sumo-Kniebeuge | beine_knie | mehrgelenk | Knie, Hüfte | – | 20 | ja |  |
| `db_bulgarian_split_squat` | Bulgarian Split Squat | beine_knie | mehrgelenk | Knie, Hüfte | – | 30 | ja | Fuß auf Stuhl oder Sofa reicht, daher keine Bank |
| `db_walking_lunge` | Ausfallschritt – gehend | beine_knie | mehrgelenk | Knie, Hüfte | – | 30 | ja | braucht Laufstrecke |
| `db_romanian_deadlift` | Rumänisches Kreuzheben | beine_huefte | mehrgelenk | Hüfte, unt. Rücken | – | 10 | ja |  |
| `db_deadlift` | Kreuzheben | beine_huefte | mehrgelenk | Hüfte, unt. Rücken, Knie | – | 20 | ja |  |
| `db_glute_bridge` | Glute Bridge – Zusatzgewicht | beine_huefte (neu) | mehrgelenk (neu) | Hüfte, unt. Rücken (neu) | – | 20 | ja |  |
| `db_single_leg_rdl` | Rumänisches Kreuzheben – einbeinig | beine_huefte | mehrgelenk | Hüfte, unt. Rücken | – | 30 | ja | Balance |
| `db_bench_press` | Bankdrücken | druecken | mehrgelenk | Schulter | ja | 10 | ja (schon heute) |  |
| `db_floor_press` | Floor Press – Neutralgriff | druecken (neu) | mehrgelenk (neu) | Schulter (neu) | – | 10 | ja | Grundübung ohne Bank |
| `db_bench_neutral` | Bankdrücken – Neutralgriff | druecken | mehrgelenk | Schulter | ja | 20 | ja (schon heute) |  |
| `db_flat_fly` | Flys – Flachbank | druecken | isolation | Schulter | ja | 20 | ja (schon heute) |  |
| `db_floor_fly` | Floor Fly | druecken (neu) | isolation (neu) | Schulter (neu) | – | 20 | ja |  |
| `db_incline_press` | Schrägbankdrücken | druecken | mehrgelenk | Schulter | ja | 20 | ja (schon heute) |  |
| `db_press_standing` | Schulterdrücken – stehend | druecken | mehrgelenk | Schulter, unt. Rücken | – | 20 | ja (schon heute) |  |
| `db_shoulder_press_seated` | Schulterdrücken – sitzend | druecken | mehrgelenk | Schulter | ja | 20 | ja (schon heute) | Bank mit steiler Lehne |
| `db_arnold_press` | Arnold Press | druecken | mehrgelenk | Schulter | – | 30 | ja (schon heute) |  |
| `db_decline_press` | Negativbankdrücken | druecken | mehrgelenk | Schulter | ja | 30 | nein | braucht eine Negativbank |
| `db_incline_fly` | Flys – Schrägbank | druecken | isolation | Schulter | ja | 30 | ja (schon heute) |  |
| `db_row_supported` | Rudern – einarmig, abgestützt | ziehen | mehrgelenk | Schulter | – | 10 | ja (schon heute) | Abstützen auf Bank, Stuhl oder Sofa – daher keine Bank |
| `db_row_bent` | Rudern – vorgebeugt | ziehen | mehrgelenk | Schulter, unt. Rücken | – | 20 | ja (schon heute) |  |
| `db_row_chest_supported` | Rudern – brustgestützt | ziehen | mehrgelenk | Schulter | ja | 20 | ja (schon heute) | Schrägbank |
| `db_pullover` | Überzüge | ziehen | isolation | Schulter | ja | 30 | ja (schon heute) | Isolation, zählt nicht als Zug-Pflicht |
| `db_lateral_raise` | Seitheben | schulter | isolation | Schulter | – | 10 | ja (schon heute) |  |
| `db_front_raise` | Frontheben | schulter | isolation | Schulter | – | 20 | ja (schon heute) |  |
| `db_lateral_seated` | Seitheben – sitzend | schulter | isolation | Schulter | – | 20 | ja (schon heute) | Stuhl reicht |
| `db_reverse_fly` | Reverse Flys – vorgebeugt | schulter | isolation | Schulter, unt. Rücken | – | 20 | ja (schon heute) |  |
| `db_reverse_fly_incline` | Reverse Flys – Schrägbank | schulter | isolation | Schulter | ja | 20 | ja |  |
| `db_external_rotation_side` | Schulter-Außenrotation – Seitlage | schulter | isolation | Schulter | – | 30 | nein | Reha-/Prophylaxe-Übung, sehr leichtes Gewicht |
| `db_shrug` | Schulterheben | schulter | isolation | Schulter, Ellenb./Handg. | – | 30 | ja (schon heute) |  |
| `db_curl_standing` | Bizepscurl | arme | isolation | Ellenb./Handg. | – | 10 | ja (schon heute) |  |
| `db_concentration` | Konzentrationscurl | arme | isolation | Ellenb./Handg. | – | 20 | ja (schon heute) | Stuhl reicht |
| `db_cross_hammer` | Hammercurl – Cross-Body | arme | isolation | Ellenb./Handg. | – | 20 | ja (schon heute) |  |
| `db_hammer_curl` | Hammercurl | arme | isolation | Ellenb./Handg. | – | 20 | ja (schon heute) |  |
| `db_kickback_supported` | Trizeps-Kickback – einarmig, abgestützt | arme | isolation | Ellenb./Handg. | – | 20 | ja (schon heute) | Abstützen auf Bank, Stuhl oder Sofa – daher keine Bank |
| `db_triceps_extension_floor` | Trizepsstrecken am Boden | arme (neu) | isolation (neu) | Ellenb./Handg. (neu) | – | 20 | ja |  |
| `db_triceps_lying` | Trizepsstrecken – liegend | arme | isolation | Ellenb./Handg. | ja | 20 | ja (schon heute) |  |
| `db_triceps_overhead` | Trizepsstrecken über Kopf | arme | isolation | Ellenb./Handg., Schulter | – | 20 | ja (schon heute) |  |
| `db_incline_curl` | Bizepscurl – Schrägbank | arme | isolation | Ellenb./Handg., Schulter | ja | 30 | ja (schon heute) |  |
| `db_preacher` | Scottcurl | arme | isolation | Ellenb./Handg. | ja | 30 | ja (schon heute) | braucht Scottbank oder Schrägbank-Lehne |
| `db_reverse_curl` | Reverse Curl | arme | isolation | Ellenb./Handg. | – | 30 | ja (schon heute) |  |
| `db_spider` | Spider Curl | arme | isolation | Ellenb./Handg. | ja | 30 | ja (schon heute) |  |
| `db_wrist_curl` | Handgelenkcurl | arme | isolation | Ellenb./Handg. | – | 30 | nein | speziell (Unterarm) |
| `db_wrist_extension` | Handgelenkstrecken | arme | isolation | Ellenb./Handg. | – | 30 | nein | speziell (Unterarm) |
| `db_zottman` | Zottman Curl | arme | isolation | Ellenb./Handg. | – | 30 | ja (schon heute) |  |
| `db_crunch_chest_loaded` | Crunch – Gewicht vor der Brust | rumpf (neu) | isolation (neu) | unt. Rücken (neu) | – | 20 | ja |  |
| `db_side_bend` | Seitneigen | rumpf | isolation | unt. Rücken | – | 20 | ja (schon heute) |  |
| `db_russian_twist` | Russian Twist | rumpf | isolation | unt. Rücken | – | 30 | nein | Rotation mit Last, Lendenwirbelsäule |
| `db_wood_chop_high_low` | Chop von oben nach unten | rumpf (neu) | isolation (neu) | unt. Rücken, Schulter (neu) | – | 30 | ja |  |
| `db_calf_raise` | Wadenheben – stehend | beine_ergaenzung | isolation | – | – | 10 | ja (schon heute) |  |
| `db_calf_seated` | Wadenheben – sitzend | beine_ergaenzung | isolation | – | – | 20 | ja (schon heute) | Stuhl reicht |
| `db_calf_raise_single` | Wadenheben – einbeinig | beine_ergaenzung | isolation | – | – | 30 | ja |  |
| `db_farmers_walk` | Farmer’s Walk | – | – | – | – | – | – | Keine Plan-Merkmale: Tragen (Sekunden) |
| `db_front_hold_march` | Marsch – Gewicht vor der Brust | – | – | – | – | – | – | Keine Plan-Merkmale: Sekunden, Flow-Übung |

### Kettlebell (27)

| Schlüssel | Name | Baustein | Typ | Bereiche | Bank | Rang | Freigabe ab Etappe 2 | Bemerkung |
|---|---|---|---|---|---|---|---|---|
| `kb_goblet_squat` | Goblet Squat | beine_knie | mehrgelenk | Knie, Hüfte | – | 10 | ja |  |
| `kb_reverse_lunge` | Ausfallschritt – rückwärts | beine_knie | mehrgelenk | Knie, Hüfte | – | 20 | ja |  |
| `kb_front_squat` | Frontkniebeuge | beine_knie | mehrgelenk | Knie, Hüfte, unt. Rücken, Ellenb./Handg. | – | 30 | nein | zwei Kettlebells, Rack-Position |
| `kb_thruster` | Thruster | beine_knie | mehrgelenk | Knie, Hüfte, unt. Rücken, Schulter | – | 30 | nein | komplex, Knie + Schulter + Rücken |
| `kb_deadlift` | Kreuzheben | beine_huefte | mehrgelenk | Hüfte, unt. Rücken, Knie | – | 10 | ja |  |
| `kb_swing` | Swing | beine_huefte | mehrgelenk | Hüfte, unt. Rücken, Schulter | – | 20 | nein | Grundübung der Kettlebell, aber ohne Anleitung Rückenrisiko |
| `kb_clean` | Clean | beine_huefte | mehrgelenk | Hüfte, unt. Rücken, Schulter, Ellenb./Handg. | – | 30 | nein | Technik (Rack-Position aus dem Schwung) |
| `kb_single_leg_rdl` | Rumänisches Kreuzheben – einbeinig | beine_huefte | mehrgelenk | Hüfte, unt. Rücken | – | 30 | ja | Balance |
| `kb_snatch` | Snatch | beine_huefte | mehrgelenk | Hüfte, unt. Rücken, Schulter, Ellenb./Handg. | – | 30 | nein | Technik, hohe Schulterlast |
| `kb_swing_single` | Swing – einarmig | beine_huefte | mehrgelenk | Hüfte, unt. Rücken, Schulter | – | 30 | nein | setzt sicheren Swing voraus |
| `kb_floor_press_single` | Floor Press – einarmig | druecken (neu) | mehrgelenk (neu) | Schulter, Ellenb./Handg. (neu) | – | 10 | ja |  |
| `kb_press_single` | Schulterdrücken – einarmig | druecken | mehrgelenk | Schulter, unt. Rücken | – | 20 | ja |  |
| `kb_floor_press` | Floor Press | druecken | mehrgelenk | Schulter, Ellenb./Handg. | – | 30 | nein | zwei Kettlebells |
| `kb_push_press` | Push Press | druecken | mehrgelenk | Schulter, unt. Rücken, Knie | – | 30 | nein | Beinimpuls über Kopf, Technik |
| `kb_row_supported` | Rudern – einarmig, abgestützt | ziehen | mehrgelenk | Schulter | – | 10 | ja | Abstützen auf Bank, Stuhl oder Sofa – daher keine Bank |
| `kb_row_bent_single` | Rudern – einarmig, ohne Bank | ziehen (neu) | mehrgelenk (neu) | Schulter, unt. Rücken (neu) | – | 20 | ja |  |
| `kb_high_pull` | High Pull | ziehen | mehrgelenk | Schulter, unt. Rücken | – | 30 | nein | schnelle Zugbewegung, Schulter |
| `kb_row_bent` | Rudern – vorgebeugt | ziehen | mehrgelenk | Schulter, unt. Rücken | – | 30 | nein | zwei Kettlebells |
| `kb_halo` | Halo | schulter | isolation | Schulter | – | 20 | ja |  |
| `kb_goblet_curl` | Goblet Curl | arme (neu) | isolation (neu) | Ellenb./Handg. (neu) | – | 20 | ja |  |
| `kb_triceps_extension_overhead` | Überkopf-Trizepsstrecken | arme (neu) | isolation (neu) | Ellenb./Handg., Schulter (neu) | – | 20 | ja |  |
| `kb_russian_twist` | Russian Twist | rumpf | isolation | unt. Rücken | – | 30 | nein | Rotation mit Last, Lendenwirbelsäule |
| `kb_turkish_getup` | Turkish Get-up | rumpf | isolation | Schulter, unt. Rücken, Knie | – | 30 | nein | Technik, nur mit Anleitung |
| `kb_windmill` | Windmill | rumpf | isolation | Schulter, unt. Rücken, Hüfte | – | 30 | nein | Technik, Schulter + Rücken |
| `kb_farmers_walk` | Farmer’s Walk | – | – | – | – | – | – | Keine Plan-Merkmale: Tragen (Sekunden) |
| `kb_overhead_carry` | Overhead Carry | – | – | – | – | – | – | Keine Plan-Merkmale: Tragen über Kopf (Sekunden) |
| `kb_suitcase_carry` | Farmer’s Walk – einseitig | – | – | – | – | – | – | Keine Plan-Merkmale: Tragen (Sekunden) |

### Miniband (6)

| Schlüssel | Name | Baustein | Typ | Bereiche | Bank | Rang | Freigabe ab Etappe 2 | Bemerkung |
|---|---|---|---|---|---|---|---|---|
| `band_squat` | Kniebeuge | beine_knie (neu) | mehrgelenk (neu) | Knie, Hüfte (neu) | – | 10 | ja |  |
| `band_glute_bridge` | Glute Bridge | beine_huefte (neu) | mehrgelenk (neu) | Hüfte, unt. Rücken (neu) | – | 10 | ja |  |
| `band_pull_apart` | Pull-apart | schulter (neu) | isolation (neu) | Schulter (neu) | – | 10 | ja |  |
| `band_supine_hip_abduction` | Knie öffnen in Rückenlage | beine_ergaenzung (neu) | isolation (neu) | Hüfte (neu) | – | 10 | ja |  |
| `band_fire_hydrant` | Fire Hydrant | beine_ergaenzung (neu) | isolation (neu) | Hüfte (neu) | – | 20 | ja |  |
| `band_lateral_walk` | Seitwärtsschritte | beine_ergaenzung (neu) | isolation (neu) | Knie, Hüfte (neu) | – | 20 | nein | zählt Sekunden; Plan-Merkmale nur, weil alle 6 Miniband-Übungen welche bekommen sollen |
