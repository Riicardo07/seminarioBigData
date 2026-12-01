-- 04c_palabras_un_tuit_por_usuario.sql — SQ3 + SQ6: sensibilidad de las palabras de 04 a los usuarios muy
-- activos. Se recalcula el log odds ratio de las 50 palabras de 04 con UN tuit por usuario (el mismo criterio
-- determinista que 08c: hash(row_id)). Si el signo se mantiene, la palabra no depende de unos pocos usuarios.
WITH n AS (SELECT count(*) FILTER (WHERE sentiment = 4) AS n_pos,
                  count(*) FILTER (WHERE sentiment = 0) AS n_neg FROM train_clean),
w AS (SELECT unnest(words(clean)) AS palabra, sentiment FROM train_clean),
df AS (SELECT palabra, count(*) FILTER (WHERE sentiment = 4) AS k_pos, count(*) FILTER (WHERE sentiment = 0) AS k_neg
       FROM w GROUP BY palabra HAVING count(*) >= 1000),
lor AS (SELECT palabra,
               ln((k_pos + 0.5) / (n_pos - k_pos + 0.5)) - ln((k_neg + 0.5) / (n_neg - k_neg + 0.5)) AS log_or
        FROM df, n),
top AS (SELECT palabra, log_or, CASE WHEN log_or > 0 THEN 'positiva' ELSE 'negativa' END AS direccion,
               row_number() OVER (PARTITION BY log_or > 0 ORDER BY abs(log_or) DESC, palabra) AS puesto
        FROM lor QUALIFY puesto <= 25),
one AS (SELECT * FROM train_clean
        QUALIFY row_number() OVER (PARTITION BY "user" ORDER BY hash(row_id), row_id) = 1),
n1 AS (SELECT count(*) FILTER (WHERE sentiment = 4) AS n_pos,
              count(*) FILTER (WHERE sentiment = 0) AS n_neg FROM one),
w1 AS (SELECT unnest(words(clean)) AS palabra, sentiment FROM one),
df1 AS (SELECT t.palabra,
               count(w1.palabra) FILTER (WHERE w1.sentiment = 4) AS k_pos,
               count(w1.palabra) FILTER (WHERE w1.sentiment = 0) AS k_neg
        FROM top t LEFT JOIN w1 ON w1.palabra = t.palabra GROUP BY t.palabra),
lor1 AS (SELECT palabra, k_pos, k_neg, n_pos, n_neg,
                ln((k_pos + 0.5) / (n_pos - k_pos + 0.5)) - ln((k_neg + 0.5) / (n_neg - k_neg + 0.5)) AS log_or,
                sqrt(1 / (k_pos + 0.5) + 1 / (n_pos - k_pos + 0.5) + 1 / (k_neg + 0.5) + 1 / (n_neg - k_neg + 0.5)) AS se
         FROM df1, n1)
SELECT t.direccion, t.puesto, t.palabra,
       round(t.log_or, 3)                 AS log_or_base_limpia,
       l.k_pos, l.n_pos, l.k_neg, l.n_neg,
       round(l.log_or, 3)                 AS log_or_un_tuit_por_usuario,
       round(l.log_or - 1.96 * l.se, 3)   AS ic_lo,
       round(l.log_or + 1.96 * l.se, 3)   AS ic_hi,
       sign(l.log_or) = sign(t.log_or)    AS mismo_signo,
       (l.log_or - 1.96 * l.se > 0 OR l.log_or + 1.96 * l.se < 0) AS ic_excluye_cero
FROM top t JOIN lor1 l USING (palabra)
ORDER BY t.direccion, t.puesto;
