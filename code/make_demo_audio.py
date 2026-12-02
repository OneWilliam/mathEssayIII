"""
make_demo_audio.py - Demos con VOCES HUMANAS REALES (LibriVox, dominio publico).

Toma dos lecturas distintas de la Short Poetry Collection 173, las recorta a
4 segundos, las mezcla y corre el pipeline completo. Aqui la verdad de
referencia es exacta, porque las voces limpias existen.

    python code/make_demo_audio.py

Salida: audio/voces/*.wav + results_demo.json + audio/voces/SOURCES.md
"""

import json
import os

import numpy as np
import soundfile as sf
import scipy.signal as sg

from ofa import (FS, stft, istft, synth_noise, mix_at_snr, estimate_noise_psd,
                 spectral_subtraction, wiener_mmse, irm_mask, nmf_separate,
                 si_sdr, bss_eval)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
FUENTES = os.path.join(ROOT, "audio", "fuentes")
OUT = os.path.join(ROOT, "audio", "voces")
os.makedirs(OUT, exist_ok=True)

N_FFT, HOP, RANK, DUR = 512, 128, 6, 4.0

ARCHIVOS = [
    ("voz_1_cc.ogg", "spc173_ambitiousgoose_cc.ogg"),
    ("voz_2_wt.ogg", "spc173_epitaph_wt.ogg"),
    ("voz_3_ik.ogg", "spc173_autumn_ik.ogg"),
]


def carga_16k(path):
    x, fs = sf.read(path)
    if x.ndim > 1:
        x = x.mean(axis=1)
    if fs != FS:
        g = np.gcd(int(fs), FS)
        x = sg.resample_poly(x, FS // g, int(fs) // g)
    return x / (np.max(np.abs(x)) + 1e-12)


def mejor_ventana(x, dur=DUR):
    """Devuelve el segmento de dur segundos con mas energia de voz."""
    n = int(dur * FS)
    if len(x) <= n:
        return np.pad(x, (0, n - len(x)))
    env = np.convolve(np.abs(x), np.ones(160) / 160, mode="same")
    saltos = np.arange(0, len(x) - n, 160)
    energia = np.array([env[s:s + n].sum() for s in saltos])
    s0 = saltos[int(np.argmax(energia))]
    y = x[s0:s0 + n]
    return y / (np.sqrt(np.mean(y ** 2)) + 1e-12)


voces = {}
for local, _ in ARCHIVOS:
    p = os.path.join(FUENTES, local)
    if os.path.exists(p):
        voces[local] = mejor_ventana(carga_16k(p))
        print("cargada", local, f"{len(voces[local]) / FS:.1f} s")

claves = list(voces.keys())
sA, sB = voces[claves[0]], voces[claves[1]]
n = len(sA)

ruido = synth_noise(kind="pink", seed=7, dur=n / FS)[:n]

# --- escenario 1: una voz + ruido 5 dB
mezcla1 = mix_at_snr(sA, ruido, 5.0)
Y1, _ = stft(mezcla1, N_FFT, HOP)
S1st, _ = stft(sA, N_FFT, HOP)
pn1 = estimate_noise_psd(np.abs(Y1))
ss = istft(spectral_subtraction(np.abs(Y1), pn1, 2.0, 0.02) * Y1, HOP, length=n)
wi = istft(wiener_mmse(np.abs(Y1), pn1, 0.98) * Y1, HOP, length=n)

# --- escenario 2: dos voces + ruido 10 dB
mezcla2 = mix_at_snr(sA + sB, ruido, 10.0)
Y2, _ = stft(mezcla2, N_FFT, HOP)
SA, _ = stft(sA, N_FFT, HOP)
SB, _ = stft(sB, N_FFT, HOP)
N2, _ = stft(mezcla2 - sA - sB, N_FFT, HOP)

m = irm_mask([SA, SB], noise=N2)
sepA = istft(m[0] * Y2, HOP, length=n)
sepB = istft(m[1] * Y2, HOP, length=n)

comps, W, H, mag = nmf_separate(Y2, rank=RANK, n_iter=250, seed=3)
votes = []
for k in range(RANK):
    ak = np.abs(comps[k]).sum() + 1e-12
    ca = np.sum(np.abs(comps[k]) * np.abs(SA)) / ak
    cb = np.sum(np.abs(comps[k]) * np.abs(SB)) / ak
    votes.append(0 if ca >= cb else 1)
nmfA = istft(sum((comps[k] for k in range(RANK) if votes[k] == 0), np.zeros_like(comps[0])), HOP, length=n)
nmfB = istft(sum((comps[k] for k in range(RANK) if votes[k] == 1), np.zeros_like(comps[0])), HOP, length=n)

pico = max(np.max(np.abs(v)) for v in [sA, sB, mezcla1, mezcla2, ss, wi, sepA, sepB, nmfA, nmfB])


def escribe(nombre, x):
    sf.write(os.path.join(OUT, nombre + ".wav"), 0.9 * x / pico, FS)


escribe("01_voz_A_limpia", sA)
escribe("02_voz_B_limpia", sB)
escribe("03_mezcla_A_mas_ruido_5dB", mezcla1)
escribe("04_substraccion_espectral", ss)
escribe("05_wiener", wi)
escribe("06_mezcla_A_mas_B_mas_ruido_10dB", mezcla2)
escribe("07_separado_A_irm", sepA)
escribe("08_separado_B_irm", sepB)
escribe("09_separado_A_nmf", nmfA)
escribe("10_separado_B_nmf", nmfB)

res = {
    "fuente": "LibriVox, Short Poetry Collection 173 (dominio publico)",
    "duracion_s": n / FS,
    "escenario_1_ruido": {
        "si_sdr_mezcla": si_sdr(mezcla1, sA),
        "si_sdr_substraccion": si_sdr(ss, sA),
        "si_sdr_wiener": si_sdr(wi, sA),
    },
    "escenario_2_separacion": {
        "si_sdr_mezcla_A": si_sdr(mezcla2, sA),
        "si_sdr_mezcla_B": si_sdr(mezcla2, sB),
        "irm_A": si_sdr(sepA, sA), "irm_B": si_sdr(sepB, sB),
        "nmf_A": si_sdr(nmfA, sA), "nmf_B": si_sdr(nmfB, sB),
        "bss_irm": bss_eval([sepA, sepB], [sA, sB]),
        "bss_nmf": bss_eval([nmfA, nmfB], [sA, sB]),
        "componentes_por_fuente": [int(votes.count(0)), int(votes.count(1))],
    },
}
with open(os.path.join(ROOT, "results_demo.json"), "w", encoding="utf-8") as fh:
    json.dump(res, fh, indent=2, ensure_ascii=False)

with open(os.path.join(OUT, "SOURCES.md"), "w", encoding="utf-8") as fh:
    fh.write("# Fuentes de audio\n\n")
    fh.write("Grabaciones humanas reales, **dominio publico**, de LibriVox:\n\n")
    fh.write("- Item: https://archive.org/details/spc173_1711_librivox\n")
    fh.write("- Licencia: Creative Commons Public Domain Mark 1.0\n\n")
    fh.write("| Archivo local | Original |\n|---|---|\n")
    for local, orig in ARCHIVOS:
        fh.write(f"| audio/fuentes/{local} | {orig} |\n")
    fh.write("\nCada voz se recorta al segmento de 4 s con mas energia de habla.\n")

print(json.dumps(res, indent=2, ensure_ascii=False))
print("\nescritos en", OUT)
for f in sorted(os.listdir(OUT)):
    print("  ", f)
