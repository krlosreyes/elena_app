// SPEC-331 — pruebas de CARACTERIZACIÓN: documentan lo que hace hoy el sueño
// ANTES de cambiar la regla. Las marcadas [CAMBIA] se actualizan en el mismo
// commit que cambia el comportamiento (commit "Apple Health gana dentro de la
// noche"); las demás deben seguir en verde sin tocarse. (Ya reemplazadas.)

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';

import '../support/sleep_harness.dart';

void main() {
  // Hoy (jueves 3-dic-2026) a las 8:37:12 — la hora exacta del toque.
  final toque = DateTime(2026, 12, 3, 8, 37, 12, 345);

  // Los dos casos del toque que fijaban "el toque crea un manual con la hora
  // del toque" ([CAMBIA]) se reemplazaron en el commit "Apple Health gana
  // dentro de la noche" por las pruebas de `sleep_notifier_spec331_test.dart`
  // (CA-5, CA-6, CA-7).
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
