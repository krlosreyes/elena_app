// SPEC-14 (revisión): Objetivos del Usuario — Pantalla de confirmación de metas
//
// Elena analiza el perfil biométrico del usuario y propone objetivos
// científicamente fundamentados. El usuario no configura desde cero:
// confirma, ajusta ligeramente o desactiva cada sugerencia.
//
// Flujo:
//   1. GoalSuggestionEngine genera sugerencias desde UserModel
//   2. Las tarjetas muestran "Elena sugiere: X" con la justificación
//   3. El usuario afina con un slider de rango reducido (±20% del valor)
//   4. Guarda via GoalNotifier.saveAll()

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:elena_app/src/core/theme/app_icons.dart';
import 'package:elena_app/src/features/goals/domain/user_goal.dart';
import 'package:elena_app/src/features/goals/application/goal_notifier.dart';
import 'package:elena_app/src/features/goals/presentation/goal_icons.dart';
import 'package:elena_app/src/features/goals/application/goal_suggestion_engine.dart';
import 'package:elena_app/src/features/exercise/application/last_week_exercise_provider.dart';

class GoalSetupScreen extends ConsumerStatefulWidget {
  const GoalSetupScreen({super.key});

  @override
  ConsumerState<GoalSetupScreen> createState() => _GoalSetupScreenState();
}

