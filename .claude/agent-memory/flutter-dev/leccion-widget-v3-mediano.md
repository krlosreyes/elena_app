---
name: leccion-widget-v3-mediano
description: Trampas al agregar el mediano (systemMedium) al widget: familias por defecto, ViewThatFits con ancho, textos cortados, pruebas de la guía
metadata:
  type: feedback
---

- Agregar una familia nueva toca CUATRO sitios que el compilador no avisa porque caen en `default:`: la vista (`content` en `ElenaWidgetContent`), el fondo (`elenaWidgetBackground(isAccessory:)` era `family != .systemSmall`), el `kind` de la URL del toque y la traducción de `getCurrentConfigurations` en `HomeWidgetChannel.swift`. Centralizado en `WidgetSize(family:)` (`WidgetPresentation.swift`): un solo `switch` con `rawValue` = valor de Analytics y `isAccessory`.
- `WidgetPresentation.swift` puede hacer `#if canImport(WidgetKit) import WidgetKit`: el bundle de pruebas lo carga sin problema y así se prueba la traducción de familia sin tocar el pbxproj.
- `ViewThatFits(in: .vertical)` NO mira el ancho. Para que una variante falle por ancho (nombres de pilar en dos columnas) se usa `RequiresWidth`: un `ViewThatFits(in: .horizontal)` interno con `content` y un `Color.clear.frame(width: 1, height: 10_000)` de respaldo; el alto imposible hace que el de afuera pase a la siguiente variante. Los `Text` internos llevan `.fixedSize(horizontal: true, ...)` para que su ancho natural sea honesto.
- Un `lineLimit(2)` en un título hace que la variante completa "quepa" en alto aunque el texto salga cortado con "…" (visto con "Toca para registrar tu día" a accesibilidad 5). Fuera del último recurso, `lineLimit(nil)`: el título crece, la variante falla en alto y `ViewThatFits` pasa a la siguiente. Revisar SIEMPRE las capturas de texto máximo buscando "…".
- Con 150 pt por columna, "Metas de hoy" + "2 de 4" no caben en una línea a 15/17 pt: sale "Metas" (texto aprobado en V2-6). La variante de pilares en 2x2 nunca se elige (cada celda con "Ejercicio" > 95 pt); a xxxLarge se pasa directo a los 4 círculos.
- Cuando una frase de la guía crece, `scrollUntilVisible` deja el botón de abajo medio fuera de la pantalla de prueba de 844 pt: usar `tester.ensureVisible(...)` + `pumpAndSettle()` antes del `tap` (sin el `pumpAndSettle` no se desplaza todavía).
- No regresión de capturas: comparar con `cmp` los PNG del arnés contra una corrida base hecha antes de tocar Swift. Solo difieren E1 y E2 del pequeño y el rectangular (cronómetro vivo); todo lo demás sale idéntico byte a byte. El arnés deja en el Documents del simulador las capturas viejas: la carpeta de salida trae también las de corridas anteriores.
- El arnés de capturas usa un E4 con metas todavía vigentes (dato artificial); el real las vence a la hora de "Cierra tu día". Para el mediano se usó `e4Real`.
- `xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' ARCHS=arm64 ONLY_ACTIVE_ARCH=YES build CODE_SIGNING_ALLOWED=NO` compila la app y la extensión (tarda más de 3 min: lanzarlo en segundo plano).
