= Apéndice C: problemas resueltos a mano

<sec:mano>

#set heading(numbering: none)

Los cuatro problemas siguientes son los que un examen pediría: enunciado, desarrollo con
números y resultado. Cada uno se resolvió también por computadora y los valores coinciden; la
columna de comprobación indica cómo detectar un error.

== C.1 Transformada de Fourier discreta de 8 muestras

*Enunciado.* Sea $x = [1, 1, 1, 1, 0, 0, 0, 0]$ con $f_s = 8000$ Hz. Calcular su DFT de 8
puntos, interpretar el resultado y comprobar Parseval.

*Desarrollo.* Por definición,

$ X[k] = sum_(n=0)^(7) x[n] e^(-j 2 pi k n \/ 8) , quad k = 0, ..., 7 . $

Para $k = 1$ se calcula término a término. Los factores son $W^n$ con
$W = e^(-j pi \/ 4) = 0.7071 - 0.7071 j$:

#figure(
  table(
    columns: (auto, auto, auto, auto, auto),
    align: (center, center, center, center, center),
    table.hline(stroke: 0.8pt),
    [$n$], [$x[n]$], [$W^n$], [parte real], [parte imaginaria],
    table.hline(stroke: 0.4pt),
    [0], [1], [$1$], [$+1.0000$], [$0$],
    [1], [1], [$0.7071 - 0.7071 j$], [$+0.7071$], [$-0.7071$],
    [2], [1], [$-j$], [$0$], [$-1.0000$],
    [3], [1], [$-0.7071 - 0.7071 j$], [$-0.7071$], [$-0.7071$],
    [4], [0], [$-1$], [$0$], [$0$],
    [5], [0], [$-0.7071 + 0.7071 j$], [$0$], [$0$],
    [6], [0], [$j$], [$0$], [$0$],
    [7], [0], [$0.7071 + 0.7071 j$], [$0$], [$0$],
    table.hline(stroke: 0.4pt),
    [Suma], [—], [—], [$1.0000$], [$-2.4142$],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Cálculo término a término de $X[1]$. Las cuatro últimas muestras son cero y no
    aportan.],
) <tbl:dft-terminos>

Por tanto $X[1] = 1 - 2.4142 j$. El mismo valor se obtiene en forma cerrada con la suma
geométrica, lo que sirve de control:

$ X[1] = sum_(n=0)^(3) W^n = (1 - W^4)/(1 - W) = 2/(1 - W) , quad
  1 - W = 0.2929 + 0.7071 j , $

$ X[1] = 2/(0.7654 angle 67.5 degree) = 2.6131 angle -67.5 degree = 1 - 2.4142 j . $

Los demás bins salen del mismo modo. Los pares $X[k]$ y $X[8-k]$ son conjugados porque la
señal es real, y los pares $k = 2, 4, 6$ se anulan porque la suma de cuatro unos con signos
alternados es cero.

#figure(
  table(
    columns: (auto, auto, auto, auto),
    align: (center, center, center, center),
    table.hline(stroke: 0.8pt),
    [$k$], [$f = k f_s \/ 8$ (Hz)], [$X[k]$], [$|X[k]|$],
    table.hline(stroke: 0.4pt),
    [0], [0], [$4$], [4.000],
    [1], [1000], [$1 - 2.4142 j$], [2.613],
    [2], [2000], [$0$], [0],
    [3], [3000], [$1 - 0.4142 j$], [1.082],
    [4], [4000], [$0$], [0],
    [5], [3000], [$1 + 0.4142 j$], [1.082],
    [6], [2000], [$0$], [0],
    [7], [1000], [$1 + 2.4142 j$], [2.613],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Espectro completo del pulso de 4 muestras. Los coeficientes son exactos:
    $2.4142 = 1 + sqrt(2)$ y $0.4142 = sqrt(2) - 1$.],
) <tbl:dft-completo>

*Comprobación.* Parseval en tiempo discreto: $sum_k |X[k]|^2 = N sum_n |x[n]|^2$. A la
izquierda, $16 + 2 dot 6.828 + 2 dot 1.172 = 32$. A la derecha, $8 dot 4 = 32$. Coinciden.

*Interpretación.* El resultado es el par del pulso rectangular del Apéndice B, muestreado: la
envolvente $|X[k]|$ sigue la forma $sin(x)\/x$, con ceros en los múltiplos de 2000 Hz. Ese es
exactamente el espectro de fuga que aparece en cualquier espectrograma cuando una ventana corta
una sinusoide.

== C.2 Transformada de Laplace y una ecuación diferencial

*Enunciado.* Un circuito $R C$ con $R C = 1$ ms recibe un escalón unitario y parte de reposo,
$y(0) = 0$. Resolver $R C dot(y)(t) + y(t) = x(t)$ mediante transformada de Laplace.

*Desarrollo.* Transformando con $x(t) = u(t)$, cuya transformada es $1\/s$, y usando la
propiedad de la derivada,

