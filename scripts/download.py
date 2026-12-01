"""Descarga stanfordnlp/sentiment140 tal y como lo define Hugging Face.

El repositorio de HF no guarda los datos: contiene un script de carga (sentiment140.py) que
apunta al zip oficial de Stanford. Este script:
  1. baja sentiment140.py de HF en una revisión fija (HF_REVISION),
  2. lee de él la URL de los datos (_DATA_URL), sin copiarla a mano,
  3. descarga el zip, comprueba tamaño y SHA-256 y lo descomprime en data/raw/.

Uso:  uv run scripts/download.py
"""
import hashlib
import re
import sys
import urllib.request
import zipfile

from huggingface_hub import hf_hub_download

from common import HF_REPO, HF_REVISION, HF_SCRIPT, RAW_DIR, TEST_CSV, TRAIN_CSV, ZIP_SHA256, ZIP_SIZE


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def fetch(url, dest, retries=20, timeout=60):
    """Descarga reanudable: el servidor de Stanford a veces va muy lento o se corta. Con Range se continúa
    desde lo ya bajado en vez de empezar de cero, y con timeout no se queda colgado para siempre."""
    tmp = dest.with_suffix(".part")
    for attempt in range(1, retries + 1):
        done = tmp.stat().st_size if tmp.exists() else 0
        if done >= ZIP_SIZE:
            break
        print(f"Descargando desde el byte {done:,} de {ZIP_SIZE:,} (intento {attempt}/{retries})...", flush=True)
        req = urllib.request.Request(url, headers={"Range": f"bytes={done}-"})
        try:
            with urllib.request.urlopen(req, timeout=timeout) as r, open(tmp, "ab" if r.status == 206 else "wb") as f:
                for chunk in iter(lambda: r.read(1 << 20), b""):
                    f.write(chunk)
        except (OSError, TimeoutError) as e:  # URLError, cortes y timeouts heredan de OSError
            print(f"  corte: {e}; se reintenta", flush=True)
    if not tmp.exists() or tmp.stat().st_size != ZIP_SIZE:
        sys.exit("No se pudo completar la descarga. Vuelve a ejecutar el script: continuará donde se quedó.")
    tmp.replace(dest)


def main():
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    script = hf_hub_download(HF_REPO, HF_SCRIPT, repo_type="dataset", revision=HF_REVISION)
    source = open(script, encoding="utf-8").read()
    match = re.search(r'^_DATA_URL\s*=\s*"([^"]+)"', source, re.M)
    if not match:
        sys.exit(f"No encuentro _DATA_URL en {HF_SCRIPT} (revisión {HF_REVISION}).")
    url = match.group(1)
    print(f"URL de datos según {HF_REPO}@{HF_REVISION[:7]}: {url}")

    zip_path = RAW_DIR / "trainingandtestdata.zip"
    if not (zip_path.exists() and zip_path.stat().st_size == ZIP_SIZE):
        fetch(url, zip_path)

    digest = sha256(zip_path)
    if digest != ZIP_SHA256:
        sys.exit(f"SHA-256 inesperado: {digest}. Borra {zip_path.name} y repite; si persiste, la fuente ha cambiado.")
    print(f"SHA-256 correcto: {digest}")

    with zipfile.ZipFile(zip_path) as z:
        for name in (TRAIN_CSV, TEST_CSV):
            z.extract(name, RAW_DIR)
    print(f"Extraídos {TRAIN_CSV} y {TEST_CSV} en data/raw/")


if __name__ == "__main__":
    main()
