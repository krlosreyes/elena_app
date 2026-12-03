// SPEC-199 Fase A (RF-199-05) — motor predictivo de prompts.
//
// Decide CONTEXTUALMENTE si mostrar un prompt accionable, en vez de a hora
// fija. Función PURA (sin providers, sin I/O) → testeable directo. La misma
// lógica de supresión alimenta la tarjeta in-app (RF-04) y, a futuro, la
// supresión de notificaciones.
//
// Regla de hidratación: NO molestar si ya cumplió la meta, si está fuera de
// la ventana de vigilia (respeta sueño + cutoff de reparación 21h, alineado
// con SPEC-70.5 / SPEC-150), o si tomó agua hace muy poco.

import 'package:elena_app/src/features/coaching/domain/actionable_prompt.dart';

class PredictiveTriggerEngine {
  PredictiveTriggerEngine._();

  /// Cutoff de reparación: no proponer hidratación pasada esta hora aunque el
  /// usuario duerma más tarde (alineado con SPEC-70.5).
  static const int kRepairCutoffHour = 21;

  /// Gap mínimo desde el último vaso para volver a proponer.
  static const Duration kMinGapBetweenPrompts = Duration(minutes: 60);

  /// Devuelve el prompt de hidratación a mostrar, o `null` si se debe SUPRIMIR.
  static ActionablePrompt? hydrationPrompt({
    required bool goalReached,
    required DateTime now,
    required Duration? sinceLastGlass,
    required int wakeHour,
    required int sleepHour,
    Duration minGap = kMinGapBetweenPrompts,
  }) {
    // 1. Meta cumplida → no molestar.
    if (goalReached) return null;

    // 2. Fuera de la ventana de vigilia (antes de despertar o tras el cutoff).
    final cutoff =
        sleepHour < kRepairCutoffHour ? sleepHour : kRepairCutoffHour;
    if (now.hour < wakeHour || now.hour >= cutoff) return null;

    // 3. Tomó agua hace muy poco → dar espacio.
    if (sinceLastGlass != null && sinceLastGlass < minGap) return null;

    final bucket = '${now.year}'
        '${_two(now.month)}${_two(now.day)}${_two(now.hour)}';
    return ActionablePrompt(
      id: 'hydration_$bucket',
      title: 'Momento de hidratarte',
      message: 'Un vaso ahora mantiene tu energía estable. ¿Lo tomamos?',
      options: const [
        PromptOption(
          label: 'Sí, lo registro',
          action: PromptActionType.logWater,
          isPrimary: true,
        ),
        PromptOption(
          label: 'Ahora no',
          action: PromptActionType.snooze,
        ),
      ],
    );
  }

  // ── SPEC-224: prompts de los otros 3 pilares ────────────────────────────────

  /// Prompt de ayuno accionable: aparece cuando el protocolo está completado
  /// o a punto de completarse (decision del caller). Devuelve `null` si el
  /// ayuno ya está cerrado o no está activo.
  static ActionablePrompt? fastingPrompt({
    required bool fastingActive,
    required bool protocolReached,
    required DateTime now,
  }) {
    if (!fastingActive || !protocolReached) return null;

    final bucket = '${now.year}'
        '${_two(now.month)}${_two(now.day)}${_two(now.hour)}';
    return ActionablePrompt(
      id: 'fasting_close_$bucket',
      title: '¡Protocolo completado! 🎉',
      message:
          'Alcanzaste tu meta de ayuno. ¿Lo cerramos y abrimos la ventana de alimentación?',
      options: const [
        PromptOption(
          label: 'Cerrar ayuno',
          action: PromptActionType.closeFasting,
          isPrimary: true,
        ),
        PromptOption(
          label: 'Continuar un poco más',
          action: PromptActionType.snooze,
        ),
      ],
    );
  }

