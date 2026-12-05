---
name: leccion-merge-widget-con-fix-96
description: Integrar spec-326-widget con la rama fix (96) sin conflictos de código; pruebas de providers del widget; xcodebuild del widget en simulador
metadata:
  type: feedback
---

- Un merge entre ramas que tocan `agent-memory/*/MEMORY.md` choca siempre en el índice: resolver
  conservando las líneas de las dos ramas (no hay nada que elegir).
- `project.pbxproj` se fusionó solo: el Run Script de SPEC-330 vive en el target ElenaApp (Runner),
  no en ElenaWidget, y el script sale en la primera línea si `CONFIGURATION` no es Debug. Comprobar
  con `plutil -lint` y mirando a qué `buildPhases` pertenece el id del script.
- Si una meta con tope (B11) debe llegar a otro borde (widget, avisos), reutilizar
  `clockGoalHoursFor(protocolHours:, user:)`; no recalcular el tope.
- Probar `widgetSnapshotInputsProvider` en un `ProviderContainer`: `pillarOverrides(user: ...)` +
  overrides de `authStateProvider`, `lastFastingIntervalProvider`, `currentMetabolicCycleProvider` y
  `fastingProvider`, `container.listen(...)` y esperar los `.future` antes de leer. `AppAccount`
  pide `profileStatus: AppProfileStatus.completeProfile`.
- Reemplazos de texto en Python con `str.replace` pueden tocar dos sitios parecidos: revisar el diff.
  En macOS `sed -i` necesita `-i ''`.
- `xcodebuild` Release para simulador siempre falla en el paso de Flutter ("release/profile builds
  are only supported for physical devices"); para validar el widget basta Debug, y el
  ElenaWidget.appex de Release sí se compila. El producto se llama ElenaApp.app (no Runner.app).
- `flutter analyze --no-fatal-infos` sale con código 1 por 2 warnings heredados de la rama fix
  (firebase_auth_repository.dart:234 y un import sin usar en meal_plan_generator_repertoire_test);
  no son del widget.
