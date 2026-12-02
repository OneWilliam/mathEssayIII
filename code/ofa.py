"""
ofa.py - Nucleo reproducible del ensayo
"Transformada de Fourier y Transformada de Laplace en la reduccion de ruido
 y la separacion parcial de voces en senales de audio"

Todo el codigo es determinista (semillas fijas) y no depende de librerias
fuera de numpy/scipy/matplotlib. Pensado para leerse junto al documento.
"""

from __future__ import annotations

import numpy as np
from scipy import signal

EPS = 1e-12
FS = 16000


# --------------------------------------------------------------------------
# 1. Analisis tiempo-frecuencia (DFT -> STFT con ventana de Hann)
# --------------------------------------------------------------------------

def hann(n_fft: int) -> np.ndarray:
    """Ventana de Hann periodica (suma de cuadrados constante al 50% de salto)."""
    return 0.5 - 0.5 * np.cos(2.0 * np.pi * np.arange(n_fft) / n_fft)


def stft(x: np.ndarray, n_fft: int = 512, hop: int = 128) -> tuple[np.ndarray, np.ndarray]:
    """STFT con relleno de n_fft ceros a cada lado.

    El relleno hace que la suma de ventanas al cuadrado sea exactamente constante
    en toda la zona util (COLA estricta), de modo que la ISTFT reconstruye sin
    artefactos de borde. Sin el, los extremos se normalizan con sumas casi nulas
    y cualquier enmascaramiento se amplifica numericamente.

    X[f, t] = sum_m x[t*hop + m] * w[m] * exp(-j 2 pi f m / n_fft)
    """
    w = hann(n_fft)
    pad = n_fft
    xp = np.concatenate([np.zeros(pad), np.asarray(x, dtype=float), np.zeros(pad)])
    n_frames = 1 + (len(xp) - n_fft) // hop
    idx = np.arange(n_fft)[None, :] + hop * np.arange(n_frames)[:, None]
    frames = xp[idx] * w[None, :]
    X = np.fft.rfft(frames, n=n_fft, axis=1)
    return X.T, w


def istft(X: np.ndarray, hop: int = 128, w: np.ndarray | None = None,
          length: int | None = None) -> np.ndarray:
    """Sintesis WOLA (overlap-add ponderado): inversa exacta de stft.

    Recorta el relleno de n_fft muestras anadido en el analisis.
    """
    n_fft = 2 * (X.shape[0] - 1)
    if w is None:
        w = hann(n_fft)
    pad = n_fft
    frames = np.fft.irfft(X.T, n=n_fft, axis=1) * w[None, :]
    out = np.zeros(hop * (len(frames) - 1) + n_fft)
    wss = np.zeros_like(out)
    for i, fr in enumerate(frames):
        out[i * hop:i * hop + n_fft] += fr
        wss[i * hop:i * hop + n_fft] += w ** 2
    out = out / np.maximum(wss, 1e-10)
    if length is not None:
        return out[pad:pad + length]
    return out[pad:]


# --------------------------------------------------------------------------
# 2. Fuentes sinteticas: modelo fuente-filtro (el tracto vocal es un H(s))
# --------------------------------------------------------------------------

def resonator(fs: float, f_center: float, bandwidth: float) -> tuple[np.ndarray, np.ndarray]:
    """Resonador analogico de 2do orden y su version digital (bilineal).

    H(s) = w0^2 / (s^2 + B s + w0^2),  w0 = 2 pi f_center,  B = bandwidth
    """
    w0 = 2.0 * np.pi * f_center
    b = np.array([w0 ** 2])
    a = np.array([1.0, bandwidth, w0 ** 2])
    bd, ad = signal.bilinear(b, a, fs)
    return bd, ad


