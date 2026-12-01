-- 01_resumen_dataset.sql — SQ1: estructura de los datos. Una fila por indicador.
-- n = filas sobre las que se calcula cada valor.
SELECT 'train_filas' AS indicador, count(*)::VARCHAR AS valor, count(*) AS n FROM train
UNION ALL SELECT 'test_filas', count(*)::VARCHAR, count(*) FROM test
UNION ALL SELECT 'train_etiqueta_0', count(*) FILTER (WHERE sentiment = 0)::VARCHAR, count(*) FROM train
UNION ALL SELECT 'train_etiqueta_2', count(*) FILTER (WHERE sentiment = 2)::VARCHAR, count(*) FROM train
UNION ALL SELECT 'train_etiqueta_4', count(*) FILTER (WHERE sentiment = 4)::VARCHAR, count(*) FROM train
UNION ALL SELECT 'test_etiqueta_0', count(*) FILTER (WHERE sentiment = 0)::VARCHAR, count(*) FROM test
UNION ALL SELECT 'test_etiqueta_2', count(*) FILTER (WHERE sentiment = 2)::VARCHAR, count(*) FROM test
UNION ALL SELECT 'test_etiqueta_4', count(*) FILTER (WHERE sentiment = 4)::VARCHAR, count(*) FROM test
UNION ALL SELECT 'train_query_valores_distintos', count(DISTINCT query)::VARCHAR, count(*) FROM train
UNION ALL SELECT 'train_query_igual_NO_QUERY', count(*) FILTER (WHERE query = 'NO_QUERY')::VARCHAR, count(*) FROM train
UNION ALL SELECT 'train_zona_horaria_PDT', count(*) FILTER (WHERE date LIKE '% PDT %')::VARCHAR, count(*) FROM train
UNION ALL SELECT 'test_zona_horaria_UTC', count(*) FILTER (WHERE date LIKE '% UTC %')::VARCHAR, count(*) FROM test
UNION ALL SELECT 'train_fecha_no_parseable', count(*) FILTER (WHERE ts_pdt IS NULL)::VARCHAR, count(*) FROM train_feat
UNION ALL SELECT 'train_texto_vacio_o_nulo', count(*) FILTER (WHERE text IS NULL OR trim(text) = '')::VARCHAR, count(*) FROM train
UNION ALL SELECT 'train_usuarios_distintos', count(DISTINCT "user")::VARCHAR, count(*) FROM train
UNION ALL SELECT 'train_fila_max_negativa', max(row_id) FILTER (WHERE sentiment = 0)::VARCHAR, count(*) FROM train
UNION ALL SELECT 'train_fila_min_positiva', min(row_id) FILTER (WHERE sentiment = 4)::VARCHAR, count(*) FROM train
UNION ALL SELECT 'train_fecha_min_negativo', strftime(min(ts_pdt) FILTER (WHERE sentiment = 0), '%Y-%m-%d %H:%M:%S'), count(*) FROM train_feat
UNION ALL SELECT 'train_fecha_max_negativo', strftime(max(ts_pdt) FILTER (WHERE sentiment = 0), '%Y-%m-%d %H:%M:%S'), count(*) FROM train_feat
UNION ALL SELECT 'train_fecha_min_positivo', strftime(min(ts_pdt) FILTER (WHERE sentiment = 4), '%Y-%m-%d %H:%M:%S'), count(*) FROM train_feat
UNION ALL SELECT 'train_fecha_max_positivo', strftime(max(ts_pdt) FILTER (WHERE sentiment = 4), '%Y-%m-%d %H:%M:%S'), count(*) FROM train_feat
UNION ALL SELECT 'train_limpio_filas', count(*)::VARCHAR, count(*) FROM train_clean
UNION ALL SELECT 'train_limpio_etiqueta_0', count(*) FILTER (WHERE sentiment = 0)::VARCHAR, count(*) FROM train_clean
UNION ALL SELECT 'train_limpio_etiqueta_4', count(*) FILTER (WHERE sentiment = 4)::VARCHAR, count(*) FROM train_clean
ORDER BY indicador;
