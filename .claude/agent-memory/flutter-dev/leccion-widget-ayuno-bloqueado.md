---
name: leccion-widget-ayuno-bloqueado
description: El widget trata el ayuno bloqueado por el cribado como "sin protocolo" (E6); dónde vive la consulta y cómo se prueba
metadata:
  type: feedback
---

Un cálculo que mira el tope del cribado (`maxHours`) no basta para quien está bloqueada: `maxHours` da `null` también con ayuno bloqueado, y `clockGoalHours` interpreta `null` como "sin tope" y devuelve el protocolo completo.

**Why:** quien quedó bloqueada después del onboarding (IMC < 18,5 al registrar un peso) conservaba el protocolo guardado; el widget caía en E5 "Toca para iniciar tu día" o en E2 con ayuno en curso.

**How to apply:**
- Todo consumidor de la meta que no sea Hoy debe consultar el bloqueo aparte: `clockScreeningBlocksFasting(user)` en `fasting/domain/clock_goal.dart` (dominio puro, junto a `clockScreeningCapHours`). La capa application no llama a `FastingEligibility` directo.
- `buildWidgetSnapshot` con `protocolHours <= 0` entra en E6 aunque haya ayuno activo; por eso basta poner la meta en 0 en `widgetSnapshotInputsProvider`.
- Pruebas en `widget_goal_hours_test.dart`: `_inputs(user, ayunando:)` parametriza el ayuno. Rojo de comportamiento: mutar `blocked = false` en el provider (no stash).
- Un usuario bloqueado se arma con `FastingPathologyFlags.embarazoLactancia`, `trastornoAlimentario` o `copyWith(weight: 48, height: 170)` (IMC < 18,5).
