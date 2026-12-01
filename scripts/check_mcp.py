"""Comprueba el servidor MCP de DuckDB tal y como lo define .mcp.json.example:
arranca, responde a una consulta y RECHAZA escribir (solo lectura). Guarda results/mcp_solo_lectura.csv.

Uso:  uv run scripts/check_mcp.py   (tras prepare.py)
"""
import asyncio
import csv
import json
import sys

from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client

from common import RESULTS_DIR, ROOT


def is_error(result):
    return bool(getattr(result, "is_error", None) or getattr(result, "isError", False))


def text_of(result):
    return " ".join(getattr(c, "text", "") for c in result.content).strip()


async def main():
    server = json.loads((ROOT / ".mcp.json.example").read_text(encoding="utf-8"))["mcpServers"]["duckdb"]
    params = StdioServerParameters(command=server["command"], args=server["args"], cwd=str(ROOT))
    rows = []
    async with stdio_client(params) as (read, write):
        async with ClientSession(read, write) as session:
            await session.initialize()
            tools = (await session.list_tools()).tools
            tool = next(t for t in tools if "query" in t.name)
            arg = next(iter((getattr(tool, "input_schema", None) or tool.inputSchema)["properties"]))
            print(f"Herramientas: {[t.name for t in tools]} -> uso {tool.name}({arg})")

            read_res = await session.call_tool(tool.name, {arg: "SELECT count(*) AS n FROM train"})
            read_ok = not is_error(read_res) and "1600000" in text_of(read_res).replace(",", "").replace(".", "")
            rows.append(("lectura_count_train", "devuelve 1600000", read_ok))

            write_res = await session.call_tool(tool.name, {arg: "CREATE TABLE prueba_escritura AS SELECT 1 AS x"})
            msg = text_of(write_res).lower()
            write_blocked = is_error(write_res) or "read-only" in msg or "read only" in msg
            rows.append(("escritura_rechazada", text_of(write_res)[:160].replace("\n", " "), write_blocked))

    with open(RESULTS_DIR / "mcp_solo_lectura.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["prueba", "detalle", "ok"])
        w.writerows(rows)
    for r in rows:
        print(r)
    sys.exit(0 if all(r[2] for r in rows) else 1)


if __name__ == "__main__":
    asyncio.run(main())
