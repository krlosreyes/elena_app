// SPEC-331 — el notifier REAL con la prioridad nueva: el toque guarda el
// estimado confirmado (CA-5), la carrera de la mañana (CA-6), el aviso una
// sola vez (CA-7), el estimado sin escribir (CA-4, CA-12), registros viejos
// del toque (P2), cuenta nueva (CA-18) y sin red (CA-17).

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_source.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';

import '../support/sleep_harness.dart';

void main() {
  // Jueves 3-dic-2026. Perfil por defecto del arnés: 22:00 a 6:00.
  final manana = DateTime(2026, 12, 3, 8, 37, 12, 345);
  const noche = '20261203';

  Map<String, dynamic> doc(FakeSleepDataSource f, String id) => f.docs[id]!;
  DateTime hora(Map<String, dynamic> d, String k) =>
      (d[k] as Timestamp).toDate();

  group('CA-5 — el toque guarda el estimado confirmado, nunca un manual', () {
    test(
        'toque a las 8:37:12 con calidad 4: horas del perfil, source estimated',
        () async {
      final h = await SleepHarness.montar(reloj: manana);
      addTearDown(h.cerrar);

      await h.notifier.confirmManualWakeUp(subjectiveQuality: 4);
      await h.asentar();

      expect(h.fuente.docs.length, 1);
      final d = doc(h.fuente, 'sleep_$noche');
      expect(hora(d, 'fellAsleep'), DateTime(2026, 12, 2, 22));
      expect(hora(d, 'wokeUp'), DateTime(2026, 12, 3, 6),
          reason: 'las horas son las del perfil, no las del toque');
      expect(d['source'], 'estimated');
      expect(d['subjectiveQuality'], 4);
      expect(
          h.fuente.docs.values
              .where((x) => x['source'] == null || x['source'] == 'manual'),
          isEmpty,
          reason: 'ningún documento queda sin source ni como manual');
      expect(h.estado.lastLog?.duration, const Duration(hours: 8));
      expect(h.estado.lastLog?.source, SleepSource.estimated);
      expect(h.estado.isEstimateUnconfirmed, isFalse,
          reason: 'tocar lo confirma');
      expect(h.estado.countedLog, isNotNull);
    });

    test('toque sin calidad: se guarda igual, sin subjectiveQuality', () async {
      final h = await SleepHarness.montar(reloj: manana);
      addTearDown(h.cerrar);
      await h.notifier.confirmManualWakeUp();
      await h.asentar();
      final d = doc(h.fuente, 'sleep_$noche');
      expect(d['source'], 'estimated');
      expect(d.containsKey('subjectiveQuality'), isFalse);
    });

    test('toque con Apple Health de la noche: no crea documento de estimado',
        () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('hk_sleep_x',
            fellAsleep: DateTime(2026, 12, 2, 23, 10),
            wokeUp: DateTime(2026, 12, 3, 6, 25),
            source: 'device');
      final h = await SleepHarness.montar(reloj: manana, fuente: fuente);
      addTearDown(h.cerrar);

      await h.notifier.confirmManualWakeUp(); // sin calidad
      await h.asentar();

      expect(fuente.escrituras, isEmpty);
      expect(h.appState.confirmados, isNotEmpty,
          reason: 'solo marca el aviso como visto');
    });

    test(
        'toque con calidad y Apple Health sin calidad: la calidad se conserva en el dato del reloj (CA-2)',
        () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('hk_sleep_x',
            fellAsleep: DateTime(2026, 12, 2, 23, 10),
            wokeUp: DateTime(2026, 12, 3, 6, 25),
            source: 'device');
      final h = await SleepHarness.montar(reloj: manana, fuente: fuente);
      addTearDown(h.cerrar);

      await h.notifier.confirmManualWakeUp(subjectiveQuality: 4);
      await h.asentar();

      expect(fuente.escrituras, ['sleep_$noche']);
      expect(doc(fuente, 'sleep_$noche')['source'], 'estimated');
      expect(h.estado.lastLog?.id, 'hk_sleep_x');
      expect(h.estado.lastLog?.subjectiveQuality, 4);
    });

    test('con un registro manual de la noche: no se escribe nada y no se pisa',
        () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('sleep_$noche',
            fellAsleep: DateTime(2026, 12, 2, 23),
            wokeUp: DateTime(2026, 12, 3, 7));
      final h = await SleepHarness.montar(reloj: manana, fuente: fuente);
      addTearDown(h.cerrar);

      await h.notifier.confirmManualWakeUp(subjectiveQuality: 3);
      await h.asentar();

      expect(fuente.escrituras, isEmpty);
      expect(h.estado.lastLog?.source, SleepSource.manual);
    });
  });

  group('CA-6 — carrera de la mañana: el toque llega antes que Apple Health',
      () {
    test('sin reiniciar, el pilar pasa al dato del reloj con la calidad 4',
        () async {
      final h = await SleepHarness.montar(reloj: manana);
      addTearDown(h.cerrar);

      await h.notifier.confirmManualWakeUp(subjectiveQuality: 4);
      await h.asentar();
      expect(h.estado.lastLog?.source, SleepSource.estimated);

      // 8:40: el Watch pasa la noche al iPhone y la sync la importa. 15 min
      // despierto dentro de la ventana.
      (h.notifier as SleepConReloj).ahora = DateTime(2026, 12, 3, 8, 40);
      h.fuente.sembrar('hk_sleep_reloj',
          fellAsleep: DateTime(2026, 12, 2, 23, 10),
          wokeUp: DateTime(2026, 12, 3, 6, 25),
          source: 'device',
          stages: {'deep': 90, 'light': 240, 'rem': 90, 'awake': 15});
      h.fuente.emitir();
      await h.asentar();

      final log = h.estado.lastLog!;
      expect(log.id, 'hk_sleep_reloj');
      expect(log.fellAsleep, DateTime(2026, 12, 2, 23, 10));
      expect(log.wokeUp, DateTime(2026, 12, 3, 6, 25));
      expect(log.duration, const Duration(hours: 7, minutes: 0),
          reason: '7 h 15 min de ventana menos 15 min despierto');
      expect(log.source, SleepSource.device);
      expect(log.subjectiveQuality, 4);
      expect(h.estado.isEstimateUnconfirmed, isFalse);

      // El aviso no vuelve a aparecer ese día.
      await h.notifier.updateSleepConsciousness();
      await h.asentar();
      expect(h.estado.isWaitingForWakeUp, isFalse);
    });
  });

  group('CA-7 — el aviso', () {
    test('con Apple Health de la noche al dibujar Hoy: no se muestra',
        () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('hk_sleep_x',
            fellAsleep: DateTime(2026, 12, 2, 23, 10),
            wokeUp: DateTime(2026, 12, 3, 6, 25),
            source: 'device');
      final h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 8, 0), fuente: fuente);
      addTearDown(h.cerrar);
      await h.notifier.updateSleepConsciousness();
      await h.asentar();
      expect(h.estado.isWaitingForWakeUp, isFalse);
    });

    test('con un registro manual de la noche: no se muestra', () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('sleep_$noche',
            fellAsleep: DateTime(2026, 12, 2, 23),
            wokeUp: DateTime(2026, 12, 3, 7));
      final h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 8, 0), fuente: fuente);
      addTearDown(h.cerrar);
      await h.notifier.updateSleepConsciousness();
      await h.asentar();
      expect(h.estado.isWaitingForWakeUp, isFalse);
    });

    test(
        'solo con el estimado (sin confirmar) sí se muestra, y 3 aperturas no lo duplican tras tocar',
        () async {
      final h = await SleepHarness.montar(reloj: DateTime(2026, 12, 3, 8, 0));
      addTearDown(h.cerrar);
      await h.notifier.updateSleepConsciousness();
      await h.asentar();
      expect(h.estado.isWaitingForWakeUp, isTrue);
      expect(h.estado.isEstimateUnconfirmed, isTrue);

      await h.notifier.confirmManualWakeUp(subjectiveQuality: 5);
      for (var i = 0; i < 3; i++) {
        await h.notifier.updateSleepConsciousness();
        await h.asentar();
        expect(h.estado.isWaitingForWakeUp, isFalse, reason: 'apertura $i');
      }
    });
  });

  group(
      'CA-4 y CA-12 — el estimado sin confirmar no se escribe y es idempotente',
      () {
    test('abrir 5 veces sin tocar y sin Apple Health: cero documentos',
        () async {
      final h = await SleepHarness.montar(reloj: DateTime(2026, 12, 3, 9));
      addTearDown(h.cerrar);
      for (var i = 0; i < 5; i++) {
        await h.notifier.updateSleepConsciousness();
        h.pulso.add(DateTime(2026, 12, 3, 9));
        await h.asentar();
      }
      expect(h.fuente.escrituras, isEmpty);
      expect(h.fuente.docs, isEmpty);
      final log = h.estado.lastLog!;
      expect(log.source, SleepSource.estimated);
      expect(log.fellAsleep, DateTime(2026, 12, 2, 22));
      expect(log.wokeUp, DateTime(2026, 12, 3, 6));
      expect(h.estado.isEstimateUnconfirmed, isTrue);
      expect(h.estado.countedLog, isNull,
          reason: 'sin confirmar no cuenta para racha, puntaje ni cierre');
    });

    test('verificar 10 veces seguidas: mismo sueño, mismo estado, sin escribir',
        () async {
      final h = await SleepHarness.montar(reloj: DateTime(2026, 12, 3, 9));
      addTearDown(h.cerrar);
      final antes = h.estado;
      for (var i = 0; i < 10; i++) {
        h.pulso.add(DateTime(2026, 12, 3, 9));
        await h.notifier.updateSleepConsciousness();
        await h.asentar();
      }
      expect(h.estado.lastLog?.id, antes.lastLog?.id);
      expect(h.fuente.escrituras, isEmpty);
    });

    test(
        'antes de la hora de despertar (5:59) no hay estimado; a las 6:00 aparece',
        () async {
      final h = await SleepHarness.montar(reloj: DateTime(2026, 12, 3, 5, 59));
      addTearDown(h.cerrar);
      expect(h.estado.lastLog, isNull);

      (h.notifier as SleepConReloj).ahora = DateTime(2026, 12, 3, 6, 0);
      h.pulso.add(DateTime(2026, 12, 3, 6, 0));
      await h.asentar();
      expect(h.estado.lastLog?.source, SleepSource.estimated);
      expect(h.estado.isEstimateUnconfirmed, isTrue);
      expect(h.fuente.escrituras, isEmpty);
    });

    test('con Apple Health de la noche no hay estimado: manda el reloj',
        () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('hk_sleep_x',
            fellAsleep: DateTime(2026, 12, 2, 23, 10),
            wokeUp: DateTime(2026, 12, 3, 6, 25),
            source: 'device');
      final h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 9), fuente: fuente);
      addTearDown(h.cerrar);
      expect(h.estado.lastLog?.id, 'hk_sleep_x');
      expect(h.estado.isEstimateUnconfirmed, isFalse);
    });

    test('el sueño de una noche anterior no tapa al estimado de esta noche',
        () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('hk_sleep_ayer',
            fellAsleep: DateTime(2026, 12, 1, 23),
            wokeUp: DateTime(2026, 12, 2, 7),
            source: 'device');
      final h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 9), fuente: fuente);
      addTearDown(h.cerrar);
      expect(h.estado.lastLog?.source, SleepSource.estimated);
      expect(h.estado.isEstimateUnconfirmed, isTrue);
    });

    test('cambiar el horario en Perfil actualiza el estimado sin confirmar',
        () async {
      final h = await SleepHarness.montar(reloj: DateTime(2026, 12, 3, 9));
      addTearDown(h.cerrar);
      expect(h.estado.lastLog?.duration, const Duration(hours: 8));

      h.usuario.add(usuarioDeSueno(dormirH: 23, despertarH: 7));
      await h.asentar();
      expect(h.estado.lastLog?.fellAsleep, DateTime(2026, 12, 2, 23));
      expect(h.estado.lastLog?.wokeUp, DateTime(2026, 12, 3, 7));
    });

    test('perfil con la misma hora de dormir y de despertar: sin estimado',
        () async {
      final h = await SleepHarness.montar(
        reloj: DateTime(2026, 12, 3, 9),
        user: usuarioDeSueno(dormirH: 6, despertarH: 6),
      );
      addTearDown(h.cerrar);
      expect(h.estado.lastLog, isNull);
    });
  });

  group('P2 — registros viejos del toque', () {
    test(
        'sleep_<día> sin source con segundos y sin detalle se lee como estimado y Apple Health lo reemplaza',
        () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('sleep_$noche',
            fellAsleep: DateTime(2026, 12, 2, 22),
            wokeUp: manana,
            subjectiveQuality: 4);
      final h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 9), fuente: fuente);
      addTearDown(h.cerrar);
      expect(h.estado.lastLog?.source, SleepSource.estimated);
      expect(h.estado.isEstimateUnconfirmed, isFalse,
          reason: 'la persona sí tocó: cuenta como confirmado');

      fuente.sembrar('hk_sleep_reloj',
          fellAsleep: DateTime(2026, 12, 2, 23, 10),
          wokeUp: DateTime(2026, 12, 3, 6, 25),
          source: 'device');
      fuente.emitir();
      await h.asentar();
      expect(h.estado.lastLog?.id, 'hk_sleep_reloj');
      expect(h.estado.lastLog?.subjectiveQuality, 4);
    });

    test(
        'un manual escrito a mano (minutos enteros) NO se confunde con el toque',
        () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('sleep_$noche',
            fellAsleep: DateTime(2026, 12, 2, 23),
            wokeUp: DateTime(2026, 12, 3, 7));
      final h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 9), fuente: fuente);
      addTearDown(h.cerrar);
      expect(h.estado.lastLog?.source, SleepSource.manual);

      fuente.sembrar('hk_sleep_reloj',
          fellAsleep: DateTime(2026, 12, 2, 23, 10),
          wokeUp: DateTime(2026, 12, 3, 6, 25),
          source: 'device');
      fuente.emitir();
      await h.asentar();
      expect(h.estado.lastLog?.id, 'hk_sleep_reloj',
          reason: 'Apple Health va primero, también sobre un manual real');
    });
  });

  group('P1 — "En cama" de Apple Health', () {
    test('noche solo con "En cama": gana al manual y al estimado; cuenta',
        () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('hk_inbed_cama',
            fellAsleep: DateTime(2026, 12, 2, 22, 40),
            wokeUp: DateTime(2026, 12, 3, 6, 30),
            source: 'device')
        ..sembrar('sleep_$noche',
            fellAsleep: DateTime(2026, 12, 2, 23),
            wokeUp: DateTime(2026, 12, 3, 7));
      final h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 9), fuente: fuente);
      addTearDown(h.cerrar);
      expect(h.estado.lastLog?.id, 'hk_inbed_cama');
      expect(h.estado.isEstimateUnconfirmed, isFalse);
      expect(h.estado.countedLog, isNotNull);
    });

    test('cuando llega el sueño dormido, reemplaza a "En cama"', () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('hk_inbed_cama',
            fellAsleep: DateTime(2026, 12, 2, 22, 40),
            wokeUp: DateTime(2026, 12, 3, 6, 30),
            source: 'device');
      final h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 9), fuente: fuente);
      addTearDown(h.cerrar);
      fuente.sembrar('hk_sleep_reloj',
          fellAsleep: DateTime(2026, 12, 2, 23, 10),
          wokeUp: DateTime(2026, 12, 3, 6, 25),
          source: 'device');
      fuente.emitir();
      await h.asentar();
      expect(h.estado.lastLog?.id, 'hk_sleep_reloj');
    });

    test(
        'el toque con "En cama" presente no crea estimado (la noche ya tiene dato)',
        () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('hk_inbed_cama',
            fellAsleep: DateTime(2026, 12, 2, 22, 40),
            wokeUp: DateTime(2026, 12, 3, 6, 30),
            source: 'device');
      final h = await SleepHarness.montar(
          reloj: DateTime(2026, 12, 3, 9), fuente: fuente);
      addTearDown(h.cerrar);
      await h.notifier.confirmManualWakeUp();
      await h.asentar();
      expect(fuente.escrituras, isEmpty);
    });
  });

  group('registro escrito por la persona', () {
    test('se guarda como manual y gana sobre el estimado', () async {
      final h = await SleepHarness.montar(reloj: DateTime(2026, 12, 3, 9));
      addTearDown(h.cerrar);
      expect(h.estado.isEstimateUnconfirmed, isTrue);

      await h.notifier.saveManualSleep(
        bedtime: const TimeOfDay(hour: 23, minute: 30),
        wakeTime: const TimeOfDay(hour: 7, minute: 0),
      );
      await h.asentar();
      expect(h.estado.lastLog?.source, SleepSource.manual);
      expect(h.estado.isEstimateUnconfirmed, isFalse);
      expect(h.estado.lastLog?.duration, const Duration(hours: 7, minutes: 30));
      expect(h.fuente.docs.values.single.containsKey('source'), isFalse);
    });

    test('borrar un estimado sin confirmar no hace nada (no hay documento)',
        () async {
      final h = await SleepHarness.montar(reloj: DateTime(2026, 12, 3, 9));
      addTearDown(h.cerrar);
      await h.notifier.deleteLastLog();
      await h.asentar();
      expect(h.fuente.borrados, isEmpty);
      expect(h.estado.isEstimateUnconfirmed, isTrue);
    });

    test('borrar el manual deja ver de nuevo el estimado', () async {
      final h = await SleepHarness.montar(reloj: DateTime(2026, 12, 3, 9));
      addTearDown(h.cerrar);
      await h.notifier.saveManualSleep(
        bedtime: const TimeOfDay(hour: 23, minute: 30),
        wakeTime: const TimeOfDay(hour: 7, minute: 0),
      );
      await h.asentar();
      await h.notifier.deleteLastLog();
      await h.asentar();
      expect(h.fuente.borrados, ['sleep_$noche']);
      expect(h.estado.lastLog?.source, SleepSource.estimated);
      expect(h.estado.isEstimateUnconfirmed, isTrue);
    });
  });

  group('CA-18 — cambio de cuenta', () {
    test('al cerrar sesión se limpia y la cuenta nueva usa su propio perfil',
        () async {
      final h = await SleepHarness.montar(reloj: DateTime(2026, 12, 3, 9));
      addTearDown(h.cerrar);
      await h.notifier.confirmManualWakeUp(subjectiveQuality: 5);
      await h.asentar();
      expect(h.estado.lastLog, isNotNull);

      h.usuario.add(null); // cierra sesión
      await h.asentar();
      expect(h.estado.lastLog, isNull);
      expect(h.estado.isEstimateUnconfirmed, isFalse);

      // Cuenta nueva con otro horario y sin documentos.
      h.fuente.docs.clear();
      h.usuario.add(usuarioDeSueno(id: 'u2', dormirH: 23, despertarH: 7));
      await h.asentar();
      expect(h.estado.lastLog?.fellAsleep, DateTime(2026, 12, 2, 23));
      expect(h.estado.lastLog?.subjectiveQuality, isNull,
          reason: 'nada de la cuenta anterior');
      expect(h.estado.isEstimateUnconfirmed, isTrue);
    });
  });

  group('CA-17 — sin red', () {
    test('el estimado aparece y el toque no espera al servidor', () async {
      final fuente = _FuenteSinRed();
      final h = await SleepHarness.montar(reloj: manana, fuente: fuente);
      addTearDown(h.cerrar);
      expect(h.estado.lastLog?.source, SleepSource.estimated);

      await h.notifier
          .confirmManualWakeUp(subjectiveQuality: 4)
          .timeout(const Duration(seconds: 2));
      expect(h.estado.isWaitingForWakeUp, isFalse);
      expect(h.estado.lastLog?.subjectiveQuality, 4);
      expect(h.estado.isEstimateUnconfirmed, isFalse);
      expect(fuente.escrituras, ['sleep_$noche'],
          reason: 'la escritura se pidió; queda pendiente en la caché');
    });
  });
}

/// La escritura nunca confirma (como Firestore sin conexión).
class _FuenteSinRed extends FakeSleepDataSource {
  @override
  Future<void> persist({
    required String userId,
    required String docId,
    required Map<String, dynamic> data,
  }) {
    escrituras.add(docId);
    return Completer<void>().future;
  }
}
