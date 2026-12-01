"""Ejecuta todas las consultas de queries/ (salvo 00, que crea la base) en SOLO LECTURA y guarda cada
resultado en results/<nombre>.csv. Escribe results/manifest.csv con filas y SHA-256 de cada CSV, para
comprobar que una segunda ejecución da exactamente lo mismo.

Uso:  uv run scripts/run_queries.py                -> base completa, guarda en results/
      uv run scripts/run_queries.py --sample        -> data/sample.duckdb, guarda en data/results_sample/ (no se sube)
"""
import argparse
import csv
import hashlib
import time

import duckdb

from common import DATA_DIR, DB_PATH, QUERIES_DIR, RESULTS_DIR


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--sample", action="store_true")
    args = parser.parse_args()
    db = DATA_DIR / "sample.duckdb" if args.sample else DB_PATH
    out = DATA_DIR / "results_sample" if args.sample else RESULTS_DIR
    out.mkdir(parents=True, exist_ok=True)

    con = duckdb.connect(str(db), read_only=True)
    manifest = []
    for sql_file in sorted(QUERIES_DIR.glob("[0-9]*.sql")):
        if sql_file.name.startswith("00_"):
            continue
        t0 = time.time()
        rel = con.sql(sql_file.read_text(encoding="utf-8"))
        csv_path = out / f"{sql_file.stem}.csv"
        with open(csv_path, "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f, lineterminator="\n")
            w.writerow(rel.columns)
            rows = rel.fetchall()
            w.writerows(rows)
        digest = hashlib.sha256(csv_path.read_bytes()).hexdigest()
        manifest.append((sql_file.name, csv_path.name, len(rows), digest))
        print(f"{sql_file.name:45s} {len(rows):5d} filas  {time.time() - t0:5.1f} s")
    con.close()

    with open(out / "manifest.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["consulta", "resultado", "filas", "sha256"])
        w.writerows(manifest)
    print(f"Resultados en {out.relative_to(DATA_DIR.parent)}/")


if __name__ == "__main__":
    main()
