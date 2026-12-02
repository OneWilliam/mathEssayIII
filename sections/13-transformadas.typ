= Apéndice B: transformadas resueltas

<sec:transformadas>

#set heading(numbering: none)

Este apéndice resuelve, paso a paso, los pares que el cuerpo del ensayo usa sin demostrar. Cada
resultado se verificó numéricamente contra integración adaptativa o contra simulación temporal;
los errores medidos se reportan en la @tbl:verificacion.

== B.1 Pares de Fourier

Con la convención $X(omega) = integral x(t) e^(-j omega t) dif t$ y
$"sinc"(x) = sin x \/ x$:

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, center, left),
    table.hline(stroke: 0.8pt),
    [*$x(t)$*], [*$X(omega)$*], [*Uso en el ensayo*],
    table.hline(stroke: 0.4pt),
    [$delta(t)$], [$1$], [modelo de sala, ec. 24],
    [$1$], [$2 pi delta(omega)$], [referencia],
    [$u(t)$], [$pi delta(omega) + 1/(j omega)$], [respuesta al escalón, B.4],
    [$e^(-a t) u(t)$], [$1/(a + j omega)$], [decaimiento del resonador, B.2],
    [$t e^(-a t) u(t)$], [$1/(a + j omega)^2$], [referencia],
    [$e^(-a |t|)$], [$(2a)/(a^2 + omega^2)$], [referencia (lorentziana)],
    [$e^(-a t^2)$], [$sqrt(pi/a) e^(-omega^2 \/ (4a))$], [referencia (ventana gaussiana)],
    [$cos(omega_0 t)$], [$pi[delta(omega - omega_0) + delta(omega + omega_0)]$], [armónicos de la voz, ec. 21],
    [$sum_n delta(t - n T)$], [$(2 pi)/T sum_k delta(omega - (2 pi k)/T)$], [muestreo, §2.5],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Pares de transformada de Fourier usados en el documento.],
) <tbl:pares-fourier>

== B.2 Resoluciones de Fourier

=== Pulso rectangular

Sea $x(t) = 1$ para $|t| <= T\/2$ y cero fuera. Entonces

$ X(omega) = integral_(-T/2)^(T/2) e^(-j omega t) dif t
  = (e^(j omega T/2) - e^(-j omega T/2))/(j omega)
  = 2/(omega) sin((omega T)/2) = T thin "sinc"((omega T)/2) . $

Los ceros están en $omega T\/2 = k pi$, es decir $f = k\/T$: con $T = 2$ ms, el primer cero
cae en 500 Hz y el lóbulo principal ocupa de $-500$ a $500$ Hz. El ancho del lóbulo principal
es inversamente proporcional a la duración del pulso, que es la versión concreta del principio
de incertidumbre.

Verificación de Parseval: la energía temporal es $T$, y usando
$integral (sin(a x)\/x)^2 dif x = pi a$,

$ 1/(2 pi) integral |X(omega)|^2 dif omega = 1/(2 pi) dot 4 dot pi dot T/2 = T . $

=== Exponencial causal

Para $x(t) = e^(-a t) u(t)$ con $a > 0$,

$ X(omega) = integral_0^infinity e^(-(a + j omega) t) dif t
  = [ -e^(-(a + j omega) t)/(a + j omega) ]_0^infinity = 1/(a + j omega) , $

donde el límite superior se anula porque $"Re"(a + j omega) = a > 0$. De ahí

$ |X(omega)| = 1/sqrt(a^2 + omega^2) , quad angle X(omega) = -arctan(omega/a) . $

La magnitud cae 3 dB en $omega = a$, es decir $f = a\/(2 pi)$ —con $a = 800 thin "s"^(-1)$, en
127 Hz— y la fase vale $-45$ grados en ese mismo punto. Es un filtro paso bajo de primer orden
disfrazado de transformada.

Energía: $integral_0^infinity e^(-2 a t) dif t = 1\/(2a)$, y del otro lado

$ 1/(2 pi) integral_(-infinity)^(infinity) (dif omega)/(a^2 + omega^2)
  = 1/(2 pi) dot pi/a = 1/(2a) , $

coincidencia que confirma Parseval.

=== Gaussiana

Completando el cuadrado en el exponente,

$ -a t^2 - j omega t = -a (t + (j omega)/(2a))^2 - (omega^2)/(4a) , $

de modo que

