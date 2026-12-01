"""Rutas y constantes compartidas. Todas las rutas son relativas a la raíz del repositorio."""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "data"
RAW_DIR = DATA_DIR / "raw"
DB_PATH = DATA_DIR / "sentiment140.duckdb"
QUERIES_DIR = ROOT / "queries"
RESULTS_DIR = ROOT / "results"

# Fuente: repositorio de Hugging Face fijado a una revisión concreta (commit del 2026-09-09).
HF_REPO = "stanfordnlp/sentiment140"
HF_REVISION = "6ca00219adc7e125d8a4b4ad3a189423aca5629e"
HF_SCRIPT = "sentiment140.py"

# Huella del zip original. El tamaño coincide con download_size de la ficha de HF (81 363 704 bytes);
# el SHA-256 se calculó en la primera descarga (2026-12-01). Si cambia, la descarga se rechaza.
ZIP_SHA256 = "004a3772c8a7ff9bbfeb875880f47f0679d93fc63e5cf9cff72d54a8a6162e57"
ZIP_SIZE = 81_363_704

TRAIN_CSV = "training.1600000.processed.noemoticon.csv"
TEST_CSV = "testdata.manual.2009.06.14.csv"
# Mismas columnas y mismo orden que sentiment140.py de Hugging Face.
CSV_COLUMNS = ["sentiment", "tweet_id", "date", "query", "user", "text"]

SEED = 42
