# CLAUDE.md — Análisis de Sentiment140

Proyecto: análisis reproducible de `stanfordnlp/sentiment140` con DuckDB. Pregunta en `question.md`.
Abre Claude Code siempre en la raíz del repositorio.

## Datos

- Base: `data/sentiment140.duckdb` (no está en git; se crea con los scripts del README).
- Tablas originales, **sin tocar**: `train` (1 600 000 filas), `test` (498 filas, etiquetado a mano).
- Tablas derivadas (las crea `queries/00_features.sql`): `train_feat` (rasgos por tuit), `train_clean`
  (base limpia, 1 579 247 filas) y `test_feat`.
- Etiqueta `sentiment`: 0 = negativo, 4 = positivo; 2 = neutro, que **solo existe en test**.
- Mientras construyes algo nuevo, trabaja con la muestra: `uv run scripts/prepare.py --sample 20000`
  y `uv run scripts/run_queries.py --sample`.

## Cómo trabajar

- Python siempre con `uv run ...`. No instales paquetes fuera de `pyproject.toml`.
- Consultas exploratorias: con el MCP `duckdb` (solo lectura) o con `duckdb.connect(..., read_only=True)`.
- Lee la Skill `sentiment140-datos` antes de consultar la base y `comparar-proporciones` antes de comparar grupos.

## Reglas (cada una con su motivo)

1. **Nunca uses `LIMIT`, `head()` ni la primera parte de la tabla sin `ORDER BY`. Para muestras usa
   `ORDER BY hash(row_id)`, no `USING SAMPLE` con `WHERE`.**
   Motivo: el fichero está ordenado por etiqueta (filas 0-799 999 negativas, 800 000-1 599 999 positivas;
   `results/01_resumen_dataset.csv`), así que las primeras filas son todas negativas. Además, `USING SAMPLE`
   muestrea antes del `WHERE`: una muestra filtrada así salió vacía (error documentado en `report.md`).

2. **No analices tendencias temporales del sentimiento ni compares fechas u horas entre etiquetas sin
   estratificar por día.**
   Motivo: después del 2009-06-16 08:40:50 (PDT) solo hay tuits negativos, y entre el 17 y el 25 de junio el
   porcentaje de positivos es 0 % (`results/05_fecha_etiqueta.csv`). La fecha refleja la recogida, no el ánimo.
   Compara rasgos dentro del mismo día (`queries/06_rasgos_por_dia.sql`).

3. **No presentes el 50 % de positivos como un dato sobre Twitter.**
   Motivo: 800 000 tuits de cada etiqueta exactos es un reparto impuesto en la construcción del dataset.
   Las proporciones válidas se calculan **dentro** de cada etiqueta (por ejemplo, el % de positivos con mención).

4. **Escribe «etiquetado como positivo/negativo», no «es positivo»; y no uses espacios ni emoticonos como rasgo.**
   Motivo: las etiquetas salen de emoticonos que luego se borraron del texto. El borrado deja espacios dobles o
   finales en el 99,66 % de train, frente al 13,05 % del test manual (`results/02_calidad.csv`, H y H1).
   Quedan 13 tuits con emoticonos del etiquetado y 25 984 tuits con otros emoticonos (I, J).

5. **Usa `train_clean` para cualquier cifra del análisis y di cuántas filas se excluyeron y por qué.**
   Motivo: 1 685 `tweet_id` aparecen dos veces, **siempre** con etiquetas opuestas (3 370 filas). Otras 3 500
   filas tienen textos con etiquetas contradictorias y 13 883 son repeticiones con la misma etiqueta (bots
   como `lost_dog`). El cuadre 1 600 000 = 1 579 247 + 3 370 + 3 500 + 13 883 se comprueba en `scripts/verify.py`.

6. **Mide longitudes y rasgos sobre el texto limpio (`clean`), y los rasgos de estilo sobre `body`
   (sin URLs ni menciones).**
   Motivo: el 5,90 % de los textos trae entidades HTML (`&quot;`, `&amp;`, `&lt;`, `&gt;`). Por eso 17 174 tuits
   superan en crudo los 140 caracteres, frente a 587 en limpio. Y medido sobre el texto entero, las letras triples
   de URLs (`www`) y menciones contaban como alargamiento: 20 068 falsos positivos que daban la vuelta al signo
   (`results/10_impacto_error_urls.csv`).

7. **Da la n en cada cifra (numerador y denominador) y un IC 95 %. Con n ≈ 790 000 por grupo, decide por el
   tamaño del efecto (puntos porcentuales), no por el p-valor.**
   Motivo: con estos tamaños, diferencias de 0,2 pp ya son «significativas» (por ejemplo, `has_lost_char`
   en `results/03_rasgos.csv`). Por debajo de 1 pp, descríbelo como diferencia despreciable.

8. **Las palabras se cuentan por tuit (una vez por tuit), con un mínimo de 1 000 tuits por palabra.**
   Motivo: hay usuarios que repiten la misma frase cientos de veces (`lost_dog`: 549 tuits con un solo cuerpo de
   texto distinto, cambiando solo la mención; `results/08b_top_usuarios.csv`). Contar apariciones o palabras raras premia el ruido.

9. **No mezcles train y test sin decirlo: el test tiene otra fecha (UTC), etiqueta neutra y `query` con valor.**
   Motivo: en train, `query` vale `NO_QUERY` en las 1 600 000 filas (columna vacía de hecho) y las fechas
   son todas PDT. En test hay 139 neutros y las fechas están en UTC (`results/01_resumen_dataset.csv`).

10. **No analices idioma, acentos ni caracteres no ASCII.**
    Motivo: 4 051 textos contienen `ï¿½`, el carácter de sustitución UTF-8 leído como ISO-8859-1. El
    carácter original se perdió en la fuente y no se puede recuperar (`results/02_calidad.csv`, G).

11. **Comprueba la sensibilidad a los usuarios muy activos antes de dar una conclusión por buena.**
    Motivo: 6 130 usuarios con 20 tuits o más reúnen 221 079 tuits (el 14 %), y 391 de ellos tienen una sola
    etiqueta (`results/08_usuarios.csv`). `queries/08c_rasgos_un_tuit_por_usuario.sql` repite el análisis
    con un tuit por usuario.

12. **No modifiques `train` ni `test`. Toda consulta final va a `queries/NN_nombre.sql` con `ORDER BY` completo
    y su resultado a `results/` mediante `scripts/run_queries.py`.**
    Motivo: el informe solo puede citar cifras guardadas. El `ORDER BY` completo hace que el SHA-256 de cada
    CSV sea idéntico entre ejecuciones; `scripts/verify.py` lo comprueba.

13. **No inventes cifras, hashes ni resultados: si un número no sale de una consulta ejecutada, no se escribe.**
    Motivo: en este proyecto se escribió un SHA-256 inventado en `scripts/common.py`, y solo lo detectó la
    comprobación de la descarga (ver `report.md`).

## Formato de respuesta

1. Respuesta en 2-3 líneas. 2. Tabla con n. 3. Archivo de `results/` que respalda cada cifra.
4. Termina siempre con **«Qué no sé / qué conviene verificar»**.
