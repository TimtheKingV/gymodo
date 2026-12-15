#!/usr/bin/env python3
"""Testprofile fuer den Debug-Build der Member-App.

Liest data/koerperbild/zuordnung.json, data/koerperbild/flow-zuordnung.json und
catalog/gymtavo.json und schreibt
apps/ios-member/FitnessMember/Resources/KameraTestprofile.json: je Uebung mit
Profil ganzkoerper_stehend oder oberkoerper Name, Schluessel, Kamera und Tempo,
sortiert nach Schluessel. Die Eintraege der Flow-Zuordnung (Kamera-Schritte der
Follow-along-Flows, frontal geprueft) kommen unabhaengig vom Profil als eigene
Eintraege mit "flow": true hinzu, auch neben einem gleichen Schluessel aus dem
Zuordnungsvorschlag: der Flow liest nur sie, das normale Training nur die anderen.
Dazu kommen fuer den Flow die am Uebungsvideo bestandenen Uebungen aus
data/koerperbild/flow-video-geprueft.json (Bericht docs/flows/alle-flows-video-zaehlung-bericht.md);
ein frontal geprueftes Profil aus der Flow-Zuordnung geht vor.
Fuer das Training kommen die seitlich am Video geprueften Profile aus
data/koerperbild/seitlich-geprueft.json hinzu (ersetzen den Vorschlag). Nur Standardbibliothek; aus der Repo-Wurzel starten:

    python3 tools/kamera-zuordnung/testprofile.py

Katalog und Freischaltung bleiben unberuehrt; die App liest die Datei nur im
Debug-Build.
"""
import json
from pathlib import Path

WURZEL = Path(__file__).resolve().parents[2]
KATALOG = WURZEL / "catalog" / "gymtavo.json"
ZUORDNUNG = WURZEL / "data" / "koerperbild" / "zuordnung.json"
FLOW_ZUORDNUNG = WURZEL / "data" / "koerperbild" / "flow-zuordnung.json"
FLOW_VIDEO = WURZEL / "data" / "koerperbild" / "flow-video-geprueft.json"
SEITLICH = WURZEL / "data" / "koerperbild" / "seitlich-geprueft.json"
AUSGABE = WURZEL / "apps" / "ios-member" / "FitnessMember" / "Resources" / "KameraTestprofile.json"

PROFILE = {"ganzkoerper_stehend", "oberkoerper"}


def main() -> None:
    namen = {e["key"]: e["name"] for e in json.loads(KATALOG.read_text("utf-8"))["exercises"]}
    zuordnung = json.loads(ZUORDNUNG.read_text("utf-8"))
    gewaehlt = {key: z for key, z in zuordnung.items() if z["kamera"]["profil"] in PROFILE}
    # Seitlich am KI-Video gepruefte Profile (bis 29.11.2026 die Flow-Zuordnung) gelten im Training
    # weiter, unabhaengig vom Profil-Filter, und ersetzen dort den Vorschlag.
    gewaehlt.update(json.loads(SEITLICH.read_text("utf-8")))
    # Am Uebungsvideo bestanden (11.12.2026), frontal an Tims Aufnahmen Geprueftes geht vor.
    # Die App findet Flow-Eintraege nur ueber den Namen: je Name ein Eintrag, frontal
    # geprueft vor Video, sonst der erste Schluessel.
    flow = json.loads(FLOW_ZUORDNUNG.read_text("utf-8"))
    vergeben = {namen[key] for key in flow}
    for key, z in sorted(json.loads(FLOW_VIDEO.read_text("utf-8")).items()):
        if key not in flow and namen[key] not in vergeben:
            flow[key] = z
            vergeben.add(namen[key])
    eintraege = []
    # Training und Flow nebeneinander, auch bei gleichem Schluessel: der Flow ist frontal
    # geprueft und gilt nur dort ("flow": true), das Training liest nur die anderen.
    for key in sorted(set(gewaehlt) | set(flow)):
        if key in gewaehlt:
            z = gewaehlt[key]
            eintraege.append({"name": namen[key], "key": key, "kamera": z["kamera"], "tempo": z["tempo"]})
        if key in flow:
            z = flow[key]
            eintraege.append({"name": namen[key], "key": key, "kamera": z["kamera"], "tempo": z["tempo"], "flow": True})
    AUSGABE.write_text(json.dumps(eintraege, ensure_ascii=False, indent=2) + "\n", "utf-8")
    print(f"{len(eintraege)} Testprofile -> {AUSGABE.relative_to(WURZEL)}")


if __name__ == "__main__":
    main()
