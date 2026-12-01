-- 03b_longitud.sql — SQ2: longitud del texto limpio por etiqueta (base limpia).
-- Se mide sobre el texto limpio: el crudo infla la longitud con entidades HTML y espacios de emoticonos.
SELECT CASE sentiment WHEN 4 THEN 'positivo' ELSE 'negativo' END AS etiqueta,
       count(*)                                   AS n,
       round(avg(n_chars), 2)                     AS media_caracteres,
       quantile_cont(n_chars, 0.5)                AS mediana_caracteres,
       quantile_cont(n_chars, [0.25, 0.75])       AS p25_p75_caracteres,
       round(avg(n_words), 2)                     AS media_palabras,
       quantile_cont(n_words, 0.5)                AS mediana_palabras
FROM train_clean
GROUP BY sentiment
ORDER BY etiqueta;
