= De Laplace al código: el puente bilineal

<sec:laplace>

== Tres usos legítimos de Laplace en audio

Es frecuente encontrar afirmaciones imprecisas sobre el papel de Laplace en el procesamiento
digital de audio. Conviene ser exacto. Un sistema digital no tiene variable $s$; tiene $z$. La
transformada de Laplace no se aplica directamente a secuencias. Sí interviene, y de forma
decisiva, en tres lugares:

#enum(
  numbering: "1.",
  [*Diseño de filtros.* Se parte de un prototipo analógico $H(s)$ con propiedades ideales
   (máxima planitud, rizado controlado, orden mínimo) y se lo transforma en un filtro digital
   $H(z)$ que hereda esas propiedades.],
  [*Análisis de estabilidad y de fase.* El mapeo de polos permite demostrar que el filtro
   digital es estable y cuantificar su retardo de grupo, que es la magnitud relevante cuando
   el filtro se aplica sobre una señal de voz y no sobre una senoidal.],
  [*Modelado del canal.* La sala, el micrófono y el tracto vocal son sistemas continuos
   descriptos por ecuaciones diferenciales; su función de transferencia vive en $s$, y la
   convolución que aparece en el modelo de la mezcla es su respuesta al impulso.],
)

== La transformada bilineal

El puente estándar entre ambos mundos es la transformada bilineal. Su derivación más honesta
parte de la regla trapezoidal aplicada al integrador. Para $y(t) = integral_0^t x(tau) dif tau$,
aproximando la integral entre dos muestras por el área del trapecio,

$ y[n] = y[n-1] + T/2 (x[n] + x[n-1]) , $

cuya función de transferencia es $H(z) = T/2 dot (1 + z^(-1))/(1 - z^(-1))$. Si se exige que
este integrador digital se comporte como el analógico $1\/s$, se obtiene la sustitución

$ s = 2/T dot (z - 1)/(z + 1) quad arrow.l.r.double quad z = (1 + s T\/2)/(1 - s T\/2) . $

Esta es la transformada bilineal. Sus propiedades se deducen de la segunda expresión:

- *El eje imaginario va al círculo unitario.* Para $s = j omega_a$,
  $|z| = |(1 + j omega_a T\/2)\/(1 - j omega_a T\/2)| = 1$.
- *El semiplano izquierdo va al interior del círculo.* Si $"Re"(s) < 0$, entonces
  $|1 + s T\/2| < |1 - s T\/2|$, luego $|z| < 1$. Por tanto *un filtro analógico estable produce
  siempre un filtro digital estable*: la estabilidad se preserva por construcción.
- *Todo el eje imaginario se comprime en una vuelta del círculo.* La relación entre la
  frecuencia analógica $omega_a$ y la digital $omega_d$ es

  $ omega_a = 2/T tan((omega_d T)/2) , $

  lo que se conoce como _warping_ o deformación frecuencial.

La @fig:polos muestra el efecto sobre los polos de un Butterworth de orden 4 con frecuencia de
corte 3.4 kHz muestreado a 16 kHz. Los cuatro polos analíticos,
$-8175 plus.minus 19737 j$ y $-19737 plus.minus 8175 j$ rad/s, se transforman en cuatro polos
digitales dentro del círculo unitario. La estabilidad no es una casualidad numérica: es una
consecuencia del mapeo.

#figure(
  image("/figures/fig10_polos.png", width: 82%),
  caption: [Polos del prototipo analítico (izquierda) y del filtro digital obtenido por
    transformada bilineal (derecha). El semiplano izquierdo se mapea al interior del círculo
    unitario, de modo que la estabilidad se conserva exactamente.],
) <fig:polos>

== El problema del warping, y su solución

La compresión del eje de frecuencias tiene un costo. Si se digitaliza directamente un
Butterworth diseñado para 3.4 kHz, la frecuencia de $-3$ dB no cae donde se espera. Medido
sobre la implementación de este ensayo:

- sin _prewarping_, la atenuación de $-3.01$ dB ocurre en 2998 Hz, no en 3400 Hz: un error
  del 12 por ciento, y en 3400 Hz el filtro ya atenúa 6.80 dB;
- con _prewarping_, la atenuación de $-3.01$ dB ocurre en 3399.4 Hz, es decir, donde debe.

