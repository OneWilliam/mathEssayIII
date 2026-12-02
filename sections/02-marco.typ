= Marco matemático

<sec:marco>

== Señales, energía y geometría

Una señal de audio es una función $x: RR -> RR$ (o $CC$) que representa la presión acústica en
función del tiempo. Para una señal de duración finita, la cantidad relevante es su energía

$ E(x) = integral_(-infinity)^(infinity) |x(t)|^2 dif t , $

y el conjunto de señales de energía finita forma el espacio de Hilbert $L^2 (RR)$, con producto
interno

$ chevron.l x, y chevron.r = integral_(-infinity)^(infinity) x(t) overline(y(t)) dif t . $

Para señales que duran indefinidamente, como la voz, la energía diverge y se usa la potencia
media $P(x) = lim_(T -> infinity) 1/(2T) integral_(-T)^(T) |x(t)|^2 dif t$.

Esta formulación no es un adorno: fija el criterio de error de todo el ensayo. Decir que un
estimador $hat(x)$ es bueno significa que $norm(x - hat(x))$ es pequeño; decir que dos
componentes son ortogonales significa que se pueden separar sin ambigüedad. La reducción de
ruido y la separación de fuentes son, en el fondo, problemas de proyección en un espacio con
producto interno.

== Transformada de Fourier

La transformada de Fourier de $x in L^2 (RR)$ se define como

$ X(omega) = integral_(-infinity)^(infinity) x(t) e^(-j omega t) dif t , $

con inversa

$ x(t) = 1/(2 pi) integral_(-infinity)^(infinity) X(omega) e^(j omega t) dif omega . $

Sus propiedades operativas son las que hacen posible el procesamiento de audio. Las que se
usan en este documento son:

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, center, left),
    table.hline(stroke: 0.8pt),
    [*Propiedad*], [*Dominio del tiempo*], [*Dominio de la frecuencia*],
    table.hline(stroke: 0.4pt),
    [Linealidad], [$a x + b y$], [$a X + b Y$],
    [Desplazamiento], [$x(t - t_0)$], [$X(omega) e^(-j omega t_0)$],
    [Modulación], [$x(t) e^(j omega_0 t)$], [$X(omega - omega_0)$],
    [Convolución], [$(x * h)(t)$], [$X(omega) H(omega)$],
    [Derivación], [$dif x \/ dif t$], [$j omega X(omega)$],
    [Parseval], [$integral |x|^2 dif t$], [$1/(2 pi) integral |X|^2 dif omega$],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Propiedades de la transformada de Fourier utilizadas en el texto.],
) <tbl:fourier>

La propiedad de convolución es la piedra angular. Si un sistema es lineal e invariante en el
tiempo, su salida es la convolución de la entrada con su respuesta al impulso,
$y(t) = (h * x)(t)$, y por tanto $Y(omega) = H(omega) X(omega)$. En el dominio de Fourier el
sistema deja de ser un operador integral y se convierte en una multiplicación por una función
compleja. Toda la reducción de ruido de la @sec:ruido es, literalmente, la elección de una
ganancia $|G(omega)|$ y de una fase.

Esto ocurre porque las exponenciales complejas son _autofunciones_ de cualquier sistema LTI:

$ e^(j omega t) arrow.r.long H(j omega) e^(j omega t) . $

El sistema no cambia la forma de la señal, solo su amplitud y su fase. Descomponer la entrada
en esas autofunciones diagonaliza el operador, y esa diagonalización es lo que compra la
transformada.

== Transformada de Laplace

La transformada de Laplace unilateral se define como

$ X(s) = integral_0^infinity x(t) e^(-s t) dif t , quad s = sigma + j omega , $

y existe en una región del plano complejo, la _región de convergencia_ (ROC), que para una
señal causal es de la forma $"Re"(s) > sigma_0$. Por ejemplo,

$ x(t) = e^(-a t) u(t) quad arrow.r.double quad X(s) = 1/(s + a), quad "Re"(s) > -a . $

La relación con Fourier es inmediata si se escribe $s = sigma + j omega$:

$ X(s) = integral_0^infinity x(t) e^(-sigma t) e^(-j omega t) dif t = cal(F){x(t) e^(-sigma t)} . $

Es decir, la transformada de Laplace es la transformada de Fourier de la señal multiplicada
por una exponencial real que la hace integrable. Cuando el eje imaginario pertenece a la ROC,
evaluar en $s = j omega$ devuelve exactamente la transformada de Fourier.

== Función de transferencia, polos y estabilidad

Para un sistema descrito por una ecuación diferencial lineal de coeficientes constantes,

$ sum_(k=0)^n a_k y^((k))(t) = sum_(k=0)^m b_k x^((k))(t) , $

