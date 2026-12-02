"""
case_study.py - Ejemplar trabajado: una mezcla recorrida paso a paso.

Reproduce la mezcla del ensayo y extrae los numeros intermedios de un unico
punto (trama m*, bins de los tres formantes), para que el lector pueda seguir
la cadena completa: STFT -> estimacion de ruido -> ganancia -> sintesis.

    python code/case_study.py
    python code/case_study.py --wav mi_grabacion.wav   # con una toma propia

Salida: results_caso.json + figures/fig12_caso.png
"""

import argparse
import json
import os

import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import scipy.signal as sg
import soundfile as sf

from ofa import (FS, stft, istft, synth_voice, synth_noise, mix_at_snr,
                 estimate_noise_psd, spectral_subtraction, wiener_mmse,
                 resonator, hann, COLORS)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
FIGS = os.path.join(ROOT, "figures")

N_FFT, HOP = 512, 128
DUR, SNR_IN = 4.0, 5.0

ap = argparse.ArgumentParser()
ap.add_argument("--wav", default=None, help="WAV propio; si se omite, usa la mezcla sintetica")
args = ap.parse_args()

if args.wav:
    x, fs_in = sf.read(args.wav, always_float=True)
    if x.ndim > 1:
        x = x.mean(axis=1)
    if fs_in != FS:
        x = sg.resample_poly(x, FS, fs_in)
    x = x / (np.sqrt(np.mean(x ** 2)) + 1e-12)
    n = len(x)
    s1 = None
    origen = os.path.basename(args.wav)
else:
    s1 = synth_voice(dur=DUR, f0_start=115, f0_end=132, seed=1, syllables=5,
                     formants=((650, 80), (1080, 100), (2650, 150)))
    nz = synth_noise(kind="pink", seed=11, dur=DUR)
    x = mix_at_snr(s1, nz, SNR_IN)
    n = len(x)
    origen = "mezcla sintetica (voz 1 + ruido rosa, SNR 5 dB)"

X, w = stft(x, N_FFT, HOP)
S1 = stft(s1, N_FFT, HOP)[0] if s1 is not None else None
n_frames = X.shape[1]

# --- trama de analisis: t* = 1.20 s
t_star = 1.20
m_star = int(round(t_star * FS / HOP))
m_star = min(max(m_star, 0), n_frames - 1)

# --- bins de interes (los tres formantes de la voz 1)
BINS = [("F1", 650.0), ("F2", 1080.0), ("F3", 2650.0)]
bin_freq = FS / N_FFT
ks = [(name, int(round(f / bin_freq)), int(round(f / bin_freq)) * bin_freq) for name, f in BINS]

PN = estimate_noise_psd(np.abs(X), pct=10)
G_ss = spectral_subtraction(np.abs(X), PN, alpha=2.0, beta=0.02)
G_w = wiener_mmse(np.abs(X), PN, alpha_dd=0.98)

detalle = []
for name, k, f_k in ks:
    Xc = X[k, m_star]
    mag = abs(Xc)
    fase = np.angle(Xc)
    pn = PN[k, m_star]
    gamma = mag ** 2 / pn
    gss = G_ss[k, m_star]
    gw = G_w[k, m_star]
    verdad = abs(S1[k, m_star]) if S1 is not None else None
    d = {
        "formante": name, "bin": k, "frecuencia_hz": f_k,
        "X_real": float(Xc.real), "X_imag": float(Xc.imag),
        "magnitud": float(mag), "fase_rad": float(fase), "fase_grados": float(np.degrees(fase)),
        "ruido_psd": float(pn), "gamma": float(gamma),
        "G_substraccion": float(gss), "G_wiener": float(gw),
        "magnitud_substraccion": float(gss * mag), "magnitud_wiener": float(gw * mag),
    }
    if verdad is not None:
        d["magnitud_verdadera"] = float(verdad)
        d["error_substraccion_db"] = float(20 * np.log10(max(gss * mag, 1e-12) / max(verdad, 1e-12)))
        d["error_wiener_db"] = float(20 * np.log10(max(gw * mag, 1e-12) / max(verdad, 1e-12)))
    detalle.append(d)

# --- solapamiento en la muestra n0 = m*H + 256
n0 = m_star * HOP + 256
aportes = []
for dm in (-2, -1, 0, 1, 2):
    mm = m_star + dm
    if mm < 0 or mm >= n_frames:
        continue
    idx = n0 - mm * HOP
    if 0 <= idx < N_FFT:
        aportes.append({"trama": mm, "indice_ventana": idx,
                        "w2": float(w[idx] ** 2)})
