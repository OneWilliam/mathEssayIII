# Fourier y Laplace en reducción de ruido y separación de voces

Ensayo técnico + laboratorio reproducible. Todo número que aparece en el documento lo produce
el código de este repositorio.

- **Documento:** `main.typ` (Typst) → PDF de 25 páginas.
- **Laboratorio:** `code/` (Python) + `ofa_audio_lab.ipynb` (Google Colab).
- **Resultados:** `results.json` y `results_transformadas.json`.

---

## 1. Requisitos

| Herramienta | Para qué | Cómo se instala |
|---|---|---|
| [uv](https://docs.astral.sh/uv/) | crear el entorno | `winget install astral-sh.uv` |
| Python 3.10+ | ejecutar el código | lo instala `uv` |
| Oleafly | compilar el PDF | la app (el proyecto ya está abierto) |
| Google Colab | correr el cuaderno sin instalar nada | navegador |

Si no tienes `uv`, sirve igual `python -m venv` + `pip install`.

---

## 2. Puesta en marcha en 3 pasos

```bash
cd ~/.oleafly/projects/frosty-maroon-viper

# 1) entorno
uv venv .venv
uv pip install --python .venv/Scripts/python.exe numpy scipy matplotlib soundfile

# 2) experimentos: figuras + results.json
.venv/Scripts/python.exe code/experiments.py

# 3) audio para escuchar
.venv/Scripts/python.exe code/make_audio.py
```

En Linux o macOS el intérprete es `.venv/bin/python` y la ruta del proyecto es la que
corresponda.

Para compilar el documento: abrir el proyecto en Oleafly y pulsar **Compilar** (o pedir
`compile` al agente).

### Verificación rápida (opcional)

```bash
.venv/Scripts/python.exe code/verify_transforms.py
```

Comprueba cada par de transformadas resuelto en el Anexo B contra integración numérica. Si todos
los errores quedan por debajo de `1e-5`, las derivaciones están bien.

---

## 3. Estructura

```
main.typ                  documento (portada, resumen, includes, bibliografía)
refs.bib                  31 referencias con DOI verificado
sections/
  01-intro.typ            problema, tesis, aportes
  02-marco.typ            Fourier, Laplace, muestreo, STFT
  03-laplace.typ          bilineal, prewarping, fase, tracto vocal
  04-modelo.typ           modelo convolutivo y aditivo, enmascaramiento
  05-ruido.typ            substracción espectral, Wiener, decisión dirigida
  06-separacion.typ       máscaras ideales, NMF, permutación, DL
  07-metodo.typ           datos, métricas, protocolo, validaciones
  08-resultados.typ       tablas y figuras
  09-discusion.typ        límites, métricas, del clásico al DL
  10-conclusiones.typ
  11-repro.typ
  12-apendice.typ         Apéndice A: derivaciones
  13-transformadas.typ    Apéndice B: transformadas resueltas
  14-problemas.typ        Apéndice C: 4 problemas resueltos a mano
  15-real.typ             Apéndice D: una grabación real, de punta a punta
code/
  ofa.py                  núcleo: STFT, fuentes, estimadores, métricas, Laplace
  experiments.py          genera figuras/ y results.json
  case_study.py           ejemplar: una mezcla recorrida paso a paso
  make_demo_audio.py      demos con voces humanas reales (LibriVox)
  make_audio.py           genera audio/
  verify_transforms.py    verifica el Anexo B
  verify_hand.py          verifica los problemas a mano del Apéndice C
  case_study_real.py      el recorrido sobre voces humanas reales
figures/                  11 figuras PNG generadas
audio/                    8 WAV del modelo sintético
audio/voces/              10 WAV con voces humanas reales + SOURCES.md
ofa_audio_lab.ipynb       cuaderno Colab autocontenido
results.json              métricas de ruido y separación
results_transformadas.json errores de verificación de los pares
results_caso.json         números intermedios del ejemplar
results_demo.json         métricas sobre las voces reales
results_mano.json         valores de los problemas resueltos a mano
results_caso_real.json    números del apéndice sobre voz real
```

---

## 4. Guía paso a paso del cuaderno (`ofa_audio_lab.ipynb`)

Es **un solo cuaderno**, autónomo: no importa `ofa.py`, no descarga nada y corre entero
en Colab con *Ejecutar todo*.

| # | Celda | Qué hace | Qué deberías ver |
|---|---|---|---|
| 0 | Parámetros | `FS`, `N_FFT`, `HOP`, `SNR_IN`, `RANK` | `Fs = 16000 Hz | trama = 32.0 ms | bin = 31.25 Hz` |
| 1 | STFT/ISTFT | análisis, síntesis y **validación** | error de reconstrucción `~1e-15` |
| 2 | Fuentes | voz sintética (fuente-filtro) + ruido + mezcla | figura tiempo + espectrograma |
| 3 | Reducción de ruido | substracción, Wiener, máscara oráculo | SI-SDR `5.06 / 7.47 / 8.93 / 18.94` dB |
| 4 | Barrido | repite a 0, 5, 10, 15, 20 dB | tabla + curva |
| 5 | Separación | IRM, IBM y NMF con agrupamiento oráculo | SI-SDR `13.97 vs 5.56` dB |
| 6 | **Caso de estudio** | tres bins de la trama 150, paso a paso | en F3: `errSS = +11.9 dB`, `errW = -0.4 dB` |
| 7 | Laplace | Butterworth analógico → bilineal, con y sin prewarping | corte en `2999` vs `3401` Hz |
| 8 | Escuchar | reproduce mezcla, Wiener y limpia | reproductor de audio |
| 9 | Transformadas | verifica 3 pares del Anexo B | errores `< 1e-5` |
| 10 | DFT a mano | 8 puntos término a término vs `np.fft` | error `~1e-16`, Parseval 32 = 32 |
| 11 | Ejercicios | 5 propuestas de extensión | — |

**Cómo cambiarlo:** edita solo la celda 0 (o las funciones `synth_voice` y
`synth_noise`) y vuelve a ejecutar. Todo lo demás se recalcula.

---

## 5. Qué contiene el ensayo

1. Introducción y tesis: Fourier decide *qué* se filtra, Laplace *cómo* se construye el sistema.
2. Marco matemático: espacios de señales, Fourier, Laplace, muestreo, STFT.
3. Puente Laplace → digital: bilineal, polos, prewarping, fase y retardo de grupo.
4. Modelo de la mezcla.
5. Reducción de ruido con derivación del filtro de Wiener.
6. Separación parcial: máscaras ideales, NMF, permutación, estado del arte.
7. Metodología y validaciones numéricas.
8. Resultados con tablas y figuras.
9. Discusión, límites y métricas.
10. Conclusiones.
11. Reproducibilidad.
- **Sección 9 — Caso de estudio:** una mezcla recorrida de punta a punta (STFT → ruido → ganancia → error → síntesis → ecuación en diferencias) con los números reales de cada etapa.
- **Apéndice A:** derivaciones (Parseval, bilineal, Wiener, NMF).
- **Apéndice B:** transformadas resueltas paso a paso y verificadas.
- **Apéndice D:** la misma cadena sobre una grabación humana real (LibriVox).
- **Apéndice C:** cuatro problemas resueltos a mano (DFT de 8 puntos, EDO por Laplace, bilineal de un polo, ganancia de Wiener).

---

## 6. Problemas frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| `typst: unknown font family` | falta *New Computer Modern* | ya viene con Typst; si falla, cambiar `font:` en `main.typ` |
| `ModuleNotFoundError: numpy` | entorno no activado | usar la ruta completa `.venv/Scripts/python.exe` |
| `LaTeX` no aparece | el proyecto es Typst | compilar con Oleafly, no con pdflatex |
| El audio no suena en Colab | falta interacción | ejecutar la celda 7 de nuevo o descargar el WAV |
| Los números no coinciden | semillas modificadas | las semillas están fijas; no tocar `seed=` sin querer |

---

## 7. Licencia y uso

Código y texto bajo CC BY 4.0 para uso académico. Las figuras se regeneran con
`code/experiments.py`. Si reutilizas los resultados, cita las referencias de
`refs.bib`, no este repositorio.
