"""
experiments.py - Genera TODAS las figuras y TODOS los numeros citados en el ensayo.

Uso:
    python code/experiments.py
Salidas:
    figures/*.png   (figuras del documento)
    results.json    (tabla de resultados citada en el texto)
"""

from __future__ import annotations

import json
import os
import itertools

import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter

from ofa import (FS, stft, istft, synth_voice, synth_noise, mix_at_snr, estimate_noise_psd,
                 spectral_subtraction, wiener_mmse, irm_mask, ibm_mask, nmf_separate,
                 si_sdr, bss_eval, lsd, seg_snr, analog_butter, digital_butter,
                 prewarp, group_delay, to_db, COLORS, EPS)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
FIGS = os.path.join(ROOT, "figures")
os.makedirs(FIGS, exist_ok=True)

plt.rcParams.update({
    "figure.dpi": 200, "savefig.dpi": 200, "font.size": 9,
    "axes.titlesize": 9.5, "axes.labelsize": 9, "legend.fontsize": 8,
    "axes.spines.top": False, "axes.spines.right": False,
    "axes.grid": True, "grid.alpha": 0.25, "grid.linewidth": 0.5,
    "figure.constrained_layout.use": True,
})

N_FFT, HOP = 512, 128
DUR = 4.0
R = {}  # resultados


def spec(ax, X, fs=FS, title="", vmin=-80, vmax=0, cmap="magma"):
    D = to_db(X)
    D = D - D.max()
    t = np.arange(X.shape[1]) * HOP / fs
    f = np.arange(X.shape[0]) * fs / (2 * (X.shape[0] - 1)) / 1000.0
    im = ax.pcolormesh(t, f, np.maximum(D, vmin), vmin=vmin, vmax=vmax,
                       cmap=cmap, shading="auto", rasterized=True)
    ax.set_title(title)
    ax.set_xlabel("tiempo [s]")
    ax.set_ylabel("frecuencia [kHz]")
    ax.grid(False)
    return im


# ==========================================================================
# 0. Fuentes: dos "voces" con formantes distintos + ruido + mezcla
# ==========================================================================
s1 = synth_voice(dur=DUR, f0_start=115, f0_end=132, seed=1, syllables=5,
                 formants=((650, 80), (1080, 100), (2650, 150)))
s2 = synth_voice(dur=DUR, f0_start=205, f0_end=225, seed=2, syllables=7,
                 formants=((350, 60), (2100, 120), (2950, 180)))
n_pink = synth_noise(kind="pink", seed=11, dur=DUR)
n_babble = synth_noise(kind="babble", seed=12, dur=DUR)

n = len(s1)
SNR_IN = 5.0
noisy = mix_at_snr(s1, n_pink, SNR_IN)
mixture2 = mix_at_snr(s1 + s2, n_pink, 5.0)

S1, _ = stft(s1, N_FFT, HOP)
S2, _ = stft(s2, N_FFT, HOP)
Nn, _ = stft(noisy - s1, N_FFT, HOP)
Y, _ = stft(noisy, N_FFT, HOP)
Y2, _ = stft(mixture2, N_FFT, HOP)
# ruido REAL de la mezcla de dos voces (antes se usaba por error el de la mezcla de una sola)
N2, _ = stft(mixture2 - s1 - s2, N_FFT, HOP)

# --- test de reconstruccion perfecta
xr = istft(Y, HOP, length=len(noisy))
R["reconstruccion"] = {
    "error_max_abs": float(np.max(np.abs(xr - noisy))),
    "error_rms_relativo_db": float(10 * np.log10(np.mean((xr - noisy) ** 2) / np.mean(noisy ** 2))),
}

# ==========================================================================
# 1. Figura: mezcla en tiempo y tiempo-frecuencia
# ==========================================================================
fig, axs = plt.subplots(2, 1, figsize=(7.0, 3.9), height_ratios=[1, 1.5])
t = np.arange(n) / FS
axs[0].plot(t, s1, lw=0.5, color=COLORS["green"], label="voz 1 (limpia)")
axs[0].plot(t, noisy, lw=0.5, color=COLORS["grey"], alpha=0.7, label="mezcla (SNR 5 dB)")
axs[0].set_xlabel("tiempo [s]"); axs[0].set_ylabel("amplitud"); axs[0].legend(loc="upper right", ncol=2)
axs[0].set_title("Dominio del tiempo")
spec(axs[1], Y, title="Dominio tiempo-frecuencia: |STFT| de la mezcla (dB)")
fig.savefig(os.path.join(FIGS, "fig01_mezcla.png"))
plt.close(fig)

