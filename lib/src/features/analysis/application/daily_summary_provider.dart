// SPEC-110: provider derivado que agrega el estado del día desde los
// providers de cada pilar y del IMR. Salida tipada para la pantalla
// Análisis sin que esta tenga que conocer los detalles de cada pilar.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:elena_app/src/core/engine/imr_persistence_provider.dart';
import 'package:elena_app/src/features/analysis/domain/daily_summary.dart';
import 'package:elena_app/src/features/fasting/application/fasting_history_provider.dart'
    show hasCompletedFastingTodayProvider;
import 'package:elena_app/src/features/fasting/application/fasting_notifier.dart'
    show fastingProvider;
import 'package:elena_app/src/features/hydration/application/hydration_notifier.dart'
    show hydrationProvider;
import 'package:elena_app/src/features/sleep/application/sleep_notifier.dart'
    show sleepProvider;
import 'package:elena_app/src/features/exercise/application/exercise_notifier.dart'
    show exerciseProvider;
import 'package:elena_app/src/features/metabolic_cycle/application/metabolic_cycle_providers.dart'
    show currentMetabolicCycleProvider;
import 'package:elena_app/src/features/nutrition/application/nutrition_notifier.dart'
    show nutritionProvider;
import 'package:elena_app/src/shared/providers/user_provider.dart'
    show currentUserStreamProvider;

/// Provider derivado: estado agregado del día actual.
///
/// La pantalla Análisis lo consume para pintar el anillo central y
/// los 5 satélites. Se recompute automáticamente cuando cualquier
/// provider de pilar emite.
final dailySummaryProvider = Provider<DailySummary>((ref) {
  final fasting = ref.watch(fastingProvider);
  final sleep = ref.watch(sleepProvider);
  final hydration = ref.watch(hydrationProvider);
  final exercise = ref.watch(exerciseProvider);
  final nutrition = ref.watch(nutritionProvider);
  final imr = ref.watch(displayedImrProvider);
  // SPEC-113.bugfix: el objetivo de ejercicio es `user.exerciseGoalMinutes`
  // (default 20 min). Antes el provider dividía por 60 hardcoded, lo
  // que hacía que cumplir el objetivo (20 min) se viera como 33%.
  final user = ref.watch(currentUserStreamProvider).value;
  final exerciseGoal = (user?.exerciseGoalMinutes ?? 20).clamp(1, 240);

  // SPEC-113.bugfix: doble fuente de verdad para "ayuno completado HOY".
  // El flag in-memory `state.completedToday` puede no setearse por
  // timing al inicio. `hasCompletedFastingTodayProvider` consulta BD
  // directamente. Si CUALQUIERA reporta "completado", forzamos 1.0.
  final completedFromBd = ref.watch(hasCompletedFastingTodayProvider);

  // SPEC-118.bugfix: regla simplificada de atribución del ayuno al día.
  //
  // La regla anterior ("atribuir al día calendario del cierre proyectado")
  // tenía un efecto perverso: cuando un usuario en protocolo 18:6
  // cerraba su ventana a las 17:00 con target 18h, el cierre proyectado
  // era MAÑANA 11:00 → el satélite Ayuno mostraba 0% durante TODO el
  // resto del día HOY, aunque el usuario estuviera ayunando activamente.
  //
  // Nueva regla, en orden de precedencia:
  //   1. Si BD o memoria reportan "completado HOY" → 1.0 (preserva el
  //      día del cierre con 100% incluso después del cierre).
  //   2. En otro caso → `progressPercentage`, que ya cubre:
  //      - ayuno activo → % en vivo,
  //      - ayuno cerrado HOY (incl. cierre TEMPRANO) → % logrado
  //        (`closedProgressToday`), coherente con el anillo del pilar,
  //      - sin ayuno hoy → 0.
  //
  // Fix anillo (2026-06-09): antes el caso "sin ayuno activo" forzaba 0,
  // lo que dejaba el score del día en 0 tras un cierre temprano aunque
  // el anillo (que lee `progressPercentage`) mostrara el % real. Ahora
  // ambos usan la misma fuente → sin incoherencia.
  //
  // Si el ayuno cruza medianoche, el doc del día anterior queda con
  // el % parcial al momento del cambio de día (que es información
  // correcta: ayer ayunaste X horas sin cerrar). El doc de HOY recibe
  // 100% cuando el ayuno se cierra (vía caso 1).
  //
  // Blindaje (2026-06-11): el override a 1.0 SOLO aplica si NO hay ayuno
  // activo. Si el usuario inició un ayuno nuevo (isActive), el satélite debe
  // mostrar su progreso en vivo, no el 100% del ayuno anterior ya cerrado.
  // `progressPercentage` ya prioriza el ayuno activo internamente.
  double fastingProgressFinal;
  if (!fasting.isActive &&
      (completedFromBd || fasting.completedToday == true)) {
    fastingProgressFinal = 1.0;
  } else {
    fastingProgressFinal = fasting.progressPercentage;
  }

  // Sueño: combinamos duración objetivo 8h (70%) + calidad 1-5 (30%).
  // Si no hay log de hoy o no hay calidad, degradamos al peso solo
  // de la duración.
  //
  // SPEC-110.1 FIX: solo cuenta como progreso de HOY si el log
  // tiene `wokeUp` en el día calendario actual. Antes el provider
  // tomaba CUALQUIER `lastLog` (incluso de hace varios días) y lo
  // pintaba como 100% del satélite Sueño — engañoso para el usuario.
  //
  // SPEC-149.2.bugfix (2026-06-02): el sueño debe anclarse al ciclo
  // metabólico, no al día calendárico. Cuando el usuario cierra un
  // ciclo a las 21:00, el sleep log de esa mañana (que pertenece al
  // ciclo cerrado) NO debe seguir contando para el ciclo nuevo.
  // Si hay ciclo abierto, criterio = `wokeUp >= cycle.startedAt`.
  // Si no hay ciclo (caso edge), fallback al calendario.
  // SPEC-331 (P4): el estimado sin confirmar no suma al puntaje del día.
  final sleepLog = sleep.countedLog;
  double sleepProgress = 0;
  if (sleepLog != null) {
    final currentCycle = ref.watch(currentMetabolicCycleProvider).valueOrNull;
    bool belongsToCurrentWindow;
    if (currentCycle != null) {
      belongsToCurrentWindow =
          !sleepLog.wokeUp.isBefore(currentCycle.startedAt);
    } else {
      final now = DateTime.now();
      belongsToCurrentWindow = sleepLog.wokeUp.year == now.year &&
          sleepLog.wokeUp.month == now.month &&
          sleepLog.wokeUp.day == now.day;
    }
    if (belongsToCurrentWindow) {
      final durationHours = sleepLog.duration.inMinutes / 60.0;
      final durationPct = (durationHours / 8.0).clamp(0.0, 1.0);
      final quality = sleepLog.subjectiveQuality;
      if (quality != null) {
        sleepProgress = durationPct * 0.7 + (quality / 5.0) * 0.3;
      } else {
        sleepProgress = durationPct;
      }
    }
  }

  return DailySummary.compute(
    imrScore: imr.score,
    fastingProgress: fastingProgressFinal,
    sleepProgress: sleepProgress,
    hydrationProgress: hydration.progressPercentage,
    exerciseProgress:
        (exercise.todayMinutes / exerciseGoal.toDouble()).clamp(0.0, 1.0),
    mealsProgress: nutrition.progressPercentage,
  );
});
