// ─────────────────────────────────────────────────────────────────────────────
// SPEC-01 / SPEC-46: OrchestratorEngine — Motor de sincronización determinista
// ─────────────────────────────────────────────────────────────────────────────
//
// Función pura: (MetabolicState, UserModel, StreakState) → OrchestratorState
//
// INVARIANTES SPEC-00:
//   - Sin ref.watch / ref.read / ref.listen
//   - Sin Firestore / repositorios
//   - Sin timers, async, Future, Stream
//   - Sin DateTime.now() (usa state.timestamp como fuente de tiempo)
//   - Sin modificación de notifiers existentes
//   - Sin efectos secundarios
//   - Mismo input → mismo output (determinista)
//
// REUTILIZACIÓN:
//   - OrchestratorFastingBand: clasificación por horas de ayuno (umbrales 4/8/12h).
//   - CircadianPhase: delegada a CircadianEngine.currentPhase (SPEC-51 cerrado).
//   - metabolicCoherence: usa state.metabolicCoherence directo (calculado
//     por CoherenceEngine desde MetabolicStateBuilder). SPEC-71 cerrado:
//     ya no recalculamos con `violations.length * 0.05`. Las violaciones
//     son mensajes informativos al usuario, no afectan el score numérico.
//   - NO duplica fórmulas de ScoreEngine ni MetabolicStateBuilder
// ─────────────────────────────────────────────────────────────────────────────

import 'package:elena_app/src/core/engine/circadian_engine.dart';
import 'package:elena_app/src/core/engine/metabolic_state.dart';
import 'package:elena_app/src/core/orchestrator/biological_phases.dart';
import 'package:elena_app/src/core/orchestrator/orchestrator_state.dart';
import 'package:elena_app/src/core/orchestrator/recommendation.dart';
import 'package:elena_app/src/features/streak/application/streak_notifier.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';

/// Motor de sincronización central — lógica pura sin efectos secundarios.
///
/// Consume los 3 modelos de dominio existentes y produce un snapshot
/// determinista del estado metabólico sincronizado.
class OrchestratorEngine {
  const OrchestratorEngine._();

