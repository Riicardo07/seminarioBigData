-- 08b_top_usuarios.sql — SQ6: los 15 usuarios con más tuits y su reparto de etiquetas (base limpia).
SELECT "user" AS usuario, count(*) AS tuits,
       count(*) FILTER (WHERE sentiment = 4) AS pos,
       count(*) FILTER (WHERE sentiment = 0) AS neg,
       count(DISTINCT clean) AS textos_distintos,
       count(DISTINCT body)  AS cuerpos_distintos_sin_menciones_ni_urls
FROM train_clean
GROUP BY "user"
ORDER BY tuits DESC, usuario
LIMIT 15;