def synth_voice(fs: float = FS, dur: float = 3.0, f0_start: float = 120.0,
                f0_end: float = 135.0, formants=((700, 90), (1220, 110), (2600, 160)),
                seed: int = 0, syllables: int = 6) -> np.ndarray:
    """Voz sintetica: tren de pulsos gloticos -> cascada de resonadores (formantes).

    La envolvente silabica deja pausas, de modo que la estimacion de ruido
    tenga tramos sin voz (igual que en un sistema real con VAD).
    """
    rng = np.random.default_rng(seed)
    n = int(dur * fs)
    t = np.arange(n) / fs

    # F0 con contorno suave + microvariacion (jitter) -> no estacionariedad
    f0 = np.linspace(f0_start, f0_end, n) * (1.0 + 0.02 * np.sin(2 * np.pi * 4.5 * t))
    f0 *= 1.0 + 0.004 * rng.standard_normal(n).cumsum() / np.sqrt(n)
    phase = 2.0 * np.pi * np.cumsum(f0) / fs

    # Tren de impulsos gloticos
    src = np.zeros(n)
    pulses = np.where(np.diff(np.floor(phase / (2 * np.pi))) > 0)[0] + 1
    src[pulses] = 1.0
    # inclinacion espectral glotica (-12 dB/oct) y radiacion (+6 dB/oct)
    src = signal.lfilter([1.0], [1.0, -0.97], src)
    src = signal.lfilter([1.0, -0.95], [1.0], src)

    # Tracto vocal: cascada de resonadores
    y = src.copy()
    for fc, bw in formants:
        bd, ad = resonator(fs, fc, bw)
        y = signal.lfilter(bd, ad, y)

    # Envolvente silabica con pausas (~35% de silencio)
    env = np.zeros(n)
    seg = n // syllables
    for k in range(syllables):
        a0 = k * seg
        ln = int(seg * rng.uniform(0.55, 0.85))
        idx = a0 + np.arange(min(ln, n - a0))
        env[idx] = np.hanning(len(idx)) ** 0.6
    y *= env

    y /= (np.sqrt(np.mean(y ** 2)) + EPS)
    return y


def synth_noise(fs: float = FS, dur: float = 3.0, kind: str = "white",
                seed: int = 1) -> np.ndarray:
    """Ruido blanco, rosa (1/f) o tipo 'babble' (varias bandas moduladas)."""
    rng = np.random.default_rng(seed)
    n = int(dur * fs)
    if kind == "white":
        x = rng.standard_normal(n)
    elif kind == "pink":
        X = np.fft.rfft(rng.standard_normal(n))
        f = np.fft.rfftfreq(n, 1 / fs)
        X[1:] /= np.sqrt(f[1:])
        x = np.fft.irfft(X, n=n)
    elif kind == "babble":
        x = np.zeros(n)
        for k in range(6):
            b, a = signal.butter(4, [rng.uniform(200, 600), rng.uniform(1800, 3500)],
                                 btype="band", fs=fs)
            band = signal.lfilter(b, a, rng.standard_normal(n))
            mod = 1.0 + 0.7 * np.sin(2 * np.pi * rng.uniform(2, 6) * np.arange(n) / fs + rng.uniform(0, 6))
            x += band * mod
    else:
        raise ValueError(kind)
    x /= (np.sqrt(np.mean(x ** 2)) + EPS)
    return x


def mix_at_snr(s: np.ndarray, n: np.ndarray, snr_db: float) -> np.ndarray:
    """x = s + g n con g elegido para que SNR = snr_db."""
    ps = np.mean(s ** 2)
    pn = np.mean(n ** 2)
    g = np.sqrt(ps / (pn * 10 ** (snr_db / 10.0)))
    return s + g * n


# --------------------------------------------------------------------------
# 3. Reduccion de ruido
# --------------------------------------------------------------------------

