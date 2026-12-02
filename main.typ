// =====================================================================
//  Transformada de Fourier y Transformada de Laplace en la reduccion de
//  ruido y la separacion parcial de voces en senales de audio
//  Documento principal. Las secciones viven en sections/.
// =====================================================================

#set document(
  title: "Transformada de Fourier y Transformada de Laplace en la reducción de ruido y la separación parcial de voces",
  keywords: ("procesamiento de audio", "Fourier", "Laplace", "reducción de ruido", "separación de fuentes"),
)

#set page(
  paper: "a4",
  margin: (x: 2.05cm, y: 1.95cm),
  numbering: "1",
  number-align: center,
)

#set text(
  font: "New Computer Modern",
  size: 10.2pt,
  lang: "es",
  region: "ES",
  hyphenate: true,
)

#set par(
  justify: true,
  leading: 0.58em,
  spacing: 0.95em,
  first-line-indent: (amount: 1.4em, all: true),
)

#set heading(numbering: "1.1")
#show heading.where(level: 1): it => {
  v(0.6em)
  set text(size: 13.5pt, weight: "bold")
  block(it)
  v(-0.2em)
}
#show heading.where(level: 2): it => {
  v(0.3em)
  set text(size: 11.5pt, weight: "bold")
  block(it)
}
#show heading.where(level: 3): it => {
  set text(size: 10.5pt, weight: "bold", style: "italic")
  block(it)
}

#set math.equation(numbering: "(1)")

#show figure.caption: set text(size: 9pt)
#show figure.where(kind: table): set figure.caption(position: top)

#show raw: set text(size: 8.5pt, font: ("DejaVu Sans Mono", "Consolas"))

#set table(
  stroke: none,
  inset: (x: 6pt, y: 3.5pt),
  fill: (_, y) => if y == 0 { luma(240) } else { none },
)

// ------------------------------- portada -------------------------------
#align(center)[
  #text(size: 8.5pt, fill: luma(90))[Ensayo · Matemática para Ingeniería · Ingeniería de Sistemas y Computación]
  #v(0.6em)
  #text(size: 17pt, weight: "bold")[
    Transformada de Fourier y Transformada de Laplace en la reducción de ruido
    y la separación parcial de voces en señales de audio
  ]
  #v(0.5em)
  #text(size: 10pt, style: "italic", fill: luma(70))[
    Del plano complejo al espectrograma: un puente matemático, con implementación reproducible
  ]
]
#v(0.2em)
#line(length: 100%, stroke: 0.6pt + luma(150))
#v(0.4em)

#align(center, block(width: 92%)[
  #set par(first-line-indent: 0em, justify: true)
  #text(size: 9.5pt)[
    *Resumen.* Este ensayo estudia cómo dos transformadas clásicas —la de Fourier y la de
    Laplace— sostienen las técnicas de reducción de ruido y de separación parcial de voces en
    audio. Se desarrolla el marco matemático completo (espacios de señales, análisis de
    Fourier, transformada de Laplace, muestreo, STFT), se deriva el filtro de Wiener en el
    dominio tiempo-frecuencia, se explica el mapeo bilineal que conecta un prototipo analítico
    $H(s)$ con un filtro digital, y se implementa todo en un código de referencia de acceso
    abierto. Sobre un conjunto de prueba sintético con verdad de referencia se comparan
    substracción espectral, Wiener, máscaras ideales y factorización matricial no negativa:
    con ruido rosa a 5 dB, el Wiener eleva el SI-SDR de 5.1 a 8.9 dB frente a los 18.9 dB de
    la máscara oráculo, y en separación de dos voces la NMF ciega alcanza 5.6 dB frente a
    14.0 dB del oráculo. La conclusión central es que Fourier y Laplace no compiten: una
    transformada decide *qué* se filtra y la otra *cómo* se diseña y se estabiliza el sistema
    que filtra.
  ]
  #v(0.3em)
  #text(size: 8.5pt)[*Palabras clave:* análisis de Fourier, transformada de Laplace, filtrado
    de Wiener, substracción espectral, separación de fuentes, STFT, procesamiento de voz.]
])

#v(0.6em)

#include "sections/01-intro.typ"
#include "sections/02-marco.typ"
#include "sections/03-laplace.typ"
#include "sections/04-modelo.typ"
#include "sections/05-ruido.typ"
#include "sections/06-separacion.typ"
#include "sections/07-metodo.typ"
#include "sections/08-resultados.typ"
#include "sections/08b-caso.typ"
#include "sections/09-discusion.typ"
#include "sections/10-conclusiones.typ"
#include "sections/11-repro.typ"
#include "sections/12-apendice.typ"
#include "sections/13-transformadas.typ"
#include "sections/14-problemas.typ"
#include "sections/15-real.typ"

#bibliography("refs.bib", style: "ieee", title: [Referencias])
