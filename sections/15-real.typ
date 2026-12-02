= Apéndice D: una grabación real, de punta a punta

<sec:real>

#set heading(numbering: none)

El ejemplar de la @sec:caso usa una voz sintética. Este apéndice repite el recorrido sobre
*grabaciones humanas reales* para mostrar qué cambia y qué no. Los audios están en
`audio/voces/` y el código en `code/case_study_real.py`.

== D.1 La toma

Se usan dos lecturas distintas de la _Short Poetry Collection 173_ de LibriVox, en dominio
público. Cada una se recorta al segmento de 4 segundos con más energía de habla, se remuestrea
a 16 kHz y se normaliza. Luego se suman y se les añade ruido rosa a 10 dB de SNR.

La trama de análisis no se elige a mano: el código toma la de *máxima energía*, que resulta
ser la $m = 336$, es decir $t = 2.688$ s. Es una decisión honesta, porque en una grabación real
no se sabe de antemano dónde está la voz.

== D.2 Dos bins, dos historias

Dentro de esa trama se miran dos bins: uno donde la voz A domina y otro donde domina la voz B.
La diferencia entre ambos es todo el argumento del ensayo.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, center, center),
    table.hline(stroke: 0.8pt),
    [*Cantidad*], [*Bin de la voz A*], [*Bin de la voz B*],
    table.hline(stroke: 0.4pt),
    [Frecuencia], [625 Hz], [343,75 Hz],
    [Magnitud $|X|$], [85,47], [392,32],
    [Fase], [$-48.6$ grados], [$+74.1$ grados],
    [Ruido $hat(P)_N$], [95,51], [169,88],
    [SNR $gamma$], [76,49], [906,03],
    [Ganancia substracción], [0,9868], [0,9989],
    [Ganancia Wiener], [0,9508], [0,9988],
    [Magnitud estimada (W)], [81,26], [391,84],
    [Verdad de la voz A], [82,62], [28,80],
    [Error contra A (W)], [$-0,14$ dB], [$+22,7$ dB],
    [Máscara IRM de A], [0,988], [0,006],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Dos bins de la misma trama. En el primero la energía es de A; en el segundo, de B.],
) <tbl:real-bins>

La lectura de la tabla es la clave del ensayo. En el bin de 625 Hz, la energía pertenece casi
por completo a la voz A (la máscara ideal vale 0.988) y el filtrado funciona: el Wiener se
queda a 0.14 dB de la verdad. En el bin de 343.75 Hz ocurre lo contrario: la energía es de la
voz B (máscara de A igual a 0.006), y sin embargo *ambos métodos de reducción de ruido la
conservan al 99.9 por ciento*, porque para ellos es señal, no ruido.

Ese es el punto que suele confundirse. La reducción de ruido es agnóstica a la fuente: suprime
lo que parece ruido, sin saber de quién es. Si el objetivo es quedarse con la voz A, el error en
ese bin es de $+22.7$ dB, no porque el filtro esté mal calibrado sino porque *está resolviendo
otro problema*. Separar exige una máscara que sepa de fuentes; filtrar no la necesita.

En agregado, la mezcla tiene $-0.70$ dB de SI-SDR respecto a la voz A y la máscara ideal
alcanza 12.34 dB. Toda la diferencia está en bins como el segundo.

== D.3 La cadena de Laplace sobre un pico real

El pico dominante de la voz A en esa trama está en 625 Hz. Tratándolo como un formante de
ancho de banda $B = 100$ Hz,

$ omega_0 = 2 pi dot 625 = 3927.0 "rad/s" , quad
  s = -50 plus.minus 3926.67 j , $

y aplicando la transformada bilineal con $T = 62.5$ microsegundos,

$ z = 0.96735 plus.minus 0.24103 j , quad
  b = [0.014791, 0.029582, 0.014791] , quad
  a = [1, -1.934698, 0.993862] . $

Las dos comprobaciones de siempre: $-2 "Re"(z) = -1.934698$ coincide con $a_1$, y
$|z|^2 = 0.993862$ coincide con $a_2$. El filtro es estable porque $|z| < 1$, y su frecuencia
digital queda en 624.9 Hz: el _warping_ es despreciable a esta frecuencia, como era de esperar
lejos del límite de Nyquist.

== D.4 Repetirlo con una grabación propia

El mismo recorrido se aplica a cualquier archivo de audio:

#raw("python code/case_study_real.py", block: true, lang: "bash")

y, para una toma propia,

#raw("python code/case_study_real.py --wav mi_grabacion.wav", block: true, lang: "bash")

El script recorta, remuestrea y normaliza; elige la trama con más energía y reporta los dos
bins, las ganancias y los coeficientes del filtro. Si la toma tiene una sola voz, el segundo
bin simplemente no aparecerá dominado por otra fuente.

== D.5 Qué cambia con voz real

Tres diferencias respecto del modelo sintético, y ninguna invalida el método:

#enum(
  numbering: "1.",
  [*La energía no está donde uno cree.* En la voz sintética los formantes están en 650, 1080 y
   2650 Hz por construcción; en una grabación real aparecen donde el hablante y la vocal los
   pongan, y hay que buscarlos.],
  [*Hay segmentos no sonoros.* Las consonantes fricativas no tienen estructura armónica, así
   que el método no puede tratarlas como un formante estrecho; ahí la máscara no ayuda y solo
   el contexto temporal permitiría distinguirlas.],
  [*El ruido no es estacionario.* El ruido de una sala real cambia con el tiempo; el estimador
   por percentil supone lo contrario. Es la razón por la que en condiciones reales los métodos
   clásicos ceden terreno a los modelos entrenados.]
)

Aun así, el orden de los métodos se mantiene: el Wiener supera a la substracción, y la máscara
ideal queda muy por encima de ambos. Eso es lo que hace que el ensayo sirva como mapa y no solo
como anécdota.
