-- 04b_palabras_resumen.sql — SQ3: tamaño del vocabulario analizado (para dar n a la tabla 04).
WITH w AS (SELECT unnest(words(clean)) AS palabra FROM train_clean),
     df AS (SELECT palabra, count(*) AS tuits FROM w GROUP BY palabra)
SELECT count(*)                                  AS palabras_distintas,
       count(*) FILTER (WHERE tuits >= 1000)     AS palabras_con_1000_tuits_o_mas,
       (SELECT count(*) FROM train_clean)        AS n_tuits,
       (SELECT count(*) FROM train_clean WHERE len(words(clean)) = 0) AS tuits_sin_palabras
FROM df;
