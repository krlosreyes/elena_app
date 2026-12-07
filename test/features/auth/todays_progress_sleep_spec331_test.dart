// SPEC-331 (ronda 3) — "Tu avance de hoy" en Objetivos: con el estimado del
// horario que la persona no confirmó, la fila de Sueño no muestra barra ni
// 100 %: indica las horas ESTIMADAS (igual que el pilar). Con dato medido,
// manual o estimado confirmado, sigue como siempre.

import 'package:elena_app/src/core/providers/ticker_providers.dart';
import 'package:elena_app/src/features/auth/presentation/widgets/todays_progress_section.dart';
import 'package:elena_app/src/features/exercise/application/exercise_notifier.dart';
import 'package:elena_app/src/features/exercise/application/exercise_state.dart';
import 'package:elena_app/src/features/goals/application/goal_notifier.dart';
import 'package:elena_app/src/features/goals/application/pillar_goal_providers.dart';
import 'package:elena_app/src/features/hydration/application/hydration_notifier.dart';
import 'package:elena_app/src/features/nutrition/application/meal_plan_notifier.dart';
import 'package:elena_app/src/features/nutrition/application/nutrition_notifier.dart';
import 'package:elena_app/src/features/sleep/application/sleep_notifier.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_source.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sleep/support/sleep_harness.dart';

class _Metas extends StateNotifier<GoalsMap> implements GoalNotifier {
  _Metas() : super(const {});
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Agua extends StateNotifier<HydrationState> implements HydrationNotifier {
  _Agua() : super(HydrationState());
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Ejercicio extends StateNotifier<ExerciseState>
    implements ExerciseNotifier {
  _Ejercicio() : super(const ExerciseState());
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Comida extends StateNotifier<NutritionState>
    implements NutritionNotifier {
  _Comida() : super(const NutritionState());
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Minuta extends StateNotifier<MealPlanState> implements MealPlanNotifier {
  _Minuta() : super(const MealPlanState(isLoading: false));
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _SuenoFijo extends SleepNotifier {
  _SuenoFijo(super.ref, SleepState fijo) {
    state = fijo;
  }
}

SleepLog _log8h({required SleepSource source}) => SleepLog(
      id: 'sleep_20261203',
      fellAsleep: DateTime(2026, 12, 2, 22),
      wokeUp: DateTime(2026, 12, 3, 6),
      lastMealTime: DateTime(2026, 12, 2, 18),
      source: source,
    );

Future<void> _montar(
  WidgetTester tester, {
  required SleepLog? log,
  required bool sinConfirmar,
  double escala = 1.0,
}) async {
  tester.view.physicalSize = const Size(390 * 3, 2400 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      ...overridesAyunoQuieto(),
      currentUserStreamProvider.overrideWith((ref) => const Stream.empty()),
      metabolicPulseProvider.overrideWith((ref) => const Stream.empty()),
      goalsProvider.overrideWith((ref) => _Metas()),
      hydrationProvider.overrideWith((ref) => _Agua()),
      exerciseProvider.overrideWith((ref) => _Ejercicio()),
      nutritionProvider.overrideWith((ref) => _Comida()),
      mealPlanNotifierProvider.overrideWith((ref) => _Minuta()),
      currentCycleSleepProvider.overrideWithValue(log),
      effectiveSleepGoalProvider.overrideWithValue(8.0),
      sleepProvider.overrideWith((ref) => _SuenoFijo(
          ref, SleepState(lastLog: log, isEstimateUnconfirmed: sinConfirmar))),
    ],
    child: MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(escala)),
        child: const Scaffold(
          body: SingleChildScrollView(child: TodaysProgressSection()),
        ),
      ),
    ),
  ));
  await tester.pump();
}

/// La fila de Sueño: el contenedor que lleva la etiqueta "Sueño".
Finder _filaSueno() => find.ancestor(
      of: find.text('Sueño'),
      matching: find.byType(Column),
    );

void main() {
  testWidgets(
      'estimado sin confirmar: sin porcentaje, sin barra y con las horas estimadas',
      (tester) async {
    await _montar(tester,
        log: _log8h(source: SleepSource.estimated), sinConfirmar: true);
    expect(find.text('Sueño'), findsOneWidget);
    expect(find.textContaining('8.0h estimadas'), findsOneWidget);
    expect(find.textContaining('8.0h sugeridas'), findsNothing,
        reason: 'no se presenta como cumplido contra la meta');
    // Ninguna barra llena: el sueño no pinta barra (quedan 4 de 5 filas).
    final barras = tester
        .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator))
        .toList();
    expect(barras, hasLength(4));
    expect(barras.where((b) => b.value == 1.0), isEmpty);
    expect(find.text('100%'), findsNothing);
  });

  testWidgets('el texto estimado mide 14 pt o más y se lee a 3,1x',
      (tester) async {
    await _montar(tester,
        log: _log8h(source: SleepSource.estimated),
        sinConfirmar: true,
        escala: 3.1);
    final f = find.textContaining('8.0h estimadas');
    expect(tester.widget<Text>(f).style!.fontSize, greaterThanOrEqualTo(14));
    final r = tester.getRect(f);
    expect(r.left, greaterThanOrEqualTo(0));
    expect(r.right, lessThanOrEqualTo(390.0));
  });

  testWidgets('estimado ya confirmado: 100 %, barra llena y "sugeridas"',
      (tester) async {
    await _montar(tester,
        log: _log8h(source: SleepSource.estimated), sinConfirmar: false);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('8.0h de 8.0h sugeridas'), findsOneWidget);
  });

  testWidgets('Apple Health: 100 % y "sugeridas" como siempre', (tester) async {
    await _montar(tester,
        log: _log8h(source: SleepSource.device), sinConfirmar: false);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('8.0h de 8.0h sugeridas'), findsOneWidget);
  });

  testWidgets('sin sueño: 0 % y 0.0h como siempre', (tester) async {
    await _montar(tester, log: null, sinConfirmar: false);
    expect(find.text('0.0h de 8.0h sugeridas'), findsOneWidget);
    expect(_filaSueno(), findsWidgets);
  });
}
