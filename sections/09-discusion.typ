= Discusión

<sec:discusion>

== La tesis, contrastada

El ensayo sostuvo al comienzo que Fourier decide _qué_ se filtra y Laplace _cómo_ se construye
el sistema que filtra. Los resultados permiten precisar esa afirmación con tres evidencias.

Primero, *la reducción de ruido es un problema de ganancias por frecuencia*. Las dos reglas
derivadas —substracción y Wiener— son funciones de la SNR instantánea, y su diferencia
experimental (1.5 dB de SI-SDR) proviene de la forma de la curva, no de la transformada. La
transformada solo aporta el espacio donde esa curva tiene sentido.

Segundo, *Laplace no interviene en la máscara sino en el filtro*. Ninguno de los resultados de
las @tbl:denoise y @tbl:separacion depende de la transformada de Laplace. Lo que depende de
ella es la corrección del prototipo (sin prewarping el corte se desplaza 402 Hz) y la garantía
de estabilidad del filtro digital. Es un papel menos vistoso, pero sin él el sistema no se
puede especificar.

Tercero, *la cota oráculo cuantifica el límite del enfoque*. La distancia entre el mejor método
ciego y la máscara ideal —10 dB en reducción de ruido, 8.4 dB en separación— no se cierra
mejorando la regla de ganancia. Se cierra cambiando de información: o se conoce más sobre las
fuentes, o se aprende su estadística con datos.

== Por qué las métricas discrepan

La @tbl:denoise contiene una aparente contradicción: la LSD del Wiener (6.50 dB) es peor que la
de la mezcla sin procesar (2.40 dB), aunque el Wiener gane en SI-SDR y en SNR segmental.

No es un error. La LSD mide la diferencia en decibelios entre magnitudes, y por tanto castiga
la atenuación: si el estimador suprime 6 dB de más en una banda, la métrica lo registra como
6 dB de error, aunque el resultado suene mejor. Un método que no hace nada tiene LSD baja por
construcción. La SI-SDR, en cambio, normaliza la escala y penaliza el error relativo; la SNR
segmental hace algo parecido en el dominio del tiempo.

La lección metodológica es que *ninguna métrica objetiva es neutral*. Reportar una sola cifra
es una decisión de diseño que favorece a un tipo de método. Por eso este ensayo reporta tres
métricas y discute sus desacuerdos en lugar de elegir la más favorable.

== El techo del enmascaramiento

Hay un límite que aparece en todos los experimentos y que conviene aislar: incluso con
información perfecta, el enmascaramiento no reconstruye la señal. La IRM, que conoce las
fuentes, se queda en 14.0 dB. Tres causas contribuyen:

- *La fase.* La máscara conserva la fase de la mezcla. Cuando dos fuentes se suman, la fase
  resultante no coincide con la de ninguna de ellas, y el error es irreducible sin estimarla.
- *La inconsistencia.* Una máscara que varía abruptamente entre tramas produce una señal que no
  corresponde a ningún espectrograma válido. El algoritmo de Griffin-Lim @griffin1984 existe
  precisamente para reparar esa inconsistencia.
- *La no estacionariedad.* La ventana de 32 ms impone que la señal sea localmente estacionaria;
  los transitorios de las consonantes no lo son.

Ninguna de estas causas se resuelve con más resolución o más solapamiento: son propiedades del
modelo, no del analizador. Esto explica por qué la investigación reciente se desplazó hacia
representaciones aprendidas y hacia la estimación de fase @xie2025.

== Del método clásico al aprendizaje profundo

La comparación con la literatura reciente permite situar los resultados sin exagerarlos. Los
trabajos de 2024 y 2025 muestran tres movimientos claros:

#enum(
  numbering: "1.",
  [*Bases aprendidas.* Conv-TasNet @luo2019 y sus descendientes sustituyen la STFT por un
   codificador entrenado. La separación deja de depender de una base fija, pero el principio
   —descomponer, enmascarar, recomponer— se mantiene intacto.],
  [*Contexto largo.* Los transformadores y los modelos de doble camino @saijo2024 explotan
   dependencias que una ventana de 32 ms no puede ver. Esa es la respuesta directa al problema
   de la no estacionariedad.],
  [*Eficiencia y despliegue.* Una parte creciente de la literatura se ocupa del costo
   computacional y de la poda @sepprune2026, lo que indica que el problema ya no es solo de
   calidad sino de ingeniería de sistemas.],
)

Situar los resultados de este ensayo en ese mapa es sencillo: 14.0 dB de SI-SDR para la
máscara ideal es una cota que un sistema entrenado supera, porque no está obligado a conservar
la fase de la mezcla ni a usar una base fija. Pero el ejercicio conserva valor: sin la cota
oráculo, un número como 5.56 dB no dice nada; con ella, dice exactamente cuánto falta.

== Límites del estudio

Conviene enumerarlos sin adornos:

- *Fuentes sintéticas.* El modelo fuente-filtro captura la estructura armónica pero no la
  variabilidad real del habla. Los valores absolutos no son transferibles a voz natural.
- *Una sola mezcla por condición.* No se reportan intervalos de confianza porque no hay
  repeticiones suficientes; las comparaciones entre métodos son consistentes en todas las
  condiciones probadas, pero las cifras individuales tienen incertidumbre no cuantificada.
- *Modelo anecoico.* No hay reverberación, que es el factor que más degrada la separación en
  condiciones reales.
- *Métricas objetivas.* No se usan PESQ ni STOI, que requieren implementaciones adicionales y
  están orientadas a inteligibilidad. Un lector podría argumentar que el Wiener, con su
  supresión agresiva, suena peor de lo que indican las métricas; sin una prueba perceptual no
  se puede responder.
- *NMF con agrupamiento oráculo.* El resultado de 5.56 dB es una cota superior del método
  ciego, no su desempeño real.

== Trabajo futuro

Tres extensiones serían las más informativas. La primera, repetir el protocolo con voz real y
mezclas de una base pública, para comprobar si el orden entre métodos se mantiene. La segunda,
incorporar reverberación mediante el método de imágenes @allen1979 y medir la degradación. La
tercera, añadir una etapa de reconstrucción de fase —Griffin-Lim o una red— para separar el
error debido a la máscara del error debido a la fase.
