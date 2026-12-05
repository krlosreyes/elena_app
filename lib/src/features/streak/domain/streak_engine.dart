import 'package:elena_app/src/core/services/day_boundary_resolver.dart';
import 'package:elena_app/src/features/streak/domain/rest_day_policy.dart';
import 'package:elena_app/src/features/streak/domain/streak_entry.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart'
    show FastingInterval;

// ─────────────────────────────────────────────────────────────────────────────
// SPEC-255 RF-02: resultado de una racha "protegida" (con reservas/freeze).
// ─────────────────────────────────────────────────────────────────────────────

/// Resultado de [StreakEngine.computeCurrentStreakWithFreezes]. Solo debe
/// usarse para el número que ve el usuario (header/card) — NUNCA para
/// alimentar [StreakEngine.computeAdherenceTrend] ni el IMR longitudinal,
/// que siguen usando [StreakEngine.computeCurrentStreak] sin protección.
class StreakFreezeState {
  /// Racha visible al usuario: cuenta días reales Y días perdonados por
  /// una reserva.
  final int currentStreak;

  /// Reservas disponibles ahora mismo (0-2). Se gana 1 cada 7 días
  /// consecutivos REALES (sin usar reserva), tope 2.
  final int freezesAvailable;

  /// True si algún día de la cadena actual fue perdonado por una reserva.
  final bool currentStreakHasProtectedDay;

  /// Días de la cadena actual que fueron descansos planificados válidos.
  ///
  /// Separado de [currentStreakHasProtectedDay] a propósito: un día
  /// perdonado y un día descansado no son lo mismo y no se le deben
  /// contar igual al usuario. Uno es "se te pasó y te cubrimos"; el otro
  /// es "lo planificaste y lo cumpliste".
  final int currentStreakRestDays;

