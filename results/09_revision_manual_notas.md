# Revisión manual de `09_muestra_revision_manual.csv`

Muestra fija de 40 tuits de `train_clean` (20 negativos y 20 positivos, ordenados por `hash(row_id)`).
Se leyó cada tuit y se comprobaron a mano sus 8 rasgos: 40 × 8 = **320 comprobaciones**.

## Primera revisión (antes de la corrección)

Rasgos calculados sobre el texto entero. Fallos de definición encontrados:

- `has_elongation`: al revisar `row_id 0` («Awww, that's a bummer», bien marcado por *Awww*) se vio que el
  mismo patrón también se activa con la `www` de cualquier URL, aunque el tuit no alargue ninguna palabra. En
  esta muestra no había URLs con `www.`, así que la revisión no lo habría mostrado como fallo. Lo descubrió el
  razonamiento sobre el patrón. Al cuantificarlo sobre la base completa salieron **20 068 tuits** marcados solo
  por letras triples dentro de URLs o menciones (`10_impacto_error_urls.csv`).
- `has_question` y `has_exclam` podían activarse con el `?` o el `!` de una URL; `has_upper_word`, con un
  usuario mencionado en mayúsculas (`@NASA`).

Corrección: los rasgos de estilo se miden sobre `body` (texto limpio sin URLs ni menciones). Ver `report.md`.

## Segunda revisión (versión actual)

| Resultado | Comprobaciones |
|---|---|
| Rasgo calculado = rasgo leído a mano | 320 / 320 |

Casos límite revisados y aceptados como correctos según la definición:

- `row_id 693664` «FORNICATION = HELL ~~~~~~> LOL» → mayúsculas sí; alargamiento no (`~` no es letra).
- `row_id 746942` «no1 want's 2 help me… I can't…» → negación por *can't*; `no1` no cuenta como «no».
- `row_id 11421` «AH! Can't…» → mayúsculas no (2 letras; el mínimo es 3).
- `row_id 910334` «@Maariiaan hahahah» → alargamiento no (la mención se excluye y *hahahah* no repite letra).
- `row_id 1307586` «No more crap…» → negación sí (léxica: no distingue negación de opinión).

Limitación que la revisión deja clara: los rasgos son **léxicos**. *hate* no es negación, y *No more crap*
cuenta como negación aunque el tuit es positivo. Miden forma, no significado.
