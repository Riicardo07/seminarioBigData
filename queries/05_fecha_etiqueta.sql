-- 05_fecha_etiqueta.sql — SQ4: ¿la fecha está confundida con la etiqueta? Tuits por día (PDT) y etiqueta.
-- Si el porcentaje de positivos cambia por la recogida y no por el ánimo, ningún análisis temporal es válido.
SELECT CAST(ts_pdt AS DATE)                           AS dia_pdt,
       count(*)                                       AS n,
       count(*) FILTER (WHERE sentiment = 0)          AS n_neg,
       count(*) FILTER (WHERE sentiment = 4)          AS n_pos,
       round(100 * count(*) FILTER (WHERE sentiment = 4) / count(*), 2) AS pct_pos
FROM train_clean
GROUP BY dia_pdt
ORDER BY dia_pdt;
