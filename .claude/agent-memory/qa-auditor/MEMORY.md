# Lecciones — qa-auditor

- 2026-11-28 (537674a, SPEC-306): un cálculo de salud puede estar bien en una función y seguir incoherente en otra superficie. Buscar todas las pantallas que muestran o clasifican el mismo dato (p. ej. % de grasa: fatCategory, bodyZoneFor, goal_suggestion_engine, toStringAsFixed en pantallas).
- 2026-11-28 (8e66379, SPEC-308): comprobar con mutaciones que las pruebas fallan sin el arreglo; un guard redundante (listen con .select) no queda protegido por la prueba de "mismo valor".
- 2026-11-28 (c187d96/07623e7, SPEC-314): una defensa "registra y omite" se protege con mutaciones distintas: volver al `!`, cambiar a fatal y añadir datos al mensaje; así se prueba el contenido del registro, no solo que se llama.
- Para saber si un cambio choca al fusionar: diff de archivos contra el merge-base y `git merge-tree --write-tree`. Fijar siempre el rango de la auditoría por hash: otras sesiones pueden agregar commits a la rama mientras se audita.
- 2026-11-28 (87c1474, SPEC-318): reasignar a un ValueNotifier un valor igual (modelos Equatable, AsyncValue) no dispara el listener; para probar "el router reevalúa", emitir un valor distinto y confirmar con una mutación que la prueba falla sin esa emisión.
- Probar rutas vecinas con la función pura (barra final, mayúsculas, subrutas); el router real evalúa matchedLocation, sin query string.
- 2026-11-28 (49274b9, SPEC-318): con refreshListenable, go_router 17.2.0 reevalúa el redirect sobre la ubicación base, no sobre la ruta apilada con push. Una prueba de navegación no demuestra qué ruta ve computeRedirect: esa garantía va en pruebas puras. Antes de culpar a una prueba que no detecta una mutación, instrumentar el redirect para ver qué ubicación recibe.
