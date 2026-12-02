= Separación parcial de voces

<sec:separacion>

== De reducir ruido a separar fuentes

La reducción de ruido supone que una de las componentes es indeseada y la otra es señal. La
separación de voces es más difícil: ambas componentes son señal, ambas son no estacionarias y
ambas tienen estructura armónica parecida. El modelo de la @sec:modelo sigue siendo válido,

$ X(m, f) = sum_(k=1)^K S_k (m, f) + N(m, f) , $

pero ahora hay que decidir, bin por bin, a cuál de las $K$ fuentes asignar la energía.

== Máscaras ideales: la cota

Si se conocieran las fuentes, la máscara óptima en el sentido de minimizar el error cuadrático
sería la _máscara de razón ideal_ (IRM):

$ M_k^"IRM" (m, f) = (|S_k (m, f)|^2)/(sum_(j=1)^K |S_j (m, f)|^2 + |N(m, f)|^2) . $

Su versión binaria, la _máscara binaria ideal_ (IBM), asigna cada bin a la fuente dominante:

$ M_k^"IBM" (m, f) = cases(1 & "si" k = arg max_j |S_j (m,f)|^2, 0 & "en otro caso") . $

Ninguna de las dos es implementable: requieren las fuentes que se quieren estimar. Su valor es
otro. Miden el máximo que puede alcanzar _cualquier_ método de enmascaramiento sobre esa
mezcla, y por tanto convierten una comparación entre métodos en una comparación contra el
límite. En este ensayo la IRM alcanza 14.0 dB de SI-SDR medio y la IBM 13.3 dB, frente a
$-2.1$ dB de la mezcla sin procesar.

Ese resultado ya contiene una lección: el enmascaramiento tiene techo. Aun con información
perfecta, la máscara no recupera la señal original, porque al conservar la fase de la mezcla
introduce error. La diferencia entre 14.0 dB y el infinito es el costo de no modelar la fase.

== Factorización matricial no negativa

Un método ciego clásico es la factorización matricial no negativa (NMF) @lee1999. Se aproxima
la matriz de magnitudes $V = |X| in RR_(>= 0)^(F times T)$ como producto de dos matrices no
negativas,

$ V approx W H , quad W in RR_(>= 0)^(F times R) , quad H in RR_(>= 0)^(R times T) , $

donde cada columna de $W$ es un _espectro base_ y cada fila de $H$ indica cuándo se activa. La
descomposición se obtiene minimizando la divergencia de Kullback-Leibler

$ D_"KL" (V || W H) = sum_(f,t) ( V_(f t) log (V_(f t))/((W H)_(f t)) - V_(f t) + (W H)_(f t) ) , $

con las reglas multiplicativas

$ H <- H dot (W^T (V div (W H)))/(W^T bold(1)) , quad
  W <- W dot (((V div (W H)) H^T))/(bold(1) H^T) , $

que garantizan que la divergencia no aumenta en cada iteración. En la implementación usada, la
divergencia medida en las iteraciones 1, 5, 25, 100 y 200 es estrictamente decreciente, lo que
se reporta como validación en la @sec:metodo.

El paso de la factorización a la separación es otra vez un enmascaramiento de Wiener por
componente:

$ M_r (m, f) = ((W H)_(r, f, m))/(sum_(r') (W H)_(r', f, m)) , quad
  hat(S)_r = M_r dot X . $

El resultado es una separación _parcial_: la NMF no sabe cuántas fuentes hay, ni cuáles son, ni
cómo se agrupan las bases. En este ensayo se usa un rango de seis componentes y se agrupan con
las fuentes verdaderas, lo que se declara explícitamente como _agrupamiento oráculo_. Aun con
esa ayuda, el método alcanza 5.6 dB de SI-SDR medio frente a 14.0 dB de la máscara ideal.

== El problema de permutación

La agrupación anterior esconde la dificultad real. La NMF devuelve componentes sin etiqueta;
asignarlas a hablantes requiere un criterio. Si la asignación se hace por energía o por
frecuencia fundamental, dos mezclas distintas pueden producir agrupaciones distintas, y el
sistema deja de ser útil. Ese es el _problema de permutación_, y es la razón por la que la
separación ciega clásica se estancó: no falla en la descomposición, falla en la etiqueta.

La solución moderna no consiste en mejorar la NMF sino en aprender una representación en la
que las fuentes ya estén separadas, lo que conduce directamente al aprendizaje profundo.

== Qué aporta el aprendizaje profundo, y qué no

Los métodos actuales sustituyen la base fija (senoidales, o espectros NMF) por una base
aprendida. Conv-TasNet @luo2019, por ejemplo, aprende un codificador y un decodificador en el
dominio temporal y estima máscaras en ese espacio, sin STFT explícita; su título lo dice sin
ambigüedad: supera al enmascaramiento ideal en el dominio de la magnitud. Demucs
@defossez2019 y su versión con transformadores híbridos @rouard2023 aplican la misma idea a
música, y TF-Locoformer @saijo2024 combina convolución local con atención sobre
representaciones tiempo-frecuencia. Los trabajos de 2024 y 2025 —revisiones de arreglos de
micrófonos @huang2025, comparaciones entre métodos basados en modelo y basados en datos
@haebumbach2025, encuestas sobre espectrogramas complejos @xie2025, arquitecturas eficientes
como FLASepformer @flasepformer2025 o FasTUSS @fastuss2025 y modelos generativos como DiTSE
@ditse2026— confirman que la tendencia es aprender la representación, no imponerla.

Pero conviene evitar la conclusión fácil de que Fourier quedó obsoleto. Tres observaciones
matizan la historia:

- Los modelos que operan sobre STFT siguen siendo competitivos y más interpretables, y una
  parte importante de la investigación reciente trabaja sobre espectrogramas complejos, es
  decir, sigue hablando el idioma de Fourier @xie2025.
- Un codificador convolucional aprendido no es otra cosa que un banco de filtros: la
  sustitución de la base de Fourier por una base aprendida es un cambio de base, no la
  desaparición del análisis espectral.
- Los métodos de separación siguen evaluándose con métricas derivadas de la descomposición
  espectral, y siguen teniendo el mismo techo de fase que el enmascaramiento clásico cuando
  estiman máscaras reales.

La diferencia real es de información, no de transformada: una red entrenada con miles de horas
ha visto cómo suenan las voces, y esa estadística es la que le permite resolver la permutación
y separar fuentes que un criterio geométrico no puede distinguir.

#figure(
  image("/figures/fig02_fuentes.png", width: 94%),
  caption: [Las dos fuentes sintéticas y su mezcla. La voz 1 tiene una frecuencia fundamental
    cercana a 120 Hz y formantes en 650, 1080 y 2650 Hz; la voz 2, alrededor de 215 Hz y
    formantes en 350, 2100 y 2950 Hz. El solapamiento es amplio, y por eso la separación es
    parcial incluso para la máscara ideal.],
) <fig:fuentes>

#figure(
  image("/figures/fig08_separacion.png", width: 94%),
  caption: [Separación de dos voces con ruido añadido. La máscara ideal recupera la estructura
    armónica casi por completo (15.9 dB en la voz 1); la NMF ciega recupera la envolvente pero
    arrastra ruido y parte de la otra voz (7.0 dB). La diferencia es el precio de no conocer
    las fuentes.],
) <fig:separacion>
