// SPEC-331 (P4, CA-10, CA-11) — qué cuenta el estimado sin confirmar.
//
// Regla: el estimado del perfil sin confirmar se MUESTRA (pilar) y ENTRA al
// IMR (`lastLog`), pero NO cuenta para el pilar de la racha, el puntaje del
// día ni el cierre del día (`countedLog`). Con Apple Health, manual o
// estimado confirmado todo cuenta como antes.
//
// Las pruebas componen el notifier REAL con las mismas funciones que usan el
// evaluador del ciclo (`sleepDetectedAfterLastMeal`) y la racha
// (`StreakEngine.evaluateSleep`); la guardia de fuentes al final fija qué
// consumidor lee `lastLog` y cuál `countedLog`.

import 'dart:io';

import 'package:elena_app/src/features/metabolic_cycle/domain/sleep_detection.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_quality_calculator.dart';
import 'package:elena_app/src/features/streak/domain/streak_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/sleep_harness.dart';

void main() {
  // 6:05 de la mañana: el estimado ya existe (perfil 22:00 a 6:00).
  final seisCinco = DateTime(2026, 12, 3, 6, 5);
  final ultimaComida = DateTime(2026, 12, 2, 21);

  group('CA-10 — racha y puntaje del día', () {
    test('estimado sin confirmar: se ve (lastLog) pero no cuenta (countedLog)',
        () async {
      final h = await SleepHarness.montar(reloj: seisCinco);
      addTearDown(h.cerrar);
      expect(h.estado.lastLog, isNotNull);
      expect(h.estado.isEstimateUnconfirmed, isTrue);
      expect(h.estado.countedLog, isNull);

      // Lo que la racha le pide al sueño: 0 h → el pilar no se cumple.
      final horas = h.estado.countedLog?.duration.inSeconds ?? 0;
      expect(StreakEngine.evaluateSleep(sleepHours: horas / 3600.0), isFalse);
      // Lo que el IMR recibe: el estimado de 8 h.
      expect(h.estado.lastLog!.duration, const Duration(hours: 8));
    });

    test('estimado confirmado (tocó el aviso): cuenta como el toque de hoy',
        () async {
      final h = await SleepHarness.montar(reloj: seisCinco);
      addTearDown(h.cerrar);
      await h.notifier.confirmManualWakeUp(subjectiveQuality: 4);
      await h.asentar();
      expect(h.estado.isEstimateUnconfirmed, isFalse);
      final contado = h.estado.countedLog!;
      expect(
          StreakEngine.evaluateSleep(
              sleepHours: contado.duration.inSeconds / 3600.0),
          isTrue);
      // El puntaje del día recibe también la calidad subjetiva.
      expect(
          SleepQualityCalculator.calculate(
              sleepHours: contado.duration.inSeconds / 3600.0,
              subjectiveQuality: contado.subjectiveQuality),
          greaterThan(0.8));
    });

    test('Apple Health y manual cuentan como hoy', () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('hk_sleep_x',
            fellAsleep: DateTime(2026, 12, 2, 23, 10),
            wokeUp: DateTime(2026, 12, 3, 6, 25),
            source: 'device');
      final h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 8), fuente: fuente);
      addTearDown(h.cerrar);
      expect(h.estado.countedLog?.id, 'hk_sleep_x');

      final fuente2 = FakeSleepDataSource()
        ..sembrar('sleep_20261203',
            fellAsleep: DateTime(2026, 12, 2, 23),
            wokeUp: DateTime(2026, 12, 3, 7));
      final h2 = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 8), fuente: fuente2);
      addTearDown(h2.cerrar);
      expect(h2.estado.countedLog?.id, 'sleep_20261203');
    });
  });

  group('CA-11 — cierre del día metabólico', () {
    test(
        'perfil 22:00 a 6:00, última comida 21:00, sin datos, a las 6:05: sleepDetectedAfterLastMeal = false',
        () async {
      final h = await SleepHarness.montar(reloj: seisCinco);
      addTearDown(h.cerrar);
      expect(
          sleepDetectedAfterLastMeal(
              lastLog: h.estado.countedLog, lastMealTime: ultimaComida),
          isFalse);
    });

    test('con el estimado confirmado: el cierre funciona como hoy', () async {
      final h = await SleepHarness.montar(reloj: seisCinco);
      addTearDown(h.cerrar);
      await h.notifier.confirmManualWakeUp();
      await h.asentar();
      expect(
          sleepDetectedAfterLastMeal(
              lastLog: h.estado.countedLog, lastMealTime: ultimaComida),
          isTrue);
    });

    test('con Apple Health: el cierre funciona como hoy', () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('hk_sleep_x',
            fellAsleep: DateTime(2026, 12, 2, 23, 10),
            wokeUp: DateTime(2026, 12, 3, 6, 25),
            source: 'device');
      final h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 8), fuente: fuente);
      addTearDown(h.cerrar);
      expect(
          sleepDetectedAfterLastMeal(
              lastLog: h.estado.countedLog, lastMealTime: ultimaComida),
          isTrue);
    });
  });

  group('guardia de fuentes — quién lee lastLog y quién countedLog', () {
    String leer(String ruta) => File(ruta).readAsStringSync();
    final lecturaCruda = RegExp(r'sleep(State)?\.lastLog');

    // Estos consumidores deciden racha, puntaje, cierre del día o avisos: solo
    // pueden leer el sueño que CUENTA.
    for (final ruta in [
      'lib/src/features/streak/application/streak_notifier.dart',
      'lib/src/features/metabolic_cycle/application/metabolic_cycle_evaluator_provider.dart',
      'lib/src/features/analysis/application/daily_summary_provider.dart',
      'lib/src/features/coaching/application/interactive_prompt_provider.dart',
    ]) {
      test('$ruta lee countedLog, no lastLog', () {
        final fuente = leer(ruta);
        expect(lecturaCruda.hasMatch(fuente), isFalse,
            reason: 'el estimado sin confirmar no cuenta aquí (P4)');
        expect(fuente.contains('countedLog'), isTrue);
      });
    }

    test('el IMR sí lee lastLog: el estimado entra al IMR (P4)', () {
      final fuente = leer('lib/src/core/engine/metabolic_state_provider.dart');
      expect(lecturaCruda.hasMatch(fuente), isTrue);
      expect(fuente.contains('countedLog'), isFalse);
    });
  });
}