# ==========================================================================
# 2. Figura: las dos fuentes por separado (lo que hay que resolver)
# ==========================================================================
fig, axs = plt.subplots(1, 3, figsize=(7.2, 2.4))
spec(axs[0], S1, title="voz 1")
spec(axs[1], S2, title="voz 2")
spec(axs[2], Y2, title="mezcla + ruido")
for a in axs[1:]:
    a.set_ylabel("")
fig.savefig(os.path.join(FIGS, "fig02_fuentes.png"))
plt.close(fig)

# ==========================================================================
# 3. Reduccion de ruido: barrido de SNR
# ==========================================================================
PN_hat = estimate_noise_psd(np.abs(Y), pct=10)
G_ss = spectral_subtraction(np.abs(Y), PN_hat, alpha=2.0, beta=0.02)
G_w = wiener_mmse(np.abs(Y), PN_hat, alpha_dd=0.98)
ss_sig = istft(G_ss * Y, HOP, length=n)
wi_sig = istft(G_w * Y, HOP, length=n)

# ganancia "oraculo" del filtro de Wiener con la SNR real
G_or = np.abs(S1) ** 2 / (np.abs(S1) ** 2 + np.abs(Nn) ** 2 + 1e-12)
or_sig = istft(G_or * Y, HOP, length=n)

fr = np.arange(Y.shape[1])
snr_grid = [0, 5, 10, 15, 20]
sweep = {"snr_in": snr_grid, "noisy": [], "ss": [], "wiener": [], "oracle": [],
         "lsd_noisy": [], "lsd_ss": [], "lsd_wiener": []}
for snr in snr_grid:
    x = mix_at_snr(s1, n_pink, snr)
    X, _ = stft(x, N_FFT, HOP)
    pn = estimate_noise_psd(np.abs(X), pct=10)
    y_ss = istft(spectral_subtraction(np.abs(X), pn, 2.0, 0.02) * X, HOP, length=n)
    y_w = istft(wiener_mmse(np.abs(X), pn, 0.98) * X, HOP, length=n)
    sweep["noisy"].append(si_sdr(x, s1))
    sweep["ss"].append(si_sdr(y_ss, s1))
    sweep["wiener"].append(si_sdr(y_w, s1))
    sweep["oracle"].append(si_sdr(istft(np.abs(S1) ** 2 / (np.abs(S1) ** 2 + np.abs(stft(x - s1, N_FFT, HOP)[0]) ** 2 + 1e-12) * X, HOP, length=n), s1))
    sweep["lsd_noisy"].append(lsd(np.abs(X), np.abs(S1)))
    sweep["lsd_ss"].append(lsd(np.abs(stft(y_ss, N_FFT, HOP)[0]), np.abs(S1)))
    sweep["lsd_wiener"].append(lsd(np.abs(stft(y_w, N_FFT, HOP)[0]), np.abs(S1)))
R["barrido_snr"] = sweep
R["punto_5db"] = {
    "si_sdr_mezcla": si_sdr(noisy, s1),
    "si_sdr_substraccion": si_sdr(ss_sig, s1),
    "si_sdr_wiener": si_sdr(wi_sig, s1),
    "si_sdr_oraculo": si_sdr(or_sig, s1),
    "seg_snr_mezcla": seg_snr(noisy, s1),
    "seg_snr_substraccion": seg_snr(ss_sig, s1),
    "seg_snr_wiener": seg_snr(wi_sig, s1),
    "lsd_mezcla": lsd(np.abs(Y), np.abs(S1)),
    "lsd_substraccion": lsd(np.abs(stft(ss_sig, N_FFT, HOP)[0]), np.abs(S1)),
    "lsd_wiener": lsd(np.abs(stft(wi_sig, N_FFT, HOP)[0]), np.abs(S1)),
}

