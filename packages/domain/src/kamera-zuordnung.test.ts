import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { kameraDateiSchema, kameraFehler, tempoDateiSchema } from "./kamera.js";

/** Prueft den Zuordnungsvorschlag (tools/kamera-zuordnung/vorschlag.py) gegen Katalog und Domain-Regeln. */
const wurzel = fileURLToPath(new URL("../../../", import.meta.url));
const lies = (pfad: string) => JSON.parse(readFileSync(wurzel + pfad, "utf8"));
const zuordnung = lies("data/koerperbild/zuordnung.json");
const katalog = lies("catalog/gymtavo.json");

describe("Kamera-Zuordnung", () => {
  // Die HIIT-Flow-Uebungen haben bewusst keine Kameraangabe im Katalog; ihr Profil kommt nur im
  // Debug-Build aus KameraTestprofile.json (Spec Flow mit Kamera). Sie stehen deshalb nicht in der Zuordnung.
  const flowOhneKamera = new Set([
    "bw_burpee_slow", "bw_jumping_jack", "bw_squat_pulse",
    "bw_lunge_kick", "bw_leg_drop_pull", "bw_broad_jump_touch", "bw_squat_floor_touch", "bw_skater_jump",
    "bw_burpee_jump", "bw_squat_jump",
    // Flow-Paket vom 9.12.2026: neue Wiederholungsuebungen noch ohne Kameraprofil.
    "band_supine_hip_abduction", "band_fire_hydrant", "band_glute_bridge", "band_squat", "band_pull_apart",
    "bw_thread_the_needle", "bw_donkey_kick", "bw_supine_heel_tap", "bw_inchworm", "db_glute_bridge",
    "db_crunch_chest_loaded", "db_floor_fly", "db_floor_press", "db_wood_chop_high_low",
    "db_triceps_extension_floor", "kb_goblet_curl", "kb_triceps_extension_overhead", "kb_floor_press_single",
    "kb_row_bent_single",
  ]);
  it("deckt genau die Uebungen mit Wiederholungen ab", () => {
    const reps = katalog.exercises
      .filter((u: any) => u.volume_kind === "reps" && !flowOhneKamera.has(u.key))
      .map((u: any) => u.key)
      .sort();
    expect(Object.keys(zuordnung).sort()).toEqual(reps);
  });
  it("jeder Eintrag besteht Schema und Regeln (ohne Freischalt-Liste)", () => {
    for (const [key, e] of Object.entries<any>(zuordnung)) {
      const k = kameraDateiSchema.parse(e.kamera);
      const t = tempoDateiSchema.parse(e.tempo);
      expect(kameraFehler(k, t, "reps", { nurFreigeschaltet: false }), key).toEqual([]);
      expect(e.grund.length, key).toBeGreaterThan(0);
    }
  });
  it("was der Versuch nicht richtig zaehlte, startet ohne Kamera", () => {
    expect(zuordnung["leg_press_45"].kamera.profil).toBe("ohne_kamera");
  });
  it("Regel-Spotcheck: Beginn und Ausschluesse", () => {
    expect(zuordnung["db_squat_sides"].kamera.beginnt_mit).toBe("senken");
    expect(zuordnung["db_curl_standing"].kamera.beginnt_mit).toBe("heben");
    expect(zuordnung["leg_curl_seated"].kamera.profil).toBe("ohne_kamera");
    expect(zuordnung["leg_curl_seated"].grund).toContain("Beinger");
    expect(zuordnung["db_walking_lunge"].kamera.profil).toBe("ohne_kamera");
    for (const key of ["bb_shrug", "cable_shrug", "db_wrist_extension", "db_calf_raise_single"]) {
      expect(zuordnung[key].kamera.profil, key).toBe("ohne_kamera");
    }
  });
});
