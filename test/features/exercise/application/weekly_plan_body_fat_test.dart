// SPEC-310 (CA-4 y CA-5): el plan de ejercicio semanal usa la misma zona que
// ve la persona y no se genera cuando hay que repetir medidas.

import 'package:elena_app/src/features/exercise/application/exercise_profile_providers.dart';
import 'package:elena_app/src/features/exercise/application/weekly_exercise_plan_providers.dart';
import 'package:elena_app/src/features/exercise/domain/exercise_profile.dart';
import 'package:elena_app/src/features/exercise/domain/weekly_exercise_plan.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/body_fat_test_support.dart';

Future<WeeklyExercisePlan?> _plan(double? grasa, {String sexo = 'M'}) async {
  final perfil = ExerciseProfile.initial().copyWith(
    updatedAt: DateTime(2026, 11, 1),
  );
  final c = ProviderContainer(overrides: [
    currentUserStreamProvider.overrideWith(
      (ref) => Stream.value(usuarioConGrasa(grasa, sexo: sexo)),
    ),
    exerciseProfileStreamProvider.overrideWith((ref) => Stream.value(perfil)),
  ]);
  addTearDown(c.dispose);
  final sub = c.listen(weeklyExercisePlanProvider, (_, __) {});
  addTearDown(sub.close);
  await c.read(currentUserStreamProvider.future);
  await c.read(exerciseProfileStreamProvider.future);
  return c.read(weeklyExercisePlanProvider);
}

void main() {
  test('con un % válido se genera el plan', () async {
    expect(await _plan(24.95), isNotNull);
    expect(await _plan(60.0), isNotNull);
  });

  test('con 60,1, NaN o infinito no se genera (igual que sin % de grasa)',
      () async {
    expect(await _plan(null), isNull);
    expect(await _plan(60.1), isNull);
    expect(await _plan(double.nan), isNull);
    expect(await _plan(double.infinity), isNull);
    expect(await _plan(double.negativeInfinity), isNull);
  });

  test('24,95 hombre y 24,94 hombre reciben planes de zonas distintas',
      () async {
    final alto = await _plan(24.95);
    final promedio = await _plan(24.94);
    expect(alto, isNotNull);
    expect(promedio, isNotNull);
    expect(alto!.zoneLabel, isNot(promedio!.zoneLabel));
  });
}