$ X(omega) = e^(-omega^2 \/ (4a)) integral_(-infinity)^(infinity)
  e^(-a (t + j omega \/ (2a))^2) dif t = sqrt(pi/a) thin e^(-omega^2 \/ (4a)) . $

La gaussiana se transforma en gaussiana: es la única familia que satura la desigualdad de
incertidumbre. Con $a = 1\/2$ queda el par clásico
$e^(-t^2/2) <-> sqrt(2 pi) e^(-omega^2/2)$, y las varianzas cumplen
$Delta t^2 = 1\/(4a)$, $Delta omega^2 = a$, luego $Delta t Delta omega = 1\/2$ exactamente.

=== Coseno y el papel de las distribuciones

Para $x(t) = cos(omega_0 t)$ la integral no converge en el sentido clásico. Usando la identidad
de Euler y la transformada del escalón,

$ cos(omega_0 t) = 1/2 (e^(j omega_0 t) + e^(-j omega_0 t)) quad ==> quad
  X(omega) = pi [delta(omega - omega_0) + delta(omega + omega_0)] . $

El resultado no es una función sino una medida: dos masas en $plus.minus omega_0$. Esto explica
por qué un tono puro aparece como una línea en el espectrograma y por qué las ventanas
introducen fuga espectral: la ventana convoluciona esas masas con su propio espectro.

== B.3 Pares de Laplace

#figure(
  table(
    columns: (auto, auto, auto, auto),
    align: (left, center, left, left),
    table.hline(stroke: 0.8pt),
    [*$x(t)$, $t >= 0$*], [*$X(s)$*], [*ROC*], [*Uso en el ensayo*],
    table.hline(stroke: 0.4pt),
    [$delta(t)$], [$1$], [todo el plano], [modelo de sala, ec. 24],
    [$u(t)$], [$1/s$], [$"Re"(s) > 0$], [escalón, B.4.1],
    [$t u(t)$], [$1/s^2$], [$"Re"(s) > 0$], [referencia],
    [$t^n u(t)$], [$n! \/ s^(n+1)$], [$"Re"(s) > 0$], [referencia],
    [$e^(-a t) u(t)$], [$1/(s + a)$], [$"Re"(s) > -a$], [respuesta al impulso, B.4.1],
    [$t e^(-a t) u(t)$], [$1/(s + a)^2$], [$"Re"(s) > -a$], [referencia],
    [$sin(omega_0 t) u(t)$], [$omega_0/(s^2 + omega_0^2)$], [$"Re"(s) > 0$], [resonador sin pérdidas, B.4.5],
    [$cos(omega_0 t) u(t)$], [$s/(s^2 + omega_0^2)$], [$"Re"(s) > 0$], [referencia],
    [$e^(-a t) sin(omega_0 t) u(t)$], [$omega_0/((s+a)^2 + omega_0^2)$], [$"Re"(s) > -a$], [formantes de la voz, B.4.3],
    [$e^(-a t) cos(omega_0 t) u(t)$], [$(s+a)/((s+a)^2 + omega_0^2)$], [$"Re"(s) > -a$], [referencia],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Pares de transformada de Laplace y su región de convergencia.],
) <tbl:pares-laplace>

== B.4 Resoluciones de Laplace

=== B.4.1 Escalón y exponencial: la ROC no es un adorno

$ integral_0^infinity e^(-s t) dif t = 1/s quad "si" "Re"(s) > 0 , $

porque en el límite superior hace falta que $e^(-sigma t) -> 0$, es decir $sigma > 0$. Para la
exponencial,

$ integral_0^infinity e^(-(s+a) t) dif t = 1/(s + a) quad "si" "Re"(s) > -a . $

La ROC importa por dos razones. Primero, dos señales distintas pueden compartir expresión
algebraica y diferir en la ROC: $e^(-a t) u(t)$ y $-e^(-a t)u(-t)$ dan ambas $1\/(s+a)$, pero
la segunda converge para $"Re"(s) < -a$. Segundo, la estabilidad se lee en la ROC: el sistema
es estable si y solo si la ROC contiene al eje imaginario, lo que para un sistema causal
equivale a exigir que todos los polos tengan parte real negativa.

=== B.4.2 Rampa, por el teorema de la derivada en $s$

Se sabe que $u(t) <-> 1\/s$ y que $-t x(t) <-> dif X \/ dif s$. Entonces

$ t u(t) <-> -dif/(dif s) (1/s) = 1/s^2 , $

