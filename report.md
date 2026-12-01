# Informe: qué distingue los tuits etiquetados como positivos y negativos en Sentiment140

Pregunta y subpreguntas en [`question.md`](question.md). Cada cifra indica el archivo de `results/` del que sale.
Notación: *k / n* = casos con el rasgo / tuits del grupo; *pp* = puntos porcentuales; IC = intervalo de
confianza al 95 % (Newcombe para diferencias, Wilson para proporciones).

## Respuesta corta

Tres diferencias se mantienen en las cuatro comprobaciones (base limpia, mismo día, un tuit por usuario y test
etiquetado por personas):

- los tuits **negativos** usan mucha más **negación**: −19,07 pp;
- los **positivos** usan más **exclamaciones**: +10,54 pp;
- los **positivos** llevan más **URLs**: +3,13 pp, casi el doble.

Las **menciones** (+17,11 pp en train) se sostienen en train pero no se confirman en el test humano. El resto
de rasgos de forma difiere en menos de 1,1 pp. Por palabras, lo negativo es tristeza, enfermedad y planes que
fallan; lo positivo, agradecimientos, felicitaciones y convenciones de Twitter (`#followfriday`).

Lo que **no** se puede responder con este dataset es cualquier cosa sobre el tiempo: la etiqueta depende de la
fecha de recogida. Tampoco el porcentaje real de tuits positivos, porque el 50/50 se impuso al construirlo.

## 1. Calidad y estructura (SQ1)

Fuentes: `results/01_resumen_dataset.csv`, `results/02_calidad.csv`, `results/02b_entidades_emoticonos.csv`.

| Hecho | Cifra | n |
|---|---|---|
| Filas de train / test | 1 600 000 / 498 | — |
| Etiquetas en train: negativo (0) / positivo (4) / neutro (2) | 800 000 / 800 000 / 0 | 1 600 000 |
| Etiquetas en test: 0 / 2 / 4 | 177 / 139 / 182 | 498 |
| `query` = `NO_QUERY` en train (columna vacía de hecho) | 1 600 000 (100 %) | 1 600 000 |
| Fichero ordenado por etiqueta: última fila negativa / primera positiva | 799 999 / 800 000 | 1 600 000 |
| `tweet_id` repetidos (todos con etiqueta opuesta y el mismo texto) | 1 685 ids, 3 370 filas | 1 600 000 |
| Filas con un texto que tiene etiquetas contradictorias | 3 500 | 1 596 630 |
| Repeticiones con la misma etiqueta (se conserva la primera) | 13 883 | 1 596 630 |
| **Base limpia (`train_clean`)** | **1 579 247** (791 281 pos. / 787 966 neg.) | 1 600 000 |
| Textos con entidades HTML (`&quot;` `&amp;` `&lt;` `&gt;`) | 94 458 (5,90 %) | 1 600 000 |
| Textos > 140 caracteres: crudo / limpio | 17 174 / 587 | 1 600 000 |
| Textos con carácter perdido `ï¿½` | 4 051 (0,25 %) | 1 600 000 |
| Espacio final o doble: train / test | 99,66 % (1 594 530) / 13,05 % (65) | 1 600 000 / 498 |
| Emoticonos del etiquetado que quedaron / otros emoticonos | 13 / 25 984 tuits | 1 600 000 |
| Textos del test que aparecen en train | 0 | 498 |

**Cuadre:** 1 600 000 = 1 579 247 + 3 370 + 3 500 + 13 883 (comprobado en `scripts/verify.py`).

Interpretación: el espacio final o doble está en el 99,66 % de train y solo en el 13,05 % del test, que no se
construyó borrando emoticonos. Es la huella del proceso de etiquetado, no del tuit, y por eso no se usa como
rasgo (regla 4 de `CLAUDE.md`).

## 2. Rasgos de forma (SQ2)

Fuente: `results/03_rasgos.csv` (base limpia: n = 791 281 positivos y 787 966 negativos) y `results/03b_longitud.csv`.

