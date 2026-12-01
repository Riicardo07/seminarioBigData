"""Comprobaciones independientes de los resultados. Cada comprobación recalcula una cifra por un camino
distinto del SQL y la compara con el CSV guardado en results/. Escribe results/verificacion.csv y
termina con error si alguna falla.

  1. Recuento del CSV original con el módulo csv de Python (sin pyarrow ni DuckDB).
  2. Cuadre: filas originales = base limpia + filas excluidas por cada motivo.
  3. Rasgos de 03_rasgos.csv recalculados en Python puro (html.unescape + re) sobre la base limpia.
  4. Intervalos de Newcombe de 03_rasgos.csv recalculados en Python.
  5. Frecuencia de 6 palabras de 04_palabras.csv recalculada en Python.
  6. Repetibilidad: se vuelven a ejecutar todas las consultas y su SHA-256 debe coincidir con manifest.csv.

Uso:  uv run scripts/verify.py   (tras prepare.py y run_queries.py)
"""
import csv
import hashlib
import html
import io
import math
import re
import sys

import duckdb

from common import CSV_COLUMNS, DB_PATH, QUERIES_DIR, RAW_DIR, RESULTS_DIR, TRAIN_CSV

A = re.ASCII
URL = re.compile(r"(?i)(https?://|www\.)\S+", A)
MENTION_STRIP = re.compile(r"(^|[^\w])@\w+", A)
FEATURES = {
    "has_mention":    lambda c, b, t: re.search(r"(^|[^\w])@\w", c, A) is not None,
    "has_url":        lambda c, b, t: re.search(r"(?i)(https?://|www\.)", c, A) is not None,
    "has_hashtag":    lambda c, b, t: re.search(r"(^|[^\w&])#\w", b, A) is not None,
    "has_exclam":     lambda c, b, t: "!" in b,
    "has_question":   lambda c, b, t: "?" in b,
    "has_upper_word": lambda c, b, t: re.search(r"\b[A-Z]{3,}\b", b, A) is not None,
    "has_negation":   lambda c, b, t: re.search(
        r"(?i)\b(no|not|never|nothing|nobody|none|cannot|cant|dont|wont|didnt|doesnt|isnt|wasnt|aint|couldnt"
        r"|shouldnt|wouldnt|havent|hasnt|arent)\b|[a-z]n't\b", b, A) is not None,
    "has_elongation": lambda c, b, t: re.search(r"(?i)([a-z])\1\1", b, A) is not None,  # aquí sí hay \1
    "has_lost_char":  lambda c, b, t: "ï¿½" in t,
}
checks = []


def check(name, expected, got):
    ok = expected == got if not isinstance(expected, float) else abs(expected - got) < 0.006
    checks.append((name, expected, got, "OK" if ok else "FALLA"))
    print(f"[{'OK' if ok else 'FALLA'}] {name}: esperado={expected} obtenido={got}")


def clean_text(t):
    # Solo existen 4 entidades (02_calidad.csv, E1 = 0), así que html.unescape equivale al SQL.
    return re.sub(r"\s+", " ", html.unescape(t), flags=A).strip(" ")


def body_text(c):
    return re.sub(r"\s+", " ", MENTION_STRIP.sub(r"\1 ", URL.sub(" ", c)), flags=A).strip(" ")


def load(name):
    with open(RESULTS_DIR / name, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def wilson(k, n):
    p, z = k / n, 1.96
    centre, half = p + z * z / (2 * n), z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n))
    return (centre - half) / (1 + z * z / n), (centre + half) / (1 + z * z / n)


