= Introducción

<sec:intro>

== El problema

Imagine dos personas conversando en una cafetería. Un micrófono registra la suma de ambas
voces, el murmullo de fondo y la reverberación de la sala. Un oyente humano separa sin
esfuerzo aparente la voz que le interesa y descarta el resto; incluso puede seguir una
conversación mientras ignora otra. Ese fenómeno, descrito por primera vez por Cherry en 1953
como el _efecto cóctel_ @cherry1953, sigue siendo uno de los problemas abiertos más difíciles
del procesamiento de audio @haykin2005.

Desde el punto de vista de la ingeniería, la dificultad no está en el hardware sino en el
modelo. La señal registrada $x(t)$ no contiene etiquetas: no sabemos qué muestras pertenecen
a qué hablante. Reducir el ruido y separar voces exige, por tanto, dos ingredientes distintos:
un *modelo matemático* que describa cómo se combinan las señales, y un *criterio estadístico*
que decida cuánto de cada componente atribuir a cada fuente.

Este ensayo se ocupa de las dos herramientas matemáticas que sostienen casi todo ese edificio:
la transformada de Fourier y la transformada de Laplace.

== Las dos transformadas, y por qué no son alternativas

La transformada de Fourier responde a una pregunta espectral: _¿cuánto de cada frecuencia hay
en la señal?_ Su virtud operativa es que convierte la convolución en un producto. Como un
sistema lineal e invariante en el tiempo (LTI) actúa por convolución, filtrar en el dominio de
Fourier es simplemente multiplicar. Esa propiedad es la razón de que la reducción de ruido se
formule casi siempre como un problema de ganancias por frecuencia.

La transformada de Laplace responde a una pregunta de sistemas: _¿cómo se comporta este
circuito, este resonador o este canal, para todo valor complejo de la frecuencia?_ Su virtud
es que convierte las ecuaciones diferenciales en álgebra y hace visibles los polos, que son
los modos naturales del sistema y, por tanto, su estabilidad. Laplace es el idioma en el que
se diseña un filtro analógico y el idioma en el que se demuestra que el filtro digital
resultante no va a explotar.

La confusión habitual consiste en presentarlas como caminos alternativos. No lo son. El eje
imaginario del plano $s$ _es_ el dominio de Fourier: cuando la región de convergencia contiene
a $s = j omega$, ambas transformadas coinciden. Laplace es una extensión analítica de Fourier;
Fourier es una rebanada de Laplace.

De esa relación se sigue el reparto de papeles que este ensayo defiende y verifica
experimentalmente:

#block(inset: (left: 10pt), stroke: (left: 2pt + luma(180)))[
  La transformada de Fourier decide *qué* se filtra: define el espacio donde la señal se
  descompone, donde el ruido se estima y donde se aplica la máscara. La transformada de
  Laplace decide *cómo* se construye y se estabiliza el sistema que filtra: el prototipo
  analógico, su digitalización, su respuesta en fase y el modelo del canal acústico.
]

== Qué se puede afirmar y qué no

Conviene decirlo desde el principio, porque el ensayo lo demuestra en las secciones de
resultados. Ninguna de las dos transformadas separa voces por sí sola. Una transformada es una
representación, no un algoritmo de separación; cambiar de base no crea información que la
mezcla no contenga. Lo que sí hacen es:

- convertir un problema de deconvolución en un conjunto de problemas escalares independientes,
  uno por cada bin tiempo-frecuencia;
- permitir que las hipótesis estadísticas (ruido estacionario, fuentes dispersas, bases
  no negativas) se expresen de forma sencilla;
- y dar cotas superiores claras: la máscara ideal, calculada con las fuentes verdaderas,
  mide exactamente cuánto se pierde por no conocerlas.

Esa cota es la brújula del ensayo. Si un método clásico obtiene 8.9 dB y el oráculo 18.9 dB,
la distancia de 10 dB no es un defecto de implementación: es el precio de la ignorancia.

== Aportes

