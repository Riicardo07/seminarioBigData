-- 06_rasgos_por_dia.sql — SQ4: ¿se mantienen las diferencias de 03 comparando solo tuits del mismo día?
-- Diferencia de riesgos de Mantel-Haenszel estratificada por día (PDT), solo días con >= 30 tuits de cada
-- etiqueta. IC 95 % aproximado (varianza de Wald ponderada; válida con estratos grandes).
WITH long AS (
    UNPIVOT (SELECT CAST(ts_pdt AS DATE) AS dia, sentiment, has_mention, has_url, has_hashtag, has_exclam,
                    has_question, has_upper_word, has_negation, has_elongation, has_lost_char FROM train_clean)
    ON COLUMNS(* EXCLUDE (dia, sentiment)) INTO NAME rasgo VALUE presente
), s AS (
    SELECT rasgo, dia,
           count(*) FILTER (WHERE sentiment = 4)              AS n1,
           count(*) FILTER (WHERE sentiment = 4 AND presente) AS k1,
           count(*) FILTER (WHERE sentiment = 0)              AS n0,
           count(*) FILTER (WHERE sentiment = 0 AND presente) AS k0
    FROM long GROUP BY rasgo, dia
), ok AS (
    SELECT *, n1 * n0 / (n1 + n0) AS w, k1 / n1 AS p1, k0 / n0 AS p0 FROM s WHERE n1 >= 30 AND n0 >= 30
), mh AS (
    SELECT rasgo,
           count(*)                                AS dias,
           sum(n1)                                 AS n_pos,
           sum(n0)                                 AS n_neg,
           sum(w * (p1 - p0)) / sum(w)             AS rd_mh,
           sqrt(sum(w^2 * (p1 * (1 - p1) / n1 + p0 * (1 - p0) / n0))) / sum(w) AS se_mh,
           sum(k1) / sum(n1) - sum(k0) / sum(n0)   AS rd_bruta_misma_ventana
    FROM ok GROUP BY rasgo
)
SELECT rasgo, dias, n_pos, n_neg,
       round(100 * rd_bruta_misma_ventana, 2)   AS dif_pp_bruta,
       round(100 * rd_mh, 2)                    AS dif_pp_mismo_dia,
       round(100 * (rd_mh - 1.96 * se_mh), 2)   AS dif_pp_mismo_dia_ic_lo,
       round(100 * (rd_mh + 1.96 * se_mh), 2)   AS dif_pp_mismo_dia_ic_hi
FROM mh
ORDER BY dif_pp_mismo_dia DESC, rasgo;
