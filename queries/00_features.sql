-- 00_features.sql — lo ejecuta scripts/prepare.py (única consulta que escribe en la base).
-- Crea macros y tablas derivadas. Las tablas train y test originales no se tocan.

-- Texto limpio: decodifica las 4 únicas entidades HTML presentes (&quot; &lt; &gt; &amp;; &amp; la última
-- para no decodificar dos veces "&amp;lt;") y colapsa los espacios que dejó el borrado de emoticonos.
CREATE OR REPLACE MACRO clean_text(t) AS
    trim(regexp_replace(
        replace(replace(replace(replace(t, '&quot;', '"'), '&lt;', '<'), '&gt;', '>'), '&amp;', '&'),
        '\s+', ' ', 'g'));

-- Cuerpo: texto limpio sin URLs ni menciones. Los rasgos de estilo se miden aquí porque, medidos sobre el
-- texto entero, la "www" de una URL contaba como letra alargada y el "?" de una URL como pregunta
-- (error detectado al revisar a mano results/09_muestra_revision_manual.csv; ver report.md).
CREATE OR REPLACE MACRO body_text(c) AS
    trim(regexp_replace(regexp_replace(regexp_replace(c, '(?i)(https?://|www\.)\S+', ' ', 'g'),
                                       '(^|[^\w])@\w+', '\1 ', 'g'), '\s+', ' ', 'g'));

-- Mención: @ precedida de inicio o de algo que no sea letra/número (así no cuentan los e-mails).
CREATE OR REPLACE MACRO has_mention(c)    AS regexp_matches(c, '(^|[^\w])@\w');
CREATE OR REPLACE MACRO has_url(c)        AS regexp_matches(c, '(?i)(https?://|www\.)');
CREATE OR REPLACE MACRO has_hashtag(c)    AS regexp_matches(c, '(^|[^\w&])#\w');
CREATE OR REPLACE MACRO has_exclam(c)     AS contains(c, '!');
CREATE OR REPLACE MACRO has_question(c)   AS contains(c, '?');
CREATE OR REPLACE MACRO has_upper_word(c) AS regexp_matches(c, '\b[A-Z]{3,}\b');
CREATE OR REPLACE MACRO has_negation(c)   AS regexp_matches(c,
    '(?i)\b(no|not|never|nothing|nobody|none|cannot|cant|dont|wont|didnt|doesnt|isnt|wasnt|aint|couldnt|shouldnt|wouldnt|havent|hasnt|arent)\b|[a-z]n''t\b');
-- RE2 no admite referencias hacia atrás: la letra repetida 3 veces se enumera.
CREATE OR REPLACE MACRO has_elongation(c) AS regexp_matches(c,
    '(?i)(aaa|bbb|ccc|ddd|eee|fff|ggg|hhh|iii|jjj|kkk|lll|mmm|nnn|ooo|ppp|qqq|rrr|sss|ttt|uuu|vvv|www|xxx|yyy|zzz)');
-- Carácter de sustitución UTF-8 leído como ISO-8859-1: el carácter original se perdió en la fuente.
CREATE OR REPLACE MACRO has_lost_char(t)  AS contains(t, 'ï¿½');

-- Palabras de un tuit: minúsculas, sin menciones ni URLs, cada palabra una sola vez por tuit.
CREATE OR REPLACE MACRO words(c) AS list_distinct(regexp_extract_all(
    regexp_replace(regexp_replace(lower(c), '@\w+', ' ', 'g'), '(https?://|www\.)\S+', ' ', 'g'),
    '[a-z]+(?:''[a-z]+)?'));

-- Intervalo de Wilson al 95 % para una proporción k/n.
CREATE OR REPLACE MACRO wilson_lo(k, n) AS
    ((k / n) + 1.96^2 / (2 * n) - 1.96 * sqrt((k / n) * (1 - k / n) / n + 1.96^2 / (4 * n^2))) / (1 + 1.96^2 / n);
CREATE OR REPLACE MACRO wilson_hi(k, n) AS
    ((k / n) + 1.96^2 / (2 * n) + 1.96 * sqrt((k / n) * (1 - k / n) / n + 1.96^2 / (4 * n^2))) / (1 + 1.96^2 / n);
-- Diferencia p1 - p2 con el intervalo de Newcombe (método 10), basado en Wilson.
CREATE OR REPLACE MACRO newcombe_lo(k1, n1, k2, n2) AS
    (k1 / n1 - k2 / n2) - sqrt((k1 / n1 - wilson_lo(k1, n1))^2 + (wilson_hi(k2, n2) - k2 / n2)^2);
CREATE OR REPLACE MACRO newcombe_hi(k1, n1, k2, n2) AS
    (k1 / n1 - k2 / n2) + sqrt((wilson_hi(k1, n1) - k1 / n1)^2 + (k2 / n2 - wilson_lo(k2, n2))^2);

-- Rasgos por tuit (train). La fecha viene como texto "Mon Apr 06 22:19:45 PDT 2009"; todas son PDT.
-- mention/url sobre el texto limpio; el resto sobre el cuerpo (sin URLs ni menciones).
CREATE OR REPLACE TABLE train_feat AS
WITH c AS (SELECT *, clean_text(text) AS clean FROM train),
     b AS (SELECT *, body_text(clean) AS body FROM c)
SELECT row_id, sentiment, tweet_id, "user", text, clean, body,
       strptime(replace(date, ' PDT', ''), '%a %b %d %H:%M:%S %Y') AS ts_pdt,
       length(clean) AS n_chars,
       len(string_split(clean, ' ')) AS n_words,
       has_mention(clean) AS has_mention, has_url(clean) AS has_url, has_hashtag(body) AS has_hashtag,
       has_exclam(body) AS has_exclam, has_question(body) AS has_question,
       has_upper_word(body) AS has_upper_word, has_negation(body) AS has_negation,
       has_elongation(body) AS has_elongation, has_lost_char(text) AS has_lost_char
FROM b ORDER BY row_id;

-- Base limpia: fuera los tweet_id repetidos (siempre con etiquetas opuestas) y los textos con etiquetas
-- contradictorias; de los textos repetidos con la misma etiqueta se queda la primera aparición.
CREATE OR REPLACE TABLE train_clean AS
WITH dup_id AS (SELECT tweet_id FROM train GROUP BY tweet_id HAVING count(*) > 1),
     t AS (SELECT text, count(DISTINCT sentiment) AS n_labels, min(row_id) AS first_row
           FROM train WHERE tweet_id NOT IN (SELECT tweet_id FROM dup_id) GROUP BY text)
SELECT f.* FROM train_feat f JOIN t ON f.row_id = t.first_row
WHERE t.n_labels = 1
ORDER BY f.row_id;

-- Rasgos del test etiquetado a mano (fecha en UTC, otro formato: no se usa).
CREATE OR REPLACE TABLE test_feat AS
WITH c AS (SELECT *, clean_text(text) AS clean FROM test),
     b AS (SELECT *, body_text(clean) AS body FROM c)
SELECT row_id, sentiment, query, text, clean, body,
       length(clean) AS n_chars,
       len(string_split(clean, ' ')) AS n_words,
       has_mention(clean) AS has_mention, has_url(clean) AS has_url, has_hashtag(body) AS has_hashtag,
       has_exclam(body) AS has_exclam, has_question(body) AS has_question,
       has_upper_word(body) AS has_upper_word, has_negation(body) AS has_negation,
       has_elongation(body) AS has_elongation, has_lost_char(text) AS has_lost_char
FROM b ORDER BY row_id;
