// SPEC-331, ronda de correcciones — el notifier REAL:
//  - el estimado sin confirmar usa la última comida real (igual que al
//    confirmar), de modo que el IMR no baja al tocar "Sí, desperté";
//  - la calidad del toque nunca pisa un documento que ya existe.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_quality_calculator.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/sleep_harness.dart';

/// Calidad de sueño que el IMR calcularía con [log] (misma llamada que
/// `MetabolicStateBuilder`).
double _calidadParaElImr(SleepLog log) => SleepQualityCalculator.calculate(
      sleepHours: log.duration.inMinutes / 60.0,
      metabolicGapMinutes: log.metabolicGap.inMinutes,
      sleepLatencyMinutes: log.sleepLatencyMinutes,
      nightAwakenings: log.nightAwakenings,
      subjectiveQuality: log.subjectiveQuality,
    );

void main() {
  final manana = DateTime(2026, 12, 3, 8, 37, 12);
  const noche = '20261203';

  group('Cena tardía: el estimado y el confirmado calculan igual', () {
    // Perfil 22:00 a 6:00; la persona terminó de cenar a las 21:30.
    final cena = DateTime(2026, 12, 2, 21, 30);

    test('el estimado sin confirmar usa la última comida real', () async {
      final h = await SleepHarness.montar(reloj: manana, ultimaComida: cena);
      addTearDown(h.cerrar);
      h.pulso.add(manana); // el pulso recalcula con la comida registrada
      await h.asentar();

      final log = h.estado.lastLog!;
      expect(h.estado.isEstimateUnconfirmed, isTrue);
      expect(log.lastMealTime, cena,
          reason: 'no se supone una cena 4 h antes de dormir');
      expect(log.metabolicGap, const Duration(minutes: 30));
    });

    test(
        'con cena tardía, el IMR del estimado no es mayor que el del mismo '
        'horario confirmado', () async {
      final h = await SleepHarness.montar(reloj: manana, ultimaComida: cena);
      addTearDown(h.cerrar);
      h.pulso.add(manana);
      await h.asentar();

      final sinConfirmar = _calidadParaElImr(h.estado.lastLog!);

      await h.notifier.confirmManualWakeUp();
      await h.asentar();
      expect(h.estado.isEstimateUnconfirmed, isFalse);
      final confirmado = _calidadParaElImr(h.estado.lastLog!);

      expect(sinConfirmar, lessThanOrEqualTo(confirmado),
          reason:
              'confirmar no puede bajar el IMR: mismos datos, mismo cálculo');
      expect(sinConfirmar, closeTo(confirmado, 1e-9));
    });

    test('sin última comida registrada se mantiene la suposición de 4 h',
        () async {
      final h = await SleepHarness.montar(reloj: manana);
      addTearDown(h.cerrar);
      expect(h.estado.lastLog!.metabolicGap, const Duration(hours: 4));
    });
  });

  group('La calidad del toque nunca pisa un documento existente', () {
    test(
        'registro manual escondido bajo Apple Health: el toque con calidad '
        'no lo modifica ni escribe', () async {
      final fuente = FakeSleepDataSource()
        // Apple Health de la noche, sin calidad.
        ..sembrar('hk_sleep_x',
            fellAsleep: DateTime(2026, 12, 2, 23, 10),
            wokeUp: DateTime(2026, 12, 3, 6, 25),
            source: 'device')
        // Manual de la persona, con el mismo id que tendría el estimado.
        ..sembrar('sleep_$noche',
            fellAsleep: DateTime(2026, 12, 2, 23),
            wokeUp: DateTime(2026, 12, 3, 7),
            source: 'manual');
      final antes = Map<String, dynamic>.from(fuente.docs['sleep_$noche']!);
      final h = await SleepHarness.montar(reloj: manana, fuente: fuente);
      addTearDown(h.cerrar);

      await h.notifier.confirmManualWakeUp(subjectiveQuality: 4);
      await h.asentar();

      expect(fuente.escrituras, isEmpty,
          reason: 'el documento existente no se pisa');
      expect(fuente.docs['sleep_$noche'], antes);
      expect((fuente.docs['sleep_$noche']!['wokeUp'] as Timestamp).toDate(),
          DateTime(2026, 12, 3, 7));
      expect(h.estado.lastLog?.id, 'hk_sleep_x');
    });
  });

  group('Apple Health con desfase frente al perfil', () {
    test(
        'reloj 19:30 a 3:30 y perfil 22:00 a 6:00: el pilar muestra el reloj, '
        'no el estimado', () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('hk_sleep_desfase',
            fellAsleep: DateTime(2026, 12, 2, 19, 30),
            wokeUp: DateTime(2026, 12, 3, 3, 30),
            source: 'device');
      final h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 8, 0), fuente: fuente);
      addTearDown(h.cerrar);

      expect(h.estado.lastLog?.id, 'hk_sleep_desfase');
      expect(h.estado.isEstimateUnconfirmed, isFalse);
    });
  });
}
