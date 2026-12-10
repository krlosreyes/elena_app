// SPEC-331 — caracterización (c): `sleepDetectedAfterLastMeal` tal como se
// comporta hoy (SPEC-245 BUG-FIX), con y sin `lastLog`.

import 'package:elena_app/src/features/metabolic_cycle/domain/sleep_detection.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:flutter_test/flutter_test.dart';

SleepLog _sueno({required DateTime dormir, required DateTime despertar}) =>
    SleepLog(
      id: 'sleep_20261203',
      fellAsleep: dormir,
      wokeUp: despertar,
      lastMealTime: dormir.subtract(const Duration(hours: 4)),
    );

void main() {
  final ultimaComida = DateTime(2026, 12, 2, 21);
  final dormir = DateTime(2026, 12, 2, 22);
  final despertar = DateTime(2026, 12, 3, 6);

  test('sin sueño: no hay sueño detectado', () {
    expect(
        sleepDetectedAfterLastMeal(lastLog: null, lastMealTime: ultimaComida),
        isFalse);
  });

  test('sin comida en el ciclo (ayuno completo): no se cierra', () {
    expect(
        sleepDetectedAfterLastMeal(
            lastLog: _sueno(dormir: dormir, despertar: despertar),
            lastMealTime: null),
        isFalse);
  });

  test('el sueño empezó después de la última comida: detectado', () {
    expect(
        sleepDetectedAfterLastMeal(
            lastLog: _sueno(dormir: dormir, despertar: despertar),
            lastMealTime: ultimaComida),
        isTrue);
  });

  test('el sueño es anterior a la última comida: no detectado', () {
    expect(
        sleepDetectedAfterLastMeal(
            lastLog: _sueno(dormir: dormir, despertar: despertar),
            lastMealTime: DateTime(2026, 12, 2, 23)),
        isFalse);
  });
}
