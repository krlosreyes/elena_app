# Checklist de código testeable (Dart y TypeScript)

- [ ] ¿La clase o función se crea en una prueba sin levantar Firebase,
      Supabase ni la app completa?
- [ ] ¿Hay `DateTime.now()`, `Random`, `Uuid()` o `Date.now()` dentro de la
      lógica? Si sí, la función de dominio recibe `now` como parámetro y el
      provider o notifier lo lee en el borde; en pruebas se pasa una fecha fija.
- [ ] ¿Red, disco, Firestore, Supabase, HealthKit o notificaciones están
      detrás de un repositorio o servicio que se puede reemplazar en pruebas?
- [ ] ¿La lógica de decisión está separada de los efectos (guardar, notificar)?
- [ ] ¿La función devuelve un resultado comprobable en vez de solo efectos?
- [ ] ¿Hay estado global o singletons que se filtren entre pruebas?
- [ ] ¿Constructores y `build()` sin lógica de negocio ni llamadas externas?
- [ ] ¿Un método largo puede partirse en funciones puras probadas por separado?
- [ ] ¿Las pruebas son deterministas e independientes del orden?

## Lo que no hace falta

- Inyectar lo determinista y barato (`math`, `String`, colecciones).
- Crear interfaces solo para simular objetos de valor.
- Si hace falta simular métodos estáticos o constructores para probar algo,
  el diseño sigue acoplado: corregir el diseño, no la prueba.

## Ejemplo en Dart (ilustrativo)

```dart
// Antes: la regla depende del reloj real.
bool isFastingWindowOpen(FastingPlan plan) {
  final now = DateTime.now();
  return now.isAfter(plan.start) && now.isBefore(plan.end);
}

// Después: la regla es pura; el reloj se pasa desde el borde.
bool isFastingWindowOpen(FastingPlan plan, DateTime now) =>
    now.isAfter(plan.start) && now.isBefore(plan.end);
```