  /// Prompt de ejercicio: se suprime si ya cumplió la meta del día o si está
  /// fuera de la ventana circadiana óptima de actividad física (15-17h).
  static ActionablePrompt? exercisePrompt({
    required bool goalReached,
    required DateTime now,

    /// Hora mínima para proponer ejercicio (default: 6h, tras despertar).
    int wakeHour = 6,

    /// Hora de corte — no molestar después de esta hora.
    int cutoffHour = 20,
  }) {
    if (goalReached) return null;
    if (now.hour < wakeHour || now.hour >= cutoffHour) return null;

    final bucket = '${now.year}'
        '${_two(now.month)}${_two(now.day)}${_two(now.hour)}';
    return ActionablePrompt(
      id: 'exercise_$bucket',
      title: 'Momento de moverte 💪',
      message:
          '30 minutos de actividad moderada hoy marcan la diferencia. ¿Ya lo hiciste?',
      options: const [
        PromptOption(
          label: 'Sí, lo registro',
          action: PromptActionType.logExercise,
          isPrimary: true,
        ),
        PromptOption(
          label: 'Luego lo hago',
          action: PromptActionType.snooze,
        ),
      ],
    );
  }

  /// Prompt de nutrición: se suprime si la ventana de alimentación aún no
  /// abrió, si ya cerró, o si comió recientemente.
  static ActionablePrompt? nutritionPrompt({
    required bool windowOpen,
    required DateTime now,

    /// Tiempo desde la última comida; null = nunca ha comido hoy.
    required Duration? sinceLastMeal,

    /// Gap mínimo para no molestar si comió hace poco (default: 2h).
    Duration minGap = const Duration(hours: 2),
  }) {
    if (!windowOpen) return null;
    if (sinceLastMeal != null && sinceLastMeal < minGap) return null;

    final bucket = '${now.year}'
        '${_two(now.month)}${_two(now.day)}${_two(now.hour)}';
    return ActionablePrompt(
      id: 'nutrition_$bucket',
      title: 'Tu ventana está abierta 🍽',
      message: 'Es buen momento para tu próxima comida. ¿Ya comiste?',
      options: const [
        PromptOption(
          label: 'Registrar comida',
          action: PromptActionType.logMeal,
          isPrimary: true,
        ),
        PromptOption(
          label: 'Aún no',
          action: PromptActionType.snooze,
        ),
      ],
    );
  }

  // ── SPEC-233/234: prompt de sueño — rutina nocturna ────────────────────────

  /// Minutos antes de sleepTime para proponer la rutina nocturna (90 min).
  static const int kSleepRoutineLeadMinutes = 90;

  /// Prompt de sueño: aparece ~90 min antes de sleepTime si no hay log de
  /// sueño hoy. Se suprime si ya pasó la hora de dormir.
  static ActionablePrompt? sleepPrompt({
    required DateTime now,
    required int sleepHour,
    required bool sleepLogged,
  }) {
    if (sleepLogged) return null;

    // Ventana: mostrar entre sleepHour - 90min y sleepHour.
    final minutesOfDay = now.hour * 60 + now.minute;
    final sleepMinutes = sleepHour * 60;
    final windowStart = sleepMinutes - kSleepRoutineLeadMinutes;

    if (minutesOfDay < windowStart || minutesOfDay >= sleepMinutes) return null;

    final minutesLeft = sleepMinutes - minutesOfDay;
    final bucket = '${now.year}'
        '${_two(now.month)}${_two(now.day)}_sleep';

    return ActionablePrompt(
      id: 'sleep_$bucket',
      title: '🌙 Tu cuerpo se prepara',
      message: 'En $minutesLeft min es tu hora de dormir. '
          '¿Iniciamos tu rutina nocturna?',
      options: const [
        PromptOption(
          label: 'Iniciar rutina',
          action: PromptActionType.startSleepRoutine,
          isPrimary: true,
        ),
        PromptOption(
          label: 'Hoy no',
          action: PromptActionType.snooze,
        ),
      ],
    );
  }

  // ── SPEC-232: check-in emocional durante el ayuno ──────────────────────────

  /// Horas de ayuno en las que se dispara un check-in (transiciones de fase).
  static const List<int> kCheckInMilestones = [4, 8, 12, 16];

  /// Gap mínimo entre check-ins para evitar fatiga.
  static const Duration kMinGapBetweenCheckIns = Duration(hours: 3);

