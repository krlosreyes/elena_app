// SPEC-326 CA-8 — Regla de los checks de Hoy, sin Flutter. Las 16
// combinaciones de las 4 metas se comparan en
// `home_widget/application/widget_goal_checks_test.dart`; aquí, cada regla por separado.

import 'package:elena_app/src/features/dashboard/domain/pillar_checks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PillarChecks', () {
    test('sueño: sin registro no hay check', () {
      expect(
        PillarChecks.sleep(cycleSleepDuration: null, goalHours: 8),
        isFalse,
      );
    });

    test('sueño: cuenta horas enteras contra la meta', () {
      bool s(Duration d, double g) =>
          PillarChecks.sleep(cycleSleepDuration: d, goalHours: g);
      expect(s(const Duration(hours: 7, minutes: 59), 8), isFalse);
      expect(s(const Duration(hours: 8), 8), isTrue);
      expect(s(const Duration(hours: 7, minutes: 30), 7), isTrue);
      expect(s(const Duration(hours: 7), 7.5), isFalse);
    });

    test('sueño: el estimado sin confirmar no cuenta aunque alcance la meta',
        () {
      expect(
        PillarChecks.sleep(
          cycleSleepDuration: const Duration(hours: 8),
          goalHours: 8,
          estimateUnconfirmed: true,
        ),
        isFalse,
      );
    });

    test('agua: es la bandera del estado', () {
      expect(PillarChecks.hydration(goalReached: true), isTrue);
      expect(PillarChecks.hydration(goalReached: false), isFalse);
    });

    test('ejercicio: meta recortada entre 1 y 240', () {
      bool e(int m, int g) =>
          PillarChecks.exercise(todayMinutes: m, goalMinutes: g);
      expect(e(19, 20), isFalse);
      expect(e(20, 20), isTrue);
      expect(e(240, 500), isTrue);
      expect(e(239, 500), isFalse);
      expect(e(0, 0), isFalse);
      expect(e(1, 0), isTrue);
    });

    test('comidas: registradas >= planeadas', () {
      expect(PillarChecks.meals(logged: 2, planned: 3), isFalse);
      expect(PillarChecks.meals(logged: 3, planned: 3), isTrue);
      expect(PillarChecks.meals(logged: 0, planned: 0), isTrue);
    });
  });
}