# tabla por tipo de ruido a 5 dB
by_noise = {}
for kind, seed in [("white", 21), ("pink", 11), ("babble", 12)]:
    nz = synth_noise(kind=kind, seed=seed, dur=DUR)
    x = mix_at_snr(s1, nz, 5.0)
    X, _ = stft(x, N_FFT, HOP)
    pn = estimate_noise_psd(np.abs(X))
    a = istft(spectral_subtraction(np.abs(X), pn, 2.0, 0.02) * X, HOP, length=n)
    b = istft(wiener_mmse(np.abs(X), pn, 0.98) * X, HOP, length=n)
    by_noise[kind] = {
        "si_sdr_substraccion": si_sdr(a, s1),
        "si_sdr_wiener": si_sdr(b, s1),
    }
R["por_tipo_ruido"] = by_noise

# figura denoise
fig, axs = plt.subplots(2, 2, figsize=(7.2, 4.4), sharex=True, sharey=True)
spec(axs[0, 0], Y, title=f"mezcla (SNR {SNR_IN:.0f} dB)")
spec(axs[0, 1], G_ss * Y, title=f"substraccion espectral  SI-SDR {si_sdr(ss_sig, s1):.1f} dB")
spec(axs[1, 0], G_w * Y, title=f"Wiener MMSE  SI-SDR {si_sdr(wi_sig, s1):.1f} dB")
spec(axs[1, 1], S1, title="voz limpia (referencia)")
for a in axs[:, 1]:
    a.set_ylabel("")
for a in axs[0, :]:
    a.set_xlabel("")
fig.savefig(os.path.join(FIGS, "fig03_denoise.png"))
plt.close(fig)

# figura waveform
fig, ax = plt.subplots(figsize=(7.0, 2.2))
sl = slice(int(0.8 * FS), int(1.6 * FS))
ax.plot(t[sl], noisy[sl], lw=0.6, color=COLORS["grey"], label="mezcla")
ax.plot(t[sl], ss_sig[sl], lw=0.7, color=COLORS["orange"], alpha=0.9, label="substraccion")
ax.plot(t[sl], wi_sig[sl], lw=0.7, color=COLORS["blue"], alpha=0.9, label="Wiener")
ax.plot(t[sl], s1[sl], lw=0.7, color=COLORS["green"], alpha=0.9, label="limpia")
ax.set_xlabel("tiempo [s]"); ax.set_ylabel("amplitud"); ax.legend(ncol=4, loc="lower center")
ax.set_title("Forma de onda (detalle 0.8-1.6 s)")
fig.savefig(os.path.join(FIGS, "fig04_forma_onda.png"))
plt.close(fig)

# ==========================================================================
# 4. Curvas de ganancia G(gamma)
# ==========================================================================
g = np.logspace(-2, 3, 400)
G_ss_c = np.sqrt(np.maximum(1 - 2.0 / g, 0.02))
G_w_c = (g - 1) / g
G_w_c = np.maximum(G_w_c, 10 ** (-25 / 10) / (1 + 10 ** (-25 / 10)))
xi_c = np.maximum(g - 1, 0)
G_or_c = xi_c / (1 + xi_c)
fig, ax = plt.subplots(figsize=(4.6, 3.0))
ax.semilogx(g, 10 * np.log10(G_ss_c + 1e-9), color=COLORS["orange"], label=r"substraccion ($\alpha=2,\ \beta=0.02$)")
ax.semilogx(g, 10 * np.log10(G_w_c + 1e-9), color=COLORS["blue"], label=r"Wiener $\xi/(1+\xi)$")
ax.semilogx(g, 10 * np.log10(G_or_c + 1e-9), "--", color=COLORS["grey"], label=r"oraculo $\xi=\gamma-1$")
ax.axhline(0, color="k", lw=0.6)
ax.set_xlabel(r"SNR instantanea $\gamma=|Y|^2/|N|^2$")
ax.set_ylabel("ganancia [dB]")
ax.set_title("Regla de ganancia de cada estimador")
ax.legend(loc="lower right")
fig.savefig(os.path.join(FIGS, "fig05_ganancias.png"))
plt.close(fig)

