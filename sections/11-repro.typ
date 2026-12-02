= Reproducibilidad: cómo usarlo

<sec:repro>

== Estructura del proyecto

#raw("
main.typ                 documento (Typst)
refs.bib                 bibliografia verificada contra Crossref/OpenAlex
sections/                una seccion por archivo
figures/                 figuras generadas por el codigo
README.md                guia paso a paso de uso y del cuaderno
code/ofa.py              nucleo: STFT, fuentes, estimadores, metricas, Laplace
code/experiments.py      corre todo y escribe results.json + figures/
code/case_study.py       ejemplar trabajado: una mezcla, paso a paso
code/verify_transforms.py verifica los pares del Apendice B
code/make_audio.py       exporta los WAV del modelo sintetico
code/make_demo_audio.py  demos con voces humanas reales (LibriVox)
results.json             todos los numeros citados en el texto
results_transformadas.json errores de verificacion de las transformadas
results_caso.json        numeros intermedios del ejemplar
ofa_audio_lab.ipynb      cuaderno autonomo para Google Colab
audio/                   mezclas y salidas en WAV (sintetico y voces reales)
", block: true, lang: "text")

== Ejecutar los experimentos

Con _uv_ (recomendado, crea el entorno en segundos):

#raw("
uv venv .venv
uv pip install --python .venv/Scripts/python.exe numpy scipy matplotlib soundfile
.venv/Scripts/python.exe code/experiments.py
", block: true, lang: "bash")

En Linux o macOS el interprete esta en \.venv/bin/python. En Windows con PowerShell, la
primera linea del tercer comando puede escribirse con el operador de llamada. El comando
regenera `figures/` y `results.json` de forma determinista: las semillas estan fijas y no hay
aleatoriedad en el orden de las operaciones.

== Escuchar los resultados

#raw("
.venv/Scripts/python.exe code/make_audio.py
", block: true, lang: "bash")

Genera en `audio/` la voz limpia, la mezcla y la salida de cada metodo, con la misma
normalizacion, para comparar de oido. Escuchar sigue siendo la prueba que ninguna metrica
sustituye.

== Colab

La guia de uso, celda por celda, esta en #raw("README.md"). El cuaderno `ofa_audio_lab.ipynb` contiene el mismo pipeline en celdas comentadas, sin
dependencias externas al entorno de Colab. Basta abrirlo, ejecutar todo y modificar la celda de
parametros para probar otras mezclas, otros SNR u otro rango de NMF.

== Citacion

Todas las referencias fueron resueltas contra Crossref u OpenAlex y sus DOI estan en
`refs.bib`. Ninguna cita de este documento proviene de memoria sin verificacion.
