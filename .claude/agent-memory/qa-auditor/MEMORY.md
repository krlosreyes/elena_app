# Lecciones — qa-auditor

- 2026-11-28 (537674a, SPEC-306): un cálculo de salud puede estar bien en una función y seguir incoherente en otra superficie. Buscar todas las pantallas que muestran o clasifican el mismo dato (p. ej. % de grasa: fatCategory, bodyZoneFor, goal_suggestion_engine, toStringAsFixed en pantallas).
- 2026-11-28 (8e66379, SPEC-308): comprobar con mutaciones que las pruebas fallan sin el arreglo; un guard redundante (listen con .select) no queda protegido por la prueba de "mismo valor".