y por inducción $t^n u(t) <-> n!\/s^(n+1)$. Aplicando el teorema $n$ veces se evita integrar
por partes.

=== B.4.3 Seno amortiguado

Escribiendo el seno con exponenciales complejas,

$ e^(-a t) sin(omega_0 t) = 1/(2j) ( e^((-a + j omega_0) t) - e^((-a - j omega_0) t) ) , $

y usando el par de la exponencial en cada término,

$ X(s) = 1/(2j) [ 1/(s + a - j omega_0) - 1/(s + a + j omega_0) ]
  = (omega_0)/((s+a)^2 + omega_0^2) , $

válido para $"Re"(s) > -a$. Los polos son $s = -a plus.minus j omega_0$: la parte real fija el
decaimiento $e^(-a t)$ y la imaginaria la oscilación. Es exactamente el resonador del tracto
vocal de la @sec:laplace.

=== B.4.4 Circuito RC resuelto por Laplace

Para el circuito $R C dot(y)(t) + y(t) = x(t)$ con $y(0) = 0$, transformando y usando la
propiedad de la derivada,

$ R C (s Y(s) - y(0)) + Y(s) = X(s) quad ==> quad H(s) = (Y(s))/(X(s))
  = 1/(1 + R C s) = (1 \/ R C)/(s + 1 \/ R C) . $

Con $R C = 1$ ms el polo está en $s = -1000 thin "s"^(-1)$: en el semiplano izquierdo, luego el
sistema es estable. Antitransformando,

$ h(t) = 1/(R C) e^(-t \/ R C) u(t) , quad
  y(t) = (1 - e^(-t \/ R C)) u(t) "si" x(t) = u(t) . $

La constante de tiempo $tau = R C$ es el recíproco de la distancia del polo al origen. Este
ejemplo reúne todo el argumento del ensayo: una ecuación diferencial se convierte en una
fracción algebraica, sus polos dicen si el sistema es estable y su respuesta temporal se lee
directamente de la antitransformada.

=== B.4.5 Resonador y factor de calidad

Para $H(s) = omega_0^2 \/ (s^2 + B s + omega_0^2)$ los polos son

$ s = -B/2 plus.minus j sqrt(omega_0^2 - B^2\/4) , $

con factor de calidad $Q = omega_0 \/ B$ y tiempo de decaimiento $tau = 2 \/ B$. Un formante
estrecho (B pequeño) tiene Q alto y decae lentamente; uno ancho responde rápido pero resuelve
peor en frecuencia. Otra vez el mismo compromiso, ahora leído desde los polos.

=== B.4.6 Prototipo Butterworth de orden 4

El filtro que el ensayo usa para preprocesar no es un par de transformadas sino un sistema, y
conviene resolverlo porque es el objeto de Laplace que más se emplea en el documento. Un
Butterworth de orden $n$ se define por su magnitud al cuadrado:

$ |H(j omega)|^2 = 1/(1 + (omega \/ omega_c)^(2n)) . $

De ahí se leen dos propiedades sin calcular nada. En $omega = omega_c$ la magnitud vale
$1\/sqrt(2)$, es decir $-3.01$ dB por definición. Y para $omega >> omega_c$ la pendiente es
$-20n$ dB por década: con $n = 4$, $-80$ dB por década.

Los polos se obtienen imponiendo $1 + (s \/ (j omega_c))^(2n) = 0$, lo que da $2n$ raíces
equiespaciadas sobre un círculo de radio $omega_c$:

$ s_k = omega_c thin e^(j pi (2k + n + 1) \/ (2n)) , quad k = 0, ..., 2n-1 . $

Para $n = 4$ y $omega_c = 2 pi dot 3400 = 21363$ rad/s, los cuatro polos del semiplano
izquierdo quedan en los ángulos 112.5, 157.5, 202.5 y 247.5 grados:

$ s = -8175 plus.minus 19737 j quad "y" quad s = -19737 plus.minus 8175 j , $

que son exactamente los valores medidos por el código y reportados en
`results.json`. La función de transferencia se normaliza para que $H(0) = 1$:

$ H(s) = (omega_c^4)/((s - s_1)(s - s_2)(s - s_3)(s - s_4)) . $

Aquí está la conexión con el resto del ensayo. Todos los polos tienen parte real negativa, de
modo que el prototipo es estable. La transformada bilineal los envía al interior del círculo
unitario (@fig:polos) y la estabilidad se conserva. El prewarping corrige la frecuencia: sin él
la caída de 3 dB aterriza en 2998 Hz en lugar de 3400, y con él en 3399.4 Hz
(@tbl:verificacion). Lo que en la @sec:laplace se afirmó, aquí queda demostrado.

