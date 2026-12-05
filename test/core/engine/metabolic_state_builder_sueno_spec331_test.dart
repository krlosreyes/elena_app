// SPEC-331 (decisión (b), pendiente de confirmar por Carlos) — la calidad de
// sueño de un estimado sin confirmar se topa en 0,7 para el IMR, igual que el
// sitio cuando no hay dato de sueño (`Web_Site/.../imr/engine.ts`:
// `input.sleepQuality ?? 0.7`). Un horario declarado nunca suma más que una
// noche medida.

import 'dart:io';

import 'package:elena_app/src/core/engine/metabolic_state_builder.dart';
import 'package:elena_app/src/features/exercise/application/exercise_state.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';
import 'package:elena_app/src/features/hydration/application/hydration_notifier.dart';
import 'package:elena_app/src/features/nutrition/application/nutrition_notifier.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_quality_calculator.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_source.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 3, 9);

UserModel _user() => UserModel(
      id: 'u1',
      age: 40,
      gender: 'F',
      weight: 65,
      height: 165,
      profile: CircadianProfile(
        wakeUpTime: DateTime(2026, 1, 1, 6),
        sleepTime: DateTime(2026, 1, 1, 22),
      ),
    );

// 8 h, cena 4 h antes de dormir: la calidad calculada es 1,0.
SleepLog _estimado({int? calidad}) => SleepLog(
      id: 'sleep_20261203',
      fellAsleep: DateTime(2026, 12, 2, 22),
      wokeUp: DateTime(2026, 12, 3, 6),
      lastMealTime: DateTime(2026, 12, 2, 18),
      source: SleepSource.estimated,
      subjectiveQuality: calidad,
    );

double _calidadImr(SleepLog log, {required bool sinConfirmar}) =>
    MetabolicStateBuilder.build(
      user: _user(),
      fasting: FastingState.initial(),
      sleepHours: log.duration.inMinutes / 60.0,
      exercise: const ExerciseState(),
      nutrition: const NutritionState(),
      hydration: HydrationState(),
      maxFastingHoursToday: 0,
      weeklyAdherence: 0,
      now: _now,
      lastSleepLog: log,
      sleepEstimateUnconfirmed: sinConfirmar,
    ).sleepQuality;

void main() {
  test('precondición: sin tope, 8 h con cena a 4 h dan la calidad máxima', () {
    expect(_calidadImr(_estimado(), sinConfirmar: false), 1.0);
  });

  test('estimado sin confirmar: la calidad para el IMR no pasa de 0,7', () {
    expect(_calidadImr(_estimado(), sinConfirmar: true),
        kTopeCalidadEstimadoSinConfirmar);
    expect(kTopeCalidadEstimadoSinConfirmar, 0.7);
  });

  test('estimado confirmado: sin tope', () {
    expect(_calidadImr(_estimado(calidad: 5), sinConfirmar: false), 1.0);
  });

  test('si la calidad ya era menor que 0,7 el tope no la sube', () {
    final corto = SleepLog(
      id: 'sleep_20261203',
      fellAsleep: DateTime(2026, 12, 3, 0),
      wokeUp: DateTime(2026, 12, 3, 4),
      lastMealTime: DateTime(2026, 12, 2, 23, 30),
      source: SleepSource.estimated,
    );
    final sin = _calidadImr(corto, sinConfirmar: false);
    expect(sin, lessThan(0.7));
    expect(_calidadImr(corto, sinConfirmar: true), sin);
  });

  test(
      'guardia: el provider del IMR le pasa al builder si el estimado está sin confirmar',
      () {
    final fuente = File('lib/src/core/engine/metabolic_state_provider.dart')
        .readAsStringSync();
    expect(fuente,
        contains('sleepEstimateUnconfirmed: sleepState.isEstimateUnconfirmed'));
  });
}
