// SPEC-331: decisión pura de "sueño detectado después de la última comida",
// extraída de `metabolic_cycle_evaluator_provider.dart` sin cambiar su
// comportamiento (SPEC-245 BUG-FIX). Vive en `domain/` para poder probarla
// sin Riverpod y para que CA-11 tenga un punto único donde decidir.
//
// Dart puro: sin Flutter, sin Riverpod, sin Firebase.

import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';

/// True si [lastLog] empezó DESPUÉS de la última comida del ciclo
/// ([lastMealTime]). Sin sueño o sin comida en el ciclo, es `false`
/// (ayuno completo: no se cierra el día).
bool sleepDetectedAfterLastMeal({
  required SleepLog? lastLog,
  required DateTime? lastMealTime,
}) {
  return lastLog != null &&
      lastMealTime != null &&
      lastLog.fellAsleep.isAfter(lastMealTime);
}
