= Reducción de ruido

<sec:ruido>

== El problema en un bin

Fijado un bin $(m, f)$, la mezcla es $Y = S + N$, con $S$ la componente de voz y $N$ la de
ruido. El objetivo es construir un estimador $hat(S) = G dot Y$ con $G$ real, que minimice
algún criterio de error. Nótese que se ha restringido el estimador a una ganancia: no se
intenta recuperar la fase, y esa restricción —que es exactamente la del enmascaramiento— hace
el problema tratable.

== Estimación del ruido

Todo estimador necesita conocer la potencia del ruido. Si el ruido es estacionario, el
periodograma promedio en los tramos sin voz es un estimador consistente. En la práctica se
usa un detector de actividad de voz (VAD) elemental: se calcula la energía por trama, se toma
un percentil bajo como referencia y se promedian las tramas cuya energía no supera ese umbral:

$ hat(P)_N (f) = 1/(|cal(S)|) sum_(m in cal(S)) |Y(m, f)|^2 , quad
  cal(S) = {m : E(m) <= "percentil"_(10) {E}} . $

Es un estimador sesgado —si el percentil es demasiado bajo, subestima el ruido; si es
demasiado alto, incluye voz— y ese sesgo es la causa principal de los fallos que se observan
en la @sec:resultados. Un ruido no estacionario, como el _babble_, rompe la hipótesis y el
método lo paga.

== Substracción espectral

La derivación original de Boll @boll1979 parte de una identidad de potencias. Si voz y ruido
son independientes y de media nula,

$ E|Y|^2 = E|S|^2 + E|N|^2 quad arrow.r.double quad |hat(S)|^2 = |Y|^2 - hat(P)_N . $

Como la estimación puede volverse negativa en bins donde el ruido domina, Berouti y
colaboradores @berouti1979 introducen dos parámetros que siguen presentes en todas las
implementaciones modernas:

$ |hat(S)|^2 = max(|Y|^2 - alpha hat(P)_N, beta hat(P)_N) , quad alpha >= 1, quad 0 < beta << 1 . $

El factor de sobre-sustracción $alpha > 1$ compensa la subestimación del ruido y el piso
$beta$ evita que los bins suprimidos queden exactamente en cero, lo que produciría un
artefacto audible. En forma de ganancia, dividiendo por $|Y|^2$ y escribiendo
$gamma = |Y|^2 \/ hat(P)_N$ para la SNR _a posteriori_,

$ G_"ss" (gamma) = sqrt(max(1 - alpha/gamma, beta)) . $

La @fig:ganancias compara esta regla con las dos siguientes. Obsérvese su forma: por debajo de
$gamma = alpha$ la ganancia satura en $sqrt(beta)$, y por encima crece suavemente hasta uno.
La transición es abrupta, y esa brusquedad es la fuente del _musical noise_ que se discute más
abajo.

== Filtro de Wiener

El criterio anterior no es óptimo bajo ningún sentido estadístico claro. El estimador que
minimiza el error cuadrático medio es el filtro de Wiener @loizou2013. Se busca

$ G^* = op("arg min")_G thin E|S - G Y|^2 , $

con $G$ real. Derivando respecto de $G$ e igualando a cero,

$ dif/(dif G) thin E[(S - G Y)(overline(S) - G overline(Y))] = -2 thin E[overline(Y)(S - G Y)] = 0 , $

de donde, usando el principio de ortogonalidad —el error debe ser ortogonal a los datos—,

$ G^* = (E[S overline(Y)])/(E[|Y|^2]) . $

Bajo independencia entre voz y ruido, $E[S overline(Y)] = E[|S|^2]$, y
$E[|Y|^2] = E[|S|^2] + E[|N|^2]$. Por tanto

$ G^* = (E|S|^2)/(E|S|^2 + E|N|^2) = xi/(1 + xi) , quad xi = (E|S|^2)/(E|N|^2) , $

