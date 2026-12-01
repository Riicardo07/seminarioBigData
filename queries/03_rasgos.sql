-- 03_rasgos.sql — SQ2: ¿qué rasgos de forma difieren entre tuits positivos y negativos? (base limpia)
-- Unidad: tuit. dif_pp = puntos porcentuales (positivo - negativo) con IC 95 % de Newcombe.
WITH long AS (
    UNPIVOT (SELECT sentiment, has_mention, has_url, has_hashtag, has_exclam, has_question,
                    has_upper_word, has_negation, has_elongation, has_lost_char FROM train_clean)
    ON COLUMNS(* EXCLUDE (sentiment)) INTO NAME rasgo VALUE presente
), agg AS (
    SELECT rasgo,
           count(*) FILTER (WHERE sentiment = 4)                AS n_pos,
           count(*) FILTER (WHERE sentiment = 4 AND presente)   AS k_pos,
           count(*) FILTER (WHERE sentiment = 0)                AS n_neg,
           count(*) FILTER (WHERE sentiment = 0 AND presente)   AS k_neg
    FROM long GROUP BY rasgo
)
SELECT rasgo, n_pos, k_pos, round(100 * k_pos / n_pos, 2) AS pct_pos,
       n_neg, k_neg, round(100 * k_neg / n_neg, 2) AS pct_neg,
       round(100 * (k_pos / n_pos - k_neg / n_neg), 2)       AS dif_pp,
       round(100 * newcombe_lo(k_pos, n_pos, k_neg, n_neg), 2) AS dif_pp_ic_lo,
       round(100 * newcombe_hi(k_pos, n_pos, k_neg, n_neg), 2) AS dif_pp_ic_hi,
       round((k_pos / n_pos) / (k_neg / n_neg), 3)           AS razon_pos_neg
FROM agg
ORDER BY dif_pp DESC, rasgo;
