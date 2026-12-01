-- 07_test_manual.sql — SQ5: ¿se ven las mismas diferencias en el test etiquetado a mano por personas?
-- Test: 498 tuits; se excluyen los neutros (etiqueta 2), que no existen en train. Muestra pequeña:
-- se compara la DIRECCIÓN y si el IC 95 % de Newcombe excluye el 0, no la magnitud exacta.
WITH tl AS (
    UNPIVOT (SELECT sentiment, has_mention, has_url, has_hashtag, has_exclam, has_question,
                    has_upper_word, has_negation, has_elongation, has_lost_char FROM test_feat WHERE sentiment IN (0, 4))
    ON COLUMNS(* EXCLUDE (sentiment)) INTO NAME rasgo VALUE presente
), rl AS (
    UNPIVOT (SELECT sentiment, has_mention, has_url, has_hashtag, has_exclam, has_question,
                    has_upper_word, has_negation, has_elongation, has_lost_char FROM train_clean)
    ON COLUMNS(* EXCLUDE (sentiment)) INTO NAME rasgo VALUE presente
), agg AS (
    SELECT 'test' AS base, rasgo,
           count(*) FILTER (WHERE sentiment = 4) AS n1, count(*) FILTER (WHERE sentiment = 4 AND presente) AS k1,
           count(*) FILTER (WHERE sentiment = 0) AS n0, count(*) FILTER (WHERE sentiment = 0 AND presente) AS k0
    FROM tl GROUP BY rasgo
    UNION ALL
    SELECT 'train', rasgo,
           count(*) FILTER (WHERE sentiment = 4), count(*) FILTER (WHERE sentiment = 4 AND presente),
           count(*) FILTER (WHERE sentiment = 0), count(*) FILTER (WHERE sentiment = 0 AND presente)
    FROM rl GROUP BY rasgo
), d AS (
    SELECT base, rasgo, n1, k1, n0, k0,
           100 * (k1 / n1 - k0 / n0) AS dif, 100 * newcombe_lo(k1, n1, k0, n0) AS lo, 100 * newcombe_hi(k1, n1, k0, n0) AS hi
    FROM agg
)
SELECT t.rasgo,
       t.n1 AS test_n_pos, t.k1 AS test_k_pos, t.n0 AS test_n_neg, t.k0 AS test_k_neg,
       round(t.dif, 2) AS test_dif_pp, round(t.lo, 2) AS test_ic_lo, round(t.hi, 2) AS test_ic_hi,
       round(r.dif, 2) AS train_dif_pp,
       sign(t.dif) = sign(r.dif)                 AS mismo_signo,
       (t.lo > 0 OR t.hi < 0)                    AS test_ic_excluye_cero
FROM d t JOIN d r ON t.rasgo = r.rasgo AND r.base = 'train'
WHERE t.base = 'test'
ORDER BY train_dif_pp DESC, t.rasgo;
