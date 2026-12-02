"""
verify_transforms.py - Verifica numericamente los pares de transformadas
resueltos en el Anexo B del documento.

Para cada par se compara la formula analitica con una integracion numerica
(scipy.integrate.quad) o con una simulacion temporal (scipy.signal.lti).

    python code/verify_transforms.py

Escribe results_transformadas.json con los errores medidos.
"""

import json
import os
import numpy as np
from scipy.integrate import quad
from scipy import signal

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

T_PULSE = 2e-3
A_EXP = 800.0
A_GAUSS = 0.5


# ---------------------------------------------------------------- Fourier
def cquad(f, a, b):
    """Integral compleja por cuadratura adaptativa."""
    re = quad(lambda t: f(t).real, a, b, limit=400)[0]
    im = quad(lambda t: f(t).imag, a, b, limit=400)[0]
    return re + 1j * im


def f_rect(t):
    return 1.0 if abs(t) <= T_PULSE / 2 else 0.0


def X_rect(w):
    return T_PULSE * np.sinc(w * T_PULSE / (2 * np.pi))


def f_exp(t):
    return np.exp(-A_EXP * t) if t >= 0 else 0.0


def X_exp(w):
    return 1.0 / (A_EXP + 1j * w)


def f_gauss(t):
    return np.exp(-A_GAUSS * t ** 2)


def X_gauss(w):
    return np.sqrt(np.pi / A_GAUSS) * np.exp(-w ** 2 / (4 * A_GAUSS))


def f_damped(t):
    return np.exp(-A_EXP * t) * np.cos(2 * np.pi * 500 * t) if t >= 0 else 0.0


def X_damped(w):
    a, w0 = A_EXP, 2 * np.pi * 500
    return (a + 1j * w) / ((a + 1j * w) ** 2 + w0 ** 2)


FOURIER = [
    ("Pulso rectangular", f_rect, X_rect, -T_PULSE, T_PULSE, [0.0, 500.0, 1500.0, 4000.0]),
    ("Exponencial causal", f_exp, X_exp, 0.0, np.inf, [0.0, 500.0, 2000.0, 8000.0]),
    ("Gaussiana", f_gauss, X_gauss, -8.0, 8.0, [0.0, 0.5, 1.0, 2.0]),
    ("Seno amortiguado", f_damped, X_damped, 0.0, np.inf, [0.0, 3141.6, 4000.0]),
]

fourier = []
for name, f, Xa, a, b, ws in FOURIER:
    errs = []
    for w in ws:
        num = cquad(lambda t, w=w: f(t) * np.exp(-1j * w * t), a, b)
        ana = Xa(w)
        errs.append(abs(num - ana) / max(abs(ana), 1e-12))
    fourier.append({"caso": name, "error_rel_max": float(max(errs)),
                    "puntos": len(ws)})

# Parseval sobre el pulso: energia en tiempo vs en frecuencia
e_t = T_PULSE
e_f = quad(lambda w: abs(X_rect(w)) ** 2, -np.inf, np.inf, limit=400)[0] / (2 * np.pi)
parseval = abs(e_t - e_f) / e_t

# ---------------------------------------------------------------- Laplace
def lquad(f, s, b=np.inf):
    re = quad(lambda t: (f(t) * np.exp(-s * t)).real, 0, b, limit=400)[0]
    im = quad(lambda t: (f(t) * np.exp(-s * t)).imag, 0, b, limit=400)[0]
    return re + 1j * im


LAPLACE = [
    ("Escalon u(t)", lambda t: 1.0, lambda s: 1 / s, 2 + 1j, np.inf),
    ("Exponencial e^{-at}", lambda t: np.exp(-500 * t), lambda s: 1 / (s + 500), 200 + 300j, np.inf),
    ("Rampa t u(t)", lambda t: t, lambda s: 1 / s ** 2, 3 + 2j, np.inf),
    ("Seno amortiguado", lambda t: np.exp(-300 * t) * np.sin(2 * np.pi * 400 * t),
     lambda s: (2 * np.pi * 400) / ((s + 300) ** 2 + (2 * np.pi * 400) ** 2), 100 + 500j, np.inf),
]

laplace = []
for name, f, Xa, s, b in LAPLACE:
    num = lquad(f, s, b)
    ana = Xa(s)
    laplace.append({"caso": name, "error_rel": float(abs(num - ana) / abs(ana))})

# ---------------------------------------------------------------- EDO del RC
RC = 1e-3
sys = signal.lti([1.0], [RC, 1.0])
t = np.linspace(0, 6 * RC, 20000)
_, h = signal.impulse(sys, T=t)
_, y = signal.step(sys, T=t)
h_ana = (1 / RC) * np.exp(-t / RC)
y_ana = 1 - np.exp(-t / RC)
edo = {
    "RC_segundos": RC,
    "polo_s": float(-1 / RC),
    "error_impulso": float(np.max(np.abs(h - h_ana)) / np.max(np.abs(h_ana))),
    "error_escalon": float(np.max(np.abs(y - y_ana))),
    "y_final": float(y[-1]),
}

out = {
    "fourier": fourier,
    "parseval_pulso": {"energia_tiempo": e_t, "energia_frecuencia": float(e_f),
                       "error_relativo": float(parseval)},
    "laplace": laplace,
    "edo_rc": edo,
}

with open(os.path.join(ROOT, "results_transformadas.json"), "w", encoding="utf-8") as fh:
    json.dump(out, fh, indent=2, ensure_ascii=False)

print(json.dumps(out, indent=2, ensure_ascii=False))