# ==========================================================================
# 5. Barrido SNR
# ==========================================================================
fig, axs = plt.subplots(1, 2, figsize=(7.2, 2.9))
axs[0].plot(sweep["snr_in"], sweep["noisy"], "o-", color=COLORS["grey"], label="sin procesar")
axs[0].plot(sweep["snr_in"], sweep["ss"], "s-", color=COLORS["orange"], label="substraccion")
axs[0].plot(sweep["snr_in"], sweep["wiener"], "^-", color=COLORS["blue"], label="Wiener")
axs[0].plot(sweep["snr_in"], sweep["oracle"], ":", color=COLORS["green"], label="oraculo")
axs[0].set_xlabel("SNR de entrada [dB]"); axs[0].set_ylabel("SI-SDR [dB]")
axs[0].set_title("Calidad de la senal estimada"); axs[0].legend()
axs[1].plot(sweep["snr_in"], sweep["lsd_noisy"], "o-", color=COLORS["grey"], label="sin procesar")
axs[1].plot(sweep["snr_in"], sweep["lsd_ss"], "s-", color=COLORS["orange"], label="substraccion")
axs[1].plot(sweep["snr_in"], sweep["lsd_wiener"], "^-", color=COLORS["blue"], label="Wiener")
axs[1].set_xlabel("SNR de entrada [dB]"); axs[1].set_ylabel("LSD [dB] (menor es mejor)")
axs[1].set_title("Distorsion log-espectral"); axs[1].legend()
fig.savefig(os.path.join(FIGS, "fig06_barrido.png"))
plt.close(fig)

# ==========================================================================
# 6. Malla alpha / beta
# ==========================================================================
alphas = [1.0, 1.5, 2.0, 2.5, 3.0]
betas = [0.005, 0.01, 0.02, 0.05, 0.1]
M = np.zeros((len(betas), len(alphas)))
for i, b in enumerate(betas):
    for j, a in enumerate(alphas):
        y = istft(spectral_subtraction(np.abs(Y), PN_hat, a, b) * Y, HOP, length=n)
        M[i, j] = si_sdr(y, s1)
R["malla_alpha_beta"] = {"alpha": alphas, "beta": betas, "si_sdr": M.round(3).tolist(),
                         "mejor_alpha": alphas[int(np.unravel_index(M.argmax(), M.shape)[1])],
                         "mejor_beta": betas[int(np.unravel_index(M.argmax(), M.shape)[0])],
                         "mejor_si_sdr": float(M.max())}
fig, ax = plt.subplots(figsize=(4.6, 3.2))
im = ax.imshow(M, origin="lower", cmap="viridis", aspect="auto")
ax.set_xticks(range(len(alphas)), [str(a) for a in alphas])
ax.set_yticks(range(len(betas)), [str(b) for b in betas])
ax.set_xlabel(r"sobre-sustraccion $\alpha$"); ax.set_ylabel(r"piso espectral $\beta$")
ax.set_title("SI-SDR [dB] de la substraccion espectral")
for i in range(len(betas)):
    for j in range(len(alphas)):
        ax.text(j, i, f"{M[i, j]:.1f}", ha="center", va="center",
                color="w" if M[i, j] < M.max() - 1.5 else "k", fontsize=7)
ax.grid(False)
fig.colorbar(im, ax=ax, shrink=0.85, label="dB")
fig.savefig(os.path.join(FIGS, "fig07_malla.png"))
plt.close(fig)

# ==========================================================================
# 7. Separacion de dos voces: oraculo vs NMF ciega
# ==========================================================================
RANK = 6
comps, W, H, magY = nmf_separate(Y2, rank=RANK, n_iter=250, seed=3)

# Agrupamiento de componentes: cada base se asigna a la fuente con la que mas
# correlaciona. Se etiqueta como "oraculo" porque usa las fuentes verdaderas;
# resolver esta asignacion a ciegas es el problema de permutacion.
votes = []
for k in range(RANK):
    ak = np.abs(comps[k]).sum() + 1e-12
    c1 = np.sum(np.abs(comps[k]) * np.abs(S1)) / ak
    c2 = np.sum(np.abs(comps[k]) * np.abs(S2)) / ak
    votes.append(0 if c1 >= c2 else 1)
est_nmf = [sum((comps[k] for k in range(RANK) if votes[k] == j), np.zeros_like(comps[0]))
           for j in (0, 1)]
est_nmf = [istft(x, HOP, length=n) for x in est_nmf]

m_irm = irm_mask([S1, S2], noise=N2)
m_ibm = ibm_mask([S1, S2], noise=N2)
est_irm = [istft(m * Y2, HOP, length=n) for m in m_irm]
est_ibm = [istft(m * Y2, HOP, length=n) for m in m_ibm]

