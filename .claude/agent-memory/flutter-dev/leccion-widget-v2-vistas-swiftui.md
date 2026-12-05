---
name: leccion-widget-v2-vistas-swiftui
description: Trampas de SwiftUI/WidgetKit al rediseñar vistas del widget (ViewThatFits, ProgressView, entorno, capturas con arnés)
metadata:
  type: feedback
---

- `widgetFamily` NO es escribible en el entorno (`.environment(\.widgetFamily, x)` no compila). Separar `ElenaWidgetEntryView` (lee el entorno) de `ElenaWidgetContent(entry:family:deviceLocked:)` (parámetros): así se prueba y se captura sin simulador de widgets.
- `ViewThatFits(in: .vertical)` con `ScaledMetric` dentro del mismo struct que lo contiene: el `.dynamicTypeSize(...xxxLarge)` aplicado a una variante NO afecta a los `ScaledMetric` del padre. Poner cada variante en su propio struct (`SmallLayout`, `RectLayout`) con sus `ScaledMetric`.
- Con accessibility5 todas las variantes pueden desbordar: añadir una última variante "compacta" con `dynamicTypeSize(...xxxLarge)`, `minimumScaleFactor(0.75)`, sin logo/círculos/barra y "X de 4" sin etiqueta. Circular (76 pt fijos): limitar a `...xLarge` desde fuera.
- `ProgressView(timerInterval:)` lineal mide ~4,5 pt y crece con el texto; para engrosarla: `.dynamicTypeSize(.large)` + `.frame(height: 4.5)` + `.scaleEffect(y:)`. Sin fijar el tamaño, a texto grande se vuelve enorme. Con `.tint` el color sale fiel en el widget real (galería) pero en el arnés (fuera de widget) sale algo apagado.
- 15 pt semibold "Ventana abierta" mide ~111 pt: con el logo (18+6) no cabe en los 126 pt del pequeño, así que en E3 el logo se cae (la maqueta lo logró achicando a 13,5 pt, bajo el mínimo 55+).
- Una expresión de fecha con `%` y sumas en un XCTest puede dar "unable to type-check in reasonable time": usar constantes con tipo explícito.
- `#available(iOSApplicationExtension 17.0, *)` falla al compilar el mismo archivo desde una app (arnés); `#available(iOS 17.0, *)` sirve en ambas.
- Arnés de capturas: `docs/diseno/widget-v2/herramienta-capturas/build.sh <UDID> <salida>` compila las vistas reales con swiftc + actool y las dibuja en una app mínima (la app escribe en su Documents; build.sh las copia). `simctl launch` con `SIMCTL_CHILD_*` no pasó la variable: escribir en Documents.
- `xcodebuild ... -scheme ElenaWidgetTests test` corre las pruebas Swift (el esquema Runner pide un host que no existe). No hay PIL en el python del sistema.
- Widget real en el simulador: install de ElenaApp.app, sembrar el plist del App Group (ver ios-simulador-widgets-y-router), mantener pulsado el fondo > Agregar widget. `set_appearance dark` no cambió el widget ya colocado; `simctl ui content_size` no relanza el widget: el texto grande se verifica con el arnés.
- xcodeproj (gem) reordena fases de script al guardar: diff ruidoso pero inocuo.