$ R C (s Y(s) - y(0)) + Y(s) = 1/s quad ==> quad (1 + R C s) Y(s) = 1/s . $

Con $R C = 10^(-3)$ s,

$ Y(s) = 1/(s (1 + 10^(-3) s)) = (1000)/(s (s + 1000)) . $

Fracciones simples: se buscan $A$ y $B$ tales que

$ (1000)/(s (s + 1000)) = A/s + B/(s + 1000) . $

Multiplicando por $s$ y evaluando en $s = 0$: $A = 1000\/1000 = 1$. Multiplicando por $s + 1000$
y evaluando en $s = -1000$: $B = 1000\/(-1000) = -1$. Por tanto

$ Y(s) = 1/s - 1/(s + 1000) quad ==> quad y(t) = (1 - e^(-1000 t)) u(t) . $

*Resultado.* En $t = 1$ ms, $y = 1 - e^(-1) = 0.6321$.

*Comprobación.* Tres controles independientes:

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, center, center),
    table.hline(stroke: 0.8pt),
    [*Control*], [*Cuenta*], [*Resultado*],
    table.hline(stroke: 0.4pt),
    [Valor inicial $y(0^+)$], [$lim_(s -> infinity) s Y(s) = 0$], [0],
    [Valor final $y(infinity)$], [$lim_(s -> 0) s Y(s) = 1$], [1],
    [Constante de tiempo], [$tau = 1\/(R C)$], [1 ms],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Controles de la solución por los teoremas del valor inicial y final.],
) <tbl:controles>

El polo está en $s = -1000$: parte real negativa, el sistema es estable y la respuesta decae.
La constante de tiempo $1\/1000$ s es el recíproco de la distancia del polo al origen.

== C.3 Transformada bilineal de un polo

*Enunciado.* Digitalizar el polo $s = -1000$ con $f_s = 16$ kHz usando la transformada
bilineal, y comprobar que el tiempo de decaimiento se conserva.

*Desarrollo.* Se tiene $T = 1\/16000 = 62.5$ microsegundos y

$ (s T)/2 = (-1000 dot 62.5 times 10^(-6))/2 = -0.03125 . $

Sustituyendo en $z = (1 + s T\/2)/(1 - s T\/2)$,

$ z = (1 - 0.03125)/(1 + 0.03125) = (0.96875)/(1.03125) = 0.939394 . $

*Resultado.* $z = 0.939394$, real porque el polo analítico era real.

*Comprobación.* Dos cuentas:

#enum(
  numbering: "1.",
  [Estabilidad: $|z| = 0.939394 < 1$, así que el filtro digital es estable.],
  [Decaimiento: $tau_d = -T \/ ln|z| = -62.5 times 10^(-6) \/ ln(0.939394) = 0.9997$ ms, frente
   a $tau_a = 1$ ms del dominio analógico. La diferencia es de 0.03 por ciento.],
)

Es el mismo control que el ensayo hace con el resonador del formante, donde $tau$ pasa de 25.0
a 25.41 ms. En ambos casos, el mapeo bilineal conserva la constante de tiempo con error
despreciable, y solo la frecuencia sufre el _warping_.

== C.4 La ganancia de Wiener en un bin, con números

*Enunciado.* En un bin se mide $|X| = 25.135$ y se estima una potencia de ruido
$hat(P)_N = 74.484$. Con $alpha = 2$ y $beta = 0.02$, calcular la ganancia de la substracción,
la del Wiener y las magnitudes estimadas.

*Desarrollo.* Primero la SNR instantánea:

$ gamma = (|X|^2)/(hat(P)_N) = (631.78)/(74.484) = 8.482 . $

Substracción:

$ G_"ss" = sqrt(max(1 - 2/8.482, 0.02)) = sqrt(0.7642) = 0.8742 . $

Wiener, con la SNR a priori $xi = 7.13$ obtenida por decisión dirigida:

$ G_"w" = (xi)/(1 + xi) = (7.13)/(8.13) = 0.8770 . $

Magnitudes estimadas:

$ |hat(S)|_"ss" = 0.8742 dot 25.135 = 21.973 , quad
  |hat(S)|_"w" = 0.8770 dot 25.135 = 22.044 . $

*Resultado.* La voz verdadera en ese bin tiene $|S| = 24.674$. Los errores son
$-1.01$ dB y $-0.98$ dB respectivamente (una pérdida pequeña, esperable a 5 dB de SNR).

*Comprobación.* Repetir el cálculo en el bin $F_3$, donde $gamma = 1.996$: la substracción da
$sqrt(max(1 - 2/1.996, 0.02)) = sqrt(0.02) = 0.1414$, mientras el Wiener da 0.0340. Ahí el
primero deja pasar $+11.9$ dB de exceso y el segundo se queda a $-0.45$ dB. Es la diferencia
que el ensayo mide en agregado.
