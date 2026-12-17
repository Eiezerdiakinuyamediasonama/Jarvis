"""Test du micro par defaut : enregistre 5 s et affiche le niveau en temps reel.

Lancement : python -m uv run scripts/test_micro.py
Le resume est aussi ecrit dans logs/test_micro.txt.
"""
import time
from pathlib import Path

import numpy as np
import sounddevice as sd

DUREE = 5.0
BLOC = 0.1                      # rafraichissement de l'affichage (s)
LARGEUR = 50

periph = sd.query_devices(kind="input")
taux = int(periph["default_samplerate"])
print(f"Micro par defaut : {periph['name']} ({taux} Hz)")
for i in (3, 2, 1):
    print(f"Parle dans {i}...", end="\r", flush=True)
    time.sleep(1)
print("PARLE MAINTENANT (5 s)      ")

niveaux = []
with sd.InputStream(channels=1, samplerate=taux, dtype="float32") as flux:
    for _ in range(int(DUREE / BLOC)):
        bloc, _ = flux.read(int(taux * BLOC))
        rms = float(np.sqrt(np.mean(bloc ** 2)))
        pic = float(np.max(np.abs(bloc)))
        niveaux.append((rms, pic))
        db = 20 * np.log10(max(rms, 1e-6))              # -120 .. 0 dBFS
        n = int(np.clip((db + 60) / 60, 0, 1) * LARGEUR)  # -60 dB = vide, 0 dB = plein
        print(f"{db:6.1f} dB |{'#' * n}{' ' * (LARGEUR - n)}| pic {pic:.3f}", flush=True)

rms = np.array([r for r, _ in niveaux])
pic_max = max(p for _, p in niveaux)
fond, voix = float(np.percentile(rms, 10)), float(np.percentile(rms, 90))
if pic_max < 0.005:
    verdict = "AUCUN SON : micro coupe, mauvais peripherique ou acces refuse par Windows."
elif voix < 0.01:
    verdict = "SIGNAL TRES FAIBLE : augmente le volume du micro dans Windows."
elif voix / max(fond, 1e-6) < 3:
    verdict = "SIGNAL PRESENT mais peu de difference voix/bruit : parle plus pres ou plus fort."
elif pic_max > 0.99:
    verdict = "SATURATION : baisse un peu le volume du micro."
else:
    verdict = "OK : le micro capte bien ta voix."

resume = (f"Micro : {periph['name']}\n"
          f"Bruit de fond (RMS p10) : {fond:.4f}\n"
          f"Voix (RMS p90)          : {voix:.4f}\n"
          f"Pic max                 : {pic_max:.3f}\n"
          f"Verdict : {verdict}\n")
print("\n" + resume)
sortie = Path(__file__).resolve().parent.parent / "logs" / "test_micro.txt"
sortie.parent.mkdir(exist_ok=True)
sortie.write_text(resume, encoding="utf-8")
