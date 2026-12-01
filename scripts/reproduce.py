"""Repite todo el análisis de principio a fin: descarga, base DuckDB, consultas, verificación y prueba del MCP.
Se para en el primer paso que falle.

Uso:  uv run scripts/reproduce.py
"""
import subprocess
import sys

from common import ROOT

STEPS = ["download.py", "prepare.py", "run_queries.py", "verify.py", "check_mcp.py"]

for step in STEPS:
    print(f"\n=== {step} ===", flush=True)
    if subprocess.run([sys.executable, str(ROOT / "scripts" / step)], cwd=ROOT).returncode != 0:
        sys.exit(f"Falló {step}. Revisa el mensaje de arriba.")
print("\nTodo reproducido. Compara `git status`: si results/ no cambia, has obtenido exactamente las mismas cifras.")
