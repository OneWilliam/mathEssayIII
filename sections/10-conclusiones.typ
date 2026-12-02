= Conclusiones

<sec:conclusiones>

Este ensayo partió de una pregunta concreta: qué aportan la transformada de Fourier y la
transformada de Laplace a dos problemas clásicos del audio, la reducción de ruido y la
separación parcial de voces. La respuesta, sostenida por derivaciones y por mediciones
reproducibles, se puede resumir en cinco puntos.

#enum(
  numbering: "1.",
  [*Son la misma transformada en dominios distintos.* Laplace extiende a Fourier al plano
   complejo; el eje imaginario es el dominio de Fourier. La elección entre ambas no es
   excluyente sino funcional.],
  [*Fourier aporta el espacio de trabajo.* La STFT convierte el problema en un conjunto de
   problemas escalares por bin, y la propiedad de convolución convierte el filtrado en una
   multiplicación. Sin esa diagonalización, ni la substracción ni el Wiener serían
   formulables.],
  [*Laplace aporta el rigor del sistema.* Polos, estabilidad, orden y fase se razonan en $s$.
   El prewarping no es un refinamiento: sin él, un filtro especificado para 3.4 kHz corta en
   2998 Hz.],
  [*Los métodos clásicos funcionan, con un techo medible.* El Wiener mejora el SI-SDR en
   3.9 dB a 5 dB de SNR y la separación ciega alcanza 5.56 dB, pero la máscara ideal llega a
   14.0 dB. La diferencia es información, no implementación.],
  [*Las métricas no son neutrales.* La distorsión log-espectral favorece a los métodos que
   apenas filtran; el SI-SDR favorece la supresión. Reportar una sola cifra es una decisión
   que conviene explicitar.],
)

La conclusión de fondo es que las transformadas no separan nada por sí mismas. Son cambios de
base que hacen visible la estructura —armónica para la voz, distribuida para el ruido— y que
permiten aplicar sobre ella un criterio estadístico. La separación la produce el criterio; la
transformada solo hace que el criterio sea calculable.

Esa distinción, que parece menor, es la que separa una comprensión superficial de una
comprensión operativa. Quien entiende que la máscara es una proyección, que el filtro es un
sistema con polos y que la métrica es una elección, puede diagnosticar por qué un sistema falla
en lugar de probar configuraciones al azar. Esa es, al final, la diferencia entre usar una
herramienta y entenderla.
