-- 08c_rasgos_un_tuit_por_usuario.sql — SQ6: análisis de sensibilidad. Se repite 03 con UN tuit por usuario
-- (elegido de forma determinista con hash(row_id)) para que ningún usuario muy activo pese más que otro.
WITH one AS (
    SELECT * FROM train_clean
    QUALIFY row_number() OVER (PARTITION BY "user" ORDER BY hash(row_id), row_id) = 1
), long AS (
    UNPIVOT (SELECT sentiment, has_mention, has_url, has_hashtag, has_exclam, has_question,
                    has_upper_word, has_negation, has_elongation, has_lost_char FROM one)
    ON COLUMNS(* EXCLUDE (sentiment)) INTO NAME rasgo VALUE presente
), agg AS (
    SELECT rasgo,
           count(*) FILTER (WHERE sentiment = 4) AS n_pos, count(*) FILTER (WHERE sentiment = 4 AND presente) AS k_pos,
           count(*) FILTER (WHERE sentiment = 0) AS n_neg, count(*) FILTER (WHERE sentiment = 0 AND presente) AS k_neg
    FROM long GROUP BY rasgo
)
SELECT rasgo, n_pos, k_pos, n_neg, k_neg,
       round(100 * (k_pos / n_pos - k_neg / n_neg), 2)         AS dif_pp,
       round(100 * newcombe_lo(k_pos, n_pos, k_neg, n_neg), 2) AS dif_pp_ic_lo,
       round(100 * newcombe_hi(k_pos, n_pos, k_neg, n_neg), 2) AS dif_pp_ic_hi
FROM agg
ORDER BY dif_pp DESC, rasgo;
