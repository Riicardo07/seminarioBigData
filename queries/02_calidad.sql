-- 02_calidad.sql — SQ1: problemas de calidad y cuadre de la base limpia.
-- Cada fila: problema, filas afectadas (k), filas evaluadas (n) y proporción.
WITH dup_id AS (SELECT tweet_id FROM train GROUP BY tweet_id HAVING count(*) > 1),
     dup_id_conflict AS (SELECT tweet_id FROM train GROUP BY tweet_id HAVING count(DISTINCT sentiment) > 1),
     no_dup_id AS (SELECT * FROM train WHERE tweet_id NOT IN (SELECT tweet_id FROM dup_id)),
     txt AS (SELECT text, count(*) AS n, count(DISTINCT sentiment) AS n_labels FROM no_dup_id GROUP BY text),
     m AS (
        SELECT 'A_filas_con_tweet_id_repetido' AS problema,
               (SELECT count(*) FROM train WHERE tweet_id IN (SELECT tweet_id FROM dup_id)) AS k,
               (SELECT count(*) FROM train) AS n
        UNION ALL SELECT 'A1_tweet_id_repetidos_distintos', (SELECT count(*) FROM dup_id), (SELECT count(DISTINCT tweet_id) FROM train)
        UNION ALL SELECT 'A2_tweet_id_repetidos_con_etiqueta_opuesta', (SELECT count(*) FROM dup_id_conflict), (SELECT count(*) FROM dup_id)
        UNION ALL SELECT 'A3_tweet_id_repetidos_con_mismo_texto',
               (SELECT count(*) FROM (SELECT tweet_id FROM train WHERE tweet_id IN (SELECT tweet_id FROM dup_id)
                                      GROUP BY tweet_id HAVING count(DISTINCT text) = 1)), (SELECT count(*) FROM dup_id)
        UNION ALL SELECT 'B_filas_con_texto_de_etiquetas_contradictorias',
               (SELECT coalesce(sum(n), 0) FROM txt WHERE n_labels > 1), (SELECT count(*) FROM no_dup_id)
        UNION ALL SELECT 'C_filas_repetidas_misma_etiqueta_eliminadas',
               (SELECT coalesce(sum(n - 1), 0) FROM txt WHERE n_labels = 1), (SELECT count(*) FROM no_dup_id)
        UNION ALL SELECT 'D_filas_base_limpia', (SELECT count(*) FROM train_clean), (SELECT count(*) FROM train)
        UNION ALL SELECT 'E_texto_con_entidad_HTML', (SELECT count(*) FROM train WHERE regexp_matches(text, '&(quot|amp|lt|gt);')), (SELECT count(*) FROM train)
        UNION ALL SELECT 'E1_texto_con_otra_entidad_HTML', (SELECT count(*) FROM train WHERE regexp_matches(regexp_replace(text, '&(quot|amp|lt|gt);', '', 'g'), '&#?\w+;')), (SELECT count(*) FROM train)
        UNION ALL SELECT 'F_texto_mas_de_140_caracteres_crudo', (SELECT count(*) FROM train WHERE length(text) > 140), (SELECT count(*) FROM train)
        UNION ALL SELECT 'F1_texto_mas_de_140_caracteres_limpio', (SELECT count(*) FROM train_feat WHERE n_chars > 140), (SELECT count(*) FROM train)
        UNION ALL SELECT 'F2_mas_de_140_limpio_sin_caracter_perdido', (SELECT count(*) FROM train_feat WHERE n_chars > 140 AND NOT has_lost_char), (SELECT count(*) FROM train)
        UNION ALL SELECT 'G_texto_con_caracter_perdido', (SELECT count(*) FROM train_feat WHERE has_lost_char), (SELECT count(*) FROM train)
        UNION ALL SELECT 'H_espacio_final_o_doble_train', (SELECT count(*) FROM train WHERE ends_with(text, ' ') OR contains(text, '  ')), (SELECT count(*) FROM train)
        UNION ALL SELECT 'H1_espacio_final_o_doble_test', (SELECT count(*) FROM test WHERE ends_with(text, ' ') OR contains(text, '  ')), (SELECT count(*) FROM test)
        UNION ALL SELECT 'I_emoticono_de_etiquetado_residual', (SELECT count(*) FROM train WHERE regexp_matches(text, ':\)|: \)|:-\)|:D|=\)|:\(|: \(|:-\(')), (SELECT count(*) FROM train)
        UNION ALL SELECT 'J_otro_emoticono_residual', (SELECT count(*) FROM train_feat WHERE regexp_matches(clean, '(^|\s)(;-?[)D]|[:;=]-?[pP]|<3|:/|;-?\()')), (SELECT count(*) FROM train)
        UNION ALL SELECT 'K_texto_test_que_aparece_en_train', (SELECT count(*) FROM test t WHERE t.text IN (SELECT text FROM train)), (SELECT count(*) FROM test)
     )
SELECT problema, k, n, round(k / n, 6) AS proporcion FROM m ORDER BY problema;