| Rasgo | Positivos k (%) | Negativos k (%) | Dif. pp [IC 95 %] | Lectura |
|---|---|---|---|---|
| Negación (*not, no, never, can't*…) | 122 398 (15,47 %) | 272 178 (34,54 %) | **−19,07** [−19,21; −18,94] | relevante |
| Mención `@usuario` | 435 469 (55,03 %) | 298 825 (37,92 %) | **+17,11** [16,96; 17,26] | relevante |
| Exclamación `!` | 280 799 (35,49 %) | 196 605 (24,95 %) | **+10,54** [10,39; 10,68] | relevante |
| URL | 49 983 (6,32 %) | 25 119 (3,19 %) | **+3,13** [3,06; 3,20] (razón 1,98) | pequeña |
| Palabra en MAYÚSCULAS (≥ 3 letras) | 92 889 (11,74 %) | 84 210 (10,69 %) | +1,05 [0,95; 1,15] | pequeña |
| Alargamiento (*sooo*) | 60 159 (7,60 %) | 65 857 (8,36 %) | −0,76 [−0,84; −0,67] | despreciable |
| Hashtag | 20 314 (2,57 %) | 14 985 (1,90 %) | +0,67 [0,62; 0,71] | despreciable |
| Interrogación `?` | 85 037 (10,75 %) | 80 491 (10,22 %) | +0,53 [0,44; 0,63] | despreciable |
| Carácter perdido `ï¿½` | 2 720 (0,34 %) | 1 304 (0,17 %) | +0,18 [0,16; 0,19] | despreciable (artefacto) |

Criterio de lectura (Skill `comparar-proporciones`): menos de 1 pp, despreciable; de 1 a 5 pp, pequeña; más
de 5 pp, relevante. Con estos n, los 9 IC excluyen el 0, incluso en diferencias de 0,18 pp; por eso se juzga el tamaño.

**Longitud** (texto limpio): los negativos son algo más largos. Media de 73,34 frente a 72,40 caracteres,
mediana de 69 frente a 68 y 13,68 frente a 12,81 palabras de media (n = 787 966 / 791 281). Es una diferencia
de alrededor de 1 carácter: despreciable.

## 3. Palabras (SQ3)

Fuente: `results/04_palabras.csv` y `results/04b_palabras_resumen.csv`. Se cuentan tuits que contienen la palabra
(sin menciones ni URLs). De 277 340 palabras distintas, 1 617 aparecen en ≥ 1 000 tuits y son las analizadas
(n = 1 579 247 tuits; 3 548 se quedan sin palabras al quitar menciones y URLs).

| Más asociadas a **negativo** | tuits pos. / neg. | log OR [IC] | Más asociadas a **positivo** | tuits pos. / neg. | log OR [IC] |
|---|---|---|---|---|---|
| sad | 1 420 / 26 945 | −2,98 [−3,03; −2,93] | followfriday | 2 678 / 160 | 2,81 [2,65; 2,97] |
| bummed | 91 / 1 730 | −2,95 [−3,16; −2,74] | congratulations | 1 408 / 101 | 2,63 [2,43; 2,83] |
| gutted | 76 / 1 317 | −2,85 [−3,08; −2,62] | welcome | 6 624 / 599 | 2,41 [2,32; 2,49] |
| depressed | 82 / 1 275 | −2,74 [−2,97; −2,52] | vip | 1 590 / 154 | 2,33 [2,16; 2,49] |
| hurts | 435 / 6 402 | −2,70 [−2,80; −2,60] | congrats | 3 291 / 444 | 2,00 [1,90; 2,10] |
| throat | 202 / 2 588 | −2,56 [−2,70; −2,41] | thank | 15 343 / 2 234 | 1,94 [1,90; 1,98] |
| headache | 412 / 4 696 | −2,44 [−2,54; −2,34] | thanks | 34 025 / 5 702 | 1,82 [1,79; 1,85] |
| sick | 1 358 / 13 860 | −2,34 [−2,40; −2,29] | smile | 2 613 / 375 | 1,94 [1,83; 2,05] |

(Lista completa de 25 + 25 en el CSV.) Hay tres grupos de palabras negativas: tristeza (*sad, depressed,
upset*), salud (*throat, headache, sick, stomach, ache*) y planes que fallan (*cancelled, unfortunately*).
Las positivas son sobre todo actos sociales (*thanks, congrats, welcome*) y convenciones de Twitter de 2009
(*followfriday*, *ff*).

**Sensibilidad a los usuarios muy activos** (`results/04c_palabras_un_tuit_por_usuario.csv`; un tuit por usuario,
n = 308 240 positivos y 345 373 negativos): las **50 de 50** palabras mantienen el signo y su IC 95 % sigue excluyendo
el 0. Solo hay una excepción clara en el tamaño: *vip* pasa de 1 590 a 87 tuits positivos y su log OR baja de 2,33
a 0,75 [0,39; 1,10]. Es decir, casi toda su asociación venía de unos pocos usuarios que la repetían, y no se
interpreta como una palabra positiva en general. *ff* también baja, de 1,44 a 1,09. Las demás cambian poco: por
ejemplo, *sad* pasa de −2,98 a −3,07 y *thanks*, de 1,82 a 1,80.

## 4. La fecha como factor de confusión (SQ4)

Fuente: `results/05_fecha_etiqueta.csv` y `results/06_rasgos_por_dia.csv`.

- Los positivos solo existen entre el 2009-04-06 22:22:45 y el 2009-06-16 08:40:50 (PDT). Del 17 al 25 de junio
  hay 243 206 tuits en la base limpia y **el 100 % son negativos**. El 16 de junio, el 35,88 % de 66 998 son
  positivos; en los 38 días anteriores con datos, entre el 56,21 % (2009-05-23, n = 169) y el 64,53 % (2009-05-17, n = 39 602).
- Conclusión: ni la fecha ni la hora sirven para estudiar el ánimo. Cualquier gráfica temporal mostraría la
  forma en que se recogieron los datos.
- ¿Explica la fecha los rasgos de SQ2? Se recalcularon comparando solo tuits del mismo día (Mantel-Haenszel,
  39 días con ≥ 30 tuits de cada etiqueta; n = 791 281 positivos y 544 760 negativos):

| Rasgo | Dif. bruta en la ventana común | Dif. mismo día [IC 95 %] |
|---|---|---|
| Mención | +17,31 | +17,31 [17,14; 17,48] |
| Exclamación | +10,64 | +10,61 [10,46; 10,77] |
| URL | +3,21 | +3,21 [3,14; 3,28] |
| Negación | −18,90 | −18,86 [−19,01; −18,71] |

Las diferencias apenas cambian (≤ 0,04 pp en los 9 rasgos): la fecha confunde la etiqueta, pero **no** explica los rasgos.

## 5. Contraste con etiquetas humanas (SQ5)

Fuente: `results/07_test_manual.csv`. Test sin neutros: n = 182 positivos y 177 negativos. Con este n, el IC tiene
una anchura de unos ±8-9 pp: se compara la **dirección**, no la magnitud.

| Rasgo | Test dif. pp [IC 95 %] | Train dif. pp | ¿Mismo signo? | ¿IC del test excluye 0? |
|---|---|---|---|---|
| Negación | −19,52 [−27,59; −11,23] (20/182 frente a 54/177) | −19,07 | sí | **sí** |
| Exclamación | +17,04 [7,74; 25,93] (67/182 frente a 35/177) | +10,54 | sí | **sí** |
| URL | +10,69 [3,08; 18,22] (39/182 frente a 19/177) | +3,13 | sí | **sí** |
| Mención | +8,22 [−0,76; 17,00] (53/182 frente a 37/177) | +17,11 | sí | no |
| Interrogación | −9,78 [−16,42; −3,34] (11/182 frente a 28/177) | +0,53 | **no** | sí |
| Mayúsculas, hashtag, alargamiento, carácter perdido | entre −0,72 y +2,19, todos con IC que incluye 0 | — | — | no |

Lectura: negación, exclamación y URL se confirman con etiquetas puestas por personas. La interrogación va en
sentido contrario en el test: con las etiquetas por emoticono, las preguntas no separan las clases, y en el
test humano las preguntas son más de tuits negativos. El test se recogió buscando productos y personas (`query`
= *nike, gm, time warner*…), es otra población, y la diferencia en train es despreciable (+0,53 pp). Así que no
se saca conclusión sobre las preguntas.

## 6. Usuarios muy activos (SQ6)

Fuentes: `results/08_usuarios.csv`, `results/08b_top_usuarios.csv`, `results/08c_rasgos_un_tuit_por_usuario.csv`.

- En la base limpia hay 653 613 usuarios; 402 071 tienen un solo tuit. 6 130 usuarios con ≥ 20 tuits reúnen
  221 079 tuits (el 14,0 % de 1 579 247), y 391 de esos 6 130 tienen una sola etiqueta.
- Hay bots claros: `lost_dog` publica 549 tuits, todos negativos y con un solo texto, «I am lost. Please help
  me find a good home.»; `what_bugs_u` tiene 246, todos positivos.
- **Sensibilidad**, con un tuit por usuario (n = 308 240 positivos y 345 373 negativos): negación −18,58 pp
  [−18,78; −18,38], mención +15,20 [14,96; 15,43], exclamación +10,70 [10,48; 10,92] y URL +2,96 [2,86; 3,06].
  Las conclusiones no cambian; la mención baja 1,9 pp.

## Cómo se ha comprobado cada resultado

| Comprobación | Qué demuestra | Dónde |
|---|---|---|
| Recuento del CSV original con el módulo `csv` de Python (sin pyarrow ni DuckDB) | la carga no pierde ni duplica filas | `results/verificacion.csv` |
| Cuadre 1 600 000 = limpia + excluidas | ninguna fila desaparece sin motivo | idem |
| Los 9 rasgos × 2 etiquetas recalculados en Python puro (`html.unescape`, `re`; alargamiento con `\1`, que el SQL no puede usar) | el SQL cuenta lo que dice contar | idem (18 comprobaciones) |
| IC de Newcombe recalculados en Python | las macros SQL están bien | idem (18 comprobaciones) |
| 6 palabras de la tabla 04 recontadas en Python | el troceado en palabras es correcto | idem (12 comprobaciones) |
| Suma de junio (243 206) y 0 positivos desde el 17 de junio | las cifras del informe que no están en una sola celda | idem |
| Reejecución de todas las consultas y comparación del SHA-256 de cada CSV | el análisis es repetible byte a byte | `results/manifest.csv` + `verificacion.csv` |
| Revisión manual de 40 tuits × 8 rasgos (320 comprobaciones) | los rasgos significan lo que se lee | `results/09_revision_manual_notas.md` |
| Estratificación por día y un tuit por usuario (rasgos y palabras) | ni la fecha ni los bots explican los efectos | SQ3, SQ4 y SQ6 |
| Test etiquetado a mano | los efectos no son solo del etiquetado por emoticono | SQ5 |
| Servidor MCP: consulta correcta y `CREATE TABLE` rechazado | el MCP está en solo lectura | `results/mcp_solo_lectura.csv` |

Resultado: **73 de 73** comprobaciones automáticas correctas (`results/verificacion.csv`) y 320 de 320 en la
revisión manual.

## Errores de la IA: cómo se detectaron y qué se cambió

1. **SHA-256 inventado.** Al escribir `scripts/common.py`, la IA puso un SHA-256 del zip con aspecto real, pero
   sin haberlo calculado. *Detección:* la primera descarga se rechazó («SHA-256 inesperado»). *Cambio:* se
   calculó el hash real y se aceptó solo porque el tamaño (81 363 704 bytes) coincide con el `download_size`
   de la ficha de Hugging Face. Se añadió la regla 13 de `CLAUDE.md`: ningún número que no salga de una
   ejecución.
2. **`USING SAMPLE` muestrea antes del `WHERE`.** En la exploración, «6 ejemplos de textos con caracteres
   raros» salieron vacíos aunque el recuento daba miles. *Detección:* la contradicción entre el recuento y la
   lista vacía. *Cambio:* las muestras se hacen con `ORDER BY hash(row_id)` (`queries/09`), y está en la
   regla 1 de `CLAUDE.md` y en la Skill `comparar-proporciones`.
3. **Rasgos medidos sobre URLs y menciones.** La primera versión marcaba como «alargamiento» la `www` de las
   URLs y las letras triples de los nombres de usuario, y como pregunta el `?` de una URL. *Detección:*
   revisión manual de la muestra (`results/09_revision_manual_notas.md`). *Impacto*
   (`results/10_impacto_error_urls.csv`): 20 068 falsos positivos de alargamiento, y la diferencia pasó de
   **+0,05 a −0,76 pp, con el signo cambiado**. También hubo 6 078 falsos positivos en mayúsculas y 574 en
   interrogación. Se guardan los resultados de antes en `results/errores_ia/`. *Cambio:* columna `body`
   (sin URLs ni menciones), regla 6 de `CLAUDE.md` y verificación independiente en Python.
4. **Emoticonos residuales buscados en el texto crudo.** El patrón incluía `<3`, pero en crudo llega como
   `&lt;3`, así que nunca coincidía. *Detección:* `02b_entidades_emoticonos.csv` mostraba `&lt;` mucho más en
   positivos (11 582 frente a 6 940), lo que no cuadraba con un signo de «menor que». *Cambio:* se busca sobre
   el texto limpio; el recuento pasó de 14 815 a 25 984 tuits.
5. **Cifra mal escrita en la Skill del dataset.** Se escribió «248 405 tuits del 17 al 25 de junio» cuando la
   suma de `results/05_fecha_etiqueta.csv` da 243 206. *Detección:* relectura cifra a cifra contra el CSV.
   *Cambio:* se corrigió y la suma pasó a ser una comprobación automática de `scripts/verify.py`.
6. **Expresión SQL sin sentido** (`… * 0 + …`) en el primer borrador de `02_calidad.sql`. *Detección:*
   relectura antes de ejecutar. *Cambio:* se reescribió como un recuento directo.

Lección general: los errores 3, 4 y 5 daban cifras plausibles y no fallaban, y solo los encontró una
comprobación por otro camino. Por eso cada cifra del informe tiene una comprobación en `verify.py` o una
revisión manual.

## Limitaciones

- **Etiquetas automáticas.** «Positivo» significa «llevaba `:)`, `:-)`, `:D` o `=)`»; no es el juicio de una
  persona. Parte de lo que se mide puede ser cómo usa la gente los emoticonos, no su ánimo; el test humano lo
  acota para tres rasgos, con solo 359 tuits.
- **No se puede separar del todo el artefacto de la mención.** Es +17 pp en train, pero el test no lo
  confirma (IC de −0,76 a 17,00). Puede que en las respuestas a otros se usen más emoticonos alegres por
  cortesía; es una hipótesis que estos datos no permiten comprobar.
- **Población:** inglés mayoritario, abril-junio de 2009 y tuits con emoticono. No generaliza a Twitter/X actual.
- **Rasgos léxicos:** la negación por lista de palabras no entiende el contexto (*No more crap* cuenta como
  negación en un tuit positivo).
- **Las 3 500 filas con textos de etiquetas contradictorias se excluyen**, pero los textos casi iguales (cambia una
  mención o una URL) no se detectan como duplicados.
- **4 051 textos con caracteres perdidos** y signos `?` que pueden ser caracteres perdidos, no preguntas.
- **Se compara solo la presencia de cada rasgo, uno a uno.** No hay un modelo multivariable: los rasgos pueden
  solaparse (por ejemplo, las menciones y las URLs).
- **Hash del zip fijado en la primera descarga:** se verificó el tamaño contra Hugging Face, pero no existe un
  hash oficial publicado con el que compararlo.

## Reproducir

Ver [`README.md`](README.md): `uv run scripts/reproduce.py` repite todo y `git status` debe mostrar
`results/` sin cambios.
