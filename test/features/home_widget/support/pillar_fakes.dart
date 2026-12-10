// Fakes de los notifiers de pilares con estado fijo (SPEC-326). Los usan la
// prueba de CA-8 y la de la fila de Hoy.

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
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Overrides que fijan el estado de los 4 pilares con meta. Sirven para la
/// fila de Hoy y para el provider de metas del widget.
List<Override> pillarOverrides({
  Duration? sleep,
  double sleepGoal = 8,
  bool sleepUnconfirmed = false,
  bool hydrationReached = false,
  double waterLiters = 0,
  double waterGoalLiters = 2.5,
  int exerciseMinutes = 0,
  int exerciseGoal = 20,
  int meals = 0,
  int targetMeals = 3,
  UserModel? user,
}) =>
    [
      displayDailyScoreProvider.overrideWithValue(0),
      fastingProvider.overrideWith((ref) => _FakeFasting(FastingState())),
      hydrationProvider.overrideWith(
        (ref) => _FakeHydration(HydrationState(
          isGoalReached: hydrationReached,
          currentAmountLiters: waterLiters,
          dailyGoalLiters: waterGoalLiters,
        )),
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
          .overrideWith((ref) => Stream<UserModel?>.value(user)),
      currentCycleSleepProvider
          .overrideWithValue(sleep == null ? null : _sleep(sleep)),
      // SPEC-331: el sueño del ciclo puede ser un estimado sin confirmar.
      cycleSleepIsUnconfirmedEstimateProvider
          .overrideWithValue(sleepUnconfirmed),
      effectiveSleepGoalProvider.overrideWithValue(sleepGoal),
      effectiveExerciseGoalProvider.overrideWithValue(exerciseGoal),
    ];
