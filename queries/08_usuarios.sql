-- 08_usuarios.sql — SQ6: ¿cuánto pesan los usuarios muy activos? (base limpia)
WITH u AS (
    SELECT "user", count(*) AS tuits, count(*) FILTER (WHERE sentiment = 4) AS pos FROM train_clean GROUP BY "user"
), tot AS (SELECT count(*) AS n_tuits, (SELECT count(*) FROM u) AS n_usuarios FROM train_clean)
SELECT 'usuarios_distintos' AS indicador, n_usuarios AS valor, n_usuarios AS n FROM tot
UNION ALL SELECT 'usuarios_con_1_tuit', (SELECT count(*) FROM u WHERE tuits = 1), n_usuarios FROM tot
UNION ALL SELECT 'usuarios_con_20_o_mas_tuits', (SELECT count(*) FROM u WHERE tuits >= 20), n_usuarios FROM tot
UNION ALL SELECT 'tuits_de_usuarios_con_20_o_mas', (SELECT sum(tuits) FROM u WHERE tuits >= 20), n_tuits FROM tot
UNION ALL SELECT 'tuits_de_los_100_usuarios_mas_activos',
                 (SELECT sum(tuits) FROM (SELECT tuits FROM u ORDER BY tuits DESC, "user" LIMIT 100)), n_tuits FROM tot
UNION ALL SELECT 'usuarios_20_o_mas_con_una_sola_etiqueta',
                 (SELECT count(*) FROM u WHERE tuits >= 20 AND (pos = 0 OR pos = tuits)),
                 (SELECT count(*) FROM u WHERE tuits >= 20) FROM tot
UNION ALL SELECT 'max_tuits_de_un_usuario', (SELECT max(tuits) FROM u), n_usuarios FROM tot
ORDER BY indicador;
