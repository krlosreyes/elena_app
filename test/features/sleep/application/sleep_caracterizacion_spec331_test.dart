// SPEC-331 — pruebas de CARACTERIZACIÓN: documentan lo que hace hoy el sueño
// ANTES de cambiar la regla. Las marcadas [CAMBIA] se actualizan en el mismo
// commit que cambia el comportamiento (commit "Apple Health gana dentro de la
// noche"); las demás deben seguir en verde sin tocarse.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:elena_app/src/core/services/day_boundary_resolver.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_source.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/sleep_harness.dart';

void main() {
  // Hoy (jueves 3-dic-2026) a las 8:37:12 — la hora exacta del toque.
  final toque = DateTime(2026, 12, 3, 8, 37, 12, 345);
  final clave = DayBoundaryResolver.attributionDayKey(
    start: DateTime(2026, 12, 2, 22),
    end: toque,
  );

  group('[CAMBIA] el toque de "Sí, desperté" (confirmManualWakeUp)', () {
    test('hoy: guarda sleep_<día> con la hora del toque y SIN source',
        () async {
      final h = await SleepHarness.montar(reloj: toque);
      addTearDown(h.cerrar);

      await h.notifier.confirmManualWakeUp(subjectiveQuality: 4);
      await h.asentar();

      expect(h.fuente.escrituras, ['sleep_$clave']);
      final doc = h.fuente.docs['sleep_$clave']!;
      expect(
          (doc['fellAsleep'] as Timestamp).toDate(), DateTime(2026, 12, 2, 22));
      expect((doc['wokeUp'] as Timestamp).toDate(), toque,
          reason: 'hoy el despertar es la hora del toque, no la del perfil');
      expect(doc.containsKey('source'), isFalse,
          reason: 'hoy queda como manual por omisión');
      expect(doc['subjectiveQuality'], 4);
      expect(h.estado.lastLog?.source, SleepSource.manual);
      expect(h.appState.confirmados, isNotEmpty);
    });

    test('con un registro de Apple Health de hoy NO guarda nada (solo marca)',
        () async {
      final fuente = FakeSleepDataSource()
        ..sembrar('hk_sleep_x',
            fellAsleep: DateTime(2026, 12, 2, 23, 10),
            wokeUp: DateTime(2026, 12, 3, 6, 25),
            source: 'device');
      final h = await SleepHarness.montar(reloj: toque, fuente: fuente);
      addTearDown(h.cerrar);
      expect(h.estado.lastLog?.id, 'hk_sleep_x');

      await h.notifier.confirmManualWakeUp(subjectiveQuality: 4);
      await h.asentar();

      expect(fuente.escrituras, isEmpty);
      expect(h.appState.confirmados, isNotEmpty);
    });
  });

  group('aviso "¿Ya despertaste?" una vez por día (SPEC-194/228)', () {
    // Perfil 22:00 a 6:00: la ventana del aviso es 6:00 a 10:00.
    test('dentro de la ventana y sin confirmar: se muestra', () async {
      final h = await SleepHarness.montar(reloj: toque);
      addTearDown(h.cerrar);
      await h.notifier.updateSleepConsciousness();
      await h.asentar();
      expect(h.estado.isWaitingForWakeUp, isTrue);
    });

    test('antes de las 6:00 o después de las 10:00: no se muestra', () async {
      final h = await SleepHarness.montar(reloj: DateTime(2026, 12, 3, 5, 59));
      addTearDown(h.cerrar);
      await h.notifier.updateSleepConsciousness();
      await h.asentar();
      expect(h.estado.isWaitingForWakeUp, isFalse);

      (h.notifier as SleepConReloj).ahora = DateTime(2026, 12, 3, 10, 1);
      await h.notifier.updateSleepConsciousness();
      await h.asentar();
      expect(h.estado.isWaitingForWakeUp, isFalse);
    });

    test('tras tocar una vez, abrir 3 veces la ventana no lo vuelve a mostrar',
        () async {
      final h = await SleepHarness.montar(reloj: toque);
      addTearDown(h.cerrar);
      await h.notifier.confirmManualWakeUp();
      for (var i = 0; i < 3; i++) {
        await h.notifier.updateSleepConsciousness();
        await h.asentar();
        expect(h.estado.isWaitingForWakeUp, isFalse, reason: 'apertura $i');
      }
    });

    test('el día siguiente vuelve a tener su propio aviso', () async {
      final h = await SleepHarness.montar(reloj: toque);
      addTearDown(h.cerrar);
      await h.notifier.confirmManualWakeUp();
      (h.notifier as SleepConReloj).ahora = DateTime(2026, 12, 4, 8, 0);
      await h.notifier.updateSleepConsciousness();
      await h.asentar();
      expect(h.estado.isWaitingForWakeUp, isTrue);
    });
  });

  group('registro escrito por la persona (saveManualSleep)', () {
    test('se guarda con horas y minutos enteros y sin source', () async {
      final h = await SleepHarness.montar(reloj: toque);
      addTearDown(h.cerrar);
      await h.notifier.saveManualSleep(
        bedtime: const TimeOfDay(hour: 23, minute: 0),
        wakeTime: const TimeOfDay(hour: 7, minute: 0),
        subjectiveQuality: 3,
      );
      await h.asentar();
      final doc = h.fuente.docs.values.single;
      expect(doc.containsKey('source'), isFalse);
      final despertar = (doc['wokeUp'] as Timestamp).toDate();
      expect([despertar.second, despertar.millisecond], [0, 0]);
    });
  });
}
