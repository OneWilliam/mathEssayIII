= Resultados

<sec:resultados>

== Reducción de ruido

La @tbl:denoise resume el comportamiento a 5 dB de SNR con ruido rosa. La mezcla sin procesar
tiene 5.06 dB de SI-SDR, exactamente el SNR nominal, lo que confirma que la métrica y la
generación de la mezcla son consistentes. La substracción espectral sube a 7.47 dB y el Wiener
a 8.93 dB; la máscara oráculo, calculada con la voz y el ruido verdaderos, llega a 18.94 dB.

#figure(
  table(
    columns: (auto, auto, auto, auto),
    align: (left, center, center, center),
    table.hline(stroke: 0.8pt),
    [*Método*], [*SI-SDR (dB)*], [*SNR seg. (dB)*], [*LSD (dB)*],
    table.hline(stroke: 0.4pt),
    [Mezcla sin procesar], [5,06], [2,12], [2,40],
    [Substracción espectral], [7,47], [5,22], [3,01],
    [Wiener con decisión dirigida], [8,93], [7,57], [6,50],
    [Máscara oráculo], [18,94], [—], [—],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Reducción de ruido a 5 dB de SNR con ruido rosa. La columna LSD se interpreta en la
    @sec:discusion.],
) <tbl:denoise>

La ganancia del Wiener sobre la substracción es de 1.5 dB de SI-SDR y de 2.3 dB de SNR
segmental, y se obtiene sin ningún parámetro ajustado a mano salvo $alpha_"dd"$. La
@fig:barrido muestra que la ventaja se mantiene en todo el rango: a 0 dB el Wiener gana
3.60 dB frente a los 2.32 de la substracción, y a 20 dB gana 3.76 frente a 2.29. La mejora es
casi constante, lo que sugiere que ambas técnicas están limitadas por el mismo factor —la
estimación del ruido— y no por la regla de ganancia.

#figure(
  image("/figures/fig06_barrido.png", width: 94%),
  caption: [Calidad de la señal estimada (izquierda) y distorsión log-espectral (derecha) en
    función del SNR de entrada. La máscara oráculo crece con el SNR; los métodos ciegos se
    mantienen a una distancia aproximadamente constante.],
) <fig:barrido>

El tipo de ruido importa más que el nivel. La @tbl:ruido compara los tres casos a 5 dB: el
ruido blanco es el más benigno (16.73 dB con Wiener) y el rosa el más adverso (8.93 dB),
porque su energía se concentra en la banda donde están los formantes. El _babble_ queda en un
punto intermedio para el Wiener (12.99 dB) pero castiga a la substracción (8.08 dB), coherente
con el hecho de que su estadística no es estacionaria y el estimador por percentil falla.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, center, center),
    table.hline(stroke: 0.8pt),
    [*Tipo de ruido*], [*SI-SDR substracción*], [*SI-SDR Wiener*],
    table.hline(stroke: 0.4pt),
    [Blanco], [11,40 dB], [16,73 dB],
    [Rosa], [7,47 dB], [8,93 dB],
    [Babble], [8,08 dB], [12,99 dB],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Dependencia del tipo de ruido a 5 dB de SNR de entrada.],
) <tbl:ruido>

== Sensibilidad a los parámetros

La @fig:malla recorre la malla de sobre-sustracción y piso espectral. El óptimo medido es
$alpha = 3.0$ y $beta = 0.005$, con 8.08 dB de SI-SDR, frente a 7.47 dB de la configuración
clásica $(alpha, beta) = (2, 0.02)$. La superficie es suave en $alpha$ y mucho más sensible en
$beta$: los valores altos del piso ($beta = 0.1$) conservan ruido y los muy bajos generan
artefactos. El resultado tiene una lectura práctica: los dos parámetros no son independientes,
y ajustarlos conjuntamente rinde más que ajustar uno solo.

#figure(
  image("/figures/fig07_malla.png", width: 56%),
  caption: [SI-SDR de la substracción espectral en función de $alpha$ y $beta$. El máximo
    medido está en $alpha = 3.0$, $beta = 0.005$.],
) <fig:malla>

== Separación de voces

La @tbl:separacion presenta el resultado central del ensayo. La mezcla de dos voces igualadas
en potencia tiene $-2.11$ dB de SI-SDR medio, que es el valor esperado cuando la interferencia
tiene la misma energía que la señal. La máscara ideal recupera 14.0 dB, la binaria 13.29 dB y
la NMF ciega con agrupamiento oráculo 5.56 dB.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto, auto),
    align: (left, center, center, center, center, center, center),
    table.hline(stroke: 0.8pt),
    [*Método*], [*SI-SDR v1*], [*SI-SDR v2*], [*Media*], [*SDR*], [*SIR*], [*SAR*],
    table.hline(stroke: 0.4pt),
    [Mezcla], [$-2.07$], [$-2.15$], [$-2.11$], [—], [—], [—],
    [IBM oráculo], [15,46], [11,12], [13,29], [—], [—], [—],
    [IRM oráculo], [15,90], [12,04], [13,97], [13,73], [44,77], [13,73],
    [NMF (rango 6)], [7,02], [4,10], [5,56], [5,60], [24,57], [5,68],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Separación de dos voces más ruido a 5 dB. SDR, SIR y SAR se calculan por
    proyección de mínimos cuadrados sobre las dos fuentes.],
) <tbl:separacion>

Hay tres lecturas que conviene hacer explícitas.

*La NMF separa, pero parcialmente.* Su SIR de 24.57 dB indica que suprime bien la
interferencia del otro hablante; su SAR de 5.68 dB indica que introduce muchos artefactos. Es
decir, el método acierta en la asignación y falla en la reconstrucción. Ese perfil es
exactamente el de la separación parcial: se elimina la otra voz, pero al precio de deformar la
propia.

*La cota no es alcanzable con esta información.* La diferencia de 8.4 dB entre la NMF y la IRM
no se debe a un mal ajuste. La NMF no sabe cuántas fuentes hay ni cuáles son; se le ha dado el
agrupamiento correcto y aun así queda lejos, porque una base de seis espectros no puede
representar la variabilidad de dos voces.

*La fase es el techo oculto.* Incluso la IRM, que conoce las fuentes, se queda en 14.0 dB. La
razón es que conserva la fase de la mezcla. Eliminar esa restricción es lo que persiguen los
métodos que estiman espectrogramas complejos @xie2025.

== El filtro y la fase

Los números del diseño de filtros ya se discutieron en la @sec:laplace; se repiten aquí
porque son parte del resultado experimental. Sin prewarping, el Butterworth de orden 4 corta a
2998 Hz y atenúa 6.80 dB en 3.4 kHz; con prewarping, corta a 3399.4 Hz y atenúa 3.01 dB. El
prewarping no es una mejora opcional: sin él, la especificación del filtro no se cumple.

El retardo de grupo del filtro digital es de 0.104 ms en continua y 0.111 ms a 1 kHz. Es
pequeño, pero no nulo, y muestra por qué los filtros de preprocesado se mantienen de orden
bajo: el retardo crece con el orden y con la cercanía al corte, y la dispersión de fase
degrada la forma de onda aunque la magnitud sea correcta.
