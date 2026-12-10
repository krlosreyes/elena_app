---
name: leccion-widget-v4-anillos
description: SPEC-326 V4 (anillos con avance en el widget): trampas de Swift, layout del mediano sin GeometryReader, fixtures compartidos y arnés de capturas
metadata:
  type: feedback
---

- Fixtures compartidos Dart/Swift viven en `ios/ElenaWidgetTests/Fixtures/` y cada archivo nuevo necesita entrada en `project.pbxproj`: se agrega con un script de la gema `xcodeproj` (`new_file` en el grupo `ElenaWidgetTests` + `resources_build_phase.add_file_reference`), y el diff queda mínimo. `ring_cases.json` lo genera una prueba Dart (`UPDATE_FIXTURES=1 flutter test test/features/home_widget/domain/ring_cases_test.dart`).
- Validar el tipo real en Swift: `as? NSNumber` acepta `true` y `1.5`. Descarta con `CFGetTypeID(n) == CFBooleanGetTypeID()` y con `objCType` `d`/`f`; en Dart `json['cur'] is int` ya es estricto (1.0 decodificado es double).
- Mediano con cifras: `HStack` 50/50 no deja sitio y cae siempre al último recurso. Un `Layout` propio (`MediumColumns`) mide el ancho natural de la columna derecha con `sizeThatFits(.unspecified)` y deja el resto a la izquierda; sin `GeometryReader`, así el `ViewThatFits(in: .vertical)` de afuera sigue midiendo altura real. La cifra usa un `ViewThatFits` horizontal con un centinela `Color.clear.frame(width: 1, height: 10_000)` para que, si ni partida cabe, la variante entera falle.
- La SPEC decía que el cumplido de hoy lleva el ✓ calado; en el código era el ícono. Con avance: ✓ en el centro (pequeño y variante 4), ícono + ✓ a la derecha de la cifra (variantes 1 a 3); sin avance se conserva `GoalBadge` (relleno con ícono).
- `xcodebuild build -scheme ElenaWidget` falla sin Flutter (depende de ElenaApp y su script). Para comprobar que las vistas compilan basta compilar el arnés: `SIMCTL_CHILD_HARNESS_ONLY=v4 docs/diseno/widget-v2/herramienta-capturas/build.sh <UDID> <salida>`; el simulador conserva PNG viejas en `Documents/caps`: copia solo `v4-*`.
- Las vistas SwiftUI no entran en `ElenaWidgetTests`; CA-V4-17 (sin nombres visibles) se prueba escaneando `WidgetViews.swift` desde Dart.
- Litros: `formatLitersFromMl` (Dart) y `formatLiters(ml:)` (Swift) comparten `liters_format_cases.json`; 1 decimal si exacto, 2 si no, tercer decimal cortado. Con esa regla el cero es "0,0" (la SPEC V4 decía "0").

**Why:** dejaron iteraciones en SPEC-326 V4. **How to apply:** al tocar anillos, cifras o columnas del mediano, o al agregar fixtures compartidos.
