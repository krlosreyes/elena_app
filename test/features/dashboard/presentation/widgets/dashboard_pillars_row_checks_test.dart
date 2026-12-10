// SPEC-326 — Caracterización de los checks verdes de la fila de pilares de
// Hoy (`DashboardPillarsRow`). Fija lo que la fila decide HOY, antes de
// extraer la regla a una función pura compartida con el widget del iPhone.
//
// Sin Firebase: los notifiers se sustituyen por fakes con estado fijo.

import 'package:elena_app/src/features/dashboard/presentation/widgets/dashboard_pillars_row.dart';
import 'package:elena_app/src/features/dashboard/presentation/widgets/pillar_ring.dart';
import 'package:elena_app/src/features/exercise/application/exercise_notifier.dart';
import 'package:elena_app/src/features/exercise/application/exercise_state.dart';
import 'package:elena_app/src/features/fasting/application/fasting_notifier.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';
import 'package:elena_app/src/features/goals/application/goal_notifier.dart';
import 'package:elena_app/src/features/goals/application/pillar_goal_providers.dart';
import 'package:elena_app/src/features/hydration/application/hydration_notifier.dart';
import 'package:elena_app/src/features/nutrition/application/meal_plan_notifier.dart';
import 'package:elena_app/src/features/nutrition/application/nutrition_notifier.dart';
import 'package:elena_app/src/features/nutrition/domain/nutrition_log.dart';
import 'package:elena_app/src/features/sleep/application/sleep_notifier.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/streak/application/daily_score_provider.dart';
import 'package:elena_app/src/features/streak/application/streak_notifier.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeFasting extends StateNotifier<FastingState>
    implements FastingNotifier {
  _FakeFasting(super.s);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _FakeHydration extends StateNotifier<HydrationState>
    implements HydrationNotifier {
  _FakeHydration(super.s);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _FakeExercise extends StateNotifier<ExerciseState>
    implements ExerciseNotifier {
  _FakeExercise(super.s);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _FakeNutrition extends StateNotifier<NutritionState>
    implements NutritionNotifier {
  _FakeNutrition(super.s);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _FakeStreak extends StateNotifier<StreakState> implements StreakNotifier {
  _FakeStreak(super.s);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _FakeMealPlan extends StateNotifier<MealPlanState>
    implements MealPlanNotifier {
  _FakeMealPlan(super.s);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _FakeGoals extends StateNotifier<GoalsMap> implements GoalNotifier {
  _FakeGoals(super.s);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

NutritionLog _meal(int i) => NutritionLog(
      id: 'm$i',
      timestamp: DateTime(2026, 12, 3, 12 + i),
      label: 'Almuerzo',
      withinCircadianWindow: true,
    );

SleepLog _sleep(Duration d) => SleepLog(
      id: 's',
      fellAsleep: DateTime(2026, 12, 2, 22),
      wokeUp: DateTime(2026, 12, 2, 22).add(d),
      lastMealTime: DateTime(2026, 12, 2, 19),
    );

Future<Map<String, bool>> _checks(
  WidgetTester tester, {
  Duration? sleep,
  double sleepGoal = 8,
  bool hydrationReached = false,
  int exerciseMinutes = 0,
  int exerciseGoal = 20,
  int meals = 0,
  int targetMeals = 3,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      // Clave nueva: cada llamada parte de un estado limpio.
      key: UniqueKey(),
      overrides: [
        displayDailyScoreProvider.overrideWithValue(0),
        fastingProvider.overrideWith((ref) => _FakeFasting(FastingState())),
        hydrationProvider.overrideWith(
          (ref) =>
              _FakeHydration(HydrationState(isGoalReached: hydrationReached)),
        ),
        exerciseProvider.overrideWith(
          (ref) => _FakeExercise(ExerciseState(todayMinutes: exerciseMinutes)),
        ),
        nutritionProvider.overrideWith(
          (ref) => _FakeNutrition(NutritionState(
            targetMeals: targetMeals,
            todayLogs: [for (var i = 0; i < meals; i++) _meal(i)],
          )),
        ),
        streakProvider.overrideWith((ref) => _FakeStreak(const StreakState())),
        mealPlanNotifierProvider
            .overrideWith((ref) => _FakeMealPlan(const MealPlanState())),
        goalsProvider.overrideWith((ref) => _FakeGoals(const {})),
        currentUserStreamProvider
            .overrideWith((ref) => Stream<UserModel?>.value(null)),
        currentCycleSleepProvider
            .overrideWithValue(sleep == null ? null : _sleep(sleep)),
        // SPEC-331: el anillo de Sueño también lee si el sueño es un estimado
        // sin confirmar; aquí es siempre un registro confirmado.
        cycleSleepIsUnconfirmedEstimateProvider.overrideWithValue(false),
        effectiveSleepGoalProvider.overrideWithValue(sleepGoal),
        effectiveExerciseGoalProvider.overrideWithValue(exerciseGoal),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: DashboardPillarsRow(
            selectedPillar: null,
            onSelectPillar: (_) {},
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return {
    for (final r in tester.widgetList<PillarRing>(find.byType(PillarRing)))
      r.label: r.completed,
  };
}

void main() {
  group('SPEC-326 — checks de la fila de pilares de Hoy (caracterización)', () {
    testWidgets('todo en cero: ningún check', (tester) async {
      final c = await _checks(tester);
      expect(c['Sueño'], isFalse);
      expect(c['Agua'], isFalse);
      expect(c['Ejercicio'], isFalse);
      expect(c['Comida'], isFalse);
    });

    testWidgets('sueño: sin registro del ciclo no hay check', (tester) async {
      expect((await _checks(tester, sleep: null))['Sueño'], isFalse);
    });

    testWidgets('sueño: cuenta horas enteras contra la meta de Mis objetivos',
        (tester) async {
      // 7 h 59 min con meta de 8 h: inHours = 7 → sin check.
      final justUnder = await _checks(tester,
          sleep: const Duration(hours: 7, minutes: 59), sleepGoal: 8);
      expect(justUnder['Sueño'], isFalse);
      // 8 h exactas con meta de 8 h: check.
      final exact =
          await _checks(tester, sleep: const Duration(hours: 8), sleepGoal: 8);
      expect(exact['Sueño'], isTrue);
      // La meta manda: 7 h 30 min con meta de 7 h → check.
      final custom = await _checks(tester,
          sleep: const Duration(hours: 7, minutes: 30), sleepGoal: 7);
      expect(custom['Sueño'], isTrue);
    });

    testWidgets('agua: el check es la bandera isGoalReached', (tester) async {
      expect((await _checks(tester, hydrationReached: true))['Agua'], isTrue);
      expect((await _checks(tester, hydrationReached: false))['Agua'], isFalse);
    });

    testWidgets('ejercicio: minutos de hoy >= meta (entre 1 y 240)',
        (tester) async {
      expect(
          (await _checks(tester, exerciseMinutes: 19))['Ejercicio'], isFalse);
      expect((await _checks(tester, exerciseMinutes: 20))['Ejercicio'], isTrue);
      // Meta fuera de rango se recorta: 500 -> 240.
      expect(
          (await _checks(tester,
              exerciseMinutes: 240, exerciseGoal: 500))['Ejercicio'],
          isTrue);
      // Meta 0 se recorta a 1: con 0 minutos no hay check.
      expect(
          (await _checks(tester,
              exerciseMinutes: 0, exerciseGoal: 0))['Ejercicio'],
          isFalse);
      expect(
          (await _checks(tester,
              exerciseMinutes: 1, exerciseGoal: 0))['Ejercicio'],
          isTrue);
    });

    testWidgets('comidas: registradas >= planeadas', (tester) async {
      expect(
          (await _checks(tester, meals: 2, targetMeals: 3))['Comida'], isFalse);
      expect(
          (await _checks(tester, meals: 3, targetMeals: 3))['Comida'], isTrue);
      expect(
          (await _checks(tester, meals: 4, targetMeals: 3))['Comida'], isTrue);
    });
  });
}
