= Modelo de la mezcla

<sec:modelo>

== Modelo convolutivo

En un recinto real, cada fuente $s_k (t)$ llega al micrófono filtrada por la respuesta al
impulso del canal $h_k (t)$, que incluye la propagación directa y las reflexiones. La señal
registrada es

$ x(t) = sum_(k=1)^K (h_k * s_k)(t) + n(t) , $

y en el dominio de Fourier

$ X(omega) = sum_(k=1)^K H_k (omega) S_k (omega) + N(omega) . $

La respuesta $h_k$ puede modelarse con el método de imágenes @allen1979: cada reflexión es una
fuente virtual con retardo y atenuación, de modo que

$ h_k (t) = sum_(r) a_r delta(t - tau_r) . $

En el plano de Laplace, cada reflexión aporta un término $e^(-s tau_r)$ y la sala completa
tiene una función de transferencia racional con polos que describen la reverberación. Esta es
la forma rigurosa de decir que el canal acústico es un sistema LTI y que su efecto es una
convolución, no una suma.

== Modelo anecoico

Cuando la distancia a la fuente es pequeña y la sala está tratada, la reflexión dominante es la
directa y $h_k (t) approx a_k delta(t - tau_k)$. Despreciando los retardos, que solo desplazan
la señal, queda el modelo aditivo

$ x(t) = sum_(k=1)^K a_k s_k (t) + n(t) , $

que es el que se usa en la mayoría de los trabajos de separación de fuentes y también en este
ensayo. Es una simplificación fuerte —ignora la reverberación, que es precisamente lo que
destruye la dispersión de las fuentes en el tiempo— y conviene tenerla presente al interpretar
los resultados.

== Modelo en tiempo-frecuencia

Aplicando la STFT y usando que la transformada es lineal,

$ X(m, f) = sum_(k=1)^K a_k S_k (m, f) + N(m, f) + epsilon(m, f) , $

donde $epsilon$ recoge el error de la hipótesis de estacionariedad local y el efecto de la
ventana sobre las componentes no estacionarias. Bajo el modelo aditivo, cada bin $(m, f)$ es
una suma de contribuciones complejas, y el problema de separación se reduce a estimar, para
cada bin, cuánto corresponde a cada fuente.

La forma estándar de hacerlo es el _enmascaramiento_: se estima una máscara $M_k (m, f)$ y se
reconstruye

$ hat(S)_k (m, f) = M_k (m, f) X(m, f) . $

Toda la dificultad se ha trasladado a la elección de $M_k$. Nótese que la máscara es real, de
modo que la fase estimada es siempre la de la mezcla. Esta decisión, que parece una renuncia,
es en realidad una elección sensata: la fase de una suma de fuentes no es la fase de ninguna
de ellas, y estimarla es un problema aparte que la literatura aborda con métodos específicos
@xie2025.

== Qué es identificable

Antes de medir conviene saber qué se puede esperar. Con una sola mezcla y sin información
adicional, el problema es indeterminado por dos razones:

- *Escala.* Si se multiplica una fuente por $alpha$ y se divide la máscara por $alpha$, la
  mezcla es la misma. Por eso las métricas deben ser invariantes a escala, y por eso el SI-SDR
  corrige la escala antes de medir @leroux2019.
- *Permutación.* El orden de las fuentes no está determinado por los datos. Un separador puede
  devolver las voces en cualquier orden, y comparar sin resolver esa ambigüedad produce
  resultados sin sentido. En la @sec:separacion se resuelve con las fuentes verdaderas y se
  declara explícitamente como "agrupamiento oráculo".

Estas dos indeterminaciones explican por qué la literatura de separación reporta métricas por
fuente y no una única cifra, y por qué la comparación con una cota oráculo es más informativa
que la comparación entre métodos.