suma_w2 = sum(a["w2"] for a in aportes)

# --- cadena de Laplace para el primer formante
F1, B1 = 650.0, 80.0
w0 = 2 * np.pi * F1
b_analog = np.array([w0 ** 2])
a_analog = np.array([1.0, B1, w0 ** 2])
polos_s = np.roots(a_analog)
T = 1.0 / FS
z_pol = (1 + polos_s * T / 2) / (1 - polos_s * T / 2)
f_digital = abs(np.angle(z_pol[1])) / (2 * np.pi) * FS
tau_analog = 2.0 / B1
tau_digital = -T / np.log(np.abs(z_pol[1]))
b_d, a_d = resonator(FS, F1, B1)

caso = {
    "origen": origen,
    "parametros": {"fs": FS, "n_fft": N_FFT, "hop": HOP, "duracion_s": n / FS,
                   "n_muestras": int(n), "n_tramas": int(n_frames),
                   "resolucion_hz": bin_freq, "ventana_ms": 1000 * N_FFT / FS,
                   "salto_ms": 1000 * HOP / FS},
    "trama": {"indice": m_star, "inicio_s": m_star * HOP / FS,
              "fin_s": (m_star * HOP + N_FFT) / FS},
    "detalle_bins": detalle,
    "solapamiento": {"muestra": n0, "aportes": aportes, "suma_w2": suma_w2},
    "laplace": {
        "F1_hz": F1, "B_hz": B1, "w0_rad_s": float(w0), "w0_cuadrado": float(w0 ** 2),
        "polos_s": [[float(p.real), float(p.imag)] for p in polos_s],
        "polos_z": [[float(p.real), float(p.imag)] for p in z_pol],
        "modulo_z": float(np.abs(z_pol[1])), "angulo_z_rad": float(abs(np.angle(z_pol[1]))),
        "frecuencia_digital_hz": float(f_digital),
        "tau_analogico_ms": float(tau_analog * 1000), "tau_digital_ms": float(tau_digital * 1000),
        "b_digital": [float(v) for v in b_d], "a_digital": [float(v) for v in a_d],
    },
}

with open(os.path.join(ROOT, "results_caso.json"), "w", encoding="utf-8") as fh:
    json.dump(caso, fh, indent=2, ensure_ascii=False)

# --- figura: espectro de la trama elegida y ganancias aplicadas
fig, axs = plt.subplots(1, 2, figsize=(7.4, 2.7))
f = np.arange(X.shape[0]) * bin_freq
mag = 20 * np.log10(np.abs(X[:, m_star]) + 1e-12)
axs[0].plot(f / 1000, mag, color=COLORS["grey"], lw=1.0)
for name, k, fk in ks:
    axs[0].plot(fk / 1000, mag[k], "o", ms=4, color=COLORS["orange"])
    axs[0].annotate(name, (fk / 1000, mag[k]), textcoords="offset points",
                    xytext=(4, 4), fontsize=7)
axs[0].set_xlim(0, 4); axs[0].set_ylim(mag.max() - 60, mag.max() + 5)
axs[0].set_xlabel("frecuencia [kHz]"); axs[0].set_ylabel("|X| [dB]")
axs[0].set_title(f"Trama {m_star} (t = {m_star*HOP/FS:.2f} s)")

axs[1].plot(f / 1000, 20 * np.log10(G_ss[:, m_star] + 1e-6), color=COLORS["orange"], label="substraccion")
axs[1].plot(f / 1000, 20 * np.log10(G_w[:, m_star] + 1e-6), color=COLORS["blue"], label="Wiener")
axs[1].set_xlim(0, 4); axs[1].set_ylim(-60, 3)
axs[1].set_xlabel("frecuencia [kHz]"); axs[1].set_ylabel("ganancia [dB]")
axs[1].set_title("Ganancia aplicada en esa trama"); axs[1].legend()
fig.tight_layout()
fig.savefig(os.path.join(FIGS, "fig12_caso.png"), dpi=200)
plt.close(fig)

print(json.dumps({k: v for k, v in caso.items() if k != "detalle_bins"}, indent=2, ensure_ascii=False))
for d in detalle:
    print(json.dumps(d, indent=2, ensure_ascii=False))