class _GoalSetupScreenState extends ConsumerState<GoalSetupScreen> {
  late Map<GoalType, GoalDraft> _drafts;
  bool _initialized = false;
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _buildDrafts();
      _initialized = true;
    }
  }

  void _buildDrafts() {
    final userAsync = ref.read(currentUserStreamProvider);
    final existingGoals = ref.read(goalsProvider);
    final user = userAsync.valueOrNull;

    if (user == null) {
      // Fallback vacío — no debería ocurrir si la ruta está protegida
      _drafts = {
        for (final t in GoalType.values)
          t: GoalDraft(
              type: t,
              target: 0,
              current: 0,
              rationale: '',
              statusLabel: '',
              isActive: false),
      };
      return;
    }

    // SPEC-203.2: actividad real reciente (logs/HealthKit) para personalizar
    // la sugerencia de ejercicio en vez del placeholder. `null` mientras carga
    // o si no hay historial → el motor cae al valor estimado.
    final recentExercise =
        ref.read(lastWeekExerciseProvider).valueOrNull?.minutesAvg;
    final suggestions = GoalSuggestionEngine.suggest(
      user,
      recentExerciseMinPerDay: recentExercise,
    );

    // CODE-04 (auditoría independiente 2026-07-11): antes se accedía con
    // `suggestions[type]!` asumiendo que GoalSuggestionEngine.suggest siempre
    // cubre los 7 GoalType — si un futuro SPEC agrega un valor al enum sin
    // actualizar el motor de sugerencias, esto lanzaba
    // "Null check operator used on a null value" al abrir la pantalla. Se
    // reemplaza por un fallback seguro por tipo (target/current en 0, sin
    // activar), consistente con el fallback ya usado arriba cuando
    // `user == null`.
    _drafts = {
      for (final type in GoalType.values)
        type: () {
          final suggestion = suggestions[type];
          if (suggestion == null) {
            return GoalDraft(
              type: type,
              target: existingGoals[type]?.targetValue ?? 0,
              current: 0,
              rationale: '',
              statusLabel: '',
              isActive: existingGoals[type]?.isActive ?? false,
            );
          }
          // SPEC-310: con una medida de grasa no confiable no hay % actual ni
          // meta sugerida. Si ya había una meta, se conserva tal cual (con su
          // valor de inicio, para que guardar no lo pise).
          if (suggestion.remeasure) {
            return GoalDraft(
              type: type,
              target: existingGoals[type]?.targetValue ?? 0,
              current: existingGoals[type]?.startValue ?? 0,
              rationale: suggestion.rationale,
              statusLabel: suggestion.currentStatusLabel,
              isActive: existingGoals[type]?.isActive ?? false,
              remeasure: true,
              // El peso actual es un dato real, no depende del % de grasa.
              displayCurrent: type == GoalType.weightTarget
                  ? suggestion.currentValue
                  : null,
            );
          }
          return GoalDraft(
            type: type,
            target:
                existingGoals[type]?.targetValue ?? suggestion.suggestedTarget,
            current: suggestion.currentValue,
            rationale: suggestion.rationale,
            statusLabel: suggestion.currentStatusLabel,
            isActive:
                existingGoals[type]?.isActive ?? suggestion.shouldActivate,
            originalSuggestion: suggestion.suggestedTarget,
          );
        }(),
    };
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final Map<GoalType, UserGoal> goals = {};
    for (final draft in _drafts.values) {
      if (draft.isActive) {
        goals[draft.type] = UserGoal(
          type: draft.type,
          targetValue: draft.target,
          startValue: draft.current,
          isActive: true,
          createdAt: DateTime.now(),
        );
      }
    }
    await ref.read(goalsProvider.notifier).saveAll(goals);
    if (mounted) {
      setState(() => _isSaving = false);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Objetivos guardados ✓'),
          backgroundColor: Color(0xFF1ABC9C),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _drafts.values.where((d) => d.isActive).length;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white70, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'OBJETIVOS DE ELENA',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // ── Lista: encabezado de Elena + tarjetas ────────────────────────
          // SPEC-322 (P8): el encabezado se desplaza con la lista. Fijo arriba,
          // con el texto más grande del sistema ocupaba casi toda la pantalla.
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              children: [
                // ── Encabezado: Elena habla ─────────────────────────────────
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF1ABC9C).withValues(alpha: 0.12),
                          const Color(0xFF1ABC9C).withValues(alpha: 0.04),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF1ABC9C).withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(AppIcons.imr, size: 22, color: Colors.white),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Elena analizó tu perfil',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Calculé estos objetivos con base en tu composición '
                                'corporal y hábitos actuales. Activa los que quieras '
                                'trabajar y ajusta si lo prefieres.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.white.withValues(alpha: 0.7),
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Tarjetas ─────────────────────────────────────────────────
                ...GoalType.values.map((type) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GoalSuggestionCard(
                        draft: _drafts[type]!,
                        onChanged: (updated) =>
                            setState(() => _drafts[type] = updated),
                      ),
                    )),
                const SizedBox(height: 12),
              ],
            ),
          ),

          // ── CTA ──────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            // SPEC-322 (P8): alto mínimo, no fijo. Con texto grande el botón
            // crece y el texto no queda cortado.
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: activeCount == 0 || _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: const Color(0xFF1ABC9C),
                  disabledBackgroundColor: Colors.white12,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : Text(
                        activeCount == 0
                            ? 'Activa al menos un objetivo'
                            : 'Confirmar $activeCount objetivo${activeCount == 1 ? '' : 's'}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Draft local de cada tarjeta ─────────────────────────────────────────────

class GoalDraft {
  final GoalType type;
  final double target;
  final double current;
  final String rationale;
  final String statusLabel;
  final bool isActive;
  final double? originalSuggestion;

  /// SPEC-310: el % de grasa guardado no es confiable. No hay valor actual
  /// ni meta sugerida que mostrar ("—") y el objetivo no se puede activar
  /// hasta tener una medida válida.
  final bool remeasure;

  /// SPEC-310 (CA-11): valor actual que se muestra aunque `remeasure` sea true
  /// (el peso actual del objetivo de peso). `current` sigue siendo el valor de
  /// inicio que se guarda. Null: se muestra "—".
  final double? displayCurrent;

  const GoalDraft({
    required this.type,
    required this.target,
    required this.current,
    required this.rationale,
    required this.statusLabel,
    required this.isActive,
    this.originalSuggestion,
    this.remeasure = false,
    this.displayCurrent,
  });

  GoalDraft copyWith({double? target, bool? isActive}) => GoalDraft(
        type: type,
        target: target ?? this.target,
        current: current,
        rationale: rationale,
        statusLabel: statusLabel,
        isActive: isActive ?? this.isActive,
        originalSuggestion: originalSuggestion,
        remeasure: remeasure,
        displayCurrent: displayCurrent,
      );
}

// ─── Tarjeta de sugerencia ────────────────────────────────────────────────────

class GoalSuggestionCard extends StatefulWidget {
  const GoalSuggestionCard(
      {super.key, required this.draft, required this.onChanged});
  final GoalDraft draft;
  final ValueChanged<GoalDraft> onChanged;

  @override
  State<GoalSuggestionCard> createState() => _GoalSuggestionCardState();
}

class _GoalSuggestionCardState extends State<GoalSuggestionCard> {
  bool _showRationale = false;

  // ── Helpers de formato ──────────────────────────────────────────────────────

  String _fmt(GoalType type, double value) {
    switch (type) {
      case GoalType.weightTarget:
        return '${value.toStringAsFixed(1)} kg';
      case GoalType.bodyFatTarget:
        return '${value.toStringAsFixed(0)}%';
      case GoalType.fastingDaysPerWeek:
        return '${value.toStringAsFixed(0)} días/sem';
      case GoalType.exerciseMinPerDay:
        return '${value.toStringAsFixed(0)} min/día';
      case GoalType.sleepHoursPerNight:
        return '${value.toStringAsFixed(1)} h/noche';
      case GoalType.hydrationLitersPerDay:
        return '${value.toStringAsFixed(2)} L/día';
      case GoalType.nutritionADominantPercent:
        return '${value.toStringAsFixed(0)}%';
    }
  }

  /// SPEC-322 (P6): color de los TEXTOS de la tarjeta. Es el del pilar, salvo
  /// el morado de Sueño y el azul de Ejercicio, que sobre el fondo de la
  /// tarjeta (y de la píldora de estado) quedaban por debajo de 4,5:1. Es un
  /// tono más claro del mismo color; `pillarColor` (borde, deslizador e
  /// interruptor) no cambia.
  Color _colorDeTexto(UserGoal meta) {
    switch (meta.type) {
      case GoalType.sleepHoursPerNight:
        return const Color(0xFFB482C8);
      case GoalType.exerciseMinPerDay:
        return const Color(0xFF48A2DF);
      default:
        return meta.pillarColor;
    }
  }

  // Rango del slider: ±25% alrededor de la sugerencia, con mínimos de UserGoal
  double _sliderMin(UserGoal meta) {
    final s = widget.draft.originalSuggestion ?? widget.draft.target;
    return (s * 0.75).clamp(meta.sliderMin, meta.sliderMax);
  }

  double _sliderMax(UserGoal meta) {
    final s = widget.draft.originalSuggestion ?? widget.draft.target;
    return (s * 1.25).clamp(meta.sliderMin, meta.sliderMax);
  }

  double _snap(GoalType type, double raw) {
    switch (type) {
      case GoalType.weightTarget:
        return (raw * 2).round() / 2;
      case GoalType.bodyFatTarget:
        return raw.roundToDouble();
      case GoalType.fastingDaysPerWeek:
        return raw.roundToDouble();
      case GoalType.exerciseMinPerDay:
        return (raw / 5).round() * 5.0;
      case GoalType.sleepHoursPerNight:
        return (raw * 2).round() / 2;
      case GoalType.hydrationLitersPerDay:
        return (raw * 4).round() / 4;
      case GoalType.nutritionADominantPercent:
        // Slider en pasos de 5%.
        return (raw / 5).round() * 5.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;

    // Meta vacía para acceder a propiedades estáticas (emoji, color, etc.)
    final meta = UserGoal(
      type: draft.type,
      targetValue: draft.target,
      startValue: draft.current,
      isActive: draft.isActive,
      createdAt: DateTime.now(),
    );

    final Color c = draft.isActive ? meta.pillarColor : Colors.white24;
    // SPEC-310: sin medida confiable no hay % actual; la meta solo se ve si
    // ya había una activa.
    final String currentText = draft.remeasure && draft.displayCurrent == null
        ? '—'
        : _fmt(draft.type, draft.displayCurrent ?? draft.current);
    final String targetText = draft.remeasure && !draft.isActive
        ? '—'
        : _fmt(draft.type, draft.target);
    // Color de los textos que antes usaban `c` (SPEC-322, P6 y P7): el tono
    // legible del pilar con la meta activa y blanco 70 % con la meta apagada.
    final Color tinta = draft.isActive
        ? _colorDeTexto(meta)
        : Colors.white.withValues(alpha: 0.7);
    final bool isSuggestionValue = widget.draft.originalSuggestion != null &&
        (draft.target - widget.draft.originalSuggestion!).abs() < 0.01;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: draft.isActive
            ? meta.pillarColor.withValues(alpha: 0.07)
            : const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: draft.isActive
              ? meta.pillarColor.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.06),
          width: draft.isActive ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Fila principal ───────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(goalIcon(meta.type),
                    size: 22, color: Colors.white.withValues(alpha: 0.85)),
                const SizedBox(width: 10),

                // Info central
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nombre + estado actual.
                      // SPEC-322 (P5): Wrap en vez de Row. La etiqueta se lee
                      // completa y, si no cabe al lado del nombre, baja debajo
                      // de él.
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            meta.label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: draft.isActive
                                  ? Colors.white
                                  : Colors.white70,
                            ),
                          ),
                          // Badge de estado actual.
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: c.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              draft.statusLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: tinta,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Actual → Elena sugiere.
                      // SPEC-322: un Wrap en vez de una Row. Si todo cabe se ve en
                      // una línea; si no, baja a la siguiente. Cada cifra va en su
                      // propio texto, así que nunca se parte (la unidad solo baja
                      // si la cifra con su unidad no cabe sola). La flecha sigue
                      // siendo un ícono.
                      Wrap(
                        spacing: 4,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Actual:',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                          Text(
                            currentText,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 10,
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          const Text(
                            'Elena:',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1ABC9C),
                            ),
                          ),
                          Text(
                            targetText,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: tinta,
                            ),
                          ),
                          if (isSuggestionValue)
                            const Text(
                              '✓',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF1ABC9C),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Toggle on/off
                GestureDetector(
                  onTap: () {
                    // SPEC-310: no se activa un objetivo de grasa sin una
                    // medida confiable (sí se puede desactivar uno activo).
                    if (draft.remeasure && !draft.isActive) return;
                    widget.onChanged(
                      draft.copyWith(isActive: !draft.isActive),
                    );
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 44,
                    height: 24,
                    decoration: BoxDecoration(
                      color: draft.isActive ? c : Colors.white12,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: AnimatedAlign(
                      duration: const Duration(milliseconds: 200),
                      alignment: draft.isActive
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        width: 20,
                        height: 20,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Sección expandida (rationale + slider) ───────────────────────
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: draft.isActive
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Slider de ajuste fino
                  SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: c,
                      inactiveTrackColor: Colors.white.withValues(alpha: 0.08),
                      thumbColor: c,
                      overlayColor: c.withValues(alpha: 0.12),
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7,
                      ),
                    ),
                    child: Slider(
                      value: draft.target
                          .clamp(_sliderMin(meta), _sliderMax(meta)),
                      min: _sliderMin(meta),
                      max: _sliderMax(meta),
                      onChanged: (val) => widget.onChanged(
                        draft.copyWith(target: _snap(draft.type, val)),
                      ),
                    ),
                  ),

                  // Etiquetas de rango del slider.
                  // SPEC-322: Wrap en vez de Row. Con texto grande los tres
                  // textos se reacomodan en varias líneas sin cortar cifras.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          _fmt(draft.type, _sliderMin(meta)),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                        // Botón de reset a sugerencia de Elena
                        if (!isSuggestionValue && !draft.remeasure)
                          GestureDetector(
                            onTap: () => widget.onChanged(
                              draft.copyWith(
                                target: widget.draft.originalSuggestion ??
                                    draft.target,
                              ),
                            ),
                            child: const Text(
                              '↺ Sugerencia de Elena',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF1ABC9C),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        Text(
                          _fmt(draft.type, _sliderMax(meta)),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Botón "¿Por qué?" + rationale colapsable
                  GestureDetector(
                    onTap: () =>
                        setState(() => _showRationale = !_showRationale),
                    child: Row(
                      children: [
                        Icon(
                          _showRationale
                              ? Icons.expand_less_rounded
                              : Icons.info_outline_rounded,
                          size: 13,
                          color: c.withValues(alpha: 0.7),
                        ),
                        const SizedBox(width: 4),
                        // Expanded: con texto grande el texto baja de línea.
                        Expanded(
                          child: Text(
                            _showRationale
                                ? 'Ocultar explicación'
                                : '¿Por qué este objetivo?',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: tinta,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 200),
                    crossFadeState: _showRationale
                        ? CrossFadeState.showFirst
                        : CrossFadeState.showSecond,
                    firstChild: Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.03),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.07),
                        ),
                      ),
                      child: Text(
                        draft.rationale,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: 0.7),
                          height: 1.6,
                        ),
                      ),
                    ),
                    secondChild: const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            secondChild: const SizedBox(height: 14),
          ),
        ],
      ),
    );
  }
}
