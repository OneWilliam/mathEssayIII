= Caso de estudio: una mezcla, paso a paso

<sec:caso>

Las secciones anteriores explican cada pieza por separado. Esta recorre una sola mezcla de
principio a fin, con los números reales de cada etapa, para que el lector pueda reproducir la
cadena completa con una calculadora y comprobar dónde se gana y dónde se pierde. Todo lo que
sigue lo produce `code/case_study.py` y queda guardado en `results_caso.json`.

== La toma y el encuadre

La señal de trabajo es la mezcla de la @fig:mezcla: una voz sintética más ruido rosa a 5 dB de
SNR. Son 64000 muestras a 16 kHz, es decir 4 segundos exactos.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, center, left),
    table.hline(stroke: 0.8pt),
    [*Cantidad*], [*Valor*], [*De dónde sale*],
    table.hline(stroke: 0.4pt),
    [Muestras], [64000], [4 s a 16 kHz],
    [Trama], [512 muestras = 32 ms], [#raw("N_fft")],
    [Salto], [128 muestras = 8 ms], [#raw("H")],
    [Tramas], [505], [$(64000 + 1024 - 512)\/128 + 1$],
    [Resolución], [31,25 Hz], [#raw("f_s / N_fft")],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Parámetros del encuadre de la toma de trabajo.],
) <tbl:encuadre>

Se elige la trama $m^* = 150$, que cubre de 1.200 a 1.232 s. La elección es arbitraria pero no
inocente: cae en un segmento con voz y contiene los tres primeros formantes. La relación entre
instante y trama es

$ m^* = "round"(t^* f_s / H) = "round"(1.2 dot 16000 / 128) = 150 . $

Dentro de esa trama se miran tres bins, elegidos porque son los formantes que el sintetizador
impuso a la voz: $F_1 = 650$ Hz, $F_2 = 1080$ Hz y $F_3 = 2650$ Hz. Como los bins están en
múltiplos de 31,25 Hz, los más cercanos son 656,25, 1093,75 y 2656,25 Hz.

== Paso 1: la STFT de esa trama

Para cada bin $k$ se calcula

$ X(m^*, k) = sum_(n=0)^(511) x[m^* H + n] thin w[n] thin e^(-j 2 pi k n / 512) , $

con $w$ la ventana de Hann. Los resultados son números complejos; conviene mirarlos como
magnitud y fase, porque la fase no se toca en todo el proceso.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto),
    align: (left, center, center, center, center, center),
    table.hline(stroke: 0.8pt),
    [*Formante*], [*Bin*], [*$f$ (Hz)*], [*$X$*], [*$|X|$*], [*$angle X$*],
    table.hline(stroke: 0.4pt),
    [$F_1$], [21], [656,25], [$2.70 - 24.99 j$], [25,135], [$-83.8$ grados],
    [$F_2$], [35], [1093,75], [$51.16 - 13.19 j$], [52,831], [$-14.5$ grados],
    [$F_3$], [85], [2656,25], [$3.04 - 3.50 j$], [4,637], [$-49.1$ grados],
    table.hline(stroke: 0.8pt),
  ),
  caption: [STFT en la trama 150 para los tres formantes. La fase es la de la mezcla y no se
    modifica en ningún paso posterior.],
) <tbl:stft-caso>

Un detalle que suele pasarse por alto: $F_1$ y $F_2$ tienen magnitud parecida (25 y 53) pero
fases muy distintas ($-84$ y $-14.5$ grados). La separación de fuentes no puede ignorar esa
fase; la reducción de ruido sí, porque la máscara es real.

== Paso 2: cuánto de esa energía es ruido

La potencia de ruido en cada bin se estima promediando las tramas más silenciosas
($"percentil"_(10)$ de la energía por trama), como en la @sec:ruido. Con eso se calcula la SNR
instantánea

$ gamma = (|X|^2)/(hat(P)_N) . $

#figure(
  table(
    columns: (auto, auto, auto, auto),
    align: (left, center, center, center),
    table.hline(stroke: 0.8pt),
    [*Formante*], [*$hat(P)_N$*], [*$|X|^2$*], [*$gamma$*],
    table.hline(stroke: 0.4pt),
    [$F_1$], [74,48], [631,78], [8,48],
    [$F_2$], [49,54], [2791,1], [56,34],
    [$F_3$], [10,77], [21,50], [2,00],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Potencia de ruido estimada y SNR instantánea por bin.],
) <tbl:gamma-caso>

La lectura es inmediata: en $F_2$ la voz domina 56 veces sobre el ruido y el bin es
prácticamente limpio; en $F_1$ domina 8 veces; en $F_3$ la relación es de 2 a 1, es decir, el
ruido aporta un tercio de la energía del bin. Ese tercer caso es el interesante.

