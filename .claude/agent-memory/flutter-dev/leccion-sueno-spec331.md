---
name: leccion-sueno-spec331
description: Cómo está armado el sueño con prioridad por noche (SPEC-331): countedLog vs lastLog, arnés del notifier real, trampas de pruebas de widget y de mutación
metadata:
  type: feedback
---

- `SleepState.lastLog` es el sueño que se MUESTRA y entra al IMR (puede ser el estimado del perfil sin escribir). `SleepState.countedLog` es el que cuenta para racha, puntaje del día, cierre del día y avisos de coaching. Un consumidor nuevo que decida algo "cumplido" lee `countedLog`; la guardia `sleep_p4_conteo_spec331_test.dart` escanea los archivos y falla si vuelven a leer `lastLog`.
- La prioridad vive en una sola función de dominio (`suenoDeLaNoche` / `suenoPorNoche` en `sleep_night_priority.dart`). No decidas por prefijo de id en otro sitio: usa `fuenteDeSueno`. Los prefijos `hk_`/`sh_` solo rescatan documentos anteriores a SPEC-302 sin `source`.
- El notifier guarda `_guardado` (ganador de la noche guardada) aparte del estado y combina con `estimadoDelPerfil` en `_recalcular()`; confirmar el aviso debe leer `_guardado`, NO `state.lastLog` (este puede ser el estimado sin confirmar, que no existe en Firestore).
- Arnés para probar el notifier real: `test/features/sleep/support/sleep_harness.dart` (Firestore en memoria, reloj fijo con `SleepConReloj`, `extraOverrides`). Sustituye también `metabolicPulseProvider`: el notifier escucha el pulso y en un widget test un `Stream.periodic` real deja "Timer is still pending".
- En pruebas de widget la fuente es Ahem: filas existentes (horas del pilar, hoja de registro) desbordan aunque no sean de la SPEC. Se filtran los errores `overflowed` y se comprueba la geometría del texto propio (`getRect` dentro de 390 pt).
- `testWidgets` con arnés de streams: monta y opera dentro de `tester.runAsync` y luego `tester.pump()`.
- `flutter test --reporter json` + un script de Python sirve para contar fallos por comportamiento y distinguir fallos de carga ("loading ...") de fallos reales; mutar con `git checkout -- <archivo>` (no stash) para revertir.
- Si cambias un `Future` de un test a mano, ojo con `DateTime.now()` en `currentCycleSleepProvider`: usa fechas relativas a `DateTime.now()` o sobrescribe el provider.

**Why:** SPEC-331 costó varias vueltas en el arnés del notifier y en la geometría de los widgets. **How to apply:** antes de tocar sueño, racha o importación de Apple Health, lee esto.

**Ronda de correcciones (5-dic-2026).**
- Si `SleepNotifier` lee otro provider (p. ej. `fastingProvider` para la última comida), toda prueba que monte el notifier real debe sustituirlo: usa `overridesAyunoQuieto()` del arnés. Sin eso falla con `No Firebase App`. El fallo solo aparece al correr el directorio de la prueba, no el archivo nuevo.
- `StateNotifier` con estado fijo para pruebas de widget: subclase del notifier real que asigna `state` en su constructor y sustituye `currentUserStreamProvider` por `Stream.empty()` para que nada lo reinicie.
- Un heredoc `cat > archivo 2>/dev/null || ...` sin `<<EOF` en la primera mitad deja el comando esperando stdin; usa Write para crear archivos.
- Los identificadores de Dart no admiten `ñ` (`_SueñoFijo` no compila).
