// SPEC-326 (V4, prueba 10) — Grilla de valores para la propiedad "✓ si y
// solo si el anillo está lleno". Dart genera la grilla con las MISMAS reglas
// de Hoy (`PillarChecks`) y la guarda en
// `ios/ElenaWidgetTests/Fixtures/ring_cases.json`; la prueba Swift aplica
// `ringFraction(done:amount:)` a cada caso y verifica la propiedad.
//
// Para regenerar el archivo: `UPDATE_FIXTURES=1 flutter test <este archivo>`.
//
// Formato de cada caso: [pilar, cur, goal, est, done], con pilar s|w|e|m
// (sueño, agua, ejercicio, comida), est 0|1 y done 0|1.

import 'dart:convert';
import 'dart:io';

import 'package:elena_app/src/features/dashboard/domain/pillar_checks.dart';
import 'package:flutter_test/flutter_test.dart';

List<List<Object>> _grid() {
  final cases = <List<Object>>[];
  int b(bool v) => v ? 1 : 0;

  // Sueño: 0 a 11 h cada 15 min; metas de 5 a 10 h cada 0,5 h; con y sin
  // la marca de estimado sin confirmar.
  for (var goalHalves = 10; goalHalves <= 20; goalHalves++) {
    final goalHours = goalHalves / 2;
    final goal = (goalHours * 60).round();
    for (final est in [false, true]) {
      for (var cur = 0; cur <= 11 * 60; cur += 15) {
        final done = PillarChecks.sleep(
          cycleSleepDuration: Duration(minutes: cur),
          goalHours: goalHours,
          estimateUnconfirmed: est,
        );
        cases.add(['s', cur, goal, b(est), b(done)]);
      }
    }
  }

  // Agua: 0 a 4 L cada 10 ml; metas de 1 a 4 L cada 0,25 L y 2,45 L.
  final waterGoals = <int>[
    for (var ml = 1000; ml <= 4000; ml += 250) ml,
    2450,
  ]..sort();
  for (final goal in waterGoals) {
    for (var cur = 0; cur <= 4000; cur += 10) {
      // `HydrationNotifier`: `currentAmountLiters >= dailyGoalLiters`.
      final reached = cur / 1000 >= goal / 1000;
      cases.add(
          ['w', cur, goal, 0, b(PillarChecks.hydration(goalReached: reached))]);
    }
  }

  // Ejercicio: 0 a 240 min con metas de uso común (y los topes 1 y 240).
  for (final goal in [1, 10, 20, 30, 45, 60, 120, 240]) {
    for (var cur = 0; cur <= 240; cur++) {
      final done = PillarChecks.exercise(todayMinutes: cur, goalMinutes: goal);
      cases.add(['e', cur, goal, 0, b(done)]);
    }
  }

  // Comida: 0 a 4 registradas con 1 a 3 planeadas.
  for (var planned = 1; planned <= 3; planned++) {
    for (var cur = 0; cur <= 4; cur++) {
      cases.add([
        'm',
        cur,
        planned,
        0,
        b(PillarChecks.meals(logged: cur, planned: planned))
      ]);
    }
  }
  return cases;
}

String _encode(List<List<Object>> cases) {
  final lines = cases.map(jsonEncode).join(',\n ');
  return '{\n "version": 1,\n "comment": "SPEC-326 V4: generado por '
      'test/features/home_widget/domain/ring_cases_test.dart '
      '(UPDATE_FIXTURES=1). Cada caso: [pilar, cur, goal, est, done].",\n'
      ' "cases": [\n $lines\n ]\n}\n';
}

void main() {
  final file = File('ios/ElenaWidgetTests/Fixtures/ring_cases.json');
  final cases = _grid();

  test('el archivo compartido con Swift es el que genera Dart', () {
    final expected = _encode(cases);
    if (Platform.environment['UPDATE_FIXTURES'] == '1') {
      file.writeAsStringSync(expected);
    }
    expect(file.readAsStringSync(), expected,
        reason: 'regenera con UPDATE_FIXTURES=1');
  });

  test('con la marca de estimado sin confirmar el ✓ nunca es true', () {
    final est = cases.where((c) => c[3] == 1);
    expect(est, isNotEmpty);
    expect(est.every((c) => c[0] == 's' && c[4] == 0), isTrue);
  });

  test('la grilla cubre cumplidos y pendientes de cada pilar', () {
    for (final p in ['s', 'w', 'e', 'm']) {
      final of = cases.where((c) => c[0] == p);
      expect(of.any((c) => c[4] == 1), isTrue, reason: p);
      expect(of.any((c) => c[4] == 0), isTrue, reason: p);
    }
  });
}
