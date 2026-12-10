// SPEC-326: providers del widget del iPhone. Derivan el snapshot del estado
// que ya tiene la app (ayuno, ciclo, pilares) y lo escriben cuando cambia.
// El widget no calcula nada de salud: muestra lo mismo que Hoy.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/dashboard/domain/pillar_checks.dart';
import 'package:elena_app/src/features/exercise/application/exercise_notifier.dart';
import 'package:elena_app/src/features/fasting/application/fasting_notifier.dart';
import 'package:elena_app/src/features/fasting/domain/clock_goal.dart';
import 'package:elena_app/src/features/goals/application/pillar_goal_providers.dart';
import 'package:elena_app/src/features/home_widget/application/home_widget_writer.dart';
import 'package:elena_app/src/features/home_widget/data/method_channel_home_widget_bridge.dart';
import 'package:elena_app/src/features/home_widget/domain/home_widget_bridge.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_snapshot.dart';
import 'package:elena_app/src/features/hydration/application/hydration_notifier.dart';
import 'package:elena_app/src/features/metabolic_cycle/application/metabolic_cycle_providers.dart';
import 'package:elena_app/src/features/nutrition/application/nutrition_notifier.dart';
import 'package:elena_app/src/features/sleep/application/sleep_notifier.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:elena_app/src/shared/utils/fasting_protocol.dart';

final homeWidgetBridgeProvider = Provider<HomeWidgetBridge>(
  (ref) => MethodChannelHomeWidgetBridge(),
);

final homeWidgetWriterProvider = Provider<HomeWidgetWriter>(
  (ref) => HomeWidgetWriter(ref.watch(homeWidgetBridgeProvider)),
);

/// Las 4 metas de "Metas de hoy" y el avance de cada una. Lee los MISMOS
/// providers que `DashboardPillarsRow` y aplica `PillarChecks`: cada meta
/// cuenta exactamente cuando Hoy muestra su check verde (CA-8). El avance
/// (V4) sale de los mismos `ref.watch`, en un solo provider, para que el ✓,
/// la cifra y "est." no puedan leer fuentes distintas (CA-V4-3).
final widgetGoalChecksProvider = Provider<(WidgetGoals, WidgetProgress)>((ref) {
  final cycleSleep = ref.watch(currentCycleSleepProvider);
  final sleepGoal = ref.watch(effectiveSleepGoalProvider);
  // CA-V4-18: el estimado sin confirmar no cumple Sueño (igual que en Hoy).
  final sleepUnconfirmed = ref.watch(cycleSleepIsUnconfirmedEstimateProvider);
  final (hydrationReached, waterLiters, waterGoalLiters) = ref.watch(
    hydrationProvider.select(
      (s) => (s.isGoalReached, s.currentAmountLiters, s.dailyGoalLiters),
    ),
  );
  final exerciseMinutes =
      ref.watch(exerciseProvider.select((s) => s.todayMinutes));
  final exerciseGoal = ref.watch(effectiveExerciseGoalProvider).clamp(1, 240);
  final (mealsLogged, mealsPlanned) = ref.watch(
    nutritionProvider.select((s) => (s.mealsLoggedToday, s.targetMeals)),
  );
  final goals = WidgetGoals(
    sleep: PillarChecks.sleep(
      cycleSleepDuration: cycleSleep?.duration,
      goalHours: sleepGoal,
      estimateUnconfirmed: sleepUnconfirmed,
    ),
    water: PillarChecks.hydration(goalReached: hydrationReached),
    exercise: PillarChecks.exercise(
      todayMinutes: exerciseMinutes,
      goalMinutes: exerciseGoal,
    ),
    meals: PillarChecks.meals(logged: mealsLogged, planned: mealsPlanned),
  );
  final progress = WidgetProgress(
    // Sin ningún sueño del ciclo (ni registro ni estimado) no hay cifra.
    sleep: cycleSleep == null
        ? null
        : _amount(
            cur: cycleSleep.duration.inMinutes,
            goal: (sleepGoal * 60).round(),
            estimated: sleepUnconfirmed,
          ),
    water: _amount(
      cur: (waterLiters * 1000).round(),
      goal: (waterGoalLiters * 1000).round(),
    ),
    exercise: _amount(cur: exerciseMinutes, goal: exerciseGoal),
    meals: _amount(cur: mealsLogged, goal: mealsPlanned),
  );
  return (goals, progress);
});

/// Un avance válido para el contrato (`cur >= 0`, `goal > 0`), o `null` si la
/// meta no lo es: ese pilar se dibuja sin avance.
WidgetPillarAmount? _amount({
  required int cur,
  required int goal,
  bool estimated = false,
}) =>
    goal > 0
        ? WidgetPillarAmount(
            cur: cur < 0 ? 0 : cur,
            goal: goal,
            estimated: estimated,
          )
        : null;

/// Todo lo que el widget necesita saber de la app, sin el reloj. `now` lo
/// aporta quien escribe (el borde), no el provider.
class WidgetSnapshotInputs {
  const WidgetSnapshotInputs({
    required this.authKnown,
    required this.uid,
    required this.ready,
    required this.protocolHours,
    required this.fastingActive,
    required this.fastingAnchor,
    required this.cycleStartedAt,
    required this.goals,
    required this.progress,
  });

  /// Firebase ya dijo si hay sesión o no (evita tomar "cargando" por "sin
  /// sesión" al arrancar).
  final bool authKnown;
  final String? uid;

  /// Ayuno, ciclo y perfil ya cargaron. Antes de eso el estado "sin día"
  /// sería falso y pisaría un ayuno en curso.
  final bool ready;
  final int protocolHours;
  final bool fastingActive;
  final DateTime? fastingAnchor;
  final DateTime? cycleStartedAt;
  final WidgetGoals goals;
  final WidgetProgress progress;