la transformada de Laplace convierte la derivación en multiplicación por $s$ y la ecuación en

$ A(s) Y(s) = B(s) X(s) quad arrow.r.double quad H(s) = (Y(s))/(X(s)) = (B(s))/(A(s)) . $

Las raíces de $A(s)$ son los *polos* del sistema. Cada polo $p_k$ aporta un modo temporal
$e^(p_k t)$; si $"Re"(p_k) < 0$ el modo decae, y si alguno tiene parte real positiva el sistema
diverge. De ahí el criterio de estabilidad que se usará al digitalizar filtros: *un sistema
causal y racional es estable si y solo si todos sus polos están en el semiplano izquierdo*.

Este criterio es la aportación insustituible de Laplace. La respuesta en frecuencia
$H(j omega)$ dice cómo se comporta el sistema ante una senoidal permanente; los polos dicen
qué ocurre cuando se lo excita con una condición inicial o un transitorio. Para una señal de
audio, que está llena de transitorios, la segunda pregunta es la importante.

== Muestreo, DFT y resolución

Un sistema digital no ve $x(t)$ sino sus muestras $x[n] = x(n T)$ con $T = 1\/f_s$. El teorema
de muestreo garantiza que la señal se puede reconstruir sin pérdida si su contenido espectral
se anula por encima de $f_s\/2$; en caso contrario aparece _aliasing_, y las frecuencias altas
se pliegan sobre las bajas.

La transformada discreta de Fourier (DFT) de $N$ muestras es

$ X[k] = sum_(n=0)^(N-1) x[n] e^(-j 2 pi k n \/ N) , quad k = 0, ..., N-1 , $

cuyo costo directo es $O(N^2)$ y $O(N log N)$ con la FFT. Dos consecuencias prácticas rigen
todos los experimentos de este ensayo: la resolución frecuencial es $f_s \/ N$, y la DFT
impone periodicidad implícita, de modo que analizar una señal completa y no estacionaria
requiere segmentarla.

== STFT: análisis tiempo-frecuencia

El compromiso entre resolución temporal y frecuencial está cuantificado por el principio de
incertidumbre de Gabor @gabor1946: para una señal y su transformada,

$ Delta t dot Delta omega >= 1/2 , $

de modo que no existe una representación con resolución arbitraria en ambos ejes a la vez. La
herramienta que administra ese compromiso es la transformada de Fourier de tiempo corto
(STFT), que aplica una ventana $w$ centrada en cada instante $m$:

$ X(m, omega) = sum_(n) x[n] w[n - m] e^(-j omega n) . $

En la práctica se usa la DFT por tramas de longitud $N_"fft"$ con salto $H$; en este ensayo
$f_s = 16$ kHz, $N_"fft" = 512$ (32 ms) y $H = 128$ (75 por ciento de solape), lo que da una
resolución de 31.25 Hz por bin.

Para poder volver al dominio del tiempo, la ventana debe satisfacer la condición de
solapamiento y suma (COLA): $sum_m w^2[n - m H]$ debe ser constante. Con ventana de Hann y
solape del 75 por ciento se cumple con enorme precisión —la desviación relativa medida en este
trabajo es de $4.4 times 10^(-16)$—, y la síntesis por solapamiento y suma ponderado

$ x[n] = (sum_m w[n - m H] dot X_m[n])/(sum_m w^2[n - m H]) $

reconstruye la señal original. La @sec:metodo reporta un error máximo de reconstrucción de
$2.7 times 10^(-15)$ para la implementación utilizada. Este detalle, que suele omitirse, es
el que permite atribuir cualquier degradación a la máscara y no al analizador.

Cuando solo se modifica la magnitud del espectro y se conserva la fase de la mezcla, la señal
reconstruida deja de ser consistente. El algoritmo de Griffin y Lim @griffin1984 recupera una
fase aproximada iterando entre los dominios del tiempo y de la frecuencia; aquí se usa la fase
de la mezcla, que es la elección estándar y la que explica buena parte de los artefactos que
se observan en la @sec:resultados.

== Por qué el enmascaramiento es posible

La STFT no hace magia: la separación funciona porque, en una ventana de 32 ms, una voz se
parece bastante a una sinusoide modulada lentamente, y las dos voces rara vez ocupan el mismo
bin con la misma energía. La hipótesis operativa es la _estacionariedad local_:

$ x[n] approx sum_k A_k e^(j omega_k n) quad "para" n "en la ventana" , $

de modo que cada bin se puede tratar como un problema escalar independiente. Cuanto más corta
la ventana, mejor se sigue la no estacionariedad pero peor se resuelven las frecuencias; cuanto
más larga, al contrario. Toda la ingeniería de la @sec:separacion consiste en explotar la
estructura que queda dentro de esa aproximación.
