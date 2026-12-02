"""
case_study_real.py - El mismo recorrido, pero sobre una grabacion humana real.

Toma las dos voces de LibriVox, las mezcla y elige la trama con mas energia.
Sobre ella calcula la STFT, la estimacion de ruido, las ganancias, el error
contra la verdad y la cadena de Laplace del pico dominante.

    python code/case_study_real.py
"""

import json
import os

import numpy as np
import soundfile as sf
import scipy.signal as sg

from ofa import (FS, stft, istft, synth_noise, mix_at_snr, estimate_noise_psd,
                 spectral_subtraction, wiener_mmse, irm_mask, resonator, si_sdr)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
VOCES = os.path.join(ROOT, "audio", "voces")

N_FFT, HOP = 512, 128


def carga(nombre):
    x, fs = sf.read(os.path.join(VOCES, nombre))
    if x.ndim > 1:
        x = x.mean(axis=1)
    if fs != FS:
        g = np.gcd(int(fs), FS)
        x = sg.resample_poly(x, FS // g, int(fs) // g)
    return x / (np.sqrt(np.mean(x ** 2)) + 1e-12)


sA = carga("01_voz_A_limpia.wav")
sB = carga("02_voz_B_limpia.wav")
n = min(len(sA), len(sB))
sA, sB = sA[:n], sB[:n]

ruido = synth_noise(kind="pink", seed=7, dur=n / FS)[:n]
mezcla = mix_at_snr(sA + sB, ruido, 10.0)

Y, w = stft(mezcla, N_FFT, HOP)
SA = stft(sA, N_FFT, HOP)[0]
SB = stft(sB, N_FFT, HOP)[0]
N = stft(mezcla - sA - sB, N_FFT, HOP)[0]

# --- trama con mas energia (voz activa), evitando los bordes
energia = np.sum(np.abs(Y) ** 2, axis=0)
margen = 5
m_star = int(np.argmax(energia[margen:-margen]) + margen)

# --- dos bins: uno donde domina la voz A y otro donde domina la voz B
f_lo, f_hi = int(200 / (FS / N_FFT)), int(1500 / (FS / N_FFT))
k_A = int(np.argmax(np.abs(SA[f_lo:f_hi, m_star])) + f_lo)
k_B = int(np.argmax(np.abs(SB[f_lo:f_hi, m_star])) + f_lo)
f_star = k_A * FS / N_FFT

PN = estimate_noise_psd(np.abs(Y))
G_ss = spectral_subtraction(np.abs(Y), PN, 2.0, 0.02)
G_w = wiener_mmse(np.abs(Y), PN, 0.98)

m_irm = irm_mask([SA, SB], noise=N)[0]


def analiza(k, fuente):
    mag = float(abs(Y[k, m_star]))
    g = float(mag ** 2 / PN[k, m_star])
    gss = float(G_ss[k, m_star])
    gw = float(G_w[k, m_star])
    verdad = float(abs(fuente[k, m_star]))
    verdad_A = float(abs(SA[k, m_star]))
    return {
        "k": k, "f_hz": k * FS / N_FFT,
        "X_real": float(Y[k, m_star].real), "X_imag": float(Y[k, m_star].imag),
        "magnitud": mag, "fase_grados": float(np.degrees(np.angle(Y[k, m_star]))),
        "ruido_psd": float(PN[k, m_star]), "gamma": g,
        "G_substraccion": gss, "G_wiener": gw,
        "magnitud_substraccion": gss * mag, "magnitud_wiener": gw * mag,
        "magnitud_verdadera": verdad,
        "error_substraccion_db": float(20 * np.log10(max(gss * mag, 1e-12) / max(verdad, 1e-12))),
        "error_wiener_db": float(20 * np.log10(max(gw * mag, 1e-12) / max(verdad, 1e-12))),
        "mascara_irm_A": float(m_irm[k, m_star]),
        "magnitud_voz_A": verdad_A,
        "error_contra_A_substraccion_db": float(20 * np.log10(max(gss * mag, 1e-12) / max(verdad_A, 1e-12))),
        "error_contra_A_wiener_db": float(20 * np.log10(max(gw * mag, 1e-12) / max(verdad_A, 1e-12))),
    }


detalle = {"bin_voz_A": analiza(k_A, SA), "bin_voz_B": analiza(k_B, SB)}

# --- Laplace: el pico dominante se trata como un formante de B = 100 Hz
B1 = 100.0
w0 = 2 * np.pi * f_star
polos = np.roots([1.0, B1, w0 ** 2])
T = 1.0 / FS
z = (1 + polos * T / 2) / (1 - polos * T / 2)
b_d, a_d = resonator(FS, f_star, B1)

res = {
    "trama": {"indice": m_star, "t_s": m_star * HOP / FS},
    "detalle": detalle,
    "si_sdr_global": {
        "mezcla_A": si_sdr(mezcla, sA),
        "irm_A": si_sdr(istft(m_irm * Y, HOP, length=n), sA),
    },
    "laplace": {
        "f_hz": float(f_star), "B_hz": B1,
        "polos_s": [[float(p.real), float(p.imag)] for p in polos],
        "polos_z": [[float(p.real), float(p.imag)] for p in z],
        "b": [float(v) for v in b_d], "a": [float(v) for v in a_d],
    },
}

with open(os.path.join(ROOT, "results_caso_real.json"), "w", encoding="utf-8") as fh:
    json.dump(res, fh, indent=2, ensure_ascii=False)

print(json.dumps(res, indent=2, ensure_ascii=False))