  /// Calcula el estado orquestado completo.
  ///
  /// [state] — snapshot del MetabolicState (del metabolicStateProvider)
  /// [user] — UserModel con perfil circadiano
  /// [streak] — StreakState con adherencia semanal y pilares completados
  /// [sleepEstimateUnconfirmed] — SPEC-331: el sueño del [state] es el
  /// estimado del horario del perfil que la persona no confirmó. Entra al IMR,
  /// pero no es una noche medida: el aviso "Dormiste poco" no se genera.
  ///
  /// Retorna: OrchestratorState determinista. Si `state` es vacío
  /// (`timestamp == null` o `lastMealTime == null` — ver SPEC-60), retorna
  /// `OrchestratorState.initial()` sin invocar lógica de negocio.
  static OrchestratorState calculate({
    required MetabolicState state,
    required UserModel user,
    required StreakState streak,
    bool sleepEstimateUnconfirmed = false,
  }) {
    // SPEC-60: el state vacío no se procesa. Retornamos el initial seguro
    // para no inventar `now` con `DateTime.now()` ni manipular timestamps null.
    final now = state.timestamp;
    final lastMealTime = state.lastMealTime;
    if (now == null || lastMealTime == null) {
      return OrchestratorState.initial();
    }

    // ── 1. Fases biológicas ──────────────────────────────────────────────
    final fastingPhase =
        _determineOrchestratorFastingBand(state.fastingHoursRaw);
    // SPEC-51: la fase circadiana viene del CircadianEngine (fuente única).
    final circadianPhase = CircadianEngine.currentPhase(now);

    // ── 2. Ventana nutricional ───────────────────────────────────────────
    final (canEat, isInWindow, minutesToClose) =
        _evaluateNutritionWindow(user, now);

    // ── 3. Seguridad de ejercicio ────────────────────────────────────────
    final canExercise = _canExerciseNow(
      fastingPhase: fastingPhase,
      circadianPhase: circadianPhase,
      sleepQuality: state.sleepQuality,
    );

    // ── 4. Optimalidad de ayuno ──────────────────────────────────────────
    final isOptimalForFasting = _isOptimalForFasting(
      fastingPhase: fastingPhase,
      sleepQuality: state.sleepQuality,
    );

    // ── 5. Multiplicadores ───────────────────────────────────────────────
    final exerciseMultiplier = _exerciseSafetyMultiplier(fastingPhase);
    final nutritionMultiplier = _nutritionPhaseMultiplier(circadianPhase);

    // ── 6. Recomendación de ejercicio ────────────────────────────────────
    final (exerciseType, exerciseIntensity) = _exerciseRecommendation(
      fastingPhase: fastingPhase,
      circadianPhase: circadianPhase,
      sleepQuality: state.sleepQuality,
    );

    // ── 7. Violaciones de sincronización ─────────────────────────────────
    final violations = _detectViolations(
      fastingPhase: fastingPhase,
      circadianPhase: circadianPhase,
      state: state,
    );

    // ── 8. Coherencia metabólica ─────────────────────────────────────────
    // SPEC-71: fuente única — CoherenceEngine ya produjo este valor desde
    // MetabolicStateBuilder. NO se descuenta nada adicional por
    // `violations.length * 0.05`: las violaciones detectadas siempre
    // duplicaban dimensiones que el state ya penalizaba (sueño, hidratación,
    // alineación circadiana, ejercicio). Las violaciones siguen siendo
    // mensajes informativos al usuario, pero NO afectan el score numérico.
    final coherence = state.metabolicCoherence;

    // ── 9. Horas desde última comida ─────────────────────────────────────
    final hoursSinceLastMeal = now.difference(lastMealTime).inMinutes / 60.0;

    // ── 10. Recomendaciones tipadas ──────────────────────────────────────
    final recommendations = _generateRecommendations(
      fastingPhase: fastingPhase,
      circadianPhase: circadianPhase,
      state: state,
      streak: streak,
      sleepEstimateUnconfirmed: sleepEstimateUnconfirmed,
    );

    return OrchestratorState(
      fastingPhase: fastingPhase,
      circadianPhase: circadianPhase,
      canExerciseNow: canExercise,
      canEatNow: canEat,
      isOptimalForFasting: isOptimalForFasting,
      isInNutritionWindow: isInWindow,
      exerciseSafetyMultiplier: exerciseMultiplier,
      nutritionPhaseMultiplier: nutritionMultiplier,
      recommendations: recommendations,
      exerciseRecommendedType: exerciseType,
      exerciseRecommendedIntensity: exerciseIntensity,
      metabolicCoherence: coherence,
      activeSyncViolations: violations,
      fastedHours: state.fastingHoursRaw,
      hoursSinceLastMeal: hoursSinceLastMeal,
      minutesToWindowClose: minutesToClose,
      sourceTimestamp: now,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Métodos privados puros
  // ═══════════════════════════════════════════════════════════════════════════

  /// Determina la banda interna de ayuno del orchestrator.
  ///
  /// SPEC-221: Estos umbrales (4/8/12h) son las bandas de DECISIÓN del
  /// orchestrator — NO las fases biológicas del UI (que usan 12/18/24h).
  /// El enum canónico para display es `OrchestratorFastingBand` de `fasting_status.dart`.
  /// Pendiente: recibir directamente `OrchestratorFastingBand` del dashboard y usar
  /// `.orchestratorBand` en lugar de recalcular desde horas.
  static OrchestratorFastingBand _determineOrchestratorFastingBand(
      double fastingHoursRaw) {
    if (fastingHoursRaw < 4) return OrchestratorFastingBand.alerta;
    if (fastingHoursRaw < 8) return OrchestratorFastingBand.gluconeogenesis;
    if (fastingHoursRaw < 12) return OrchestratorFastingBand.cetosis;
    return OrchestratorFastingBand.autofagia;
  }

  // SPEC-51: _determineCircadianPhase eliminado. La determinación de fase
  // circadiana ahora vive en CircadianEngine.currentPhase (fuente única).

  /// Evalúa si se puede comer ahora basado en ventana circadiana del usuario.
  ///
  /// Retorna: (canEatNow, isInNutritionWindow, minutesToWindowClose?)
  static (bool, bool, int?) _evaluateNutritionWindow(
    UserModel user,
    DateTime now,
  ) {
    final firstMeal = user.profile.firstMealGoal;
    final lastMeal = user.profile.lastMealGoal;

    // Sin ventana configurada → permitir comer (no hay datos para restringir)
    if (firstMeal == null || lastMeal == null) {
      return (true, false, null);
    }

    // Comparar solo hora:minuto (ignorar fecha del goal)
    final nowMinutes = now.hour * 60 + now.minute;
    final firstMinutes = firstMeal.hour * 60 + firstMeal.minute;
    final lastMinutes = lastMeal.hour * 60 + lastMeal.minute;

    final isInWindow = nowMinutes >= firstMinutes && nowMinutes <= lastMinutes;
    final minutesToClose = lastMinutes - nowMinutes;

    return (isInWindow, isInWindow, isInWindow ? minutesToClose : null);
  }

  /// Determina si es seguro ejercitar ahora.
  ///
  /// Reglas:
  ///   - No ejercitar en autofagia + sueño deficiente.
  ///   - No ejercitar en fase de sueño circadiano.
  static bool _canExerciseNow({
    required OrchestratorFastingBand fastingPhase,
    required CircadianPhase circadianPhase,
    required double sleepQuality,
  }) {
    // Autofagia profunda + sueño malo → riesgo de catabolismo
    if (fastingPhase == OrchestratorFastingBand.autofagia &&
        sleepQuality < 0.4) {
      return false;
    }

    // Fase de sueño circadiano → no ejercitar
    if (circadianPhase == CircadianPhase.sueno) {
      return false;
    }

    return true;
  }

  /// Determina si es óptimo continuar en ayuno.
  ///
  /// Óptimo si la fase es cetosis o autofagia y la calidad de sueño > 0.6.
  static bool _isOptimalForFasting({
    required OrchestratorFastingBand fastingPhase,
    required double sleepQuality,
  }) {
    // Óptimo si estamos en cetosis o autofagia Y sleep quality bueno
    final isDeepFasting = fastingPhase == OrchestratorFastingBand.cetosis ||
        fastingPhase == OrchestratorFastingBand.autofagia;
    return isDeepFasting && sleepQuality > 0.6;
  }

  /// Multiplicador de seguridad para ejercicio según fase de ayuno.
  ///
  /// Reduce la intensidad recomendada conforme avanza el ayuno: alerta=1.0,
  /// gluconeogénesis=0.95, cetosis=0.85, autofagia=0.6.
  static double _exerciseSafetyMultiplier(OrchestratorFastingBand phase) {
    return switch (phase) {
      OrchestratorFastingBand.alerta => 1.0,
      OrchestratorFastingBand.gluconeogenesis => 0.95,
      OrchestratorFastingBand.cetosis => 0.85,
      OrchestratorFastingBand.autofagia => 0.6,
    };
  }

  /// Multiplicador de nutrición según fase circadiana.
  ///
  /// Pondera la calidad de la ingesta según la fase del día (digestión activa
  /// vs intestino en reposo). SPEC-70 documentará la base bibliográfica.
  static double _nutritionPhaseMultiplier(CircadianPhase phase) {
    return switch (phase) {
      CircadianPhase.sueno => 0.6, // Muy malo — intestino en reposo
      CircadianPhase.alerta => 0.8, // Cortisol alto — carbs subóptimos
      CircadianPhase.cognitivo => 1.0, // Óptimo — digestión activa
      CircadianPhase.receso => 0.95, // Bueno — digestión post-almuerzo
      CircadianPhase.motorFuerza => 0.9, // Tolerable — sangre a músculos
      CircadianPhase.creatividad => 0.7, // Malo — preparación para sueño
    };
  }

  /// Recomendación de tipo y porcentaje de ejercicio.
  ///
  /// Retorna: (tipo?, intensidad%) basado en la fase de ayuno, la fase
  /// circadiana y la calidad de sueño. SPEC-68 sustituirá los strings
  /// por un enum tipado de tipo de ejercicio.
  static (String?, int) _exerciseRecommendation({
    required OrchestratorFastingBand fastingPhase,
    required CircadianPhase circadianPhase,
    required double sleepQuality,
  }) {
    // Sueño malo → solo LISS baja
    if (sleepQuality < 0.4) {
      return ('LISS', 35);
    }

    // Autofagia → no HIIT (riesgo catabolismo)
    if (fastingPhase == OrchestratorFastingBand.autofagia) {
      return (sleepQuality > 0.6 ? 'STRENGTH' : 'LISS', 50);
    }

    // Por fase circadiana
    return switch (circadianPhase) {
      CircadianPhase.alerta => ('STRENGTH', 75), // Cortisol alto
      CircadianPhase.cognitivo => ('HIIT', 80), // Energía máxima
      CircadianPhase.receso => ('LISS', 55), // Digestión
      CircadianPhase.motorFuerza => ('STRENGTH', 85), // Pico muscular
      CircadianPhase.creatividad => ('LISS', 40), // Pre-sueño
      CircadianPhase.sueno => (null, 0), // No ejercitar
    };
  }

  /// Detecta violaciones de sincronización inter-pilar.
  ///
  /// Recibe el MetabolicState (no parámetros individuales) y devuelve la
  /// lista de mensajes de violación detectados.
  static List<String> _detectViolations({
    required OrchestratorFastingBand fastingPhase,
    required CircadianPhase circadianPhase,
    required MetabolicState state,
  }) {
    final List<String> violations = [];

    // Deshidratación en autofagia
    if (fastingPhase == OrchestratorFastingBand.autofagia &&
        state.hydrationLevel < 0.5) {
      violations.add(
        'Riesgo deshidratación en Autofagia: hidratación al '
        '${(state.hydrationLevel * 100).toStringAsFixed(0)}%',
      );
    }

    // Sueño deficiente en fase nocturna
    if (circadianPhase == CircadianPhase.sueno && state.sleepQuality < 0.5) {
      violations.add(
        'Recovery bajo: calidad sueño '
        '${(state.sleepQuality * 100).toStringAsFixed(0)}%',
      );
    }

    // Ejercicio excesivo en autofagia
    if (fastingPhase == OrchestratorFastingBand.autofagia &&
        state.exerciseMinutesRaw > 60) {
      violations.add(
        'Ejercicio intenso en Autofagia '
        '(${state.exerciseMinutesRaw.toStringAsFixed(0)} min). '
        'Riesgo catabolismo muscular.',
      );
    }

    // Comida fuera de ventana circadiana
    if (state.circadianAlignment < 0.5 && state.nutritionScoreRaw > 0) {
      violations.add(
        'Comidas fuera de ventana circadiana: alineación '
        '${(state.circadianAlignment * 100).toStringAsFixed(0)}%',
      );
    }

    return violations;
  }

  /// Genera recomendaciones tipadas basadas en el estado actual.
  ///
  /// Solo genera recomendaciones con reglas claras derivadas de datos reales.
  /// Si no hay base para una recomendación, NO la genera.
  static List<Recommendation> _generateRecommendations({
    required OrchestratorFastingBand fastingPhase,
    required CircadianPhase circadianPhase,
    required MetabolicState state,
    required StreakState streak,
    required bool sleepEstimateUnconfirmed,
  }) {
    final List<Recommendation> recs = [];

    // Hidratación urgente en autofagia
    if (fastingPhase == OrchestratorFastingBand.autofagia &&
        state.hydrationLevel < 0.5) {
      recs.add(const Recommendation(
        id: 'hydrate_during_autophagy',
        priority: RecommendationPriority.high,
        pillar: Pillar.hydration,
      ));
    }

    // Hidratación baja general
    if (state.hydrationLevel < 0.3) {
      recs.add(const Recommendation(
        id: 'hydration_critical',
        priority: RecommendationPriority.high,
        pillar: Pillar.hydration,
      ));
    }

    // Ejercicio pendiente (0 min hoy)
    if (state.exerciseMinutesRaw == 0 &&
        circadianPhase != CircadianPhase.sueno) {
      recs.add(const Recommendation(
        id: 'exercise_pending',
        priority: RecommendationPriority.medium,
        pillar: Pillar.exercise,
      ));
    }

    // Sueño deficiente. SPEC-331: no con el estimado del horario sin confirmar
    // (no es una noche medida: "Dormiste poco" no se puede afirmar).
    if (!sleepEstimateUnconfirmed &&
        state.sleepQuality < 0.5 &&
        state.sleepHoursRaw > 0) {
      recs.add(const Recommendation(
        id: 'sleep_insufficient',
        priority: RecommendationPriority.medium,
        pillar: Pillar.sleep,
      ));
    }

    // Nutrición pendiente (0 comidas)
    if (state.nutritionScoreRaw == 0 &&
        circadianPhase != CircadianPhase.sueno) {
      recs.add(const Recommendation(
        id: 'nutrition_pending',
        priority: RecommendationPriority.low,
        pillar: Pillar.nutrition,
      ));
    }

    return recs;
  }
}
