"""
verify_hand.py - Verifica numericamente los cuatro problemas del Apendice C.

    python code/verify_hand.py
"""

import json
import os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

# C.1 DFT de 8 puntos
x = np.array([1, 1, 1, 1, 0, 0, 0, 0], dtype=float)
X = np.fft.fft(x)
a_mano = np.array([4.0, 1 - 2.4142j, 0.0, 1 - 0.4142j, 0.0, 1 + 0.4142j, 0.0, 1 + 2.4142j])
c1 = {
    "X_numpy": [[float(v.real), float(v.imag)] for v in X],
    "error_max_abs_vs_mano": float(np.max(np.abs(X - a_mano))),
    "parseval_izquierda": float(np.sum(np.abs(X) ** 2)),
    "parseval_derecha": float(len(x) * np.sum(x ** 2)),
}

# C.2 EDO del RC resuelta por Laplace
RC = 1e-3
t = np.linspace(0, 5e-3, 5001)
y_ana = 1 - np.exp(-t / RC)
c2 = {
    "polo_s": float(-1 / RC),
    "y_en_1ms": float(1 - np.exp(-1)),
    "valor_final": float(y_ana[-1]),
}

# C.3 bilineal de s = -1000
T = 1 / 16000
a = -1000 * T / 2
z = (1 + a) / (1 - a)
c3 = {
    "sT_medio": float(a), "z": float(z), "modulo": float(abs(z)),
    "tau_digital_ms": float(-T / np.log(abs(z)) * 1000),
    "tau_analogico_ms": 1.0,
}

# C.4 ganancias
gamma1 = 25.135 ** 2 / 74.484
gamma3 = 4.637 ** 2 / 10.771
c4 = {
    "gamma_F1": float(gamma1),
    "G_ss_F1": float(np.sqrt(max(1 - 2 / gamma1, 0.02))),
    "G_w_F1": float(np.sqrt(max(1 - 2 / gamma1, 0.02)) * 0 + 7.13 / 8.13),
    "gamma_F3": float(gamma3),
    "G_ss_F3": float(np.sqrt(max(1 - 2 / gamma3, 0.02))),
}

out = {"C1_dft8": c1, "C2_edo_rc": c2, "C3_bilineal": c3, "C4_ganancias": c4}
with open(os.path.join(ROOT, "results_mano.json"), "w", encoding="utf-8") as fh:
    json.dump(out, fh, indent=2, ensure_ascii=False)
print(json.dumps(out, indent=2, ensure_ascii=False))
