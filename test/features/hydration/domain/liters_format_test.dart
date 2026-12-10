// SPEC-326 (V4) — Formato único de litros. Los casos están en
// `ios/ElenaWidgetTests/Fixtures/liters_format_cases.json` y los repite la prueba Swift.

import 'dart:convert';
import 'dart:io';

import 'package:elena_app/src/features/hydration/domain/liters_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final cases = (jsonDecode(
    File('ios/ElenaWidgetTests/Fixtures/liters_format_cases.json')
        .readAsStringSync(),
  ) as List)
      .cast<Map<String, dynamic>>();

  test('casos compartidos con Swift', () {
    expect(cases, isNotEmpty);
    for (final c in cases) {
      expect(formatLitersFromMl(c['ml'] as int), c['text'],
          reason: '${c['ml']} ml');
    }
  });

  test('1 decimal si es exacto a 1 decimal, 2 si no, siempre con coma', () {
    expect(formatLiters(1.6), '1,6');
    expect(formatLiters(2.0), '2,0');
    expect(formatLiters(1.75), '1,75');
    expect(formatLiters(1.2), '1,2');
    expect(formatLiters(2.45), '2,45');
  });

  test('el ruido de la coma flotante no cambia la cifra', () {
    expect(formatLiters(0.1 + 0.2), '0,3');
    expect(formatLiters(1.1 * 3), '3,3');
  });

  test('negativos valen 0 y nunca hay punto ni más de 2 decimales', () {
    expect(formatLitersFromMl(-50), '0,0');
    for (var ml = 0; ml <= 5000; ml++) {
      final t = formatLitersFromMl(ml);
      expect(RegExp(r'^\d+,\d{1,2}$').hasMatch(t), isTrue, reason: t);
    }
  });
}
