---
name: comparar-proporciones
description: Método para comparar bien la proporción de un rasgo o palabra entre dos grupos (por ejemplo, tuits positivos frente a negativos) en DuckDB con muestras grandes. Incluye la unidad de conteo, los intervalos de Wilson y Newcombe, el log odds ratio de palabras, la estratificación de Mantel-Haenszel y las comprobaciones de sensibilidad. Úsala antes de escribir o interpretar cualquier comparación entre grupos.
---

# Comparar proporciones entre dos grupos (n grande)

Ejemplos completos en `queries/03_rasgos.sql`, `04_palabras.sql`, `06_rasgos_por_dia.sql`,
`07_test_manual.sql` y `08c_rasgos_un_tuit_por_usuario.sql`.

## Pasos

1. **Fija la unidad y el denominador.** La unidad es el tuit: «% de tuits positivos con ≥ 1 exclamación»,
   no «exclamaciones por tuit». Las palabras también se cuentan como tuits que las contienen (`words()` ya
   quita duplicados dentro del tuit). Escribe siempre `k / n` con los dos números.
2. **Parte de la base limpia** (`train_clean`) y di cuántas filas excluiste y por qué.
3. **Calcula la diferencia en puntos porcentuales** (p₁ − p₀) y su **IC 95 % de Newcombe**
   (`newcombe_lo/hi(k1, n1, k0, n0)`). No uses el intervalo de Wald con n pequeños: falla cerca de 0 % o 100 %.
   Para una sola proporción, `wilson_lo/hi(k, n)`.
4. **Juzga por el tamaño, no por el p-valor.** Con n ≈ 790 000 por grupo, todo lo que pase de ~0,15 pp sale
   «significativo». Criterio del proyecto: |dif| < 1 pp → despreciable; 1-5 pp → pequeña; > 5 pp → relevante.
   Añade la razón p₁ / p₀ cuando p sea pequeña (`has_url`: 6,32 % frente a 3,19 %, razón 1,98).
5. **Palabras: log odds ratio con +0,5** (Haldane-Anscombe) e IC 95 %:
   `ln((k1+.5)/(n1-k1+.5)) - ln((k0+.5)/(n0-k0+.5))`, con SE = √Σ 1/celda. Exige un mínimo de tuits (1 000)
   para no premiar palabras rarísimas. Ordena por |log OR|, con desempate alfabético.
6. **Busca confusores y estratifica.** Si una tercera variable (aquí, el día) cambia con el grupo, compara
   dentro de cada estrato: diferencia de riesgos de Mantel-Haenszel con pesos `w = n1·n0/(n1+n0)`, solo con
   estratos que tengan ≥ 30 casos por grupo. Si la estratificada ≈ la bruta, el confusor no explica el efecto.
7. **Análisis de sensibilidad.** Repite el cálculo cambiando una decisión (un tuit por usuario, con o sin
   duplicados). Una conclusión vale si el signo y el orden de magnitud se mantienen.
8. **Contraste externo.** Si hay datos etiquetados por otro método (aquí, el test manual), comprueba la
   **dirección**. Con n ≈ 180 por grupo los IC son de ±8-9 pp: no compares magnitudes.

## Trampas de DuckDB que ya nos han pasado

- `USING SAMPLE` se aplica **antes** del `WHERE`: `… WHERE x USING SAMPLE 6 ROWS` puede salir vacío.
  Para muestras reproducibles: `QUALIFY row_number() OVER (… ORDER BY hash(row_id), row_id) <= k`.
- RE2 (el motor de regex de DuckDB) no admite referencias hacia atrás (`(.)\1`): enumera las alternativas.
- Mide los rasgos de estilo sobre el texto sin URLs (`body`): `www.` cuenta como «letra alargada» y el `?`
  de una URL como pregunta.
- Un `ORDER BY` incompleto da un CSV con distinto orden en cada ejecución: añade siempre un desempate único.

## Cómo comprobar el resultado

- Recalcula k₁ y k₀ por otro camino (`scripts/verify.py` lo hace en Python puro con `re` y `html.unescape`).
- Cuadra los totales: la suma de n por grupo tiene que ser el total de la base usada.
- Revisa a mano al menos 20 casos por grupo (`results/09_muestra_revision_manual.csv`).

## Cómo contarlo

`Positivos: 35,49 % (280 799 / 791 281); negativos: 24,95 % (196 605 / 787 966); diferencia +10,54 pp
(IC 95 % 10,39 a 10,68). Fuente: results/03_rasgos.csv.`
