# Pregunta de investigación

**¿Qué rasgos de forma y qué palabras distinguen los tuits etiquetados como positivos de los etiquetados como
negativos en Sentiment140 (`stanfordnlp/sentiment140`, 1,6 millones de tuits de 2009), y cuáles de esas
diferencias se sostienen cuando se tienen en cuenta los artefactos de cómo se construyó el dataset?**

Las etiquetas de Sentiment140 no las puso una persona: se asignaron automáticamente según el emoticono del
tuit (`:)` positivo, `:(` negativo), que después se borró del texto (Go, Bhayani y Huang, 2009). Por eso la
pregunta no es «qué siente la gente», sino qué distingue a las dos etiquetas y qué parte de eso es un
efecto de la recogida de datos.

## Subpreguntas

1. **Calidad y estructura (SQ1).** ¿Cuántos registros se pueden usar? ¿Qué columnas, duplicados, etiquetas
   contradictorias, codificaciones y restos del etiquetado hay, y cómo se reparten las etiquetas?
   → `queries/01_resumen_dataset.sql`, `queries/02_calidad.sql`
2. **Rasgos de forma (SQ2).** ¿En cuántos puntos porcentuales difieren los positivos y los negativos en el uso de
   menciones, URLs, hashtags, exclamaciones, preguntas, palabras en mayúsculas, negaciones y letras alargadas?
   ¿Y en la longitud? → `queries/03_rasgos.sql`, `queries/03b_longitud.sql`
3. **Palabras (SQ3).** ¿Qué palabras están más asociadas a cada etiqueta, contando tuits y no apariciones?
   ¿Se mantienen si cada usuario aporta un solo tuit?
   → `queries/04_palabras.sql`, `queries/04b_palabras_resumen.sql`, `queries/04c_palabras_un_tuit_por_usuario.sql`
4. **Fecha como factor de confusión (SQ4).** ¿Depende la etiqueta de la fecha de recogida? Si es así, ¿se
   mantienen las diferencias de SQ2 al comparar solo tuits del mismo día?
   → `queries/05_fecha_etiqueta.sql`, `queries/06_rasgos_por_dia.sql`
5. **Validación con etiquetas humanas (SQ5).** ¿Las diferencias de SQ2 tienen la misma dirección en el test
   etiquetado a mano por personas (359 tuits positivos o negativos)? → `queries/07_test_manual.sql`
6. **Usuarios muy activos (SQ6).** ¿Cuánto pesan los usuarios con muchos tuits (bots incluidos) y cambian las
   conclusiones si cada usuario aporta un único tuit?
   → `queries/08_usuarios.sql`, `queries/08b_top_usuarios.sql`, `queries/08c_rasgos_un_tuit_por_usuario.sql`

## Qué NO se pregunta (y por qué)

- **Cómo evoluciona el sentimiento en el tiempo:** desde el 2009-06-17 solo hay tuits negativos (SQ4), así que
  la fecha refleja la recogida y no el ánimo.
- **Qué porcentaje de tuits es positivo:** el 50/50 lo impuso quien construyó el dataset.
- **Comparar idiomas o acentos:** los caracteres no ASCII se perdieron en la fuente (aparecen como `ï¿½`).