refs = [s1, s2]
R["separacion"] = {
    "rank_nmf": RANK,
    "componentes_por_fuente": [int(votes.count(0)), int(votes.count(1))],
    "si_sdr_mezcla": [si_sdr(mixture2, s1), si_sdr(mixture2, s2)],
    "irm": [si_sdr(e, r) for e, r in zip(est_irm, refs)],
    "ibm": [si_sdr(e, r) for e, r in zip(est_ibm, refs)],
    "nmf": [si_sdr(e, r) for e, r in zip(est_nmf, refs)],
    "bss_irm": bss_eval(est_irm, refs),
    "bss_nmf": bss_eval(est_nmf, refs),
}
R["separacion"]["media"] = {
    k: float(np.mean(R["separacion"][k])) for k in ("si_sdr_mezcla", "irm", "ibm", "nmf")
}

fig, axs = plt.subplots(2, 2, figsize=(7.2, 4.4), sharex=True, sharey=True)
spec(axs[0, 0], Y2, title="mezcla de las dos voces + ruido")
spec(axs[0, 1], m_irm[0] * Y2, title=f"IRM oraculo, voz 1 ({R['separacion']['irm'][0]:.1f} dB SI-SDR)")
spec(axs[1, 0], stft(est_nmf[0], N_FFT, HOP)[0], title=f"NMF ciega, voz 1 ({R['separacion']['nmf'][0]:.1f} dB SI-SDR)")
spec(axs[1, 1], S1, title="voz 1 verdadera")
for a in axs[:, 1]:
    a.set_ylabel("")
for a in axs[0, :]:
    a.set_xlabel("")
fig.savefig(os.path.join(FIGS, "fig08_separacion.png"))
plt.close(fig)

# ==========================================================================
# 8. Laplace: prototipo analogico -> filtro digital (bilineal)
# ==========================================================================
import scipy.signal as sg

ORDER, FC = 4, 3400.0
ba_a = analog_butter(ORDER, FC)                    # H(s) analogico
ba_np = sg.bilinear(ba_a[0], ba_a[1], FS)          # bilineal SIN prewarp
w_pre = prewarp(FC, FS)                            # rad/s equivalente
ba_a2 = analog_butter(ORDER, w_pre / (2 * np.pi))
ba_dw = sg.bilinear(ba_a2[0], ba_a2[1], FS)        # bilineal CON prewarp
ba_d = digital_butter(ORDER, FC, FS)               # via scipy (prewarp interno)

w = np.linspace(1e-4, np.pi, 6000)
f = w / (2 * np.pi) * FS
H_a = sg.freqs(ba_a[0], ba_a[1], worN=w * FS)[1]
H_np = sg.freqz(ba_np[0], ba_np[1], worN=w)[1]
H_dw = sg.freqz(ba_dw[0], ba_dw[1], worN=w)[1]
H_d = sg.freqz(ba_d[0], ba_d[1], worN=w)[1]

mag = lambda H: 20 * np.log10(np.abs(H) + 1e-12)
i3_np = int(np.argmin(np.abs(mag(H_np) + 3.0103)))
i3_dw = int(np.argmin(np.abs(mag(H_dw) + 3.0103)))
f3_np, f3_dw = float(f[i3_np]), float(f[i3_dw])

gd_d = -np.gradient(np.unwrap(np.angle(H_dw)), w) / FS * 1000
gd_a = -np.gradient(np.unwrap(np.angle(H_a)), w * FS) * 1000

fig, axs = plt.subplots(1, 3, figsize=(7.4, 2.5))
axs[0].semilogx(f[1:], mag(H_a)[1:], color=COLORS["grey"], lw=1.6, label="analogico $|H(s)|$")
axs[0].semilogx(f[1:], mag(H_np)[1:], "--", color=COLORS["green"], label="bilineal sin prewarp")
axs[0].semilogx(f[1:], mag(H_dw)[1:], ":", color=COLORS["orange"], lw=2, label="bilineal con prewarp")
axs[0].axhline(-3.0103, color="k", lw=0.6, ls="-.")
axs[0].axvline(FC, color="k", lw=0.6, ls=":")
axs[0].axvline(f3_np, color=COLORS["green"], lw=0.6, ls="--")
axs[0].set_xlim(100, FS / 2); axs[0].set_ylim(-40, 3)
axs[0].set_xlabel("frecuencia [Hz]"); axs[0].set_ylabel("magnitud [dB]")
axs[0].set_title("Magnitud"); axs[0].legend(loc="lower left", fontsize=6.5)