def estimate_noise_psd(mag: np.ndarray, pct: float = 10.0) -> np.ndarray:
    """PSD de ruido por percentil de energia: promedio de los tramos mas silenciosos."""
    e = np.sum(mag ** 2, axis=0)
    thr = np.percentile(e, pct)
    sel = e <= thr
    if sel.sum() < 2:
        sel = np.argsort(e)[:max(2, len(e) // 20)]
    pn = np.mean(mag[:, sel] ** 2, axis=1, keepdims=True)
    return np.repeat(pn, mag.shape[1], axis=1)


def spectral_subtraction(mag: np.ndarray, pn: np.ndarray, alpha: float = 2.0,
                         beta: float = 0.02) -> np.ndarray:
    """Substraccion espectral con sobre-sustraccion alpha y piso beta.

    |S_hat| = sqrt(max(|Y|^2 - alpha |N|^2, beta |N|^2))
    En forma de ganancia: G = sqrt(max(1 - alpha/gamma, beta)),  gamma = |Y|^2/|N|^2
    """
    gamma = (mag ** 2) / (pn + EPS)
    G = np.sqrt(np.maximum(1.0 - alpha / (gamma + EPS), beta))
    return G


def wiener_mmse(mag: np.ndarray, pn: np.ndarray, alpha_dd: float = 0.98,
                xi_min: float = 10 ** (-25 / 10)) -> np.ndarray:
    """Filtro de Wiener en STFT con estimacion 'decision-directed' de la SNR a priori.

    G = xi/(1+xi),  xi_hat[t] = alpha_dd * G[t-1]^2 * gamma[t-1]
                              + (1-alpha_dd) * max(gamma[t]-1, 0)
    """
    F, T = mag.shape
    gamma = (mag ** 2) / (pn + EPS)
    G = np.ones((F, T))
    xi_prev = np.maximum(gamma[:, 0] - 1.0, xi_min)
    for t in range(T):
        xi = alpha_dd * (G[:, t - 1] ** 2) * gamma[:, t - 1] + (1 - alpha_dd) * np.maximum(
            gamma[:, t] - 1.0, 0.0) if t > 0 else xi_prev
        xi = np.maximum(xi, xi_min)
        G[:, t] = xi / (1.0 + xi)
    return G


def irm_mask(sources: list[np.ndarray], noise: np.ndarray | None = None) -> list[np.ndarray]:
    """Ideal Ratio Mask: M_i = |S_i|^2 / (sum_j |S_j|^2 + |N|^2).  Cota superior."""
    p = [np.abs(s) ** 2 for s in sources]
    den = sum(p)
    if noise is not None:
        den = den + np.abs(noise) ** 2
    return [pi / (den + EPS) for pi in p]


def ibm_mask(sources: list[np.ndarray], noise: np.ndarray | None = None) -> list[np.ndarray]:
    """Ideal Binary Mask: gana un solo indice por bin (0/1)."""
    p = [np.abs(s) ** 2 for s in sources]
    if noise is not None:
        p.append(np.abs(noise) ** 2)
    stack = np.stack(p, axis=0)
    win = np.argmax(stack, axis=0)
    masks = []
    for i in range(len(sources)):
        masks.append((win == i).astype(float))
    return masks


def nmf(V: np.ndarray, rank: int = 2, n_iter: int = 150, seed: int = 0):
    """NMF con divergencia de Kullback-Leibler y actualizaciones multiplicativas."""
    rng = np.random.default_rng(seed)
    F, T = V.shape
    W = rng.random((F, rank)) + 0.1
    H = rng.random((rank, T)) + 0.1
    for _ in range(n_iter):
        Vh = V / (W @ H + EPS)
        H *= (W.T @ Vh) / (W.sum(axis=0)[:, None] + EPS)
        W *= (Vh @ H.T) / (H.sum(axis=1)[None, :] + EPS)
    return W, H


def nmf_separate(Y: np.ndarray, rank: int = 2, n_iter: int = 150, seed: int = 0):
    """Separacion ciega: NMF sobre |Y| y enmascaramiento de Wiener por componente."""
    mag = np.abs(Y)
    W, H = nmf(mag, rank=rank, n_iter=n_iter, seed=seed)
    comps = []
    for k in range(rank):
        vk = np.outer(W[:, k], H[k, :])
        mask = vk / (np.sum([np.outer(W[:, j], H[j, :]) for j in range(rank)], axis=0) + EPS)
        comps.append(mask * Y)
    return comps, W, H, mag


# --------------------------------------------------------------------------
# 4. Metricas
# --------------------------------------------------------------------------

def si_sdr(est: np.ndarray, ref: np.ndarray) -> float:
    """Scale-Invariant SDR (Le Roux et al., 2019)."""
    est = est - est.mean()
    ref = ref - ref.mean()
    a = np.dot(est, ref) / (np.dot(ref, ref) + EPS)
    target = a * ref
    err = est - target
    return 10 * np.log10((np.sum(target ** 2) + EPS) / (np.sum(err ** 2) + EPS))


def bss_eval(ests: list[np.ndarray], refs: list[np.ndarray]) -> dict:
    """SDR / SIR / SAR por proyeccion de minimos cuadrados (estilo BSS-Eval)."""
    S = np.stack(refs, axis=1)          # (T, J)
    out = {"sdr": [], "sir": [], "sar": []}
    for e in ests:
        a, *_ = np.linalg.lstsq(S, e, rcond=None)
        j = int(np.argmax(np.abs(a)))
        s_t = a[j] * S[:, j]
        e_int = S @ a - s_t
        e_art = e - s_t - e_int
        out["sdr"].append(10 * np.log10(np.sum(s_t ** 2) / (np.sum((e_int + e_art) ** 2) + EPS) + EPS))
        out["sir"].append(10 * np.log10(np.sum(s_t ** 2) / (np.sum(e_int ** 2) + EPS) + EPS))
        out["sar"].append(10 * np.log10(np.sum((s_t + e_int) ** 2) / (np.sum(e_art ** 2) + EPS) + EPS))
    return {k: float(np.mean(v)) for k, v in out.items()}


def lsd(est_mag: np.ndarray, ref_mag: np.ndarray) -> float:
    """Distorsion log-espectral ponderada por energia de la referencia.

    LSD = mean_t sqrt( sum_f w_f (20 log10 |S_hat| - 20 log10 |S|)^2 ),
          w_f = |S_f|^2 / sum_f |S_f|^2

    Ponderar por energia evita el problema clasico de la LSD: en los bins donde
    la referencia es casi cero, el cociente en dB explota y domina la media.
    """
    # Escala optima global: separa la atenuacion (ganancia) de la distorsion de forma.
    a_opt = float(np.sum(est_mag * ref_mag) / (np.sum(ref_mag ** 2) + EPS))
    est_mag = est_mag * a_opt
    e = np.sum(ref_mag ** 2, axis=0)
    sel = e > np.percentile(e, 30)
    A = np.maximum(est_mag[:, sel], 1e-10)
    B = np.maximum(ref_mag[:, sel], 1e-10)
    d = 20 * np.log10(A) - 20 * np.log10(B)
    w = B ** 2 / (np.sum(B ** 2, axis=0, keepdims=True) + EPS)
    return float(np.mean(np.sqrt(np.sum(w * d ** 2, axis=0))))


def seg_snr(est: np.ndarray, ref: np.ndarray, fs: int = FS, frame: float = 0.02) -> float:
    """SNR segmental (20 ms), promediado en dB sobre tramas con voz."""
    L = int(frame * fs)
    n = min(len(est), len(ref)) // L
    vals = []
    for i in range(n):
        e = est[i * L:(i + 1) * L]
        r = ref[i * L:(i + 1) * L]
        pr = np.sum(r ** 2)
        if pr < 1e-6:
            continue
        vals.append(10 * np.log10(pr / (np.sum((e - r) ** 2) + EPS) + EPS))
    vals = np.clip(vals, -10, 35)
    return float(np.mean(vals))


# --------------------------------------------------------------------------
# 5. Laplace: prototipos analogicos y mapeo bilineal
# --------------------------------------------------------------------------

def bilinear_matrix(fs: float) -> np.ndarray:
    """Forma matricial del mapeo bilineal s = 2 fs (z-1)/(z+1) sobre la base de potencias."""
    return np.array([[2 * fs, -2 * fs], [1.0, 1.0]])


def analog_butter(order: int, fc: float):
    """Butterworth analogico normalizado: devuelve b, a en s."""
    return signal.butter(order, 2 * np.pi * fc, btype="low", analog=True)


def digital_butter(order: int, fc: float, fs: float = FS, method: str = "bilinear"):
    """Butterworth digital por transformada bilineal con pre-warping."""
    return signal.butter(order, fc, btype="low", fs=fs, analog=False)


def prewarp(fc: float, fs: float) -> float:
    """Frecuencia analogica equivalente para que fc caiga exacto tras el bilineal."""
    return 2.0 * fs * np.tan(np.pi * fc / fs)


def group_delay(b: np.ndarray, a: np.ndarray, w: np.ndarray) -> np.ndarray:
    _, ph = signal.freqz(b, a, worN=w)
    return -np.gradient(np.unwrap(np.angle(ph)), w)


# --------------------------------------------------------------------------
# 6. Utilidades de figura
# --------------------------------------------------------------------------

COLORS = {
    "blue": "#0072B2", "orange": "#D55E00", "green": "#009E73",
    "purple": "#CC79A7", "yellow": "#E69F00", "sky": "#56B4E9",
    "grey": "#666666",
}


def to_db(x: np.ndarray, floor: float = -100.0) -> np.ndarray:
    return np.maximum(20 * np.log10(np.abs(x) + EPS), floor)
