-- 09_muestra_revision_manual.sql — muestra fija de 40 tuits (20 por etiqueta) para revisar a mano
-- que los rasgos calculados coinciden con lo que se lee. Orden por hash(row_id): determinista.
-- (No se usa USING SAMPLE: en DuckDB muestrea ANTES del WHERE.)
SELECT CASE sentiment WHEN 4 THEN 'positivo' ELSE 'negativo' END AS etiqueta, row_id, clean,
       has_mention, has_url, has_hashtag, has_exclam, has_question, has_upper_word, has_negation, has_elongation
FROM train_clean
QUALIFY row_number() OVER (PARTITION BY sentiment ORDER BY hash(row_id), row_id) <= 20
ORDER BY etiqueta, hash(row_id), row_id;
