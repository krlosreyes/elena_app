---
name: leccion-merge-widget-con-sueno-331
description: Merge de spec-331-sueno en la rama del widget (SPEC-326 V4): quién calcula el ✓ de Sueño, y el arnés de pruebas que ahora necesita un override
metadata:
  type: feedback
---

- En Hoy, el sueño lo calcula `SleepPillarRing` (SPEC-331), no `DashboardPillarsRow`. En un merge con la rama del widget, el bloque `currentCycleSleepProvider/effectiveSleepGoalProvider/PillarChecks.sleep` de la fila se descarta y el ✓ se conserva en el anillo vía `PillarChecks.sleep`.
- `PillarChecks.sleep` recibe `estimateUnconfirmed` (default false). Hoy (`SleepPillarRing`) y el widget (`widgetGoalChecksProvider`) pasan `cycleSleepIsUnconfirmedEstimateProvider`: estimado sin confirmar = no cumplido, siempre igual en ambos (CA-8, CA-V4-18).
- Cualquier prueba que monte `DashboardPillarsRow` o lea `widgetGoalChecksProvider` debe fijar `cycleSleepIsUnconfirmedEstimateProvider` (`pillarOverrides(sleepUnconfirmed:)`); si no, se instancia el `SleepNotifier` real y queda un timer periódico de 10 s pendiente que rompe la prueba.
- Para dejar el repo sin ruido con `flutter test`, saca los fallos con `--reporter json` y filtra `testDone` con result failure/error; la salida normal trae cientos de logs de Firebase.

**Why:** costó dos pruebas rojas tras el merge. **How to apply:** al tocar sueño en Hoy o en el widget, o al unir ramas que lo toquen.
