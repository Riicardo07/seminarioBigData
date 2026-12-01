"""Carga los CSV de data/raw/ en DuckDB (data/sentiment140.duckdb) sin alterar ningún valor.

- Codificación ISO-8859-1, igual que sentiment140.py de Hugging Face.
- Todo se guarda como texto salvo la etiqueta; row_id conserva el orden del fichero.
- Tablas: train (1 600 000 filas) y test (498 filas, etiquetado a mano).
- Después ejecuta queries/00_features.sql, que crea la vista con los rasgos del texto.

Uso:  uv run scripts/prepare.py              -> base completa
      uv run scripts/prepare.py --sample 20000 -> data/sample.duckdb con una muestra aleatoria (semilla fija)
"""
import argparse

import duckdb
import pyarrow as pa
import pyarrow.csv as pacsv

from common import CSV_COLUMNS, DATA_DIR, DB_PATH, QUERIES_DIR, RAW_DIR, SEED, TEST_CSV, TRAIN_CSV


def read_csv(name):
    table = pacsv.read_csv(
        RAW_DIR / name,
        read_options=pacsv.ReadOptions(column_names=CSV_COLUMNS, encoding="ISO-8859-1"),
        parse_options=pacsv.ParseOptions(newlines_in_values=True),
        convert_options=pacsv.ConvertOptions(column_types={c: pa.string() for c in CSV_COLUMNS}),
    )
    return table.append_column("row_id", pa.array(range(table.num_rows), pa.int64()))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--sample", type=int, help="nº de filas de train para una base de pruebas")
    args = parser.parse_args()

    db_path = DATA_DIR / "sample.duckdb" if args.sample else DB_PATH
    db_path.unlink(missing_ok=True)
    con = duckdb.connect(str(db_path))
    for split, name in (("train", TRAIN_CSV), ("test", TEST_CSV)):
        arrow_table = read_csv(name)  # noqa: F841  (DuckDB lo lee por nombre)
        con.execute(f"""
            CREATE TABLE {split} AS
            SELECT row_id, CAST(sentiment AS INTEGER) AS sentiment, tweet_id, date, query, "user", text
            FROM arrow_table ORDER BY row_id
        """)
    if args.sample:
        con.execute(f"CREATE TABLE s AS SELECT * FROM train USING SAMPLE {args.sample} ROWS (reservoir, {SEED})")
        con.execute("DROP TABLE train; ALTER TABLE s RENAME TO train")

    con.execute((QUERIES_DIR / "00_features.sql").read_text(encoding="utf-8"))
    for split in ("train", "test"):
        n = con.execute(f"SELECT count(*) FROM {split}").fetchone()[0]
        print(f"{split}: {n} filas")
    con.close()
    print(f"Base creada: {db_path.relative_to(DATA_DIR.parent)}")


if __name__ == "__main__":
    main()
