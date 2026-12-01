-- 02b_entidades_emoticonos.sql — SQ1: detalle de entidades HTML (apariciones) y de emoticonos residuales
-- (tuits que los contienen) por etiqueta, sobre train original; emoticonos sobre el texto limpio, porque <3 llega como &lt;3 (n por etiqueta en las columnas n_neg y n_pos).
WITH ent AS (
    SELECT sentiment, unnest(regexp_extract_all(text, '&#?\w+;')) AS elemento FROM train
), emo AS (
    SELECT sentiment, 'emoticono_alegre_no_usado_para_etiquetar' AS elemento FROM train_feat
    WHERE regexp_matches(clean, '(^|\s)(;-?[)D]|[:;=]-?[pP]|<3)')
    UNION ALL
    SELECT sentiment, 'emoticono_triste_no_usado_para_etiquetar' FROM train_feat
    WHERE regexp_matches(clean, '(^|\s)(:/|;-?\()')
)
SELECT 'entidad_html_apariciones' AS tipo, elemento,
       count(*) FILTER (WHERE sentiment = 0) AS k_neg, count(*) FILTER (WHERE sentiment = 4) AS k_pos,
       (SELECT count(*) FROM train WHERE sentiment = 0) AS n_neg, (SELECT count(*) FROM train WHERE sentiment = 4) AS n_pos
FROM ent GROUP BY elemento
UNION ALL
SELECT 'tuits_con_emoticono_residual', elemento,
       count(*) FILTER (WHERE sentiment = 0), count(*) FILTER (WHERE sentiment = 4),
       (SELECT count(*) FROM train WHERE sentiment = 0), (SELECT count(*) FROM train WHERE sentiment = 4)
FROM emo GROUP BY elemento
ORDER BY tipo, elemento;
