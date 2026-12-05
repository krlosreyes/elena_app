// SPEC-329 (B5) — ventana de la alerta de antes de dormir, medida en
// minutos. Antes se usaba `Duration.inHours`, que trunca hacia cero.

import 'package:elena_app/src/features/fasting/domain/pre_sleep_window.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final dormir = DateTime(2026, 12, 4, 22, 30);

  bool enVentana(Duration faltan) =>
      isInPreSleepWindow(now: dormir.subtract(faltan), sleepAt: dormir);

  group('bordes de la ventana (0 < faltan < 3 h)', () {
    test('3 h 01 min antes: no', () {
      expect(enVentana(const Duration(hours: 3, minutes: 1)), isFalse);
    });
    test('3 h 00 min antes: no (el texto dice "menos de 3 horas")', () {
      expect(enVentana(const Duration(hours: 3)), isFalse);
    });
    test('2 h 59 min antes: sí', () {
      expect(enVentana(const Duration(hours: 2, minutes: 59)), isTrue);
    });
    test('2 h 59 min 59 s antes: sí', () {
      expect(enVentana(const Duration(hours: 2, minutes: 59, seconds: 59)),
          isTrue);
    });
    test('1 h antes: sí', () {
      expect(enVentana(const Duration(hours: 1)), isTrue);
    });
    test('59 min antes: sí (inHours daría 0, y es correcto)', () {
      expect(enVentana(const Duration(minutes: 59)), isTrue);
    });
    test('1 s antes: sí', () {
      expect(enVentana(const Duration(seconds: 1)), isTrue);
    });
  });

  group('a la hora de dormir o después: no hay alerta', () {
    test('justo a la hora: no', () {
      expect(enVentana(Duration.zero), isFalse);
    });
    test('1 s después: no', () {
      expect(enVentana(const Duration(seconds: -1)), isFalse);
    });
    test('30 min después: no (con inHours daba 0 y se mostraba)', () {
      expect(enVentana(const Duration(minutes: -30)), isFalse);
    });
    test('59 min después: no', () {
      expect(enVentana(const Duration(minutes: -59)), isFalse);
    });
    test('2 h después: no', () {
      expect(enVentana(const Duration(hours: -2)), isFalse);
    });
  });

  test('la ventana se puede cambiar', () {
    expect(
        isInPreSleepWindow(
            now: dormir.subtract(const Duration(hours: 1, minutes: 30)),
            sleepAt: dormir,
            window: const Duration(hours: 1)),
        isFalse);
  });

  test('la ventana por defecto es de 3 horas', () {
    expect(kPreSleepWindow, const Duration(hours: 3));
  });
}
