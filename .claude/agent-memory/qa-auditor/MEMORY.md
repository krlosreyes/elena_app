# Lecciones — qa-auditor

- 2026-11-28 (537674a, SPEC-306): un cálculo de salud puede estar bien en una función y seguir incoherente en otra superficie. Buscar todas las pantallas que muestran o clasifican el mismo dato (p. ej. % de grasa: fatCategory, bodyZoneFor, goal_suggestion_engine, toStringAsFixed en pantallas).
- 2026-11-28 (8e66379, SPEC-308): comprobar con mutaciones que las pruebas fallan sin el arreglo; un guard redundante (listen con .select) no queda protegido por la prueba de "mismo valor".
- 2026-11-28 (c187d96/07623e7, SPEC-314): una defensa "registra y omite" se protege con mutaciones distintas: volver al `!`, cambiar a fatal y añadir datos al mensaje; así se prueba el contenido del registro, no solo que se llama.
- Para saber si un cambio choca al fusionar: diff de archivos contra el merge-base y `git merge-tree --write-tree`. Fijar siempre el rango de la auditoría por hash: otras sesiones pueden agregar commits a la rama mientras se audita.
- 2026-11-28 (87c1474, SPEC-318): reasignar a un ValueNotifier un valor igual (modelos Equatable, AsyncValue) no dispara el listener; para probar "el router reevalúa", emitir un valor distinto y confirmar con una mutación que la prueba falla sin esa emisión.
- Probar rutas vecinas con la función pura (barra final, mayúsculas, subrutas); el router real evalúa matchedLocation, sin query string.
- 2026-11-28 (49274b9, SPEC-318): con refreshListenable, go_router 17.2.0 reevalúa el redirect sobre la ubicación base, no sobre la ruta apilada con push. Una prueba de navegación no demuestra qué ruta ve computeRedirect: esa garantía va en pruebas puras. Antes de culpar a una prueba que no detecta una mutación, instrumentar el redirect para ver qué ubicación recibe.
- 2026-11-29 (d8fbc5c, SPEC-316): una prueba de widget con GoogleFonts que no espera la carga de la fuente da un falso fallo en el primer caso del proceso (fuente de respaldo más ancha). Antes de recomendar un comando con --plain-name, correrlo solo.
- 2026-11-29 (09f6f17, SPEC-322): los registros de verificación deben probar los comandos exactos que se le entregan a Carlos.
- 2026-11-29 (da9dc4d, SPEC-322): las pruebas de una funcionalidad no deben importar el soporte de otra (goal_suggestion_card_test.dart usa router/_support/app_harness.dart); si ese soporte se mueve, se rompen ambas.
- (2-dic-2026, merge 1.0.1 en spec-310) Para auditar un merge, comparar el blob de cada archivo contra los dos padres (`git rev-parse <padre>:<ruta>`); los que no coinciden con ninguno son los únicos resueltos a mano.
- (2-dic-2026) Si una SPEC de maquetación separa etiqueta y cifra ("Actual:" y "—"), las pruebas de otra SPEC que buscaban el texto junto deben contar cifras con `findsNWidgets(n)`; `findsWidgets` pierde a qué campo pertenece cada una.
- (2-dic-2026, SPEC-323/324) Para comprobar que una prueba nueva falla sin el cambio sin tocar la rama: `git archive <base>` a un directorio temporal y superponer los `test/` nuevos; da rojo real sin mutar archivos.
- (2-dic-2026) Una caracterización con fixture JSON se valida regenerándola desde el commit base; así se confirma que es copia fiel y no reescritura.
- (2-dic-2026) El bump del número de build lo hace scripts/release_ios.sh; que pubspec siga en el build anterior antes de compilar no es un hallazgo.
- (3-dic-2026, SPEC-325) Si los mensajes de commit no coinciden con su contenido, verificar con `git show --stat` antes de elegir la base de una mutación; la base real es el último commit sin el cambio.
- (3-dic-2026) Reordenar reglas en una cascada de if exige una tabla exhaustiva de combinaciones comparada entre commits (aquí: 6 de 192 filas cambian, ninguna de bloqueo).
- (3-dic-2026) Una prueba de widget que cuenta "NO DISPONIBLE" protege el tope, no el texto del motivo; el texto lo protegen pruebas de dominio con comparación literal.
