---
name: sentiment140-datos
description: Columnas, calidad, trampas y limitaciones del dataset Sentiment140 (stanfordnlp/sentiment140) cargado en data/sentiment140.duckdb. Úsala antes de escribir cualquier consulta sobre las tablas train, test, train_feat, train_clean o test_feat, o al interpretar resultados sobre tuits, etiquetas, fechas o usuarios.
---

# Sentiment140: qué hay en los datos y dónde están las trampas

Todas las cifras salen de `results/01_resumen_dataset.csv`, `results/02_calidad.csv` y `results/08*.csv`.
Si cambias la base, vuelve a ejecutar `uv run scripts/run_queries.py` y actualiza esta Skill.

## Origen

- Hugging Face `stanfordnlp/sentiment140`, revisión `6ca00219…` (fijada en `scripts/common.py`). El repositorio
  solo tiene un script de carga que apunta al zip de Stanford; `scripts/download.py` lee de él la URL y
  comprueba el SHA-256.
- Ficheros: `training.1600000.processed.noemoticon.csv` (train) y `testdata.manual.2009.06.14.csv` (test),
  ambos en ISO-8859-1.
- Artículo: Go, Bhayani y Huang (2009), *Twitter sentiment classification using distant supervision*.

## Tablas y columnas

| Tabla | Filas | Qué es |
|---|---|---|
| `train` | 1 600 000 | original, sin tocar |
| `test` | 498 | original, etiquetado a mano por personas |
| `train_feat` | 1 600 000 | `train` + texto limpio + rasgos |
| `train_clean` | 1 579 247 | `train_feat` sin duplicados ni contradicciones (**usa esta**) |
| `test_feat` | 498 | `test` + texto limpio + rasgos |

| Columna | Tipo | Notas |
|---|---|---|
| `row_id` | BIGINT | orden en el fichero original (0…) |
| `sentiment` | INTEGER | 0 negativo, 4 positivo; 2 neutro **solo en test** (139 filas) |
| `tweet_id` | VARCHAR | **no es único** en train (ver trampas) |
| `date` | VARCHAR | texto `"Mon Apr 06 22:19:45 PDT 2009"`; train todo PDT, test todo UTC |
| `query` | VARCHAR | train: `NO_QUERY` en el 100 % → inútil. Test: término buscado (`nike`, `gm`…) |
| `user` | VARCHAR | 659 775 usuarios en train; entre comillas en SQL: `"user"` |
| `text` | VARCHAR | crudo: entidades HTML, espacios de emoticonos borrados |
| `clean` | VARCHAR | entidades decodificadas y espacios colapsados (`clean_text()`) |
| `body` | VARCHAR | `clean` sin URLs ni menciones (`body_text()`) |
| `ts_pdt` | TIMESTAMP | fecha parseada (hora del Pacífico); solo en `train_feat` y `train_clean` |
| `has_*` | BOOLEAN | rasgos; mention/url sobre `clean`, el resto sobre `body` |

Macros disponibles: `clean_text`, `body_text`, `words`, `has_*`, `wilson_lo/hi`, `newcombe_lo/hi`.

## Trampas (verificadas con los datos)

1. **Ordenado por etiqueta.** Filas 0-799 999 → `sentiment = 0`; 800 000-1 599 999 → `sentiment = 4`.
   `SELECT … LIMIT 100` sin `ORDER BY` solo devuelve negativos.
2. **Etiquetas de máquina.** Las puso un emoticono, no una persona. Es «ruido de etiqueta» (distant
   supervision): el artículo original no mide la tasa de error, y aquí tampoco se puede medir.
3. **Reparto 50/50 artificial:** 800 000 + 800 000. No es la proporción real de Twitter.
4. **Fecha confundida con la etiqueta.** Positivos solo entre 2009-04-06 22:22:45 y 2009-06-16 08:40:50.
   Del 17 al 25 de junio hay 243 206 tuits en `train_clean` y todos son negativos (`results/05_fecha_etiqueta.csv`;
   la suma la comprueba `scripts/verify.py`).
   Hay huecos de días sin datos (por ejemplo, del 8 al 13 de junio).
5. **`tweet_id` duplicados con etiqueta opuesta.** 1 685 ids aparecen dos veces, y en el 100 % de los casos una
   vez como positivo y otra como negativo, con el mismo texto (A3 en `02_calidad.csv`). Hipótesis no
   comprobable: el tuit original llevaba emoticonos de los dos tipos.
6. **Textos repetidos.** 3 500 filas con un texto que tiene etiquetas contradictorias (`good morning`,
   `Goodnight`…) y 13 883 repeticiones con la misma etiqueta (bots: `lost_dog` publica 549 veces
   «I am lost. Please help me find a good home.»; `tweetpet`, `what_bugs_u`…).
7. **Huella del borrado de emoticonos.** El 99,66 % de train tiene espacio final o doble, frente al 13,05 % del
   test. Cualquier rasgo de espacios mide el proceso de construcción, no el tuit.
8. **Emoticonos residuales.** Solo 13 tuits conservan un emoticono de los usados para etiquetar, pero 25 984
   tienen otros (`;)`, `:P`, `<3`, `;D`…), y los «alegres» aparecen también en tuits negativos
   (`results/02b_entidades_emoticonos.csv`).
9. **Entidades HTML.** `&quot;` (72 104 apariciones), `&amp;` (48 623), `&lt;` (18 522), `&gt;` (7 164); no hay
   otras (`results/02b_entidades_emoticonos.csv`). Afectan al 5,90 % de los textos. En crudo, 17 174 tuits superan los 140 caracteres; en limpio, 587
   (483 sin caracteres perdidos).
10. **Caracteres perdidos.** `ï¿½` aparece en 4 051 textos: la fuente ya había sustituido el carácter original
    y no se puede recuperar. Algunos `?` también son caracteres perdidos (textos en vietnamita, turco…).
11. **Test distinto.** 498 tuits etiquetados a mano y recogidos con búsquedas por tema (`query`), con neutros.
    Ningún texto del test aparece en train. Sirve para contrastar direcciones, no magnitudes (n ≈ 180 por etiqueta).

## Limitaciones que hay que decir siempre

- Las conclusiones valen para «tuits que llevaban `:)` o `:(` en abril-junio de 2009», no para Twitter en general.
- Inglés mayoritario, pero sin columna de idioma; no se puede filtrar con fiabilidad.
- No hay hilo, retuits ni seguidores: no se puede estudiar la difusión.
