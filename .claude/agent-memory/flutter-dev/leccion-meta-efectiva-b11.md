---
name: leccion-meta-efectiva-b11
description: Cómo se probó la meta con tope (SPEC-329 B11): arneses de FastingNotifier, Live Activity y carreras de carga del usuario
metadata:
  type: feedback
---

La meta de ayuno efectiva vive en `FastingState.targetHours` (min entre `protocolHours` y `screeningCapHours`); no apliques el tope pantalla por pantalla.

**Why:** B10 lo hizo pantalla por pantalla y dejó el botón principal, el diálogo, la racha y el puntaje midiendo contra el protocolo (22 h) para quien tiene tope 16.

**How to apply:**
- Un consumidor nuevo de la meta lee `state.targetHours`; para ayuno cerrado/racha/puntaje usa `StreakEngine.fastingTargetHours(protocol, capHours:)`. El protocolo guardado (etiqueta, ciclo persistido) se lee con `protocolHours` / `fastingProtocol`.
- Sin usuario cargado el estado usa el protocolo por defecto 16:8, no el del usuario: una prueba de "el usuario carga después" debe usar un caso donde 16 h y la meta con tope den resultados distintos (p. ej. 20:4 con tope 14 y 14 h 30), no 22:2 con 16 h.
- Arnés de notifier real: `fastingProvider.overrideWith((ref) => _Sembrable(ref))` más overrides de `authStateProvider` (`Stream.empty()`), `lastFastingIntervalProvider`, `lastCompletedFastingProvider` y `metabolicPulseProvider` con `StreamController.broadcast()`. Sin ellos, tocar el botón de fin en el widget construye el notifier real y falla con `[core/no-app]`.
- Live Activity se prueba simulando `MethodChannel('elena/live_activity')` y leyendo los argumentos de `updateFastingActivity` (`nextMilestoneMinutes`); hay que llamar a `LiveActivityService.start` antes para que `isActive` sea true.
- Para comprobar que las pruebas fallan sin el cambio, muta el getter (`targetHours` devuelve `protocolHours`) en vez de stash: las pruebas usan símbolos nuevos y no compilarían.
- `fasting_status.dart` importa `clock_goal.dart` y viceversa (ciclo permitido por Dart); el import va ANTES del `///` de la cabecera para no dejar un comentario de documentación colgado.