== Paso 3: la ganancia, con la cuenta a mano

Con $alpha = 2$ y $beta = 0.02$, la substracción da

$ G_"ss" = sqrt(max(1 - alpha/gamma, beta)) . $

Para $F_1$, $G = sqrt(1 - 2/8.48) = sqrt(0.764) = 0.874$. Para $F_2$,
$G = sqrt(1 - 2/56.34) = 0.982$. Para $F_3$, en cambio,

$ 1 - 2/2.00 = -0.002 < 0 quad ==> quad G = sqrt(beta) = sqrt(0.02) = 0.141 . $

El piso es lo que salva a la fórmula de dar una ganancia negativa, pero también es lo que deja
pasar ruido: el método no distingue entre "un poco de señal" y "nada de señal", y en ambos
casos aplica el mismo 14 por ciento.

El Wiener, con decisión dirigida, no usa el piso sino la SNR a priori suavizada,
$G = xi/(1+xi)$:

$ G_"w" = (xi)/(1 + xi) quad ==> quad
  xi = 0.877 / (1 - 0.877) = 7.13 "en" F_1, quad
  xi = 0.034 / (1 - 0.034) = 0.035 "en" F_3 . $

Es decir, en $F_3$ el estimador decide que la SNR a priori es 0.035 (unas 70 veces menor que la
instantánea) y aplica una ganancia de 0.034 en lugar de 0.141.

== Paso 4: el error contra la verdad

Como la voz limpia se conoce, se puede medir el error bin por bin:

#figure(
  table(
    columns: (auto, auto, auto, auto, auto),
    align: (left, center, center, center, center),
    table.hline(stroke: 0.8pt),
    [*Formante*], [*$|S|$ real*], [*Substracción*], [*Wiener*], [*Error SS / W*],
    table.hline(stroke: 0.4pt),
    [$F_1$], [24,674], [21,973], [22,044], [$-1.0$ / $-1.0$ dB],
    [$F_2$], [55,427], [51,885], [52,011], [$-0.57$ / $-0.55$ dB],
    [$F_3$], [0,166], [0,656], [0,158], [$+11.9$ / $-0.45$ dB],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Magnitud estimada frente a la verdadera en los tres bins. Un error positivo
    significa que el estimador dejó pasar energía de más.],
) <tbl:error-caso>

Aquí está, en tres filas, todo el argumento del ensayo. Donde la SNR es alta, ambos métodos
aciertan y la diferencia es despreciable. Donde la SNR es baja, la substracción *deja pasar
ruido*: conserva 0,656 cuando la señal verdadera es 0,166, un exceso de 11,9 dB. El Wiener
baja a 0,158 y se queda a 0,45 dB de la verdad. La mejora global de 1,5 dB de SI-SDR que
reporta la @tbl:denoise no viene de un ajuste fino: viene de estos bins, que son la mayoría del
espectro.

#figure(
  image("/figures/fig12_caso.png", width: 94%),
  caption: [Izquierda: espectro de la trama 150 con los tres formantes marcados. Derecha:
    ganancia aplicada por cada método en esa misma trama. La substracción satura en el piso
    $-17$ dB en todos los valles; el Wiener desciende hasta $-50$ dB donde no hay voz.],
) <fig:caso>

El panel derecho de la @fig:caso explica el _musical noise_ sin metáforas: la ganancia del
Wiener cae a $-50$ dB entre armónicos y sube a 0 dB sobre ellos. Esa alternancia, trama a
trama, es la modulación que el oído percibe como tonos espurios.

== Paso 5: volver al tiempo

La señal estimada se obtiene con solapamiento y suma. La muestra $n_0 = 150 dot 128 + 256 =
19456$ recibe contribuciones de tres tramas, con pesos iguales a la ventana al cuadrado:

#figure(
  table(
    columns: (auto, auto, auto),
    align: (center, center, center),
    table.hline(stroke: 0.8pt),
    [*Trama*], [*Índice dentro de la ventana*], [*$w^2$*],
    table.hline(stroke: 0.4pt),
    [149], [384], [0,25],
    [150], [256], [1,00],
    [151], [128], [0,25],
    table.hline(stroke: 0.4pt),
    [Suma], [—], [1,50],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Aportes a la muestra 19456. La suma de pesos es exactamente 1,5, el valor que
    garantiza la reconstrucción perfecta con ventana de Hann al 75 por ciento de solape.],
) <tbl:ola-caso>

y la muestra final es

$ y[n_0] = (0.25 thin y_149 + 1.00 thin y_150 + 0.25 thin y_151)/(1.50) . $