  /// Mensajes contextualizados por hito de ayuno.
  ///
  /// COHERENCIA CON `FastingPhase` (recorrido en Simulador, 27-jul-2026)
  /// -------------------------------------------------------------------
  /// Los hitos de check-in (4/8/12/16) son momentos de conversación, no
  /// fronteras de fase. Pero lo que se AFIRMA en cada uno tiene que ser
  /// cierto según `FastingPhase.startsAt`, que es la única fuente:
  ///
  ///     postAbsorption  0 h   ·  transition 12 h
  ///     fatBurning     18 h   ·  autophagy  24 h
  ///
  /// El copy de las 16 h decía "Tu cuerpo inició la autofagia". A las
  /// 16 h el usuario sigue en `transition`: la autofagia está 8 horas
  /// más allá. Y como esto además se programa como notificación push al
  /// iniciar el ayuno, todo usuario de 16:8 recibía a diario, en la
  /// pantalla de bloqueo, una afirmación que la propia app desmiente en
  /// la leyenda del reloj ("24 h autofagia").
  ///
  /// Al tocar estos textos, comprobar contra el enum. El test
  /// `check_in_copy_coherence_test.dart` lo verifica.
  static const Map<int, _CheckInCopy> _checkInCopies = {
    4: _CheckInCopy(
      title: '¿Cómo empiezas el ayuno?',
      message: 'Tu cuerpo está terminando la digestión.',
    ),
    8: _CheckInCopy(
      title: 'Llevas 8 horas. ¿Cómo te sientes?',
      message: 'El glucógeno se está agotando.',
    ),
    12: _CheckInCopy(
      title: 'Llevas 12 horas. ¿Cómo vas?',
      message: 'Con las horas, tu cuerpo va usando más grasa como energía.',
    ),
    16: _CheckInCopy(
      title: 'Llevas 16 horas. ¿Cómo te sientes?',
      message: 'A esta altura tu cuerpo usa más grasa como energía.',
    ),
  };

  /// Devuelve el prompt de check-in si hay un hito activo que aún no fue
  /// respondido, o `null` si se debe suprimir.
  static ActionablePrompt? checkInPrompt({
    required bool fastingActive,
    required Duration fastingDuration,
    required DateTime now,
    required int wakeHour,
    required int sleepHour,

    /// Timestamp del último check-in respondido (null = ninguno este ciclo).
    DateTime? lastCheckInAt,
  }) {
    if (!fastingActive) return null;

    // Ventana de vigilia: no despertar al usuario.
    if (now.hour < wakeHour || now.hour >= sleepHour) return null;

    // ¿Cuál es el hito más alto alcanzado?
    final hoursElapsed = fastingDuration.inHours;
    int? activeHito;
    for (final h in kCheckInMilestones.reversed) {
      if (hoursElapsed >= h) {
        activeHito = h;
        break;
      }
    }
    if (activeHito == null) return null;

    // Anti-fatiga: respetar gap mínimo.
    if (lastCheckInAt != null &&
        now.difference(lastCheckInAt) < kMinGapBetweenCheckIns) {
      return null;
    }

    final copy = _checkInCopies[activeHito]!;
    final bucket = '${now.year}'
        '${_two(now.month)}${_two(now.day)}_${activeHito}h';

    return ActionablePrompt(
      id: 'checkin_$bucket',
      title: copy.title,
      message: copy.message,
      options: const [
        PromptOption(
          label: 'Con energía 💪',
          action: PromptActionType.checkInFeeling,
          isPrimary: true,
        ),
        PromptOption(
          label: 'Bien 🙂',
          action: PromptActionType.checkInFeeling,
        ),
        PromptOption(
          label: 'Con hambre 🍽️',
          action: PromptActionType.checkInFeeling,
        ),
        PromptOption(
          label: 'Cansado 😴',
          action: PromptActionType.checkInFeeling,
        ),
        PromptOption(
          label: 'Concentrado 🧠',
          action: PromptActionType.checkInFeeling,
        ),
        PromptOption(
          label: 'Irritable 😤',
          action: PromptActionType.checkInFeeling,
        ),
      ],
    );
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}

/// Helper interno para los copies de check-in.
class _CheckInCopy {
  final String title;
  final String message;
  const _CheckInCopy({required this.title, required this.message});
}