axs[1].semilogx(f[1:], np.unwrap(np.angle(H_dw))[1:] * 180 / np.pi, color=COLORS["blue"])
axs[1].semilogx(f[1:], np.unwrap(np.angle(H_a))[1:] * 180 / np.pi, "--", color=COLORS["grey"])
axs[1].set_xlim(100, FS / 2); axs[1].set_xlabel("frecuencia [Hz]")
axs[1].set_ylabel("fase [grados]"); axs[1].set_title("Fase")

axs[2].semilogx(f[1:], gd_d[1:], color=COLORS["blue"], label="digital")
sel = f < 5000
axs[2].semilogx(f[sel], gd_a[sel], "--", color=COLORS["grey"], label="analogico")
axs[2].set_xlim(100, FS / 2); axs[2].set_ylim(-0.2, 3.0)
axs[2].set_xlabel("frecuencia [Hz]"); axs[2].set_ylabel("retardo de grupo [ms]")
axs[2].set_title("Retardo de grupo"); axs[2].legend(fontsize=7)
fig.savefig(os.path.join(FIGS, "fig09_laplace_filtro.png"))
plt.close(fig)

# plano s y plano z
poles_a = np.roots(ba_a[1])
poles_d = np.roots(ba_dw[1])
fig, axs = plt.subplots(1, 2, figsize=(6.4, 2.7))
th = np.linspace(0, 2 * np.pi, 400)
axs[0].scatter(poles_a.real / 1e3, poles_a.imag / 1e3, marker="x", color=COLORS["orange"], s=36)
axs[0].axhline(0, color="k", lw=0.5); axs[0].axvline(0, color="k", lw=0.5)
axs[0].set_xlabel(r"$\sigma/10^3$ [rad/s]"); axs[0].set_ylabel(r"$j\omega/10^3$ [rad/s]")
axs[0].set_title("Plano $s$: polos analiticos")
axs[0].set_aspect("equal")
axs[1].scatter(poles_d.real, poles_d.imag, marker="x", color=COLORS["blue"], s=36)
axs[1].plot(np.cos(th), np.sin(th), color="k", lw=0.6, ls=":")
axs[1].axhline(0, color="k", lw=0.5); axs[1].axvline(0, color="k", lw=0.5)
axs[1].set_xlabel(r"$\mathrm{Re}\{z\}$"); axs[1].set_ylabel(r"$\mathrm{Im}\{z\}$")
axs[1].set_title("Plano $z$: polos digitales")
axs[1].set_aspect("equal")
fig.savefig(os.path.join(FIGS, "fig10_polos.png"))
plt.close(fig)

R["filtro"] = {
    "orden": ORDER, "fc_hz": FC, "fs": FS,
    "polos_analogicos": [[float(p.real), float(p.imag)] for p in poles_a],
    "polos_digitales": [[float(p.real), float(p.imag)] for p in poles_d],
    "fc_prewarped_hz": float(w_pre / (2 * np.pi)),
    "magnitud_fc_sin_prewarp_db": float(mag(H_np)[i3_dw] if False else sg.freqz(ba_np[0], ba_np[1], worN=np.array([2 * np.pi * FC / FS]))[1][0].real * 0 + mag(sg.freqz(ba_np[0], ba_np[1], worN=np.array([2 * np.pi * FC / FS]))[1])[0]),
    "magnitud_fc_con_prewarp_db": float(mag(sg.freqz(ba_dw[0], ba_dw[1], worN=np.array([2 * np.pi * FC / FS]))[1])[0]),
    "fc3db_sin_prewarp_hz": f3_np,
    "fc3db_con_prewarp_hz": f3_dw,
}

# ==========================================================================
# 9. Tracto vocal como sistema analogico (resonancias)
# ==========================================================================
fig, ax = plt.subplots(figsize=(4.8, 2.6))
for k, (fc, bw) in enumerate([(650, 80), (1080, 100), (2650, 150)]):
    from ofa import resonator
    bd, ad = resonator(FS, fc, bw)
    _, h = sg.freqz(bd, ad, worN=np.linspace(0, np.pi, 2000))
    ax.plot(np.linspace(0, FS / 2, 2000) / 1000, 20 * np.log10(np.abs(h) + 1e-9),
            color=[COLORS["blue"], COLORS["orange"], COLORS["green"]][k],
            label=f"F{k+1} = {fc} Hz, B = {bw} Hz")
