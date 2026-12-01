# Sentiment140: análisis reproducible con DuckDB y Claude Code

Práctica «Tu analista de Big Data con IA». Analiza los 1,6 millones de tuits de
[`stanfordnlp/sentiment140`](https://huggingface.co/datasets/stanfordnlp/sentiment140) para responder a la
pregunta de [`question.md`](question.md). Resultados en [`report.md`](report.md).

## Requisitos

- [Git](https://git-scm.com/) y [uv](https://docs.astral.sh/uv/) (uv descarga Python 3.12 si falta).
- Unos 600 MB libres: zip de 81 MB, CSV de 239 MB y base DuckDB.
- Para usar el MCP: [Claude Code](https://docs.claude.com/en/docs/claude-code).
- No hace falta cuenta ni token de Hugging Face: el dataset es público.

## Repetir el análisis (paso a paso)

```bash
git clone https://github.com/Riicardo07/seminarioBigData.git
cd seminarioBigData
uv sync                          # instala las versiones exactas de uv.lock
uv run scripts/download.py       # 1. descarga y comprueba el SHA-256 (~1 min)
uv run scripts/prepare.py        # 2. crea data/sentiment140.duckdb y las tablas de rasgos (~10 s)
uv run scripts/run_queries.py    # 3. ejecuta queries/ en solo lectura y guarda results/*.csv (~10 s)
uv run scripts/verify.py         # 4. 73 comprobaciones independientes -> results/verificacion.csv (~1 min)
uv run scripts/check_mcp.py      # 5. arranca el MCP y comprueba que lee y NO escribe
```

O todo de una vez: `uv run scripts/reproduce.py`.

**Cómo saber si te ha salido lo mismo:** después de ejecutarlo, `git status` no debe mostrar cambios en
`results/`. Cada consulta tiene `ORDER BY` completo, así que los CSV son idénticos byte a byte;
`results/manifest.csv` guarda su SHA-256.

### Trabajar con una muestra (recomendado mientras se desarrolla)

```bash
uv run scripts/prepare.py --sample 20000   # data/sample.duckdb (semilla fija)
uv run scripts/run_queries.py --sample     # resultados en data/results_sample/ (no se suben)
```

## De dónde salen los datos

El repositorio de Hugging Face no guarda los datos: tiene un script de carga (`sentiment140.py`) que apunta
al zip oficial de Stanford. `scripts/download.py`:

1. descarga ese script de HF en una revisión fija (`6ca00219…`, en `scripts/common.py`);
2. lee de él la URL de los datos;
3. descarga el zip y rechaza cualquier fichero cuyo SHA-256 no coincida.

Después, `scripts/prepare.py` lee los CSV con la misma codificación y las mismas columnas que el script de HF.
Los datos **no** se suben a git (`data/` está en `.gitignore`).

## MCP de DuckDB (solo lectura)

```bash
cp .mcp.json.example .mcp.json   # en PowerShell: Copy-Item .mcp.json.example .mcp.json
claude                           # en la raíz del repo; acepta el servidor "duckdb" y compruébalo con /mcp
```

- Servidor: `mcp-server-motherduck@1.1.0` (el mismo que el seminario), con Python 3.12 y DuckDB 1.5.6.
- **Solo lectura:** el servidor abre los ficheros locales en solo lectura salvo que se pase `--read-write`, y
  la configuración no lo pasa. `scripts/check_mcp.py` lo demuestra: lanza un `CREATE TABLE` y el servidor
  lo rechaza (`results/mcp_solo_lectura.csv`).
- **Sin rutas personales:** la base se indica con una ruta relativa (`data/sentiment140.duckdb`), que Claude
  Code resuelve desde la raíz del proyecto.
- `.mcp.json` está en `.gitignore`, por si alguien lo edita con rutas propias.

## Estructura

```
├── README.md              este archivo
├── pyproject.toml, uv.lock dependencias con versiones exactas
├── question.md            pregunta y 6 subpreguntas
├── CLAUDE.md              13 reglas de trabajo, cada una con su motivo en los datos
├── .claude/skills/
│   ├── sentiment140-datos/SKILL.md     Skill del dataset: columnas, calidad, trampas, limitaciones
│   └── comparar-proporciones/SKILL.md  Skill de método: comparar proporciones entre grupos con n grande
├── .mcp.json.example      MCP DuckDB en solo lectura, sin rutas personales
├── queries/               SQL: 00 crea las tablas de rasgos; 01-10 son el análisis (una consulta = un CSV)
├── scripts/               common, download, prepare, run_queries, verify, check_mcp, reproduce
├── results/               un CSV por consulta, manifest.csv, verificacion.csv, revisión manual, errores_ia/
└── report.md              informe final
```

| Consulta | Subpregunta | Resultado |
|---|---|---|
| `01_resumen_dataset.sql`, `02_calidad.sql`, `02b_entidades_emoticonos.sql` | SQ1 calidad | `results/01…`, `02…`, `02b…` |
| `03_rasgos.sql`, `03b_longitud.sql` | SQ2 rasgos | `results/03…`, `03b…` |
| `04_palabras.sql`, `04b_palabras_resumen.sql`, `04c_palabras_un_tuit_por_usuario.sql` | SQ3 palabras | `results/04…`, `04b…`, `04c…` |
| `05_fecha_etiqueta.sql`, `06_rasgos_por_dia.sql` | SQ4 fecha | `results/05…`, `06…` |
| `07_test_manual.sql` | SQ5 test humano | `results/07…` |
| `08_usuarios.sql`, `08b_top_usuarios.sql`, `08c_rasgos_un_tuit_por_usuario.sql` | SQ6 usuarios | `results/08…` |
| `09_muestra_revision_manual.sql`, `10_impacto_error_urls.sql` | verificación | `results/09…`, `10…` |

## Problemas frecuentes (Windows)

- *«To support symlinks on Windows…»*: es un aviso de `huggingface_hub` y se puede ignorar.
- El servidor de Stanford a veces va muy lento (se han medido 13 KB/s). La descarga tiene tiempo límite,
  reintentos y **se reanuda**: si se corta, vuelve a ejecutar `download.py` y seguirá donde se quedó.
- Si `download.py` dice «SHA-256 inesperado», borra `data/raw/trainingandtestdata.zip` y repite. Si persiste,
  la fuente ha cambiado y no se deben comparar los resultados.
- Si el MCP no abre la base, cierra los otros procesos que la tengan abierta en escritura (por ejemplo, un
  `prepare.py` a medias).

## Cita del dataset

Go, A., Bhayani, R. y Huang, L. (2009). *Twitter sentiment classification using distant supervision*. CS224N
Project Report, Stanford.