La corrección es sencilla y se deduce de la propia fórmula del warping. Basta diseñar el
prototipo analógico en la frecuencia equivalente

$ omega_a = 2 f_s tan((pi f_c)/f_s) , $

que para $f_c = 3.4$ kHz y $f_s = 16$ kHz vale 4015 Hz. Al aplicar después la transformada
bilineal, esa frecuencia se pliega exactamente sobre 3.4 kHz. La @fig:laplace muestra las tres
curvas: el prototipo analógico, el digital sin prewarping y el digital con prewarping. Las dos
últimas solo coinciden después de la corrección.

#figure(
  image("/figures/fig09_laplace_filtro.png", width: 94%),
  caption: [Butterworth de orden 4, $f_c = 3.4$ kHz, $f_s = 16$ kHz. Arriba: magnitud. Sin
    prewarping la caída de 3 dB se adelanta a 2998 Hz y en 3.4 kHz la atenuación ya es de
    6.8 dB; con prewarping la curva pasa exactamente por $-3.01$ dB en 3.4 kHz. Centro: fase.
    Abajo: retardo de grupo, que a baja frecuencia vale 0.104 ms y crece hacia el borde de
    banda.],
) <fig:laplace>

== Fase, retardo de grupo y por qué el enmascaramiento evita el problema

La magnitud del filtro es solo la mitad de la historia. Un filtro IIR tiene fase no lineal, y
una fase no lineal _dispersa_ la señal: distintas frecuencias llegan con distinto retardo. El
retardo de grupo,

$ tau_g (omega) = -dif phi(omega) \/ dif omega , $

cuantifica ese efecto. Para el filtro de la @fig:laplace vale 0.104 ms en continua y 0.111 ms
a 1 kHz; un desplazamiento de esa magnitud es audible en una señal musical pero tolerable en
voz, y es la razón por la que los filtros de preprocesado se mantienen de orden bajo.

Ahora bien, el enmascaramiento de la @sec:ruido no sufre este problema, y vale la pena
entender por qué. La máscara $M(m, f)$ es real y no negativa: multiplica la magnitud y deja
intacta la fase de la mezcla. No hay, por tanto, dispersión de fase _introducida por el
método_. Los artefactos que sí aparecen —el llamado _musical noise_— provienen de otra causa:
la máscara varía abruptamente entre bins y tramas, y esa variación actúa como una modulación
aleatoria de la señal. Es un problema de consistencia, no de fase del filtro.

== El tracto vocal como sistema analógico

El puente no es solo una herramienta de diseño: es también un modelo físico. En la teoría
fuente-filtro, la voz se genera por un tren de pulsos glóticos que excita el tracto vocal, y
el tracto se comporta como una cascada de resonadores de segundo orden,

$ H_i (s) = (omega_i^2)/(s^2 + B_i s + omega_i^2) , quad omega_i = 2 pi F_i , $

donde $F_i$ es la frecuencia del formante y $B_i$ su ancho de banda. Cada formante es un par
de polos complejos con parte real $-B_i\/2$; como $B_i > 0$, todos están en el semiplano
izquierdo, es decir, el tracto vocal es un sistema estable que decae cuando cesa la excitación.

La @fig:tracto muestra las respuestas de tres resonadores con los formantes usados en el
conjunto de prueba de este ensayo. El generador de voz sintética de la @sec:metodo no es, por
tanto, una caja negra: es exactamente este sistema, digitalizado con la transformada bilineal.

#figure(
  image("/figures/fig11_tracto.png", width: 62%),
  caption: [Resonadores del tracto vocal usados para sintetizar las fuentes de prueba. Cada
    formante corresponde a un par de polos de $H_i (s)$; la voz se obtiene excitando la
    cascada con un tren de pulsos glóticos.],
) <fig:tracto>

== Qué se gana y qué se pierde

El balance de este apartado puede resumirse así. Laplace aporta el rigor del diseño: permite
razonar sobre estabilidad, orden, rizado y fase antes de escribir una línea de código, y
explica por qué el filtro digital se comporta como el analógico. Lo que no aporta es
resolución tiempo-frecuencia: un filtro LTI aplica la misma ganancia en todo instante, y las
voces y el ruido no son estacionarios. Esa es la razón por la que, una vez diseñado el filtro,
el problema se traslada a la STFT, donde la ganancia puede depender del tiempo y de la
frecuencia simultáneamente.
