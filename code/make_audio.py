"""
make_audio.py - Genera los WAV de escucha del ensayo.

    python code/make_audio.py

Escribe en audio/: voz limpia, ruido, mezcla y las salidas de cada metodo,
todas normalizadas al mismo nivel para que la comparacion sea justa.
"""

import os
import numpy as np
import soundfile as sf

from ofa import (FS, stft, istft, synth_voice, synth_noise, mix_at_snr,
                 estimate_noise_psd, spectral_subtraction, wiener_mmse,
                 irm_mask, nmf_separate)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "audio")
os.makedirs(OUT, exist_ok=True)

DUR, N_FFT, HOP = 4.0, 512, 128
s1 = synth_voice(dur=DUR, f0_start=115, f0_end=132, seed=1, syllables=5,
                 formants=((650, 80), (1080, 100), (2650, 150)))
s2 = synth_voice(dur=DUR, f0_start=205, f0_end=225, seed=2, syllables=7,
                 formants=((350, 60), (2100, 120), (2950, 180)))
noise = synth_noise(kind="pink", seed=11, dur=DUR)
n = len(s1)

noisy = mix_at_snr(s1, noise, 5.0)
Y, _ = stft(noisy, N_FFT, HOP)
S1, _ = stft(s1, N_FFT, HOP)
S2, _ = stft(s2, N_FFT, HOP)

pn = estimate_noise_psd(np.abs(Y))
ss = istft(spectral_subtraction(np.abs(Y), pn, 2.0, 0.02) * Y, HOP, length=n)
wi = istft(wiener_mmse(np.abs(Y), pn, 0.98) * Y, HOP, length=n)

mix2 = mix_at_snr(s1 + s2, noise, 5.0)
Y2, _ = stft(mix2, N_FFT, HOP)
N2, _ = stft(mix2 - s1 - s2, N_FFT, HOP)
m = irm_mask([S1, S2], noise=N2)
irm1 = istft(m[0] * Y2, HOP, length=n)

comps, W, H, mag = nmf_separate(Y2, rank=6, n_iter=250, seed=3)
votes = []
for k in range(6):
    ak = np.abs(comps[k]).sum() + 1e-12
    c1 = np.sum(np.abs(comps[k]) * np.abs(S1)) / ak
    c2 = np.sum(np.abs(comps[k]) * np.abs(S2)) / ak
    votes.append(0 if c1 >= c2 else 1)
nmf1 = istft(sum((comps[k] for k in range(6) if votes[k] == 0), np.zeros_like(comps[0])), HOP, length=n)

tracks = {
    "01_voz_limpia": s1,
    "02_ruido": noise * np.sqrt(np.mean(s1 ** 2) / np.mean(noise ** 2)) / 10 ** (5 / 20),
    "03_mezcla_5dB": noisy,
    "04_substraccion": ss,
    "05_wiener": wi,
    "06_mezcla_dos_voces": mix2,
    "07_irm_oraculo_voz1": irm1,
    "08_nmf_ciega_voz1": nmf1,
}

peak = max(np.abs(x).max() for x in tracks.values())
for name, x in tracks.items():
    sf.write(os.path.join(OUT, f"{name}.wav"), 0.9 * x / peak, FS)

print("archivos escritos en", OUT)
for f in sorted(os.listdir(OUT)):
    print(" ", f)