#enum(
  numbering: "1.",
  [Una exposición unificada del marco matemático, desde los espacios de señales hasta la
   reconstrucción por solapamiento y suma, con las derivaciones completas en el apéndice.],
  [Una implementación de referencia de unas cuatrocientas líneas de Python, sin dependencias
   más allá de NumPy, SciPy y Matplotlib, que reproduce todas las figuras y todos los números
   de este documento con semillas fijas.],
  [Un protocolo experimental con verdad de referencia sintética que permite medir SI-SDR,
   SNR segmental y distorsión log-espectral sin ambigüedad, junto con un conjunto de
   validaciones numéricas (Parseval, reconstrucción perfecta, condición de solapamiento).],
  [La comparación con dos cotas: la máscara ideal oráculo y un conjunto de referencias de
   aprendizaje profundo recientes, situando los métodos clásicos en su lugar real.],
  [Una discusión explícita de las métricas, incluida la razón por la que la distorsión
   log-espectral puede favorecer a un método que apenas filtra.],
)

== El hilo del argumento

Antes de entrar en el detalle conviene ver el recorrido completo, porque el ensayo no es una
lista de temas sino una cadena con un destino. La @tbl:hilo la resume.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (center, left, center),
    table.hline(stroke: 0.8pt),
    [*Paso*], [*Qué se hace*], [*Dónde*],
    table.hline(stroke: 0.4pt),
    [1], [se plantea la situación: dos voces y ruido en una sola grabación], [§1],
    [2], [se eligen las herramientas: Fourier para la señal, Laplace para el sistema], [§2],
    [3], [se pasa del continuo al digital sin perder estabilidad], [§3],
    [4], [se escribe el modelo: la convolución se vuelve suma en frecuencia], [§4],
    [5], [solución 1: reducción de ruido con una ganancia por bin], [§5],
    [6], [solución 2: separación parcial con máscaras], [§6],
    [7], [se implementa y se define cómo medir], [§7],
    [8], [se verifica y se comparan los métodos], [§8],
    [9], [se recorre una mezcla entera, paso a paso], [§9],
    [10], [se generaliza, se discuten los límites y se concluye], [§10-11],
    table.hline(stroke: 0.4pt),
    [A], [derivaciones que sostienen todo lo anterior], [Ap. A],
    [B], [los pares de transformadas resueltos], [Ap. B],
    [C], [cuatro problemas resueltos a mano], [Ap. C],
    [D], [la misma cadena sobre una grabación humana real], [Ap. D],
    table.hline(stroke: 0.8pt),
  ),
  caption: [El recorrido del ensayo: de la situación problema a la verificación sobre voz
    real.],
) <tbl:hilo>

La palabra que conviene precisar es *generalización*. Ocurre en dos niveles distintos y no
conviene confundirlos.

- *En la señal.* El Apéndice B resuelve la transformada de un tono, un pulso o una exponencial.
  Eso no serviría para una grabación real si no fuera porque cualquier señal se puede escribir,
  dentro de una ventana corta, como suma de sinusoides. Esa hipótesis de estacionariedad local
  es la que convierte un resultado sobre un tono en un método sobre voz, y es lo que
  materializa la STFT.
- *En el sistema.* Un filtro concreto (un circuito RC, un resonador) es un caso particular de
  $H(s) = B(s)/A(s)$. Trabajar en el plano $s$ permite decir algo de *todos* los sistemas
  racionales a la vez —dónde están sus polos, si son estables, cómo se digitalizan— sin
  analizar cada circuito por separado.

Con esas dos generalizaciones, el problema deja de ser un ejemplo y se vuelve un procedimiento:
descomponer, decidir una ganancia por bin, reconstruir y medir. Ese procedimiento es el que la
@sec:caso recorre sobre una mezcla y el Apéndice D repite sobre voces humanas.

== Organización

La @sec:marco presenta el marco matemático. La @sec:laplace desarrolla el puente entre Laplace
y el mundo digital, que es donde el ensayo se separa de la mayoría de las exposiciones
introductorias. La @sec:modelo formula el modelo de la mezcla. Las secciones @sec:ruido y
@sec:separacion derivan y discuten los dos problemas centrales. La @sec:metodo describe el
protocolo experimental, la @sec:resultados presenta las mediciones, la @sec:discusion las
interpreta y la @sec:repro explica cómo reproducirlas.