Que la suma valga 1,5 no es casualidad: es la condición COLA verificada en la
@tbl:validaciones. Si el código dividiera por otro valor, la señal saldría atenuada o
amplificada, y ninguna métrica tendría sentido.

== Paso 6: del polo analógico a la ecuación en diferencias

La otra mitad del ensayo es el filtro. Se sigue el primer formante, $F_1 = 650$ Hz con ancho de
banda $B = 80$ Hz, desde su descripción analítica hasta la línea de código que lo ejecuta.

*Uno.* El resonador es

$ H(s) = (omega_0^2)/(s^2 + B s + omega_0^2) , quad omega_0 = 2 pi dot 650 = 4084.07 "rad/s" ,
  quad omega_0^2 = 1.66796 times 10^7 . $

*Dos.* Sus polos, resolviendo la ecuación de segundo grado:

$ s = (-80 plus.minus sqrt(80^2 - 4 dot 1.66796 times 10^7))/2 = -40 plus.minus 4083.87 j . $

La parte real $-40 = -B/2$ fija el decaimiento; la imaginaria, la frecuencia.

*Tres.* La transformada bilineal con $T = 62.5$ microsegundos:

$ z = (1 + s T / 2)/(1 - s T / 2) = 0.96557 plus.minus 0.25053 j . $

*Cuatro.* Se leen las dos cantidades que importan. El módulo $|z| = 0.997543$ está dentro del
círculo unitario, luego el filtro digital es estable. El argumento, 0.25387 rad, corresponde a

$ f_d = (0.25387)/(2 pi) dot 16000 = 646.5 "Hz" , $

es decir, 3.5 Hz por debajo de los 650 Hz analíticos: el _warping_ en acción. El tiempo de
decaimiento también se conserva: $tau = 2/B = 25.0$ ms en el dominio analógico y
$-T/ln|z| = 25.41$ ms en el digital, un 1,6 por ciento de diferencia.

*Cinco.* Los coeficientes y la ecuación en diferencias que efectivamente corre:

$ b = [0.015988, 0.031977, 0.015988] , quad a = [1, -1.931139, 0.995092] , $

$ y[n] = 0.015988 thin x[n] + 0.031977 thin x[n-1] + 0.015988 thin x[n-2] \
  + 1.931139 thin y[n-1] - 0.995092 thin y[n-2] . $

Dos comprobaciones cierran el círculo: el coeficiente $a_1$ debe ser $-2 "Re"(z) = -1.931139$
y $a_2$ debe ser $|z|^2 = 0.995092$. Ambos coinciden. Cuando no coinciden, hay un error en la
digitalización, y el filtro suena distinto aunque su magnitud parezca correcta.

== La misma cadena sobre voces humanas reales

Todo lo anterior usa una voz sintética, y cabe la objeción de que el método esté ajustado a
ese modelo. Para descartarla se repitió el experimento con *grabaciones humanas reales*: dos
lecturas distintas de la _Short Poetry Collection 173_ de LibriVox, en dominio público. Cada
una se recortó al segmento de 4 segundos con más energía de habla, se remuestreó a 16 kHz y se
normalizó.

#figure(
  table(
    columns: (auto, auto, auto, auto),
    align: (left, center, center, center),
    table.hline(stroke: 0.8pt),
    [*Escenario*], [*Mezcla*], [*Substracción*], [*Wiener*],
    table.hline(stroke: 0.4pt),
    [Voz real + ruido rosa 5 dB], [5,05], [7,43], [8,46],
    table.hline(stroke: 0.8pt),
    [*Escenario*], [*Mezcla*], [*IRM oráculo*], [*NMF ciega*],
    table.hline(stroke: 0.4pt),
    [Dos voces reales + ruido 10 dB], [$-0,70$], [12,37], [4,08],
    table.hline(stroke: 0.8pt),
  ),
  caption: [SI-SDR medio en dB sobre habla humana real. Las cifras reproducen el orden y la
    magnitud de los resultados con voz sintética.],
) <tbl:voces-reales>

Las cifras son casi idénticas a las del modelo sintético: el Wiener gana 3,4 dB a la
substracción, y la separación ciega queda a ocho puntos de la máscara ideal. La conclusión
metodológica es que el sintetizador no estaba maquillando el problema; la estructura que
explota el método —armónicos estrechos sobre ruido repartido— es la misma en voz humana.

Los audios están en #raw("audio/voces/") y se regeneran con #raw("code/make_demo_audio.py").
La guía de escucha es:

#figure(
  table(
    columns: (auto, auto),
    align: (left, left),
    table.hline(stroke: 0.8pt),
    [*Archivo*], [*Qué se escucha*],
    table.hline(stroke: 0.4pt),
    [01, 02], [las dos voces limpias, por separado],
    [03], [voz A con ruido rosa a 5 dB],
    [04, 05], [la misma mezcla tras substracción y tras Wiener],
    [06], [las dos voces juntas con ruido a 10 dB],
    [07, 08], [separación oráculo: cada voz por su lado],
    [09, 10], [separación ciega con NMF: qué se pierde sin oráculo],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Guía de escucha de los diez archivos de la carpeta de voces reales.],
) <tbl:escucha>

== Del problema al código

Falta el eslabón que une el problema con la línea que lo resuelve. La @tbl:cadena lo recorre
para el caso de separación, indicando en cada paso *qué transformada interviene* y dónde está
la resolución analítica correspondiente.

#figure(
  table(
    columns: (auto, auto, auto, auto),
    align: (left, left, left, left),
    table.hline(stroke: 0.8pt),
    [*Paso*], [*Decisión*], [*Dónde está la matemática*], [*Código*],
    table.hline(stroke: 0.4pt),
    [1. Modelar], [la mezcla es una suma en frecuencia],
      [Fourier: convolución ↔ producto, @tbl:pares-fourier], [#raw("stft()")],
    [2. Estimar], [cuánto de cada bin es de quién],
      [IRM, ec. 39; pares de Laplace, @tbl:pares-laplace], [#raw("irm_mask()")],
    [3. Regularizar], [qué hacer sin conocer las fuentes],
      [Wiener $xi / (1 + xi)$, ec. 34], [#raw("wiener_mmse()")],
    [4. Discretizar], [cambiar la integral por una suma de 512 términos],
      [DFT, ec. 10], [#raw("np.fft.rfft")],
    [5. Reconstruir], [volver al tiempo sin costuras],
      [COLA y WOLA, ec. 13-14], [#raw("istft()")],
    [6. Medir], [cuánto se acercó],
      [SI-SDR, ec. 45], [#raw("si_sdr()")],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Cadena completa del algoritmo: cada paso con su transformada y su función.],
) <tbl:cadena>

Vale la pena detenerse en el paso 1, porque es donde la transformada hace su único trabajo
insustituible. El modelo físico de la @sec:modelo dice que la sala convoluciona; la propiedad
de convolución de Fourier convierte esa convolución en un producto, y ese producto es lo que
permite escribir $X(m,f) = S_1(m,f) + S_2(m,f) + N(m,f)$ y tratar cada bin por separado. Sin
esa propiedad, el problema sería una deconvolución en el tiempo, no una máscara en frecuencia.

El paso 2 es donde entran las resoluciones del Apéndice B. La máscara ideal no se deduce de
Fourier: se deduce de minimizar un error cuadrático, y su forma depende de que las fuentes sean
independientes. Los pares resueltos aportan la otra mitad: que un decaimiento exponencial tenga
transformada $1\/(a+j omega)$ es lo que permite decir que un formante ocupa una banda estrecha,
y por tanto que una máscara por bin puede separarlo.

Los pasos 4 y 5 son puramente de ingeniería, pero también son donde se pierde la calidad: la
suma de 512 términos aproxima la integral, y la reconstrucción por solapamiento impone la
condición COLA. Un error en cualquiera de los dos invalida las métricas, como ocurrió en la
primera versión de este código.

Las cuentas hechas enteramente a mano —una DFT de 8 puntos término a término, una ecuación
diferencial resuelta por Laplace, la bilineal de un polo y una ganancia de Wiener— están en el
@sec:mano, para quien necesite ver el procedimiento con lápiz y papel y no solo el resultado.

== Qué muestra este ejemplar

Recorrer una sola mezcla deja tres conclusiones que las tablas agregadas esconden.

Primero, *el resultado depende de unos pocos bins*. La mejora del Wiener sobre la substracción
se decide donde $gamma$ está cerca de $alpha$: allí el piso $beta$ deja pasar ruido que el
Wiener elimina.

Segundo, *la fase nunca se toca*. En los seis pasos, la fase de $X$ es la misma: $-83.8$,
$-14.5$ y $-49.1$ grados se conservan de la entrada a la salida. Eso explica por qué el techo de
la máscara ideal es 14 dB y no más.

Tercero, *el puente funciona en ambos sentidos*. Se puede ir de $H(s)$ a la ecuación en
diferencias comprobando $a_1$ y $a_2$, y de la STFT a la muestra $y[n_0]$ comprobando que los
pesos suman 1,5. Un ensayo que solo muestra resultados agregados no permite detectar cuándo una
de esas dos comprobaciones falla.
