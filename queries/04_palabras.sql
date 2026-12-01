-- 04_palabras.sql — SQ3: palabras que más separan positivos y negativos (base limpia).
-- Cuenta TUITS que contienen la palabra (no apariciones). Log odds ratio con corrección +0,5
-- (Haldane-Anscombe) e IC 95 %. Solo palabras presentes en >= 1000 tuits, para no premiar rarezas.
WITH n AS (SELECT count(*) FILTER (WHERE sentiment = 4) AS n_pos,
                  count(*) FILTER (WHERE sentiment = 0) AS n_neg FROM train_clean),
w AS (
    SELECT unnest(words(clean)) AS palabra, sentiment FROM train_clean
), df AS (
    SELECT palabra,
           count(*) FILTER (WHERE sentiment = 4) AS k_pos,
           count(*) FILTER (WHERE sentiment = 0) AS k_neg
    FROM w GROUP BY palabra HAVING count(*) >= 1000
), lor AS (
    SELECT palabra, k_pos, k_neg, n_pos, n_neg,
           ln((k_pos + 0.5) / (n_pos - k_pos + 0.5)) - ln((k_neg + 0.5) / (n_neg - k_neg + 0.5)) AS log_or,
           sqrt(1 / (k_pos + 0.5) + 1 / (n_pos - k_pos + 0.5) + 1 / (k_neg + 0.5) + 1 / (n_neg - k_neg + 0.5)) AS se
    FROM df, n
), ranked AS (
    SELECT *, CASE WHEN log_or > 0 THEN 'positiva' ELSE 'negativa' END AS direccion,
           row_number() OVER (PARTITION BY log_or > 0 ORDER BY abs(log_or) DESC, palabra) AS puesto
    FROM lor
)
SELECT direccion, puesto, palabra, k_pos, n_pos, k_neg, n_neg,
       round(log_or, 3) AS log_or,
       round(log_or - 1.96 * se, 3) AS log_or_ic_lo,
       round(log_or + 1.96 * se, 3) AS log_or_ic_hi
FROM ranked
WHERE puesto <= 25
ORDER BY direccion, puesto;
