-- 10_impacto_error_urls.sql — cuantifica el error corregido: rasgos medidos sobre el texto con URLs y
-- menciones (versión inicial) frente al cuerpo sin ellas (versión actual). Base limpia.
WITH long AS (
    SELECT sentiment, 'has_elongation' AS rasgo, has_elongation(clean) AS antes, has_elongation AS ahora FROM train_clean
    UNION ALL SELECT sentiment, 'has_question',   has_question(clean),   has_question   FROM train_clean
    UNION ALL SELECT sentiment, 'has_upper_word', has_upper_word(clean), has_upper_word FROM train_clean
    UNION ALL SELECT sentiment, 'has_negation',   has_negation(clean),   has_negation   FROM train_clean
    UNION ALL SELECT sentiment, 'has_exclam',     has_exclam(clean),     has_exclam     FROM train_clean
)
SELECT rasgo,
       count(*)                                         AS n,
       count(*) FILTER (WHERE antes AND NOT ahora)      AS falsos_positivos_eliminados,
       count(*) FILTER (WHERE ahora AND NOT antes)      AS nuevos_positivos,
       round(100 * (avg(antes::INT) FILTER (WHERE sentiment = 4) - avg(antes::INT) FILTER (WHERE sentiment = 0)), 2) AS dif_pp_antes,
       round(100 * (avg(ahora::INT) FILTER (WHERE sentiment = 4) - avg(ahora::INT) FILTER (WHERE sentiment = 0)), 2) AS dif_pp_ahora
FROM long
GROUP BY rasgo
ORDER BY rasgo;
