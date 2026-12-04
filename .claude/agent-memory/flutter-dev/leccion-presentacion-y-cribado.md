---
name: leccion-presentacion-y-cribado
description: citation_coverage_test prohíbe nombrar FastingEligibility en presentation/ sin fuentes; Duration.inHours trunca; el reloj del notifier se fija con reloj()
metadata:
  type: feedback
---

- `test/features/science/citation_coverage_test.dart` falla si un archivo de `presentation/` contiene `FastingEligibility`, `GlucoseClassifier`, `BodyCompositionCalc` o `BodyFatCalculator` sin `SourcesFooter(`/`CitationLink(`. **How to apply:** si un widget solo necesita un dato del cribado para decidir un texto, consultarlo desde una función de `domain/` (ej. `clockScreeningCapHours`) en vez de importar la clase en el widget; no tocar la prueba.
- `Duration.inHours` trunca hacia cero: -30 min da 0. Cualquier ventana "0 <= x < N horas" medida con inHours deja pasar valores negativos. Comparar `Duration` completos.
- `FastingNotifier._tick` lee la hora con `reloj()` (sobrescribible). Las pruebas de ventanas horarias usan una subclase que fija `ahora` y un `StreamController<DateTime>` para `metabolicPulseProvider` (montaje de `fasting_pre_sleep_alert_test.dart`).
- Si el cambio de comportamiento invalida pruebas que fijaban el caso que se corrige, actualizarlas en el mismo commit y decirlo en la entrega.
- Una prueba de contraste WCAG se escribe con `dart:math` `pow`; `Color.r/g/b` ya son 0..1.