donde $xi$ es la SNR _a priori_. La @fig:ganancias muestra que, para la misma SNR
instantánea, el Wiener es siempre más conservador que la substracción: suaviza en lugar de
recortar.

La interpretación geométrica es la que da sentido a todo el ensayo. El estimador de Wiener es
la proyección ortogonal de $S$ sobre el subespacio generado por $Y$. Estimar, filtrar y
separar son, en este marco, la misma operación: proyectar.

== Estimación de la SNR a priori

La fórmula requiere $xi$, que no se conoce. La cantidad observable es $gamma = |Y|^2\/hat(P)_N$,
la SNR _a posteriori_. Una primera aproximación sería $xi approx gamma - 1$, que es la que usa
la substracción. Ephraim y Malah @ephraim1984 mostraron que esa elección produce una
estimación ruidosa y propusieron suavizarla temporalmente con la _decisión dirigida_:

$ hat(xi)(m) = alpha_"dd" (G(m-1))^2 gamma(m-1) + (1 - alpha_"dd") max(gamma(m) - 1, 0) , $

con $alpha_"dd"$ cercano a 0.98. El primer término es la SNR del instante anterior, corregida
por la ganancia que efectivamente se aplicó; el segundo es la estimación cruda. El resultado
es un estimador que sigue los cambios de la voz con un retardo de una trama pero no oscila
entre bins vecinos. En este ensayo se usa $alpha_"dd" = 0.98$ y un piso de $-25$ dB.

La formulación completa de Ephraim y Malah, que minimiza el error cuadrático sobre la
_amplitud_ y no sobre la señal, conduce a una expresión con funciones de Bessel modificadas
que no se reproduce aquí; la versión de Wiener usada en el código es su límite práctico y
tiene la ventaja de ser derivable en diez líneas.

== Por qué aparece el musical noise

La @fig:denoise muestra el resultado sobre la mezcla de la @fig:mezcla. La substracción
elimina ruido pero deja un patrón de puntos aislados que suben y bajan entre tramas; el Wiener
lo suaviza, pero a costa de atenuar también la voz. El fenómeno tiene una explicación directa
en la regla de ganancia: si $gamma$ fluctúa alrededor de $alpha$, la ganancia salta entre
$sqrt(beta)$ y valores cercanos a uno. Cada salto es una modulación abrupta de la señal, y el
oído la percibe como tonos cortos y aleatorios.

La lección es que el problema de reducción de ruido no es solo de error cuadrático: es también
de _consistencia temporal_ del estimador. Los métodos modernos que se citan en la
@sec:separacion atacan precisamente eso, pero lo hacen aprendiendo la estructura de la voz en
lugar de imponerla con una regla.

#figure(
  image("/figures/fig01_mezcla.png", width: 94%),
  caption: [Señal de prueba en el dominio del tiempo (arriba) y su STFT (abajo). La voz ocupa
    bandas armónicas estrechas y deja pausas; el ruido rosa está repartido en todo el plano.
    Esa diferencia de estructura es lo que explota el enmascaramiento.],
) <fig:mezcla>

#figure(
  image("/figures/fig03_denoise.png", width: 94%),
  caption: [Reducción de ruido sobre la mezcla de la @fig:mezcla a 5 dB de SNR. La
    substracción espectral elimina ruido pero deja _musical noise_; el Wiener suprime más y
    conserva mejor la estructura armónica. La máscara oráculo (no mostrada) alcanza 18.9 dB de
    SI-SDR frente a 8.9 dB del Wiener.],
) <fig:denoise>

#figure(
  image("/figures/fig05_ganancias.png", width: 56%),
  caption: [Regla de ganancia de cada estimador en función de la SNR instantánea. La
    substracción recorta con un piso constante; el Wiener tiende a uno de forma suave; el
    oráculo usa la SNR verdadera y marca la cota.],
) <fig:ganancias>