def main():
    # 1. CSV original
    labels = {}
    with open(RAW_DIR / TRAIN_CSV, encoding="ISO-8859-1", newline="") as f:
        for row in csv.reader(f):
            labels[row[0]] = labels.get(row[0], 0) + 1
    resumen = {r["indicador"]: r["valor"] for r in load("01_resumen_dataset.csv")}
    check("csv_python_filas_train", int(resumen["train_filas"]), sum(labels.values()))
    check("csv_python_etiqueta_0", int(resumen["train_etiqueta_0"]), labels.get("0", 0))
    check("csv_python_etiqueta_4", int(resumen["train_etiqueta_4"]), labels.get("4", 0))

    # 2. Cuadre de exclusiones
    cal = {r["problema"]: int(r["k"]) for r in load("02_calidad.csv")}
    check("cuadre_original_igual_limpia_mas_excluidas", int(resumen["train_filas"]),
          cal["D_filas_base_limpia"] + cal["A_filas_con_tweet_id_repetido"]
          + cal["B_filas_con_texto_de_etiquetas_contradictorias"] + cal["C_filas_repetidas_misma_etiqueta_eliminadas"])

    check("todos_los_tweet_id_repetidos_tienen_mismo_texto",
          cal["A1_tweet_id_repetidos_distintos"], cal["A3_tweet_id_repetidos_con_mismo_texto"])

    # 2b. Cifras derivadas que citan el informe y la Skill: tuits del 17 al 25 de junio
    junio = [r for r in load("05_fecha_etiqueta.csv") if r["dia_pdt"] >= "2009-06-17"]
    check("junio_17_25_tuits_positivos", 0, sum(int(r["n_pos"]) for r in junio))
    check("junio_17_25_tuits_total", 243206, sum(int(r["n"]) for r in junio))

    # 3. Rasgos en Python puro sobre los textos crudos de la base limpia
    con = duckdb.connect(str(DB_PATH), read_only=True)
    rows = con.execute("SELECT sentiment, text FROM train_clean ORDER BY row_id").fetchall()
    counts = {f: {0: 0, 4: 0} for f in FEATURES}
    n = {0: 0, 4: 0}
    word_df = {w: {0: 0, 4: 0} for w in ("sad", "thanks", "headache", "welcome", "sick", "followfriday")}
    for sentiment, text in rows:
        c = clean_text(text)
        b = body_text(c)
        n[sentiment] += 1
        for f, fn in FEATURES.items():
            if fn(c, b, text):
                counts[f][sentiment] += 1
        words = set(re.findall(r"[a-z]+(?:'[a-z]+)?", URL.sub(" ", re.sub(r"@\w+", " ", c.lower(), flags=A))))
        for w in word_df:
            if w in words:
                word_df[w][sentiment] += 1
    for r in load("03_rasgos.csv"):
        f = r["rasgo"]
        check(f"python_{f}_k_pos", int(r["k_pos"]), counts[f][4])
        check(f"python_{f}_k_neg", int(r["k_neg"]), counts[f][0])
        # 4. Newcombe recalculado
        k1, n1, k0, n0 = int(r["k_pos"]), int(r["n_pos"]), int(r["k_neg"]), int(r["n_neg"])
        (l1, u1), (l0, u0) = wilson(k1, n1), wilson(k0, n0)
        d = k1 / n1 - k0 / n0
        check(f"newcombe_{f}_lo", float(r["dif_pp_ic_lo"]), round(100 * (d - math.sqrt((k1 / n1 - l1) ** 2 + (u0 - k0 / n0) ** 2)), 2))
        check(f"newcombe_{f}_hi", float(r["dif_pp_ic_hi"]), round(100 * (d + math.sqrt((u1 - k1 / n1) ** 2 + (k0 / n0 - l0) ** 2)), 2))
    check("python_n_pos_base_limpia", int(resumen["train_limpio_etiqueta_4"]), n[4])
    check("python_n_neg_base_limpia", int(resumen["train_limpio_etiqueta_0"]), n[0])

    # 5. Palabras
    pal = {r["palabra"]: r for r in load("04_palabras.csv")}
    for w, df in word_df.items():
        check(f"python_palabra_{w}_k_pos", int(pal[w]["k_pos"]), df[4])
        check(f"python_palabra_{w}_k_neg", int(pal[w]["k_neg"]), df[0])

    # 6. Repetibilidad: misma salida byte a byte
    manifest = {r["resultado"]: r["sha256"] for r in load("manifest.csv")}
    for sql_file in sorted(QUERIES_DIR.glob("[0-9]*.sql")):
        if sql_file.name.startswith("00_"):
            continue
        rel = con.sql(sql_file.read_text(encoding="utf-8"))
        buf = io.StringIO(newline="")
        w = csv.writer(buf, lineterminator="\n")
        w.writerow(rel.columns)
        w.writerows(rel.fetchall())
        digest = hashlib.sha256(buf.getvalue().encode("utf-8")).hexdigest()
        check(f"repetible_{sql_file.stem}", manifest[f"{sql_file.stem}.csv"], digest)
    con.close()

    with open(RESULTS_DIR / "verificacion.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["comprobacion", "esperado", "obtenido", "estado"])
        w.writerows(checks)
    failed = [c for c in checks if c[3] != "OK"]
    print(f"\n{len(checks) - len(failed)}/{len(checks)} comprobaciones correctas -> results/verificacion.csv")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