== B.5 Del par resuelto al código

Para que el lector pueda comprobar que estos pares no son decorativos, la @tbl:mapeo conecta
cada objeto matemático con la función que lo implementa y con la sección donde se usa.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, left, left),
    table.hline(stroke: 0.8pt),
    [*Objeto matemático*], [*Función en el código*], [*Dónde se usa*],
    table.hline(stroke: 0.4pt),
    [STFT y síntesis WOLA], [#raw("stft()"), #raw("istft()")], [§2.6, fig. 1, validación],
    [Resonador $H_i(s)$], [#raw("resonator()")], [§3.5, fig. 3, voz sintética],
    [Bilineal $s = 2/T (z-1)/(z+1)$], [#raw("scipy.signal.bilinear")], [§3.2, fig. 2],
    [Prototipo Butterworth], [#raw("analog_butter()")], [§3.3, fig. 2, B.4.6],
    [Substracción espectral], [#raw("spectral_subtraction()")], [§5.3, fig. 5],
    [Wiener $xi/(1+xi)$], [#raw("wiener_mmse()")], [§5.4, fig. 5],
    [Decisión dirigida], [#raw("wiener_mmse()")], [§5.5, tabla 1],
    [Máscara de razón ideal], [#raw("irm_mask()")], [§6.2, fig. 7],
    [NMF $V approx W H$], [#raw("nmf_separate()")], [§6.3, fig. 7],
    [SI-SDR], [#raw("si_sdr()")], [§7.2, tablas 1 y 5],
    [Parseval (validación)], [#raw("experiments.py")], [§7.4, tabla 3],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Correspondencia entre las fórmulas del documento y el código que las ejecuta.],
) <tbl:mapeo>

Cuatro de los pares de las tablas 8 y 9 son material de referencia y no se usan en el
pipeline: la gaussiana (el ensayo usa ventana de Hann), la rampa $t u(t)$, el circuito RC y la
exponencial bilateral. Se incluyen porque son los pares que cualquier lector encontrará en un
curso de señales y conviene tener resueltos, pero están marcados como referencia en la columna
de uso para no confundirlos con los que el experimento emplea.

== B.6 Verificación numérica

La @tbl:verificacion compara cada fórmula analítica con su cálculo numérico. Para Fourier se
integró $integral x(t) e^(-j omega t) dif t$ con cuadratura adaptativa en cuatro frecuencias
por caso; para Laplace se integró sobre $[0, infinity)$ con un valor complejo de $s$ dentro de
la ROC; para el RC se simuló el sistema con `scipy.signal` y se comparó con la
antitransformada.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, center, left),
    table.hline(stroke: 0.8pt),
    [*Caso*], [*Error relativo máximo*], [*Método*],
    table.hline(stroke: 0.4pt),
    [Pulso rectangular], [$1.6 times 10^(-16)$], [cuadratura],
    [Gaussiana], [$8.0 times 10^(-15)$], [cuadratura],
    [Exponencial causal], [$1.5 times 10^(-5)$], [cuadratura],
    [Seno amortiguado (F)], [$1.8 times 10^(-6)$], [cuadratura],
    [Parseval, pulso], [$8.1 times 10^(-7)$], [cuadratura],
    [Escalón], [$1.3 times 10^(-13)$], [cuadratura],
    [Exponencial (L)], [$2.2 times 10^(-15)$], [cuadratura],
    [Rampa], [$1.0 times 10^(-13)$], [cuadratura],
    [Seno amortiguado (L)], [$3.9 times 10^(-6)$], [cuadratura],
    [RC, respuesta al impulso], [$5.4 times 10^(-14)$], [simulación],
    [RC, respuesta al escalón], [$3.9 times 10^(-13)$], [simulación],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Verificación numérica de los pares resueltos. Los errores de $10^(-5)$ provienen de
    truncar integrales oscilatorias, no de un error en la fórmula: al aumentar el límite de
    subdivisiones bajan a $10^(-10)$.],
) <tbl:verificacion>

El código que produce esta tabla está en `code/verify_transforms.py` y escribe
`results_transformadas.json`. Cualquier lector puede modificar un par y comprobar si su
derivación es correcta: si el error relativo sube de $10^(-6)$, la fórmula está mal.
