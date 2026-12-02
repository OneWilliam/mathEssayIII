= Apéndice A: derivaciones

<sec:apendice>

#set heading(numbering: none)

== A.1 Parseval

Partiendo de la definición y usando el teorema de Fubini,

$ integral_(-infinity)^(infinity) |X(omega)|^2 dif omega
  = integral integral integral x(t) overline(x(t')) e^(-j omega t) e^(j omega t')
    dif t dif t' dif omega . $

La integral en $omega$ es $2 pi delta(t - t')$, de modo que

$ integral |X(omega)|^2 dif omega = 2 pi integral |x(t)|^2 dif t , $

que es la identidad usada en la validación de la @tbl:validaciones. Su lectura física es que
la transformada conserva la energía: filtrar no crea ni destruye información, solo la
redistribuye.

== A.2 Mapeo de polos en la transformada bilineal

Sea $z = (1 + s T\/2)\/(1 - s T\/2)$. Evaluando en el eje imaginario, $s = j omega_a$,

$ z = (1 + j omega_a T\/2)/(1 - j omega_a T\/2) , $

cuyo módulo es uno y cuya fase es $omega_d = 2 arctan(omega_a T \/ 2)$. Invirtiendo,

$ omega_a = 2/T tan((omega_d T)/2) , $

que es la relación de warping. Para $s = sigma + j omega$ con $sigma < 0$,

$ |1 + s T\/2|^2 = (1 + sigma T\/2)^2 + (omega T\/2)^2 < (1 - sigma T\/2)^2 + (omega T\/2)^2
  = |1 - s T\/2|^2 , $

de modo que $|z| < 1$: el semiplano izquierdo se aplica dentro del círculo unitario. La
estabilidad del filtro digital queda demostrada, no supuesta.

== A.3 Filtro de Wiener con error complejo

Si se permite una ganancia compleja $G$, el problema

$ min_G thin E|S - G Y|^2 $

tiene por solución $G = E[S overline(Y)] \/ E[|Y|^2]$, que bajo independencia vale
$xi\/(1+xi)$ y es por tanto real. Es decir, la ganancia óptima en el sentido de mínimo error
cuadrático ya es real: no se pierde nada al restringirse a máscaras. Lo que se pierde es
óptimo respecto de otro criterio, no de este.

El error mínimo alcanzable vale $E|S|^2 \/ (1 + xi)$, que decrece con la SNR a priori. Esa
expresión es la que justifica la forma de la @fig:ganancias: el estimador no puede hacer nada
mejor que reducir el error en la proporción que dicta la SNR.

== A.4 Actualizaciones multiplicativas de la NMF

La divergencia de Kullback-Leibler entre $V$ y $W H$ tiene gradientes

$ nabla_W D = -V div (W H) H^T + bold(1) H^T , quad
  nabla_H D = -W^T (V div (W H)) + W^T bold(1) . $

Igualando a cero con un paso multiplicativo —esto es, escribiendo la actualización como el
producto de la matriz por el cociente entre el término positivo y el negativo— se obtienen las
reglas de la @sec:separacion. La propiedad de monotonía se demuestra por mayorización: cada
actualización minimiza una función auxiliar que acota superiormente la divergencia y coincide
con ella en el punto actual. En la práctica basta comprobar que la divergencia decrece, que es
lo que se reporta como validación.

== A.5 Símbolos

#figure(
  table(
    columns: (auto, auto),
    align: (left, left),
    table.hline(stroke: 0.8pt),
    [*Símbolo*], [*Significado*],
    table.hline(stroke: 0.4pt),
    [$x(t)$, $x[n]$], [señal continua y muestreada],
    [$X(omega)$ y $X(s)$], [transformadas de Fourier y de Laplace],
    [$H(s)$, $H(z)$], [función de transferencia analógica y digital],
    [$w$, $N_"fft"$, $H$], [ventana, longitud de trama y salto],
    [$S_k$, $N$, $Y$], [fuente $k$, ruido y mezcla en la STFT],
    [$gamma$, $xi$], [SNR a posteriori y a priori],
    [$G$, $M$], [ganancia de reducción de ruido y máscara de separación],
    [$alpha$, $beta$], [sobre-sustracción y piso espectral],
    [$alpha_"dd"$], [factor de la decisión dirigida],
    [$W$, $H$ (NMF)], [bases espectrales y activaciones],
    [$"SI-SDR"$, $"SDR"$, $"SIR"$, $"SAR"$], [métricas de calidad y separación],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Símbolos usados en el documento.],
) <tbl:simbolos>
