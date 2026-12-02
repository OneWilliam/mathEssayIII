= Metodología experimental

<sec:metodo>

== Por qué datos sintéticos

Evaluar separación de fuentes requiere conocer las fuentes. Con grabaciones reales eso obliga
a usar bases de datos con mezclas predefinidas y licencias específicas; con señales sintéticas,
la verdad de referencia es exacta, el SNR es controlable y el experimento se reproduce sin
descargar nada. La contrapartida es que las voces sintéticas son más simples que las reales: no
tienen coarticulación, ni ruido de fricativas, ni variabilidad de hablante. Los resultados de
este ensayo deben leerse, por tanto, como una caracterización de los métodos y no como un
pronóstico de su desempeño en producción.

Las fuentes se generan con el modelo fuente-filtro de la @sec:laplace. El tren de pulsos
glóticos sigue un contorno de $F_0$ con variación lenta y una microvariación aleatoria; el
tracto vocal es una cascada de tres resonadores digitalizados por transformada bilineal; y una
envolvente silábica introduce pausas, de modo que la estimación de ruido disponga de tramos sin
voz, igual que en un sistema real con VAD. Las dos fuentes usan parámetros distintos, que se
resumen en la @tbl:fuentes.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto),
    align: (left, center, center, center, center),
    table.hline(stroke: 0.8pt),
    [*Fuente*], [*$F_0$ inicial*], [*$F_0$ final*], [*Formantes (Hz)*], [*Sílabas*],
    table.hline(stroke: 0.4pt),
    [Voz 1], [115 Hz], [132 Hz], [650, 1080, 2650], [5],
    [Voz 2], [205 Hz], [225 Hz], [350, 2100, 2950], [7],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Parámetros de las dos fuentes sintéticas.],
) <tbl:fuentes>

Se usan tres tipos de ruido: blanco, rosa (densidad espectral proporcional a $1\/f$) y
_babble_ (suma de seis bandas moduladas aleatoriamente). El ruido rosa es el más adverso para
la voz porque concentra energía en la misma zona que los formantes; el _babble_ es el más
realista en una sala con gente.

== Métricas

*SI-SDR.* La relación señal-interferencia-artefacto invariante a escala @leroux2019 se define
como

$ "SI-SDR" = 10 log_10 (norm(alpha s)^2)/(norm(hat(s) - alpha s)^2) , quad
  alpha = (chevron.l hat(s), s chevron.r)/(norm(s)^2) , $

donde $alpha$ elimina la ambigüedad de escala de la @sec:modelo. Es la métrica principal porque
penaliza simultáneamente el ruido residual, la interferencia y los artefactos.

*SNR segmental.* Se calcula en tramas de 20 ms con voz, se recorta a $[-10, 35]$ dB y se
promedia. Es más cercana a la percepción que el SNR global, porque no deja que los silencios
dominen el promedio.

*Distorsión log-espectral ponderada.* Se compara la magnitud estimada con la de referencia en
decibelios, ponderando por la energía de la referencia:

$ "LSD" = 1/T sum_t sqrt( sum_f w_(f,t) (20 log_10 |hat(S)_(f,t)| - 20 log_10 |S_(f,t)|)^2 ) ,
  quad w_(f,t) = (|S_(f,t)|^2)/(sum_f |S_(f,t)|^2) . $

La ponderación no es un detalle: sin ella, los bins donde la referencia es casi nula producen
cocientes en decibelios que dominan la media y hacen que la métrica mida ruido numérico. Antes
de calcularla se aplica a la estimación la escala global óptima, para separar la atenuación de
la distorsión de forma.

*BSS-Eval.* Para la separación se reportan SDR, SIR y SAR por proyección de mínimos cuadrados
@vincent2006, que descomponen el error en interferencia y artefactos.

== Protocolo

Todos los experimentos usan $f_s = 16$ kHz, ventana de Hann de 512 muestras (32 ms) y salto de
128 (75 por ciento de solape), con semillas fijas. El barrido de reducción de ruido cubre cinco
valores de SNR de entrada (0, 5, 10, 15 y 20 dB) sobre ruido rosa y una fuente. La malla de
parámetros recorre $alpha in {1.0, 1.5, 2.0, 2.5, 3.0}$ y
$beta in {0.005, 0.01, 0.02, 0.05, 0.1}$. La separación usa dos voces más ruido a 5 dB y una
NMF de rango 6 con 250 iteraciones.

== Validaciones

Un resultado solo es interpretable si la herramienta que lo produjo es correcta. La
@tbl:validaciones reúne las comprobaciones numéricas que se ejecutan en cada corrida.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, center, left),
    table.hline(stroke: 0.8pt),
    [*Comprobación*], [*Resultado*], [*Interpretación*],
    table.hline(stroke: 0.4pt),
    [Reconstrucción STFT],
      [$2.7 times 10^(-15)$],
      [error máximo absoluto, al nivel de la precisión de máquina],
    [Parseval],
      [$0$],
      [la energía en tiempo y en frecuencia coincide exactamente],
    [COLA],
      [$4.4 times 10^(-16)$],
      [la suma de ventanas al cuadrado es constante],
    [NMF],
      [monótona],
      [la divergencia KL decrece en cada iteración],
    [Filtro],
      [$-3.01$ dB],
      [la magnitud en $f_c$ es la teórica tras prewarping],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Validaciones numéricas ejecutadas junto con los experimentos.],
) <tbl:validaciones>

La validación de reconstrucción merece un comentario, porque en la primera versión del código
fallaba. La síntesis por solapamiento y suma divide por la suma de ventanas al cuadrado, que
en los extremos de la señal es casi nula. Dividir por ese valor amplifica numéricamente
cualquier asimetría introducida por la máscara, y el efecto es catastrófico: la métrica caía a
$-13$ dB aun cuando el estimador era correcto. La solución fue añadir un relleno de una
ventana a cada lado antes del análisis. Es un recordatorio de que, en procesamiento de señales,
un detalle de implementación puede invertir el signo de una conclusión.