  const StreakFreezeState({
    required this.currentStreak,
    required this.freezesAvailable,
    required this.currentStreakHasProtectedDay,
    this.currentStreakRestDays = 0,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// StreakEngine — Motor de cómputo puro (sin estado, sin side-effects)
// ─────────────────────────────────────────────────────────────────────────────

/// Computa métricas de racha a partir del historial de [StreakEntry].
///
/// Todas las funciones son estáticas y puras: misma entrada → misma salida.
/// Esto facilita testing unitario sin mocks ni providers.
class StreakEngine {
  StreakEngine._();

  // ─────────────────────────────────────────────────────────────────────────
  // Evaluación de cumplimiento diario por pilar
  // ─────────────────────────────────────────────────────────────────────────

  /// Evalúa si el ayuno del día cumple el umbral.
  /// SPEC-70 §7.5 — ENGINEERING JUDGMENT (80% deja margen para días
  /// imperfectos; 10h sin protocolo cubre ayuno nocturno saludable).
  ///
  /// - Protocolo activo: ≥80% de las horas objetivo.
  /// - Sin protocolo ('Ninguno'): ≥10h (ayuno nocturno natural suficiente).
  ///
  /// SPEC-329 (B11): [capHours] es el tope del cribado (`null` si no hay). La
  /// meta es la menor entre el protocolo y el tope; con 22:2 guardado y tope
  /// de 16, el 80 % se mide sobre 16 h, no sobre 22 h.
  static bool evaluateFasting({
    required double fastingHours,
    required String fastingProtocol,
    int? capHours,
  }) {
    if (fastingProtocol == 'Ninguno') {
      return fastingHours >= 10.0;
    }
    return fastingHours >=
        fastingTargetHours(fastingProtocol, capHours: capHours) * 0.8;
  }

  /// Horas objetivo del ayuno de [protocol], con el tope del cribado
  /// ([capHours]) si lo hay (SPEC-329, B11). Es el denominador de la
  /// magnitud de ayuno y la base del umbral de la racha.
  ///
  /// - 'Ninguno' → 10 h (umbral natural de ayuno nocturno).
  /// - 'HH:MM' (p. ej. '16:8') → el primer número, recortado al tope.
  /// - Cualquier otra cosa → 16 h como valor seguro, recortado al tope.
  static double fastingTargetHours(String protocol, {int? capHours}) {
    if (protocol == 'Ninguno') return 10.0;
    final hours = double.tryParse(protocol.split(':').first) ?? 16.0;
    return capHours != null && capHours < hours ? capHours.toDouble() : hours;
  }

  /// Evalúa si el sueño cumple el mínimo restaurador.
  /// SPEC-70.5 §7.1 — MEDIUM (validado por revisión clínica externa).
  /// Umbral movido de 6.5h a 7.0h tras feedback: "6.5h es supervivencia,
  /// no metamorfosis". AASM Practice Guidelines establece 7-9h como rango
  /// óptimo; por debajo de 7h el eje grelina/leptina se altera y aumenta
  /// el riesgo de obesidad, T2D e hipertensión.
  ///
  /// HOTFIX 2026-06-17: alineado a ≥6.5h para ser consistente con el
  /// doc en StreakEntry ("≥6.5 horas de sueño efectivo registrado").
  /// 6.5h es el umbral mínimo funcional — no el óptimo. Un usuario que
  /// duerme 6:40 merece crédito por el pilar; el score de calidad
  /// multidimensional (SPEC-69) ya penaliza <7h de forma continua.
  static bool evaluateSleep({required double sleepHours}) => sleepHours >= 6.5;

  /// Evalúa si la hidratación alcanzó el 75% de la meta.
  /// SPEC-70 §7.2 — ENGINEERING JUDGMENT (mínimo funcional sin
  /// requerir perfección; el goal mismo ya es conservadoramente alto).
  static bool evaluateHydration({required double progressPercentage}) =>
      progressPercentage >= 0.75;

  /// Evalúa si se registró ejercicio suficiente.
  /// SPEC-70 §7.3 — MEDIUM (20 min ≈ ACSM 150min/sem ÷ 7).
  static bool evaluateExercise({required int exerciseMinutes}) =>
      exerciseMinutes >= 20;

  /// Evalúa si se registró al menos 1 comida en el día.
  /// SPEC-70 §7.4 — LOW (proxy de engagement, no de calidad nutricional).
  static bool evaluateNutrition({required int mealsLogged}) => mealsLogged >= 1;

  // ─────────────────────────────────────────────────────────────────────────
  // Métricas de racha desde historial
  // ─────────────────────────────────────────────────────────────────────────

  /// Calcula la racha actual: días consecutivos hacia atrás desde hoy/ayer
  /// en que [StreakEntry.qualifiesForStreak] es true.
  ///
  /// La racha no se rompe si "hoy" aún no califica — se cuenta desde ayer.
  /// Se rompe cuando hay un día no calificado o una brecha en el calendario.
  ///
  /// [asOf] — 18-jul ("Día Metabólico: dos sistemas de día en paralelo"):
  /// ancla de "hoy"/"ayer" para el chequeo de frescura de la racha. Por
  /// defecto usa `DateTime.now()` (comportamiento previo, preserva
  /// compatibilidad con `computeAdherenceTrend` y tests existentes). El
  /// caller cycle-aware (`StreakNotifier`) debe pasar el `startedAt` del
  /// ciclo metabólico abierto — así "hoy" coincide con la clave `date` que
  /// realmente escriben las entradas (ver `StreakEntry.date`, ahora
  /// anclado al día metabólico, no al reloj). Sin este parámetro, un
  /// ciclo abierto que arrancó ayer (ayuno extendido cruzando medianoche)
  /// se vería como "racha vieja" y se descartaría por error, aunque el
  /// ciclo siga vivo y acumulando.
  static int computeCurrentStreak(List<StreakEntry> history, {DateTime? asOf}) {
    if (history.isEmpty) return 0;

    final sorted = _sortedDescending(history);
    final now = asOf ?? DateTime.now();
    final today = _dateKey(now);
    final yesterday = _dateKey(now.subtract(const Duration(days: 1)));

    // Punto de partida: si hoy califica, empezar desde hoy; si no, desde ayer.
    int start = 0;
    if (sorted.isNotEmpty &&
        sorted.first.date == today &&
        !sorted.first.qualifiesForStreak) {
      start = 1; // Saltar el día de hoy incompleto
    }

    int streak = 0;
    String? expectedDate;

    for (int i = start; i < sorted.length; i++) {
      final entry = sorted[i];

      if (!entry.qualifiesForStreak) break;

      if (expectedDate == null) {
        // Primer día válido — debe ser hoy o ayer para que la racha sea activa
        if (entry.date != today && entry.date != yesterday && i == start) break;
        expectedDate = entry.date;
        streak++;
      } else {
        final expected =
            DateTime.parse(expectedDate).subtract(const Duration(days: 1));
        if (entry.date == _dateKey(expected)) {
          streak++;
          expectedDate = entry.date;
        } else {
          break; // Brecha en el calendario
        }
      }
    }

    return streak;
  }

  /// SPEC-255 RF-02: versión "protegida" de [computeCurrentStreak] — perdona
  /// UN día no calificado dentro de la cadena si hay una reserva disponible.
  /// No perdona huecos de calendario (>1 día) ni dos días seguidos sin
  /// calificar. Nunca usada para IMR/adherencia — solo para el número
  /// motivacional que ve el usuario.
  ///
  /// Mecánica (§6 Fase 3 del spec): cada 7 días CONSECUTIVOS reales
  /// (sin usar reserva) que califican, se gana 1 reserva, tope 2. Gratis
  /// para todos los tiers — no repite el problema de credibilidad de RF-05.
  ///
  /// Propiedad clave de no-regresión: mientras un usuario nunca acumule
  /// 7 días reales consecutivos, `protectedDates` queda vacío y el
  /// resultado es IDÉNTICO a [computeCurrentStreak].
  ///
  /// [asOf] — mismo propósito que en [computeCurrentStreak]: ancla
  /// cycle-aware de "hoy"/"ayer". Ver comentario allí.
  static StreakFreezeState computeCurrentStreakWithFreezes(
    List<StreakEntry> history, {
    DateTime? asOf,
    RestDayPolicy? restPolicy,
  }) {
    if (history.isEmpty) {
      return const StreakFreezeState(
        currentStreak: 0,
        freezesAvailable: 0,
        currentStreakHasProtectedDay: false,
      );
    }

    // Paso 1 (adelante, cronológico): marcar qué fechas quedan protegidas
    // y calcular cuántas reservas quedan disponibles al final.
    final forward = _forwardPassProtection(history, restPolicy: restPolicy);
    final protectedDates = forward.protectedDates;
    final restDates = forward.restDates;
    final banked = forward.banked;

    // Paso 2 (atrás, igual que computeCurrentStreak): un día cuenta si
    // califica O fue protegido por una reserva.
    final descending = _sortedDescending(history);
    final now = asOf ?? DateTime.now();
    final today = _dateKey(now);
    final yesterday = _dateKey(now.subtract(const Duration(days: 1)));

    bool countsForStreak(StreakEntry e) =>
        e.qualifiesForStreak ||
        protectedDates.contains(e.date) ||
        restDates.contains(e.date);

    int start = 0;
    if (descending.isNotEmpty &&
        descending.first.date == today &&
        !countsForStreak(descending.first)) {
      start = 1;
    }

    int streak = 0;
    String? expectedDate;
    bool hasProtectedDay = false;
    int restDaysInStreak = 0;

    for (int i = start; i < descending.length; i++) {
      final entry = descending[i];
      if (!countsForStreak(entry)) break;

      if (expectedDate == null) {
        if (entry.date != today && entry.date != yesterday && i == start) {
          break;
        }
        expectedDate = entry.date;
        streak++;
      } else {
        final expected =
            DateTime.parse(expectedDate).subtract(const Duration(days: 1));
        if (entry.date == _dateKey(expected)) {
          if (protectedDates.contains(entry.date)) hasProtectedDay = true;
          streak++;
          expectedDate = entry.date;
        } else {
          break;
        }
      }
      if (protectedDates.contains(entry.date)) hasProtectedDay = true;
      if (restDates.contains(entry.date)) restDaysInStreak++;
    }

    return StreakFreezeState(
      currentStreak: streak,
      freezesAvailable: banked,
      currentStreakHasProtectedDay: hasProtectedDay,
      currentStreakRestDays: restDaysInStreak,
    );
  }

  /// SPEC-256 RF-02: set de fechas ('yyyy-MM-dd') perdonadas por una
  /// reserva en TODO el historial (no solo la cadena actual) — para
  /// pintar el heatmap de racha en Progreso. Reusa el mismo cálculo
  /// forward que [computeCurrentStreakWithFreezes] (§ misma mecánica,
  /// una sola fuente de verdad).
  static Set<String> computeProtectedDates(
    List<StreakEntry> history, {
    RestDayPolicy? restPolicy,
  }) {
    if (history.isEmpty) return const {};
    return _forwardPassProtection(history, restPolicy: restPolicy)
        .protectedDates;
  }

  /// Set de fechas ('yyyy-MM-dd') que fueron descansos planificados
  /// válidos — declarados por adelantado Y con el suelo cumplido.
  ///
  /// Se pinta distinto que [computeProtectedDates] en el histórico: el
  /// usuario tiene que poder distinguir de un vistazo el día que planificó
  /// del día que se le pasó. Si los dos se vieran igual, el descanso
  /// dejaría de sentirse como una decisión suya.
  static Set<String> computeRestDates(
    List<StreakEntry> history, {
    required RestDayPolicy restPolicy,
  }) {
    if (history.isEmpty) return const {};
    return _forwardPassProtection(history, restPolicy: restPolicy).restDates;
  }

  /// Propuesta "racha protagonista" (2026-07-15, P3): encuentra el día
  /// más reciente que causó la ruptura de la racha — el primero (de más
  /// reciente a más antiguo) que no calificó y tampoco fue perdonado por
  /// una reserva. Se usa para explicar POR QUÉ se rompió la racha, no
  /// solo QUE se rompió (ver [StreakEntry.missReason]).
  ///
  /// `null` si no hay ningún día así en el historial (defensivo — no
  /// debería ocurrir cuando se llama justo tras detectar una ruptura,
  /// pero evita un crash si el caller lo hace en otro momento).
  ///
  /// [restDates] — descansos planificados válidos. Van excluidos por la
  /// misma razón que los días protegidos: un descanso que el usuario
  /// planificó y cumplió no rompió nada, y señalarlo como "el día que te
  /// costó la racha" sería acusarlo de haber seguido su propio plan.
  static StreakEntry? findBreakingEntry(
    List<StreakEntry> history,
    Set<String> protectedDates, {
    Set<String> restDates = const {},
  }) {
    final descending = _sortedDescending(history);
    for (final entry in descending) {
      if (!entry.qualifiesForStreak &&
          !protectedDates.contains(entry.date) &&
          !restDates.contains(entry.date)) {
        return entry;
      }
    }
    return null;
  }

  /// Paso 1 compartido por [computeCurrentStreakWithFreezes] y
  /// [computeProtectedDates]: recorre el historial en orden cronológico
  /// y devuelve qué fechas quedaron protegidas por una reserva, cuáles
  /// fueron descansos planificados válidos, y cuántas reservas quedan
  /// disponibles al final del historial.
  ///
  /// ORDEN DE LAS RAMAS (importa, y no es arbitrario):
  ///
  ///   1. ¿Calificó de verdad? → día real. Aunque estuviera declarado
  ///      como descanso: si el usuario descansaba y aun así completó 3
  ///      pilares, eso es un día real y merece contar como tal para ganar
  ///      reservas. No se le castiga por haber rendido de más.
  ///   2. ¿Es descanso declarado y cumple el suelo? → descanso válido.
  ///   3. ¿Hay reserva? → se perdona.
  ///   4. Si no → rompe.
  ///
  /// El descanso va ANTES de la reserva a propósito: descansar no debe
  /// gastar el colchón que existe para los olvidos. Era justo lo que
  /// pasaba antes de que existiera [RestDayPolicy] — la app le cobraba al
  /// usuario por descansar bien.
  static ({Set<String> protectedDates, Set<String> restDates, int banked})
      _forwardPassProtection(
    List<StreakEntry> history, {
    RestDayPolicy? restPolicy,
  }) {
    final ascending = _sortedAscending(history);
    final protectedDates = <String>{};
    final restDates = <String>{};
    int banked = 0;
    int consecutiveRealQualifying = 0;
    DateTime? prevDate;

    for (final entry in ascending) {
      final d = DateTime.tryParse(entry.date);
      if (d == null) continue;

      final isNextCalendarDay =
          prevDate != null && d.difference(prevDate).inDays == 1;

      if (prevDate != null && !isNextCalendarDay) {
        // Hueco de calendario (>1 día): rompe la racha de días reales
        // usada para ganar reservas.
        consecutiveRealQualifying = 0;
      }

      // Solo los días que suman de verdad pueden disparar la ganancia de
      // una reserva. Sin esta bandera, un descanso (que deja el contador
      // intacto) volvería a satisfacer `% 7 == 0` al día siguiente y
      // regalaría una reserva por descansar — justo lo contrario de lo
      // que queremos.
      bool earnedRealDay = false;

      if (entry.qualifiesForStreak) {
        consecutiveRealQualifying++;
        earnedRealDay = true;
      } else if (restPolicy != null &&
          restPolicy.isRestDay(entry.date) &&
          RestDayPolicy.meetsRestFloor(entry)) {
        // Descanso planificado que cumplió el suelo. NO consume reserva y
        // NO reinicia el contador de días reales: es transparente.
        //
        // La transparencia no es un detalle. Si el descanso reiniciara el
        // contador, el usuario con descanso semanal fijo no llegaría
        // jamás a 7 días reales seguidos y por tanto NUNCA ganaría una
        // reserva — el más constante se quedaría sin red para el día que
        // de verdad se le olvide. Al dejarlo pasar, 6 días reales +
        // descanso + 1 real suman los 7 que hacen falta.
        restDates.add(entry.date);
      } else if (isNextCalendarDay && banked > 0) {
        // Perdona este día puntual — consume una reserva.
        banked--;
        protectedDates.add(entry.date);
        consecutiveRealQualifying = 0; // no fue una completación real
      } else {
        consecutiveRealQualifying = 0;
      }

      if (earnedRealDay &&
          consecutiveRealQualifying > 0 &&
          consecutiveRealQualifying % 7 == 0 &&
          banked < 2) {
        banked++;
      }

      prevDate = d;
    }

    return (
      protectedDates: protectedDates,
      restDates: restDates,
      banked: banked,
    );
  }

  /// Calcula la racha más larga de toda la historia.
  static int computeLongestStreak(List<StreakEntry> history) {
    if (history.isEmpty) return 0;

    final sorted = _sortedAscending(history);
    int longest = 0;
    int current = 0;
    String? prevDate;

    for (final entry in sorted) {
      if (!entry.qualifiesForStreak) {
        current = 0;
        prevDate = null;
        continue;
      }

      if (prevDate == null) {
        current = 1;
      } else {
        final prev = DateTime.parse(prevDate);
        final curr = DateTime.parse(entry.date);
        final diff = curr.difference(prev).inDays;
        current = (diff == 1) ? current + 1 : 1;
      }

      prevDate = entry.date;
      if (current > longest) longest = current;
    }

    return longest;
  }

  /// SPEC-219: Tasa de completación semanal (sin requisito de IMR).
  /// Proporción de los últimos 7 días donde el usuario completó ≥3 pilares.
  /// Alimenta al ScoreEngine vía MetabolicState.weeklyAdherence.
  ///
  /// ANTES (pre SPEC-219): usaba `isEngaged` (IMR ≥ 60 + ≥3 pilares),
  /// creando un loop circular: IMR depende de adherencia, adherencia
  /// depende de IMR. Ahora solo mide completación binaria de pilares.
  static double computeWeeklyCompletionRate(List<StreakEntry> history) {
    final now = DateTime.now();
    final cutoff =
        DayBoundaryResolver.startOfDay(now).subtract(const Duration(days: 6));

    final lastWeek = history.where((e) {
      final eDate = DateTime.tryParse(e.date);
      return eDate != null && !eDate.isBefore(cutoff);
    });

    if (lastWeek.isEmpty) return 0.0;

    final qualified = lastWeek.where((e) => e.qualifiesForStreak).length;
    return (qualified / 7.0).clamp(0.0, 1.0);
  }

  /// SPEC-219: Tasa de engagement semanal (con requisito de IMR).
  /// Proporción de los últimos 7 días donde `isEngaged` (IMR ≥ 60 + ≥3
  /// pilares). Para analytics y display en Análisis — NO alimenta al
  /// ScoreEngine (rompe circularidad).
  static double computeWeeklyEngagementRate(List<StreakEntry> history) {
    final now = DateTime.now();
    final cutoff =
        DayBoundaryResolver.startOfDay(now).subtract(const Duration(days: 6));

    final lastWeek = history.where((e) {
      final eDate = DateTime.tryParse(e.date);
      return eDate != null && !eDate.isBefore(cutoff);
    });

    if (lastWeek.isEmpty) return 0.0;

    final qualified = lastWeek.where((e) => e.isEngaged).length;
    return (qualified / 7.0).clamp(0.0, 1.0);
  }

  /// SPEC-53: calidad ponderada de los últimos 7 días.
  ///
  /// Promedio simple de [StreakEntry.dailyQualityScore] sobre las
  /// entradas que caen en la ventana [hoy-6, hoy]. A diferencia de
  /// [computeWeeklyCompletionRate] (binario "calificó o no"), esta métrica
  /// captura el "cuánto" — un día con magnitudes de 0.85 puntúa más
  /// que un día apenas en 0.61, aunque ambos califiquen.
  ///
  /// Casos:
  /// - Historial vacío o sin entradas en la ventana → 0.0 (mismo
  ///   comportamiento que [computeWeeklyCompletionRate], evita penalizar
  ///   diferente al usuario nuevo).
  /// - Entradas legacy sin magnitudes → su `dailyQualityScore` cae al
  ///   fallback `pillarsCompleted/5`, así que la mezcla legacy+modernas
  ///   sigue produciendo un número significativo.
  /// - El divisor es la cantidad de entradas en la ventana, NO 7. Un
  ///   usuario con 3 días en la app obtiene el promedio de esos 3 días,
  ///   no `total/7` (que penalizaría artificialmente).
  static double computeWeeklyQualityScore(List<StreakEntry> history) {
    final now = DateTime.now();
    // SPEC-138: inicio del día vía fuente única.
    final cutoff =
        DayBoundaryResolver.startOfDay(now).subtract(const Duration(days: 6));

    final lastWeek = history.where((e) {
      final eDate = DateTime.tryParse(e.date);
      return eDate != null && !eDate.isBefore(cutoff);
    }).toList();

    if (lastWeek.isEmpty) return 0.0;

    final sum = lastWeek.fold<double>(
      0.0,
      (acc, e) => acc + e.dailyQualityScore,
    );
    return (sum / lastWeek.length).clamp(0.0, 1.0);
  }

  /// SPEC-141 §RF-141-03: promedio del dailyQualityScore en ventana de
  /// 30 días. Espejo de [computeWeeklyQualityScore] con ventana extendida
  /// — es el input primario del IMR longitudinal (peso 35%).
  ///
  /// Casos (mismos que la versión semanal):
  /// - Historial vacío o sin entradas en ventana → 0.0.
  /// - Menos de 30 entries → promedio sobre las disponibles (no divide
  ///   por 30 — un usuario con 5 días en la app obtiene el promedio de
  ///   esos 5).
  /// - Entradas legacy sin magnitudes → fallback `pillarsCompleted/5`.
  ///
  /// Bibliografía: Petersen-Shulman 2018 (Physiol Rev) — turnover de
  /// marcadores metabólicos (HOMA-IR, triglicéridos) se mueve en
  /// escala 2-4 semanas; 30d cubre el límite superior conservador.
  static double computeMonthlyQualityScore(List<StreakEntry> history) {
    final now = DateTime.now();
    final cutoff =
        DayBoundaryResolver.startOfDay(now).subtract(const Duration(days: 29));

    final lastMonth = history.where((e) {
      final eDate = DateTime.tryParse(e.date);
      return eDate != null && !eDate.isBefore(cutoff);
    }).toList();

    if (lastMonth.isEmpty) return 0.0;

    final sum = lastMonth.fold<double>(
      0.0,
      (acc, e) => acc + e.dailyQualityScore,
    );
    return (sum / lastMonth.length).clamp(0.0, 1.0);
  }

  /// SPEC-141 §RF-141-03: cuenta días con `qualifiesForStreak == true`
  /// en los últimos 90 días. Es el denominador de la "presencia
  /// sostenida" del usuario, input de [computeAdherenceTrend].
  ///
  /// Casos:
  /// - Historial vacío → 0.
  /// - Entradas fuera de la ventana → ignoradas.
  /// - Días duplicados (mismo `date`) → contados una sola vez.
  static int computeActiveDaysLast90(List<StreakEntry> history) {
    if (history.isEmpty) return 0;
    final now = DateTime.now();
    final cutoff =
        DayBoundaryResolver.startOfDay(now).subtract(const Duration(days: 89));
    final daysInWindow = <String>{};
    for (final e in history) {
      if (!e.qualifiesForStreak) continue;
      final eDate = DateTime.tryParse(e.date);
      if (eDate == null || eDate.isBefore(cutoff)) continue;
      daysInWindow.add(e.date);
    }
    return daysInWindow.length;
  }

  /// SPEC-141 §RF-141-03: tendencia de adherencia 0..1 combinando racha
  /// actual y presencia en los últimos 90 días. Sin literatura directa
  /// pero refleja Dansinger 2005 JAMA: la adherencia sostenida domina
  /// sobre la elección puntual de intervención.
  ///
  /// Fórmula (juicio de ingeniería, calibrada para que un usuario
  /// "altamente consistente" cruce 0.80):
  ///   streakNormalized   = min(currentStreak / 14, 1.0)   // 14 días = streak alta
  ///   activeDaysFraction = activeDaysLast90 / 90          // 0..1
  ///   adherenceTrend     = 0.55 * streakNormalized + 0.45 * activeDaysFraction
  ///
  /// Casos:
  /// - Historial vacío → 0.0.
  /// - Usuario nuevo con streak=1, 1 día activo en 90 → ~0.044 (bajo).
  /// - Usuario perfecto streak=14+, 90/90 días activos → 1.0.
  ///
  /// Reusa los helpers existentes [computeCurrentStreak] y
  /// [computeActiveDaysLast90].
  static double computeAdherenceTrend(List<StreakEntry> history) {
    if (history.isEmpty) return 0.0;
    final currentStreak = computeCurrentStreak(history);
    final activeDays90 = computeActiveDaysLast90(history);
    final streakNorm = (currentStreak / 14.0).clamp(0.0, 1.0);
    final activeFrac = (activeDays90 / 90.0).clamp(0.0, 1.0);
    final raw = 0.55 * streakNorm + 0.45 * activeFrac;
    return raw.clamp(0.0, 1.0);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // "Racha de Calidad" (25-jul-2026) — diferenciador de mercado
  // ─────────────────────────────────────────────────────────────────────────

  /// Días consecutivos con `nutritionMagnitude >= [threshold]` — a
  /// diferencia de [computeCurrentStreak] (que exige 3+/5 pilares con
  /// ancla ayuno/sueño y es ciega a la composición del plato dentro del
  /// pilar Nutrición), esta racha mide EXCLUSIVAMENTE calidad real de lo
  /// que el usuario comió.
  ///
  /// No requiere schema nuevo: `nutritionMagnitude` ya se persiste por
  /// día en cada `StreakEntry` desde SPEC-65, y desde el rediseño de
  /// `NutritionScoreCalculator` (25-jul-2026, ver ese archivo) ya
  /// refleja composición real (Cociente A) en vez de puro conteo de
  /// comidas. Entradas ANTERIORES a ese rediseño tienen
  /// `nutritionMagnitude` calculado con la fórmula vieja (conteo-
  /// dominante) — la racha de calidad hacia atrás en el tiempo puede
  /// sobre-contar días que en realidad tuvieron mala composición. Es
  /// una limitación conocida de cualquier métrica recalibrada sobre
  /// histórico ya escrito, no un bug de este método.
  ///
  /// Entradas sin magnitud (`null` — legacy pre-SPEC-65 o día sin ningún
  /// registro) NO califican y rompen la cadena. A diferencia de
  /// `StreakEntry.dailyQualityScore` (que hace fallback a
  /// `pillarsCompleted/5` cuando falta la magnitud), acá NO hay
  /// fallback: no hay forma de saber si un día sin dato tuvo buena
  /// composición, y asumir que sí premiaría la ausencia de registro —
  /// exactamente el error que este diferenciador busca evitar.
  ///
  /// [threshold] default 0.60 — mismo umbral que `PlateQuality.good` en
  /// `plate_builder.dart` (≥60% = "Buen plato" o mejor).
  /// [asOf] — mismo propósito que en [computeCurrentStreak]: ancla
  /// cycle-aware de "hoy"/"ayer".
  static int computeNutritionQualityStreak(
    List<StreakEntry> history, {
    double threshold = 0.60,
    DateTime? asOf,
  }) {
    if (history.isEmpty) return 0;

    final sorted = _sortedDescending(history);
    final now = asOf ?? DateTime.now();
    final today = _dateKey(now);
    final yesterday = _dateKey(now.subtract(const Duration(days: 1)));

    bool qualifies(StreakEntry e) =>
        e.nutritionMagnitude != null && e.nutritionMagnitude! >= threshold;

    int start = 0;
    if (sorted.isNotEmpty &&
        sorted.first.date == today &&
        !qualifies(sorted.first)) {
      start = 1;
    }

    int streak = 0;
    String? expectedDate;

    for (int i = start; i < sorted.length; i++) {
      final entry = sorted[i];
      if (!qualifies(entry)) break;

      if (expectedDate == null) {
        if (entry.date != today && entry.date != yesterday && i == start) {
          break;
        }
        expectedDate = entry.date;
        streak++;
      } else {
        final expected =
            DateTime.parse(expectedDate).subtract(const Duration(days: 1));
        if (entry.date == _dateKey(expected)) {
          streak++;
          expectedDate = entry.date;
        } else {
          break;
        }
      }
    }

    return streak;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Fuente de verdad de "ayuno completado hoy" (17-jul, "sistema coherente")
  // ─────────────────────────────────────────────────────────────────────────

  /// 17-jul (Carlos: "necesitamos corregir y tener un sistema coherente"):
  /// deriva la mejor duración de ayuno CERRADO hoy directo del historial
  /// persistido (`fasting_history`, fuente de verdad), en vez de las
  /// banderas transitorias `completedToday`/`closedProgressToday` de
  /// `FastingNotifier` — que viven solo en memoria/el doc del ciclo
  /// activo y se resetean cada vez que se abre un ciclo nuevo (Día
  /// Metabólico multi-ciclo). Esas banderas fueron la raíz de 3 bugs de
  /// racha esta sesión (16-jul, y dos más el 17-jul) porque "recordar
  /// que un ciclo anterior ya cumplió hoy" dependía de que la memoria
  /// del notifier sobreviviera intacta — un solo snapshot desordenado o
  /// un restart bastaba para perderlo. Consultar el historial persistido
  /// hace que la respuesta sea la misma sin importar cuántos ciclos se
  /// hayan abierto/cerrado hoy o si la app se reinició entre medio.
  ///
  /// Recorre [recentCompleted] (intervalos de ayuno YA CERRADOS,
  /// `endTime` no nulo) y devuelve la duración en horas del que más
  /// cerca estuvo/superó el objetivo entre los que iniciaron HOY (mismo
  /// día calendario que [now]). `0.0` si ninguno inició hoy.
  ///
  /// No sustituye el cómputo del ciclo ACTIVO (en curso) — ese sigue
  /// siendo `fasting.duration` en vivo, porque un intervalo abierto no
  /// aparece en [recentCompleted] hasta que se cierra. El caller combina
  /// ambos tomando el máximo (ver `StreakNotifier._evaluateToday`).
  static double bestCompletedFastingHoursToday({
    required List<FastingInterval> recentCompleted,
    required DateTime now,
  }) {
    final todayKey = DayBoundaryResolver.dayKeyIso(now);
    double best = 0.0;
    for (final interval in recentCompleted) {
      if (!interval.isFasting) continue;
      final end = interval.endTime;
      if (end == null) continue;
      if (DayBoundaryResolver.dayKeyIso(interval.startTime) != todayKey) {
        continue;
      }
      final hours = end.difference(interval.startTime).inSeconds / 3600.0;
      if (hours > best) best = hours;
    }
    return best;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Reconciliación de HOY contra snapshots desactualizados de Firestore
  // ─────────────────────────────────────────────────────────────────────────

  /// 17-jul (Carlos: "llevaba 2, cerré el día, me devolvió a uno"): protege
  /// el conteo de racha contra una foto de Firestore de HOY más vieja que
  /// la que ya se calculó en memoria.
  ///
  /// `StreakNotifier.watchHistory` puede reemitir una versión de la
  /// entrada de hoy desactualizada — Firestore no garantiza que los acks
  /// de escrituras rápidas y consecutivas al mismo documento lleguen al
  /// listener en el mismo orden en que se hicieron. Es exactamente el
  /// mismo tipo de carrera que documenta el comentario SPEC-227 en
  /// `metabolic_cycle_service.dart` ("StreakNotifier reseteando
  /// fastingMagnitude antes de que el evaluador capture el snapshot"),
  /// pero afectando la propia racha en vez del daily score del ciclo.
  ///
  /// Reproducible: completar un ayuno (fastingCompleted:true persiste),
  /// arrancar el siguiente ayuno el mismo día calendario (Día Metabólico
  /// multi-ciclo) — si el ack de la escritura del primer ayuno llega
  /// desordenado, `_rebuildState` puede recibir un `history` donde HOY
  /// todavía figura `fastingCompleted:false`. Como
  /// `computeCurrentStreakWithFreezes` lee de `history` directo (no de
  /// `state.todayEntry`), ese retroceso descalifica el día y la racha cae.
  ///
  /// Solo `fastingCompleted`/`fastingMagnitude` tienen garantía de
  /// monotonía dentro del día calendario — ver el comentario extenso en
  /// `StreakNotifier._evaluateToday` sobre por qué un día puede tener 2+
  /// ciclos de ayuno. Los demás 4 pilares son deliberadamente "vivos"
  /// (SPEC-242: si el usuario borra un vaso de agua, el score debe bajar
  /// de inmediato) — esta función NO los toca, para no enmascarar una
  /// eliminación real del usuario como si fuera un snapshot viejo.
  ///
  /// Si [history] no trae ninguna entrada de hoy (el doc recién creado
  /// aún no llegó al snapshot local), se inyecta [localToday]. En
  /// cualquier otro caso [history] se devuelve tal cual — sin copias
  /// innecesarias cuando no hace falta reconciliar nada.
  static List<StreakEntry> reconcileTodayWithLocal({
    required List<StreakEntry> history,
    required StreakEntry? localToday,
    required String todayKey,
  }) {
    if (localToday == null || localToday.date != todayKey) return history;
    if (!localToday.fastingCompleted) return history;

    final idx = history.indexWhere((e) => e.date == todayKey);
    if (idx == -1) {
      return [localToday, ...history];
    }
    final incoming = history[idx];
    if (incoming.fastingCompleted) return history;

    final patched = incoming.copyWith(
      fastingCompleted: true,
      fastingMagnitude: localToday.fastingMagnitude,
    );
    final out = [...history];
    out[idx] = patched;
    return out;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Helpers privados
  // ─────────────────────────────────────────────────────────────────────────

  static List<StreakEntry> _sortedDescending(List<StreakEntry> history) =>
      [...history]..sort((a, b) => b.date.compareTo(a.date));

  static List<StreakEntry> _sortedAscending(List<StreakEntry> history) =>
      [...history]..sort((a, b) => a.date.compareTo(b.date));

  /// SPEC-138: delega en la fuente única del día (formato ISO `YYYY-MM-DD`).
  static String _dateKey(DateTime d) => DayBoundaryResolver.dayKeyIso(d);
}
