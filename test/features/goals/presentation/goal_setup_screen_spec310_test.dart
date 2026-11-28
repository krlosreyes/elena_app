// SPEC-310 CA-11 punto 3 (segunda corrección): con "repetir medidas" la
// pantalla de objetivos no propone peso meta ni dice "Tu composición ya está
// en rango", y conserva una meta de peso activa.

import 'dart:async';

import 'package:elena_app/src/features/exercise/application/last_week_exercise_provider.dart';
import 'package:elena_app/src/features/exercise/domain/exercise_weekly_insight.dart';
import 'package:elena_app/src/features/goals/application/goal_notifier.dart';
import 'package:elena_app/src/features/goals/data/goal_repository.dart';
import 'package:elena_app/src/features/goals/domain/goal_repository.dart';
import 'package:elena_app/src/features/goals/domain/user_goal.dart';
import 'package:elena_app/src/features/goals/presentation/goal_setup_screen.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGoalRepo implements GoalRepository {
  _FakeGoalRepo(this.initial);
  final Map<GoalType, UserGoal> initial;

  @override
  Future<void> saveGoals(String userId, Map<GoalType, UserGoal> goals) async {}

  @override
  Stream<Map<GoalType, UserGoal>> watchGoals(String userId) =>
      Stream.value(initial);

  @override
  Future<Map<GoalType, UserGoal>> fetchGoals(String userId) async => initial;
}

UserModel _p72(double bf) => UserModel(
      id: 'p72',
      age: 45,
      gender: 'M',
      weight: 95,
      height: 150,
      waistCircumference: 190,
      bodyFatPercentage: bf,
      exerciseGoalMinutes: 20,
      profile: CircadianProfile(
        wakeUpTime: DateTime(2026, 1, 1, 6),
        sleepTime: DateTime(2026, 1, 1, 22),
      ),
    );

Future<void> _abrir(
  WidgetTester tester,
  UserModel user, {
  Map<GoalType, UserGoal> metas = const {},
}) async {
  tester.view.physicalSize = const Size(900, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(overrides: [
    currentUserStreamProvider.overrideWith((ref) => Stream.value(user)),
    goalRepositoryProvider.overrideWithValue(_FakeGoalRepo(metas)),
    lastWeekExerciseProvider
        .overrideWith((ref) => const Stream<ExerciseWeeklyBreakdown>.empty()),
  ]);
  addTearDown(container.dispose);
  // El usuario y las metas guardadas deben estar cargados antes de abrir la
  // pantalla (lee `valueOrNull` una sola vez al iniciar).
  await tester.runAsync(() async {
    await container.read(currentUserStreamProvider.future);
    container.read(goalsProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));
  });

  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const MaterialApp(home: GoalSetupScreen()),
  ));
  await tester.pump();
}

void main() {
  for (final bf in <double>[72.01, 61, double.nan, double.infinity]) {
    testWidgets('P72 con $bf: sin peso meta y sin "ya está en rango"',
        (tester) async {
      await _abrir(tester, _p72(bf));
      expect(
          find.textContaining('Tu composición ya está en rango'), findsNothing);
      expect(find.text('Riesgo alto'), findsWidgets);
      // El peso actual es real; no hay "0 kg" ni meta de peso.
      expect(find.text('Actual: 95.0 kg'), findsOneWidget);
      expect(find.text('0.0 kg'), findsNothing);
      expect(find.text('0 kg'), findsNothing);
      expect(find.text('Actual: —'), findsWidgets); // el de grasa
    });
  }

  testWidgets('con una meta de peso activa guardada, se conserva',
      (tester) async {
    final meta = UserGoal(
      type: GoalType.weightTarget,
      targetValue: 80,
      startValue: 95,
      isActive: true,
      createdAt: DateTime(2026, 1, 1),
    );
    await _abrir(tester, _p72(72.01), metas: {GoalType.weightTarget: meta});
    expect(find.text('80.0 kg'), findsWidgets);
    expect(
        find.textContaining('Tu composición ya está en rango'), findsNothing);
  });

  testWidgets('con 60,0 el objetivo de peso es el de hoy (propone meta)',
      (tester) async {
    await _abrir(tester, _p72(60.0));
    expect(
        find.textContaining('Tu composición ya está en rango'), findsNothing);
    expect(find.text('Riesgo alto'), findsWidgets);
  });
}