  bool get signedIn => uid != null;

  WidgetSnapshot build(DateTime now) => buildWidgetSnapshot(
        now: now,
        signedIn: signedIn,
        protocolHours: protocolHours,
        fastingActive: fastingActive,
        fastingAnchor: fastingAnchor,
        cycleStartedAt: cycleStartedAt,
        goals: goals,
        progress: progress,
      );

  @override
  bool operator ==(Object other) =>
      other is WidgetSnapshotInputs &&
      other.authKnown == authKnown &&
      other.uid == uid &&
      other.ready == ready &&
      other.protocolHours == protocolHours &&
      other.fastingActive == fastingActive &&
      other.fastingAnchor == fastingAnchor &&
      other.cycleStartedAt == cycleStartedAt &&
      other.goals == goals &&
      other.progress == progress;

  @override
  int get hashCode => Object.hash(authKnown, uid, ready, protocolHours,
      fastingActive, fastingAnchor, cycleStartedAt, goals, progress);
}

bool _settled(AsyncValue<Object?> v) => v.hasValue && !v.isLoading;

final widgetSnapshotInputsProvider = Provider<WidgetSnapshotInputs>((ref) {
  final auth = ref.watch(authStateProvider);
  final user = ref.watch(currentUserStreamProvider);
  final interval = ref.watch(lastFastingIntervalProvider);
  final cycle = ref.watch(currentMetabolicCycleProvider);
  final (active, anchor, fastProtocol) = ref.watch(
    fastingProvider.select((s) => (s.isActive, s.startTime, s.fastingProtocol)),
  );
  // Mismo criterio que `metabolicDayViewProvider` y el aviso "Cierra tu día".
  final protocol = user.valueOrNull?.fastingProtocol ?? fastProtocol;
  // SPEC-329 (B10/B11): la meta del widget es la meta efectiva con tope del
  // cribado, la misma de Hoy y el Reloj. Sin protocolo ("Ninguno") vale 0.
  // Con el ayuno bloqueado por el cribado el widget lo trata como "sin
  // protocolo" (E6), aunque haya un protocolo guardado o un ayuno en curso:
  // no muestra ni celebra un ayuno que la app ya no recomienda (SPEC-326,
  // E6; misma regla que SPEC-329 B4).
  final loaded = user.valueOrNull;
  final blocked = loaded != null && clockScreeningBlocksFasting(loaded);
  final goalHours = blocked
      ? 0
      : clockGoalHoursFor(
          protocolHours: fastingHoursForProtocol(protocol) ?? 0,
          user: loaded,
        );
  final checks = ref.watch(widgetGoalChecksProvider);
  return WidgetSnapshotInputs(
    authKnown: auth.hasValue,
    uid: auth.valueOrNull?.uid,
    ready: _settled(user) && _settled(interval) && _settled(cycle),
    protocolHours: goalHours,
    fastingActive: active,
    fastingAnchor: anchor,
    cycleStartedAt: cycle.valueOrNull?.startedAt,
    goals: checks.$1,
    progress: checks.$2,
  );
});

/// Mantiene el App Group al día. Se lee en `ElenaApp.build` (vive toda la
/// sesión) y `ElenaApp` le avisa al pasar a segundo plano (CA-13).
class HomeWidgetSync {
  HomeWidgetSync(
    this._ref, {
    this.debounce = const Duration(milliseconds: 400),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Ref _ref;
  final Duration debounce;
  final DateTime Function() _clock;

  Timer? _timer;
  String? _lastUid;

  HomeWidgetWriter get _writer => _ref.read(homeWidgetWriterProvider);

  void start() {
    _ref.listen<WidgetSnapshotInputs>(
      widgetSnapshotInputsProvider,
      (_, next) => _onInputs(next),
      fireImmediately: true,
    );
    _ref.onDispose(() => _timer?.cancel());
  }

  void _onInputs(WidgetSnapshotInputs inputs) {
    // Firebase todavía no dijo nada: no tocar lo que ya hay escrito.
    if (!inputs.authKnown) return;

    // Cierre de sesión o cuenta eliminada (CA-15): E0 y sin datos.
    if (!inputs.signedIn) {
      _timer?.cancel();
      _lastUid = null;
      unawaited(_writer.clear());
      return;
    }

    // Otra cuenta en el mismo teléfono (CA-16): nunca mostrar datos de la
    // anterior. E0 hasta que se escriban los de la nueva.
    if (_lastUid != null && _lastUid != inputs.uid) {
      _timer?.cancel();
      unawaited(_writer.clear());
    }
    _lastUid = inputs.uid;

    if (!inputs.ready) return;

    // Espera un instante: un mismo toque (p. ej. terminar el ayuno) mueve
    // varios providers y basta una escritura con el estado final.
    _timer?.cancel();
    _timer = Timer(debounce, () {
      final current = _ref.read(widgetSnapshotInputsProvider);
      if (!current.authKnown || !current.signedIn || !current.ready) return;
      unawaited(_writer.write(current.build(_clock())));
    });
  }

  /// La app pasa a segundo plano (CA-13): escribe el estado actual si
  /// cambió y pide a iOS que redibuje.
  Future<void> onPaused() async {
    _timer?.cancel();
    final current = _ref.read(widgetSnapshotInputsProvider);
    if (current.authKnown && current.signedIn && current.ready) {
      await _writer.write(current.build(_clock()));
    }
    await _writer.reload();
  }
}

final homeWidgetSyncProvider = Provider<HomeWidgetSync>((ref) {
  return HomeWidgetSync(ref)..start();
});
