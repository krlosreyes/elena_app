# Lecciones — qa-auditor

- 2026-11-28 (537674a, SPEC-306): un cálculo de salud puede estar bien en una función y seguir incoherente en otra superficie. Buscar todas las pantallas que muestran o clasifican el mismo dato (p. ej. % de grasa: fatCategory, bodyZoneFor, goal_suggestion_engine, toStringAsFixed en pantallas).
- 2026-11-28 (8e66379, SPEC-308): comprobar con mutaciones que las pruebas fallan sin el arreglo; un guard redundante (listen con .select) no queda protegido por la prueba de "mismo valor".
- 2026-11-28 (f2fc93e, SPEC-310): al quitar un tope silencioso (clamp), buscar validadores y mappers de otras capas que asumían ese máximo (user_profile_mapper._validate > 70) y probar todas las rutas de guardado (saveProfile, onboarding, check-in).
- 2026-11-28 (f2fc93e): un formateador que recibe "un valor" sin exigir que venga redondeado acaba recibiendo el guardado; revisar a todos los llamadores, no solo las superficies de la SPEC (lo encontró ciencia-coherencia, no qa).
- 2026-11-28 (6b1407d, SPEC-310): una mutación que quita la lógica central (p. ej. el redondeo del formateador) prueba la cobertura de todos los llamadores mejor que un widget test por pantalla.
- En macOS, `sed` con `\&` puede fallar sin error y dejar la mutación sin aplicar: usar python o comprobar con `git diff` antes de leer "todo pasa".
- Los controladores de perfil están en features/auth/application/, no en features/profile. La rama de la 1.0.1 es fix/apple-1-4-1-fuentes.
- Cumplir la SPEC no basta en cálculos de salud: 6b1407d cumplía CA-11 al pie de la letra y aun así daba mejor IMR con peores medidas (lo vio ciencia-coherencia). Mirar el resultado a los dos lados de cada umbral.
- 2026-11-28 (4a56e2e/0e725ee, SPEC-310): para propiedades del tipo "nunca mejor con peores datos", una prueba aleatoria de miles de personas contra el valor de referencia es más fuerte que los casos de la SPEC.
- Cuando un helper cambia de semántica, revisar sus comentarios de documentación: un doc desactualizado invita a reintroducir el error (_measuredBodyFat en score_engine.dart).
- En zsh, `--include=*.ts` sin comillas falla por el glob: "sin resultados" no significa "sin lectores". Usar comillas o bash. No usar git stash: los stashes se comparten entre worktrees.