ax.set_xlim(0.1, 4); ax.set_ylim(-45, 32)
ax.set_xlabel("frecuencia [kHz]"); ax.set_ylabel("magnitud [dB]")
ax.set_title("Resonadores del tracto vocal (un $H(s)$ por formante)")
ax.legend(fontsize=6.5, loc="upper right")
fig.savefig(os.path.join(FIGS, "fig11_tracto.png"))
plt.close(fig)

# ==========================================================================
# 10. Validaciones numericas (lo que hace creible todo lo anterior)
# ==========================================================================
from ofa import hann as _hann

# (a) Parseval: energia en tiempo == energia en frecuencia (STFT con ventana)
Xc, wc = stft(s1, N_FFT, HOP)
pad = N_FFT
xp = np.concatenate([np.zeros(pad), s1, np.zeros(pad)])
nf = 1 + (len(xp) - N_FFT) // HOP
idx = np.arange(N_FFT)[None, :] + HOP * np.arange(nf)[:, None]
energia_t = np.sum((xp[idx] * wc) ** 2)
# suma de |X|^2 sobre bins positivos (sin doble conteo), normalizada por N
energia_f = (np.sum(np.abs(Xc[0]) ** 2) + 2 * np.sum(np.abs(Xc[1:-1]) ** 2)
             + np.sum(np.abs(Xc[-1]) ** 2)) / N_FFT
val_parseval = float(abs(energia_t - energia_f) / energia_t)

# (b) COLA: la suma de w^2 al 75% de solape debe ser constante
wss = np.zeros(4096)
for i in range(16):
    wss[i * HOP:i * HOP + N_FFT] += wc ** 2
interior = wss[N_FFT:3 * N_FFT]
val_cola = float(np.max(np.abs(interior - interior.mean())) / interior.mean())

# (c) NMF: la divergencia KL debe decrecer de forma monotona
def kl(V, W, H):
    Vh = W @ H + EPS
    return float(np.sum(V * np.log((V + EPS) / Vh) - V + Vh))
Wk, Hk = W.copy(), H.copy()
kls = []
rng = np.random.default_rng(0)
for it in range(1, 201):
    Vh = magY / (Wk @ Hk + EPS)
    Hk *= (Wk.T @ Vh) / (Wk.sum(axis=0)[:, None] + EPS)
    Wk *= (Vh @ Hk.T) / (Hk.sum(axis=1)[None, :] + EPS)
    if it in (1, 5, 25, 100, 200):
        kls.append([it, kl(magY, Wk, Hk)])
val_kl_monotona = bool(all(kls[i][1] >= kls[i + 1][1] - 1e-6 for i in range(len(kls) - 1)))

# (d) filtro: -3 dB exacto en fc tras prewarping
import scipy.signal as sg2
h_fc = sg2.freqz(ba_d[0], ba_d[1], worN=np.array([2 * np.pi * FC / FS]))[1][0]
h_fc_w = sg2.freqz(ba_dw[0], ba_dw[1], worN=np.array([2 * np.pi * FC / FS]))[1][0]

R["validaciones"] = {
    "reconstruccion_max_abs": R["reconstruccion"]["error_max_abs"],
    "parseval_error_relativo": val_parseval,
    "cola_desviacion_relativa": val_cola,
    "nmf_kl": kls,
    "nmf_kl_monotona": val_kl_monotona,
    "fc3db_sin_prewarp_hz": f3_np,
    "fc3db_con_prewarp_hz": f3_dw,
    "magnitud_fc_con_prewarp_db": float(20 * np.log10(abs(h_fc_w))),
    "retardo_grupo_dc_ms": float(gd_d[0]),
    "retardo_grupo_1khz_ms": float(np.interp(1000.0, f, gd_d)),
}

# ==========================================================================
# Guardar resultados
# ==========================================================================
with open(os.path.join(ROOT, "results.json"), "w", encoding="utf-8") as f:
    json.dump(R, f, indent=2, ensure_ascii=False)

print(json.dumps(R, indent=2, ensure_ascii=False)[:4000])
print("\nFiguras:", sorted(os.listdir(FIGS)))
